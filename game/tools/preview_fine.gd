extends SceneTree
## 만들고 있는 인형을 도트로 바꿔 보고, 약속에 맞는지 검사한다. 창이 필요하므로 --headless 없이 실행한다.
## 실행: Godot --path game --script res://tools/preview_fine.gd -- 폴더 [동작,동작… | all]
##   폴더에 doll.gd(FineHero를 이어받은 코드)가 있으면 그것을, 없으면 doll.glb와 doll.json을 쓴다.
##   결과는 그 폴더의 beside.png(첫 장면. 위 두 줄이 이 인형, 아래 두 줄이 기준 인형), look_동작.png(두 배로 늘린 동작 전체), sheet.png(all일 때만. 게임에 들어갈 원본), check.txt

const ZOOM := 4
const COLORS := 24
## 나란히 놓는 기준: 마네킹(studio/modeling/sample/blank). 리샤가 합격하면 리샤로 바꾼다
const MODEL := "studio/modeling/sample/blank"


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
	var faults: Array[String] = []
	if not FileAccess.file_exists(folder.path_join("doll.gd")) and not FileAccess.file_exists(folder.path_join("doll.glb")):
		print("doll.gd도 doll.glb도 없다: ", folder)
		quit(1)
		return
	var first := FineModel.doll(folder)
	if first == null:
		_report(folder, ["doll.gd에 오류가 있다. 위에 나온 오류 글을 본다"], [])
		return
	var foe := first is FineFoe
	if not foe and not (first is FineHero and first.tall):
		_report(folder, ["옛 3등신 인형이다. doll.gd는 TallHero(적은 FineFoe)를 이어받고, doll.json에는 \"ratio\": 4를 적는다"], [])
		return
	var room: Vector2 = first.room() if first.has_method("room") else Vector2(1.7, 2.3)
	first.free()
	var moves: Array = FineFoe.MOVES if foe else bake.FINE
	var actions: Array = moves.filter(func(item: Array) -> bool: return want == "all" or item[0] in want.split(","))
	if actions.is_empty():
		_report(folder, ["없는 동작이다: %s" % want], [])
		return
	var cell: Vector2i = bake.cell_of(room.x, room.y, bake.TALL_PITCH, bake.TALL_PER_METER)
	# 리샤만 두 벌이다: 방패를 든 것(true)과 던진 것(false). 둘째 벌을 보려면 끝에 bare를 붙인다
	var variant: Variant = false if args.size() > 2 and args[2] == "bare" else true
	var make: Callable = bake.maker(folder, variant)
	var probe: FineDoll = make.call(actions[0][0], 0, actions[0][1])
	var box := _bounds(probe)
	var faces := _faces(probe)
	probe.free()
	var image := await BakeFine.sheet(root, make, cell, room.y * 0.5, actions, bake.TALL_PITCH, bake.TALL_PER_METER, true)
	if want == "all":
		image.save_png(folder.path_join("sheet.png" if variant else "sheet_bare.png"))
		var count := 0
		for action: Array in actions:
			count += action[1]
		var hand: Image = bake.final(folder, ["x" if variant else "x_bare", "", [], [], 1.0], cell, count)
		if hand != null:
			image = hand
			print("손으로 다듬은 그림을 검사한다")
	var mark: Callable = bake.maker(MODEL, true)
	var beside := await BakeFine.sheet(root, mark, cell_max(cell, bake.cell_of(1.0, 2.0, bake.TALL_PITCH, bake.TALL_PER_METER)), room.y * 0.5, [["idle", 4]], bake.TALL_PITCH, bake.TALL_PER_METER, true)
	_beside(image, cell, beside).save_png(folder.path_join("beside%s.png" % _tail()))
	var row := 0
	for action: Array in actions:
		_look(image, cell, row, action[1]).save_png(folder.path_join("look_%s%s.png" % [action[0], _tail()]))
		row += action[1]
	for text: String in FineModel.faults:
		faults.append(text)
	faults.append_array(_inspect(image, cell, actions, foe))
	_report(folder, faults, ["색 %d가지(외곽선 포함, %d까지)" % [_tones(image).size(), COLORS], "부위의 면 %d개" % faces,
		"인형의 크기 가로 %.2f 높이 %.2f 앞뒤 %.2f m(첫 장면)" % [box.size.x, box.end.y, box.size.z], "그림 한 칸 %s, 세로 %d줄" % [cell, image.get_height() / cell.y],
		"검사한 동작 %s" % ", ".join(actions.map(func(item: Array) -> String: return item[0]))])


