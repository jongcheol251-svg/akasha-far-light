extends SceneTree
## 받은 그림이 규격(studio/art/codex/README.md)에 맞는지 본다.
## 실행: … --headless --path game --script res://tools/check_art.gd -- 유물아이콘|상징 폴더(저장소에서의 자리나 전체 경로)

const KINDS := {"유물아이콘": {"side": 48, "edge": 3, "colors": 16}, "상징": {"side": 64, "edge": 3, "colors": 20}}


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 2 or not KINDS.has(args[0]):
		print("쓰는 법: -- 유물아이콘|상징 폴더")
		quit(2)
		return
	var folder := args[1] if args[1].is_absolute_path() else ProjectSettings.globalize_path("res://").path_join("..").path_join(args[1]).simplify_path()
	var spec: Dictionary = KINDS[args[0]]
	var bad := 0
	var good := 0
	for file in DirAccess.get_files_at(folder):
		if not file.ends_with(".png") or file.begins_with("sheet"):
			continue
		var wrong := check(Image.load_from_file(folder.path_join(file)), spec)
		var id := file.get_basename().trim_suffix("_a").trim_suffix("_b")
		if args[0] == "유물아이콘" and not Relics.ALL.has(id):
			wrong.append("없는 유물 이름")
		if args[0] == "상징" and not (Links.RESONANCE.has(id.trim_prefix("resonance_")) or Links.AWAKEN.has(id.trim_prefix("awaken_"))):
			wrong.append("없는 공명이나 각성 이름")
		if wrong.is_empty():
			good += 1
		else:
			bad += 1
			print("%s: %s" % [file, ", ".join(wrong)])
	print("통과 %d장, 고칠 것 %d장%s" % [good, bad, "  모두 통과" if bad == 0 and good > 0 else ""])
	quit(0 if bad == 0 and good > 0 else 1)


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
