extends SceneTree
## 받은 그림이 규격(studio/art/codex/README.md)에 맞는지 본다.
## 실행: … --headless --path game --script res://tools/check_art.gd -- 유물아이콘|소지품|상징|초상화 폴더(저장소에서의 자리나 전체 경로) [계열,계열]
## 계열(예: cards,soul)을 적으면 그 계열에서 빠진 그림을 알려 준다. new라고 적으면 게임에 그림이 아직 없는 유물을 모두 찾는다. 상징은 각성만 찾고, 공명은 resonance를, 융합 유물은 duo를 더 적으면 찾는다(duo를 적으면 융합만).
## 초상화는 대결 장면에 서는 보스의 그림이다. all이라고 적으면 빠진 보스를 찾는다.
## 폴더에 look.png를 남긴다: 게임의 원판에 얹은 모습. 윗줄은 크게, 아랫줄은 유물 현황에 나오는 크기. 맨 아래는 견줄 지금의 그림

const KINDS := {"유물아이콘": {"side": 48, "edge": 3, "colors": 16}, "소지품": {"side": 48, "edge": 3, "colors": 16}, "상징": {"side": 64, "edge": 3, "colors": 20}, "초상화": {"side": 1024}}


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 2 or not KINDS.has(args[0]):
		print("쓰는 법: -- 유물아이콘|소지품|상징|초상화 폴더")
		quit(2)
		return
	var folder := args[1] if args[1].is_absolute_path() else ProjectSettings.globalize_path("res://").path_join("..").path_join(args[1]).simplify_path()
	var spec: Dictionary = KINDS[args[0]]
	var bad := 0
	var good := 0
	for file in DirAccess.get_files_at(folder):
		if not file.ends_with(".png") or file.begins_with("sheet") or file == "look.png":
			continue
		var wrong := check(Image.load_from_file(folder.path_join(file)), spec) if args[0] != "초상화" else check_face(Image.load_from_file(folder.path_join(file)))
		var id := file.get_basename().trim_suffix("_a").trim_suffix("_b")
		if args[0] == "유물아이콘" and not Relics.ALL.has(id):
			wrong.append("없는 유물 이름")
		if args[0] == "소지품" and not Keepsakes.ALL.has(id):
			wrong.append("없는 소지품 이름")
		if args[0] == "상징" and not (Links.RESONANCE.has(id.trim_prefix("resonance_")) or Links.AWAKEN.has(id.trim_prefix("awaken_"))):
			wrong.append("없는 공명이나 각성 이름")
		if args[0] == "초상화" and not bosses().has(id):
			wrong.append("없는 보스 이름")
		if wrong.is_empty():
			good += 1
		else:
			bad += 1
			print("%s: %s" % [file, ", ".join(wrong)])
	if args.size() > 2:
		for id in _missing(args[0], folder, args[2].split(",", false)):
			bad += 1
			print("빠진 그림: ", id)
	if args[0] == "초상화":
		_look_faces(folder)
	else:
		_look(args[0], folder)
	print("통과 %d장, 고칠 것 %d장%s" % [good, bad, "  모두 통과" if bad == 0 and good > 0 else ""])
	quit(0 if bad == 0 and good > 0 else 1)


static func _missing(kind: String, folder: String, lines: PackedStringArray) -> PackedStringArray:
	var want: PackedStringArray = []
	if kind == "초상화":
		want = PackedStringArray(bosses())
	elif kind == "소지품":
		want = PackedStringArray(Keepsakes.ALL.keys().filter(func(id: String) -> bool: return not KeepsakeIcon.drawn(id)))
	elif "new" in lines:
		# 게임에 그림이 아직 없는 유물
		want = PackedStringArray(Relics.ALL.keys().filter(func(id: String) -> bool: return not ResourceLoader.exists("res://assets/icons/relic/%s.png" % id)))
	elif kind == "유물아이콘":
		for id: String in Relics.ALL:
			var both: bool = Relics.ALL[id].has("line2")
			if both == ("duo" in lines) and (Relics.ALL[id]["line"] in lines or Relics.ALL[id].get("line2", "") in lines):
				want.append(id)
	else:
		for id: String in Links.AWAKEN:
			if id in lines:
				want.append("awaken_" + id)
		for id: String in Links.RESONANCE if "resonance" in lines else {}:
			if Links.RESONANCE[id]["line"] in lines or Links.RESONANCE[id]["line2"] in lines:
				want.append("resonance_" + id)
	var out: PackedStringArray = []
	for id in want:
		if not FileAccess.file_exists(folder.path_join(id + ".png")) and not FileAccess.file_exists(folder.path_join(id + "_a.png")):
			out.append(id)
	return out


