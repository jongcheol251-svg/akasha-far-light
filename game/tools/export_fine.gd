extends SceneTree
## 코드로 만든 인형을 다른 3D 도구에서 볼 수 있게 GLB로 내보낸다. 모든 관절의 각도가 0인 자세다.
## 색과 머리카락 다발은 옆의 doll.json에 적는다. 이 두 파일이 studio/modeling의 '나' 방식 결과물과 같은 꼴이다
## 실행: Godot --headless --path game --script res://tools/export_fine.gd -- fine_lisha(또는 studio/modeling/… 폴더) 저장할파일.glb [장비 값]

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var doll := FineModel.doll(args[0]) as FineHero
	doll.still = true
	doll.start(args.size() < 3 or args[2] == "1", "idle", 0, 4)
	var out := Node3D.new()
	out.name = "doll"
	var used := {}
	for node: MeshInstance3D in doll.find_children("*", "MeshInstance3D", true, false):
		if node.has_meta("strand"):
			continue
		var at := doll._world(node)
		var up: Node = node.get_parent()
		while up != doll and not FineHero.STAND.has(doll.joints.find_key(up)):
			up = up.get_parent()
		var joint: String = doll.joints.find_key(up) if up != doll else "head"
		var tone: String = node.get_meta("tone")
		var copy := MeshInstance3D.new()
		copy.mesh = node.mesh.duplicate()
		var m := StandardMaterial3D.new()
		m.albedo_color = doll.colors[int(doll.tones[tone][1])]
		m.resource_name = tone
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		copy.mesh.surface_set_material(0, m)
		copy.transform = at
		var title := "%s__%s__p%d" % [joint, tone, node.get_meta("part")]
		used[title] = int(used.get(title, 0)) + 1
		copy.name = "%s__%d" % [title, used[title]]
		out.add_child(copy)
		copy.owner = out
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	doc.append_from_scene(out, state)
	var info := {"colors": {}, "tones": doll.tones, "deeper": doll.deeper, "weights": doll.weights, "strands": doll.strands, "marks": [], "light": {}, "ratio": 4 if doll.tall else 3}
	for node: MeshInstance3D in doll.find_children("*", "MeshInstance3D", true, false):
		# 얼굴처럼 그늘지지 않아야 하는 재질
		if float(node.get_meta("bias")) > 0.0:
			info["light"][node.get_meta("tone")] = node.get_meta("bias")
	for i in doll.colors.size():
		if doll.colors[i].a > 0.0 and doll.colors[i] != Color():
			info["colors"][str(i)] = doll.colors[i].to_html(false)
	for item: Dictionary in doll.stamps:
		var spot: Node3D = item["node"]
		var at := [spot.position.x, spot.position.y, spot.position.z]
		if doll.joints.find_key(spot) == "eye1":
			info["eyes"] = {"lid": item["dots"][0][2], "dark": item["dots"][2][2], "iris": item["dots"][3][2], "at": at}
		elif doll.joints.find_key(spot) != "eye-1":
			info["marks"].append({"at": at, "yaw": spot.rotation_degrees.y, "dots": item["dots"]})
	var file := FileAccess.open(args[1].get_base_dir().path_join("doll.json"), FileAccess.WRITE)
	file.store_string(JSON.stringify(info, "  "))
	file.close()
	print(error_string(doc.write_to_filesystem(state, args[1])), " 물체 ", out.get_child_count())
	out.free()
	doll.free()
	quit()
