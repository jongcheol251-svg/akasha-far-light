extends SceneTree
## 맵 에셋(GLB)을 게임과 같은 45도 카메라와 밤빛에서 늘어놓고, 약속에 맞는지 검사한다. 창이 필요하므로 --headless 없이 실행한다.
## 실행: Godot --path game --script res://tools/preview_map.gd -- studio/modeling/out/map/starfall
##   결과는 그 폴더의 parts.png(에셋마다 옆에 키 1.8m의 흰 기둥)와 check.txt. 약속은 studio/modeling/map.md

const KINDS := {"wall": [1.6, 1200], "low": [0.7, 1200], "pillar": [2.6, 2500], "floor": [0.06, 400], "edge": [1.3, 1500], "door": [4.5, 4000], "back": [30.0, 6000], "prop": [2.5, 2500]}
const COLS := 5


func _initialize() -> void:
	_go()


func _go() -> void:
	var args := OS.get_cmdline_user_args()
	var folder := ProjectSettings.globalize_path("res://").path_join("..").path_join(args[0] if not args.is_empty() else "").simplify_path()
	var names: Array[String] = []
	if DirAccess.dir_exists_absolute(folder):
		for file in DirAccess.get_files_at(folder):
			if file.ends_with(".glb"):
				names.append(file)
	if args.is_empty() or names.is_empty():
		print("GLB가 든 폴더를 적는다. 예: -- studio/modeling/out/map/starfall")
		quit(1)
		return
	var faults: Array[String] = []
	var notes: Array[String] = []
	var view := SubViewport.new()
	var rows := ceili(names.size() / float(COLS))
	view.size = Vector2i(COLS * 380, rows * 380)
	view.own_world_3d = true
	view.msaa_3d = Viewport.MSAA_4X
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_COLOR
	world.environment.background_color = Color("20214a")
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color(0.6, 0.62, 0.95)
	world.environment.ambient_light_energy = 0.7
	world.environment.glow_enabled = true
	view.add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, 34, 0)
	sun.light_energy = 1.1
	sun.shadow_enabled = true
	view.add_child(sun)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = rows * 4.0
	cam.far = 400.0
	cam.rotation_degrees.x = -45.0
	cam.position = cam.basis.z * 150.0
	view.add_child(cam)
	for i in names.size():
		var scene := _open(folder.path_join(names[i]))
		if scene == null:
			faults.append("%s: 읽을 수 없다" % names[i])
			continue
		var kind := names[i].get_slice("_", 0)
		var box := AABB()
		var faces := 0
		var skins := {}
		for node: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
			var at := node.transform
			var up := node.get_parent()
			while up != scene and up is Node3D:
				at = (up as Node3D).transform * at
				up = up.get_parent()
			var one := at * node.get_aabb()
			box = one if box.size == Vector3.ZERO else box.merge(one)
			faces += node.mesh.get_faces().size() / 3
			for k in node.mesh.get_surface_count():
				var skin := node.mesh.surface_get_material(k) as BaseMaterial3D
				if skin == null:
					faults.append("%s: 재질이 없는 면이 있다" % names[i])
					continue
				skins[skin.resource_name] = true
				if skin.albedo_texture != null and maxi(skin.albedo_texture.get_width(), skin.albedo_texture.get_height()) > 1024:
					faults.append("%s: 그림이 1024픽셀보다 크다" % names[i])
		if not KINDS.has(kind):
			faults.append("%s: 이름의 앞부분은 %s 가운데 하나다" % [names[i], ", ".join(KINDS.keys())])
		else:
			if box.size.y > float(KINDS[kind][0]):
				faults.append("%s: 높이 %.2fm. %s는 %.2fm까지다" % [names[i], box.size.y, kind, KINDS[kind][0]])
			if faces > int(KINDS[kind][1]):
				faults.append("%s: 면이 %d개. %s는 %d개까지다" % [names[i], faces, kind, KINDS[kind][1]])
			if kind != "back" and absf(box.position.y) > 0.05:
				faults.append("%s: 바닥이 y=0이 아니다(%.2f)" % [names[i], box.position.y])
			if maxf(absf(box.get_center().x), absf(box.get_center().z)) > 0.3 and kind != "back":
				faults.append("%s: 가운데가 원점에서 벗어났다" % names[i])
		if skins.size() > 4:
			faults.append("%s: 재질이 %d개다. 4개까지다" % [names[i], skins.size()])
		notes.append("%s  %.2f x %.2f x %.2f m, 면 %d, 재질 %d" % [names[i], box.size.x, box.size.y, box.size.z, faces, skins.size()])
		# 큰 것은 칸에 맞게 줄이고 옆의 기둥도 같이 줄인다
		var fit := minf(1.0, 2.6 / maxf(maxf(box.size.x, box.size.z), box.size.y))
		var spot := Node3D.new()
		spot.position = cam.basis.x * ((i % COLS - (COLS - 1) * 0.5) * 4.0) - cam.basis.y * ((i / COLS - (rows - 1) * 0.5) * 4.0 + 1.0)
		spot.scale = Vector3.ONE * fit
		view.add_child(spot)
		spot.add_child(scene)
		scene.position = Vector3(-box.get_center().x, -box.position.y, -box.get_center().z)
		var man := MeshInstance3D.new()
		man.mesh = CapsuleMesh.new()
		(man.mesh as CapsuleMesh).radius = 0.2
		(man.mesh as CapsuleMesh).height = 1.8
		man.position = Vector3(box.size.x * 0.5 + 0.45, 0.9, 0)
		spot.add_child(man)
		var ground := MeshInstance3D.new()
		ground.mesh = BoxMesh.new()
		(ground.mesh as BoxMesh).size = Vector3(3.6 / fit, 0.02, 2.6 / fit)
		ground.position.y = -0.02
		ground.material_override = StandardMaterial3D.new()
		(ground.material_override as StandardMaterial3D).albedo_color = Color("3a3c66")
		spot.add_child(ground)
	for i in 6:
		await RenderingServer.frame_post_draw
	view.get_texture().get_image().save_png(folder.path_join("parts.png"))
	var text := ("모두 통과\n" if faults.is_empty() else "고칠 것 %d가지\n- %s\n" % [faults.size(), "\n- ".join(faults)]) + "\n".join(notes) + "\n"
	print(text)
	var file := FileAccess.open(folder.path_join("check.txt"), FileAccess.WRITE)
	file.store_string(text)
	file.close()
	quit(0 if faults.is_empty() else 1)


func _open(path: String) -> Node3D:
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	return doc.generate_scene(state) as Node3D if doc.append_from_file(path, state) == OK else null