## 대결 장면에 서는 보스의 이름
static func bosses() -> Array:
	var out := []
	for region: Dictionary in Regions.ALL:
		for kinds: Array in region["bosses"]:
			out.append_array(kinds)
	return out + Challengers.ALL.keys()


static func check_face(image: Image) -> PackedStringArray:
	if image == null:
		return ["열 수 없음"]
	image.convert(Image.FORMAT_RGBA8)
	if image.get_size() != Vector2i(1024, 1024):
		return ["크기가 %d×%d (정한 크기 1024)" % [image.get_width(), image.get_height()]]
	var out: PackedStringArray = []
	var data := image.get_data()
	var filled := 0
	var soft := 0
	var top := 0
	var low := 0
	for y in 1024:
		for x in 1024:
			var a := data[(y * 1024 + x) * 4 + 3]
			if a < 24:
				continue
			filled += 1
			soft += int(a < 255)
			top += int(y < 16)
			low += int(y >= 1008)
	if filled < 1024 * 1024 * 0.25:
		out.append("그림이 작음 (칸의 %d%%)" % (filled * 100 / 1048576))
	if filled > 1024 * 1024 * 0.9:
		out.append("바탕이 투명하지 않음")
	if soft > filled * 0.04:
		out.append("반투명한 점이 많음 (%d%%)" % (soft * 100 / maxi(filled, 1)))
	if top > 16 * 1024 * 0.05:
		out.append("위가 잘림")
	if low < 16 * 1024 * 0.25:
		out.append("몸이 아래 끝까지 이어지지 않음")
	return out


## 대결 장면에 선 모습으로 모아 본다
static func _look_faces(folder: String) -> void:
	var files := Array(DirAccess.get_files_at(folder)).filter(func(file: String) -> bool: return file.ends_with(".png") and not file.begins_with("sheet") and file != "look.png")
	var size := Vector2i(640, 360)
	var out := Image.create(size.x * 2 + 8, (size.y + 8) * ceili(files.size() / 2.0), false, Image.FORMAT_RGBA8)
	out.fill(Color("0b1030"))
	var hero := Image.load_from_file(ProjectSettings.globalize_path("res://assets/portraits/lisha/determined.png"))
	for i in files.size():
		var id: String = files[i].get_basename().trim_suffix("_a").trim_suffix("_b")
		var at := Vector2i(i % 2 * (size.x + 8), i / 2 * (size.y + 8))
		for side in 2:
			var art: Image = hero.duplicate() if side == 0 else Image.load_from_file(folder.path_join(files[i]))
			if art == null:
				continue
			art.convert(Image.FORMAT_RGBA8)
			art.resize(353, 353, Image.INTERPOLATE_LANCZOS)
			var tone := Portraits.color("lisha") if side == 0 else (BossIntro.boss_color(id) if bosses().has(id) else Color.GRAY)
			var from := Vector2i(int(size.x * (0.235 if side == 0 else 0.765)) - 176, size.y - 350)
			for y in size.y:
				var line := size.x / 2 + int(46.0 - 92.0 * y / size.y)
				for x in range(0, line - 6) if side == 0 else range(line + 6, size.x):
					var spot := Vector2i(x, y) - from
					var color := tone.darkened(0.6)
					if Rect2i(0, 0, 353, 353).has_point(spot):
						color = color.blend(art.get_pixelv(spot))
					# 이름판이 덮는 자리
					if y > size.y - 64 and y < size.y - 21 and absf(x - size.x * 0.5) > size.x * 0.07:
						color = color.lerp(Color(0.02, 0.03, 0.1), 0.9)
					out.set_pixelv(at + Vector2i(x, y), color)
	if not files.is_empty():
		out.save_png(folder.path_join("look.png"))


