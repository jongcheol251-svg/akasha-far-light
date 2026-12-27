extends SceneTree
## 만들고 있는 인형을 도트로 바꿔 보고, 약속에 맞는지 검사한다. 창이 필요하므로 --headless 없이 실행한다.
## 실행: Godot --path game --script res://tools/preview_fine.gd -- 폴더 [동작,동작… | all]
##   폴더에 doll.gd(FineHero를 이어받은 코드)가 있으면 그것을, 없으면 doll.glb와 doll.json을 쓴다.
##   결과는 그 폴더의 beside.png(첫 장면. 위 두 줄이 이 인형, 아래 두 줄이 기준인 리샤), look_동작.png(두 배로 늘린 동작 전체), sheet.png(all일 때만. 게임에 들어갈 원본), check.txt

const ZOOM := 5
const MODEL := "res://assets/dots/lisha.png"
const WIDE := 1.65
const TALL := 1.9


func _initialize() -> void:
	_go()


func _go() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		print("폴더를 적는다. 예: -- studio/modeling/out/sirius idle")
		quit(1)
		return
	var folder := ProjectSettings.globalize_path("res://").path_join("..").path_join(args[0]).simplify_path() if args[0].is_relative_path() else args[0]
	var want: String = args[1] if args.size() > 1 else "idle"
	var bake: GDScript = load("res://tools/bake_dots.gd")
	var actions: Array = bake.FINE.filter(func(item: Array) -> bool: return want == "all" or item[0] in want.split(","))
	var cell := Vector2i(_even(WIDE * 2.0), _even(TALL * cos(deg_to_rad(bake.PITCH)) + WIDE * 2.0 * sin(deg_to_rad(bake.PITCH))))
	var faults: Array[String] = []
	if not FileAccess.file_exists(folder.path_join("doll.gd")) and not FileAccess.file_exists(folder.path_join("doll.glb")):
		print("doll.gd도 doll.glb도 없다: ", folder)
		quit(1)
		return
	if actions.is_empty():
		faults.append("없는 동작이다: %s" % want)
	elif FineModel.doll(folder) == null:
		faults.append("doll.gd에 오류가 있다. 위에 나온 오류 글을 본다")
	if not faults.is_empty():
		_report(folder, faults, [])
		return
	var make := func(action: String, n: int, count: int) -> FineDoll: return FineModel.doll(folder).start(null, action, n, count)
	var probe: FineDoll = make.call(actions[0][0], 0, actions[0][1])
	var box := _bounds(probe)
	var faces := _faces(probe)
	probe.free()
	var image := await BakeFine.sheet(root, make, cell, TALL * 0.5, actions, bake.PITCH, bake.PER_METER)
	if want == "all":
		image.save_png(folder.path_join("sheet.png"))
	_beside(image, cell).save_png(folder.path_join("beside.png"))
	var row := 0
	for action: Array in actions:
		_look(image, cell, row, action[1]).save_png(folder.path_join("look_%s.png" % action[0]))
		row += action[1]
	for text: String in FineModel.faults:
		faults.append(text)
	faults.append_array(_inspect(image, cell, actions))
	_report(folder, faults, ["색 %d가지(외곽선 포함, 17까지)" % _tones(image).size(), "부위의 면 %d개" % faces,
		"인형의 크기 가로 %.2f 높이 %.2f 앞뒤 %.2f m(첫 장면. 서 있는 키는 더듬이 머리를 빼고 1.45~1.65m가 알맞다)" % [box.size.x, box.end.y, box.size.z], "검사한 동작 %s" % ", ".join(actions.map(func(a: Array) -> String: return a[0]))])


func _even(meters: float) -> int:
	return ceili((meters * 32.0 + 4.0) / 4.0) * 4


## 가로는 여덟 방향, 세로는 장면. 어두운 바닥색 위에
func _look(image: Image, cell: Vector2i, row: int, count: int) -> Image:
	var out := Image.create(cell.x * 8, cell.y * count, false, Image.FORMAT_RGBA8)
	out.fill(Color("2b2c5c"))
	out.blend_rect(image, Rect2i(0, row * cell.y, cell.x * 8, cell.y * count), Vector2i.ZERO)
	out.resize(out.get_width() * 2, out.get_height() * 2, Image.INTERPOLATE_NEAREST)
	return out