static func cell_max(a: Vector2i, b: Vector2i) -> Vector2i:
	return Vector2i(maxi(a.x, b.x), maxi(a.y, b.y))


## 가로는 여덟 방향, 세로는 장면. 어두운 바닥색 위에
func _look(image: Image, cell: Vector2i, row: int, count: int) -> Image:
	var out := Image.create(cell.x * 8, cell.y * count, false, Image.FORMAT_RGBA8)
	out.fill(Color("2b2c5c"))
	out.blend_rect(image, Rect2i(0, row * cell.y, cell.x * 8, cell.y * count), Vector2i.ZERO)
	out.resize(out.get_width() * 2, out.get_height() * 2, Image.INTERPOLATE_NEAREST)
	return out


## 첫 장면의 여덟 방향을 크게, 그 아래에 기준 인형을 같은 크기로. 발을 맞추고 빈 가장자리는 잘라 낸다
func _beside(image: Image, cell: Vector2i, other: Image) -> Image:
	var from: Array[Image] = [image, other]
	var cells: Array[Vector2i] = [cell, Vector2i(other.get_width() / 8, other.get_height() / 4)]
	var size := Vector2i.ZERO
	var boxes: Array[Rect2i] = []
	for k in 2:
		var used := Rect2i()
		for d in 8:
			var box := from[k].get_region(Rect2i(d * cells[k].x, 0, cells[k].x, cells[k].y)).get_used_rect()
			if box.size != Vector2i.ZERO:
				used = box if used.size == Vector2i.ZERO else used.merge(box)
		boxes.append(used)
		size = cell_max(size, used.size)
	size += Vector2i(8, 8)
	var out := Image.create(size.x * 4, size.y * 4, false, Image.FORMAT_RGBA8)
	out.fill(Color("2b2c5c"))
	for k in 2:
		for d in 8:
			var at := Vector2i(d % 4 * size.x + (size.x - boxes[k].size.x) / 2, (k * 2 + d / 4 + 1) * size.y - boxes[k].size.y - 4)
			out.blend_rect(from[k], Rect2i(Vector2i(d * cells[k].x, 0) + boxes[k].position, boxes[k].size), at)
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


func _inspect(image: Image, cell: Vector2i, actions: Array, foe: bool) -> Array[String]:
	var out: Array[String] = []
	var tones := _tones(image)
	if tones.size() > COLORS:
		out.append("색이 %d가지다. 외곽선까지 %d가지를 넘지 않는다" % [tones.size(), COLORS])
	if tones.has("ff00ff") or tones.has("000000"):
		out.append("colors에 없는 번호를 쓴 곳이 있다(자홍색이나 새까만 색으로 보인다)")
	if not tones.has("0d0b18"):
		out.append("1번 색(외곽선)이 0d0b18이 아니다")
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
				if count < (90 if foe else 350):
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
	var file := FileAccess.open(folder.path_join("check%s.txt" % _tail()), FileAccess.WRITE)
	file.store_string(text)
	file.close()
	quit(0 if faults.is_empty() else 1)


## 둘째 벌(bare)의 그림은 첫째 벌을 덮어쓰지 않게 이름 끝에 _bare를 붙인다
static func _tail() -> String:
	return "_bare" if "bare" in OS.get_cmdline_user_args() else ""