## 게임에서 보일 모습으로 모아 본다
static func _look(kind: String, folder: String) -> void:
	var made: Array[Image] = []
	for file in DirAccess.get_files_at(folder):
		if file.ends_with(".png") and not file.begins_with("sheet") and file != "look.png":
			made.append(_medal(Image.load_from_file(folder.path_join(file)), file.get_basename(), kind))
	var old: Array[Image] = []
	var known: Array = ["storm_attack", "tide_q", "bond_magic", "mirage_dash", "debt_call", "edge_attack", "venom_q", "frost_call", "swift_haste", "far_crowd"] if kind != "상징" else ["awaken_storm", "awaken_tide", "awaken_bond", "awaken_mirage", "awaken_debt", "awaken_edge", "awaken_venom", "awaken_frost", "resonance_storm_bond", "resonance_mirage_edge"]
	for id: String in known:
		var path := ("res://assets/icons/relic/%s.png" if kind != "상징" else "res://assets/icons/link/%s.png") % id
		if FileAccess.file_exists(path):
			old.append(_medal(Image.load_from_file(ProjectSettings.globalize_path(path)), id, "유물아이콘" if kind == "소지품" else kind))
	made = made.filter(func(one: Image) -> bool: return one != null)
	if made.is_empty():
		return
	var rows := ceili(made.size() / 10.0)
	var out := Image.create(1040, (rows + 1) * 164 + 12, false, Image.FORMAT_RGBA8)
	out.fill(Color("0b1030"))
	for i in made.size() + old.size():
		var one := made[i] if i < made.size() else old[i - made.size()]
		var row := i / 10 if i < made.size() else rows
		var at := Vector2i((i if i < made.size() else i - made.size()) % 10 * 103 + 8, row * 164 + 8)
		for side: int in [96, 51]:
			var small := one.duplicate() as Image
			small.resize(side, side, Image.INTERPOLATE_LANCZOS)
			out.blend_rect(small, Rect2i(0, 0, side, side), at + (Vector2i.ZERO if side == 96 else Vector2i(22, 101)))
	out.save_png(folder.path_join("look.png"))


static func _medal(art: Image, id: String, kind: String) -> Image:
	if art == null:
		return null
	art.convert(Image.FORMAT_RGBA8)
	art.resize(192, 192, Image.INTERPOLATE_NEAREST)
	id = id.trim_suffix("_a").trim_suffix("_b")
	var line := KeepsakeIcon.line_of(id) if kind == "소지품" and Keepsakes.ALL.has(id) else id.trim_prefix("duo_").get_slice("_", 0)
	var disc := "res://assets/icons/disc/%s.png" % line
	if kind == "상징" or not FileAccess.file_exists(disc):
		return art
	var out := Image.load_from_file(ProjectSettings.globalize_path(disc))
	out.convert(Image.FORMAT_RGBA8)
	out.resize(192, 192, Image.INTERPOLATE_NEAREST)
	out.blend_rect(art, Rect2i(0, 0, 192, 192), Vector2i.ZERO)
	return out


static func check(image: Image, spec: Dictionary) -> PackedStringArray:
	var out: PackedStringArray = []
	if image == null:
		return ["열 수 없음"]
	image.convert(Image.FORMAT_RGBA8)
	if image.get_size() != Vector2i.ONE * int(spec["side"]):
		out.append("크기가 %d×%d (정한 크기 %d)" % [image.get_width(), image.get_height(), spec["side"]])
		return out
	var tones := {}
	var soft := 0
	var spill := 0
	var filled := 0
	for x in image.get_width():
		for y in image.get_height():
			var at := image.get_pixel(x, y)
			if at.a8 == 0:
				continue
			filled += 1
			if at.a8 < 255:
				soft += 1
			tones[at.to_rgba32()] = true
			if mini(mini(x, y), mini(image.get_width() - 1 - x, image.get_height() - 1 - y)) < int(spec["edge"]):
				spill += 1
	if filled == 0:
		out.append("빈 그림")
	if soft > 0:
		out.append("반투명한 픽셀 %d개" % soft)
	if tones.size() > int(spec["colors"]):
		out.append("색이 %d가지 (많아야 %d)" % [tones.size(), spec["colors"]])
	if spill > 0:
		out.append("가장자리 %d픽셀에 그림이 닿음" % spec["edge"])
	return out