## 첫 장면의 여덟 방향을 크게, 그 아래에 리샤를 같은 크기로. 빈 가장자리는 잘라 낸다
func _beside(image: Image, cell: Vector2i) -> Image:
	var from: Array[Image] = [image, Image.load_from_file(ProjectSettings.globalize_path(MODEL))]
	var used := Rect2i()
	for sheet in from:
		for d in 8:
			var box := sheet.get_region(Rect2i(d * cell.x, 0, cell.x, cell.y)).get_used_rect()
			used = box if used.size == Vector2i.ZERO else used.merge(box)
	used = used.grow(4).intersection(Rect2i(Vector2i.ZERO, cell))
	var out := Image.create(used.size.x * 4, used.size.y * 4, false, Image.FORMAT_RGBA8)
	out.fill(Color("2b2c5c"))
	for k in 2:
		for d in 8:
			out.blend_rect(from[k], Rect2i(Vector2i(d * cell.x, 0) + used.position, used.size), Vector2i(d % 4 * used.size.x, (k * 2 + d / 4) * used.size.y))
	out.resize(out.get_width() * ZOOM, out.get_height() * ZOOM, Image.INTERPOLATE_NEAREST)
	return out


func _tones(image: Image) -> Dictionary:
	var out := {}
	for y in image.get_height():
		for x in image.get_width():
			var c := image.get_pixel(x, y)
			if c.a > 0.0:
				out[c.to_html(false)] = true
	return out


func _inspect(image: Image, cell: Vector2i, actions: Array) -> Array[String]:
	var out: Array[String] = []
	var tones := _tones(image)
	if tones.size() > 17:
		out.append("색이 %d가지다. 외곽선까지 17가지를 넘지 않는다" % tones.size())
	if tones.has("ff00ff") or tones.has("000000"):
		out.append("colors에 없는 번호를 쓴 곳이 있다(자홍색이나 새까만 색으로 보인다)")
	if not tones.has("1a1636"):
		out.append("1번 색(외곽선)이 1a1636이 아니다")
	var row := 0
	for action: Array in actions:
		for n: int in action[1]:
			for d in 8:
				var count := 0
				var edge := false
				for y in cell.y:
					for x in cell.x:
						if image.get_pixel(d * cell.x + x, row * cell.y + y).a > 0.0:
							count += 1
							edge = edge or x in [0, cell.x - 1] or y in [0, cell.y - 1]
				if edge:
					out.append("칸 밖으로 잘렸다: %s %d번째 장면, 방향 %d" % [action[0], n, d])
				if count < 250:
					out.append("그림이 거의 비었다: %s %d번째 장면, 방향 %d" % [action[0], n, d])
			row += 1
	return out


func _bounds(doll: FineDoll) -> AABB:
	var out := AABB()
	for node: MeshInstance3D in doll.find_children("*", "MeshInstance3D", true, false):
		var at := node.transform
		var up := node.get_parent() as Node3D
		while up != null and up != doll:
			at = up.transform * at
			up = up.get_parent() as Node3D
		var box := at * node.get_aabb()
		out = box if out.size == Vector3.ZERO else out.merge(box)
	return out


func _faces(doll: FineDoll) -> int:
	var out := 0
	for node: MeshInstance3D in doll.find_children("*", "MeshInstance3D", true, false):
		out += node.mesh.get_faces().size() / 3
	return out


func _report(folder: String, faults: Array[String], notes: Array) -> void:
	var text := ("모두 통과\n" if faults.is_empty() else "고칠 것 %d가지\n- %s\n" % [faults.size(), "\n- ".join(faults.slice(0, 40))]) + "\n".join(notes) + "\n"
	print(text)
	var file := FileAccess.open(folder.path_join("check.txt"), FileAccess.WRITE)
	file.store_string(text)
	file.close()
	quit(0 if faults.is_empty() else 1)
