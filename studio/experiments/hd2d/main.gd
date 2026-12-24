extends Node3D
## HD-2D 화풍 시험: 3D 배경 + 도트 인물 + 세 가지 방식의 이펙트. 게임과 따로 돈다.
## 실행: Godot --path studio/experiments/hd2d [-- 사진을 저장할 폴더]

const SPRITE := 64
const SPAN := 2.7

var camera: Camera3D
var rig_pitch: float = 45.0
var frames: Dictionary = {}
var studio: SubViewport
var actors: Array[Sprite3D] = []
var effects: Node3D
var clock: float = 0.0
var focus: Vector3 = Vector3(0, 0, 0)


func _ready() -> void:
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	_world()
	_stage()
	effects = Node3D.new()
	add_child(effects)
	await _bake("lisha")
	await _bake("robot")
	studio.queue_free()
	_look(45.0, 19.0)
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		await _photos(args[0])
		get_tree().quit()
	else:
		_scene_battle()


# --- 도트 만들기 ---

## 인형을 여덟 방향으로 돌려 가며 64×64로 찍고, 색을 줄이고, 외곽선을 두른다
func _bake(who: String) -> void:
	if studio == null:
		studio = SubViewport.new()
		studio.size = Vector2i(SPRITE, SPRITE)
		studio.own_world_3d = true
		studio.transparent_bg = true
		studio.msaa_3d = Viewport.MSAA_DISABLED
		studio.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		add_child(studio)
		var cam := Camera3D.new()
		cam.projection = Camera3D.PROJECTION_ORTHOGONAL
		cam.size = SPAN
		cam.rotation_degrees.x = -28.0
		cam.position = Vector3(0, 0.78, 0) + cam.basis.z * 6.0
		studio.add_child(cam)
		var key := DirectionalLight3D.new()
		key.rotation_degrees = Vector3(-50, -35, 0)
		key.light_energy = 1.0
		studio.add_child(key)
		var env := WorldEnvironment.new()
		env.environment = Environment.new()
		env.environment.background_mode = Environment.BG_COLOR
		env.environment.background_color = Color(0, 0, 0, 0)
		env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.environment.ambient_light_color = Color(0.72, 0.7, 0.95)
		env.environment.ambient_light_energy = 0.75
		studio.add_child(env)
	var doll := Doll.new()
	studio.add_child(doll)
	doll.call("make_" + who)
	for item: Array in [["idle", 1], ["run", 4], ["attack", 3]]:
		for n in item[1]:
			doll.pose(item[0], float(n) / maxf(item[1] - (1 if item[0] == "attack" else 0), 1.0))
			for d in 8:
				doll.rotation.y = d * TAU / 8.0
				await RenderingServer.frame_post_draw
				await RenderingServer.frame_post_draw
				frames["%s_%s_%d_%d" % [who, item[0], n, d]] = _pixelize(studio.get_texture().get_image())
	doll.queue_free()


func _pixelize(image: Image) -> ImageTexture:
	image.convert(Image.FORMAT_RGBA8)
	var out := Image.create_empty(SPRITE, SPRITE, false, Image.FORMAT_RGBA8)
	for x in SPRITE:
		for y in SPRITE:
			var c := image.get_pixel(x, y)
			if c.a > 0.5:
				# 밝기를 7단계로 줄이고 어두울수록 보라 쪽으로
				var v := roundf(c.v * 7.0) / 7.0
				var tone := Color.from_hsv(c.h, clampf(roundf(c.s * 6.0) / 6.0, 0.0, 1.0), maxf(v, 0.12))
				out.set_pixel(x, y, tone.lerp(Color(0.2, 0.12, 0.36), (1.0 - v) * 0.3))
				continue
			for near: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var q := Vector2i(x, y) + near
				if q.x >= 0 and q.y >= 0 and q.x < SPRITE and q.y < SPRITE and image.get_pixelv(q).a > 0.5:
					out.set_pixel(x, y, Color(0.09, 0.05, 0.14))
					break
	return ImageTexture.create_from_image(out)


func _actor(who: String, action: String, n: int, at: Vector3, facing: float) -> Sprite3D:
	var node := Sprite3D.new()
	# 화면이 돌지 않으므로 방향은 월드 각도 그대로
	node.texture = frames["%s_%s_%d_%d" % [who, action, n, posmod(roundi(facing / (TAU / 8.0)), 8)]]
	node.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	node.pixel_size = SPAN / SPRITE
	node.shaded = true
	node.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# 보이는 판은 카메라와 나란히 눕혀 도트가 찌그러지지 않게 하고, 그림자는 똑바로 선 판이 따로 만든다
	node.rotation_degrees.x = -rig_pitch
	node.offset = Vector2(0, SPRITE * 0.26)
	node.position = at
	add_child(node)
	var shade := node.duplicate() as Sprite3D
	shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	shade.top_level = true
	node.add_child(shade)
	shade.global_transform = Transform3D(Basis(Vector3.UP, deg_to_rad(38.0)), at)
	actors.append(node)
	return node


# --- 배경 ---

func _tiles(base: Color, seam: Color, cells: int, seed_value: int) -> StandardMaterial3D:
	var size := 128
	var noise := FastNoiseLite.new()
	noise.seed = seed_value
	noise.frequency = 0.06
	var color := Image.create_empty(size, size, true, Image.FORMAT_RGB8)
	var height := Image.create_empty(size, size, true, Image.FORMAT_RGB8)
	var step := size / cells
	for y in size:
		for x in size:
			var row := y / step
			var cx := (x + (step / 2 if row % 2 == 1 else 0)) % size
			var joint := cx % step == 0 or y % step == 0
			var tone := hash([cx / step, row, seed_value]) % 100 / 100.0
			var wear := noise.get_noise_2d(x, y) * 0.5 + 0.5
			var c := base.lightened(tone * 0.13).darkened(wear * 0.32)
			if joint:
				c = seam
			elif cx % step == 1 or y % step == 1:
				c = c.lightened(0.16)
			color.set_pixel(x, y, c)
			var h := 0.1 if joint else 0.75 + wear * 0.2
			height.set_pixel(x, y, Color(h, h, h))
	height.bump_map_to_normal_map(2.5)
	color.generate_mipmaps()
	height.generate_mipmaps()
	var m := StandardMaterial3D.new()
	m.albedo_texture = ImageTexture.create_from_image(color)
	m.normal_enabled = true
	m.normal_texture = ImageTexture.create_from_image(height)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS_ANISOTROPIC
	m.roughness = 0.62
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE * 0.25
	return m


func _box(size: Vector3, at: Vector3, m: Material, rot: float = 0.0) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = Doll.box(size)
	node.material_override = m
	node.position = at
	node.rotation.y = rot
	add_child(node)
	return node


func _lamp(at: Vector3, color: Color, energy: float, reach: float) -> void:
	var light := OmniLight3D.new()
	light.position = at
	light.light_color = color
	light.light_energy = energy
	light.omni_range = reach
	light.shadow_enabled = false
	add_child(light)


func _stage() -> void:
	var stone := _tiles(Color(0.36, 0.39, 0.5), Color(0.1, 0.1, 0.17), 4, 3)
	var metal := _tiles(Color(0.3, 0.29, 0.38), Color(0.12, 0.1, 0.18), 2, 8)
	var brick := _tiles(Color(0.34, 0.24, 0.32), Color(0.12, 0.08, 0.14), 8, 5)
	# 옥상 두 층과 계단
	_box(Vector3(20, 6, 13), Vector3(0, -3, 0), stone)
	_box(Vector3(11, 7.2, 5), Vector3(-3, -2.4, -8.6), stone)
	for i in 4:
		_box(Vector3(4, 0.3, 0.5), Vector3(-3, 0.15 + i * 0.3, -4.9 - i * 0.42), stone)
	for item: Array in [[Vector3(20.4, 0.35, 0.35), Vector3(0, 0.17, 6.5)], [Vector3(0.35, 0.35, 13), Vector3(-10, 0.17, 0)], [Vector3(0.35, 0.35, 13), Vector3(10, 0.17, 0)],
			[Vector3(7.5, 0.35, 0.35), Vector3(6.2, 0.17, -6.4)], [Vector3(11.4, 0.4, 0.35), Vector3(-3, 1.4, -11)]]:
		_box(item[0], item[1], metal)
	# 환기구, 물탱크, 상자, 간판
	for at: Vector3 in [Vector3(-7.6, 0, 3.6), Vector3(7.4, 0, -4.4)]:
		_box(Vector3(2.0, 1.3, 1.6), at + Vector3(0, 0.65, 0), metal)
		_box(Vector3(1.5, 0.12, 1.1), at + Vector3(0, 1.36, 0), Doll.mat(Color(0.05, 0.05, 0.08)))
	var tank := MeshInstance3D.new()
	var round_mesh := CylinderMesh.new()
	round_mesh.top_radius = 1.3
	round_mesh.bottom_radius = 1.3
	round_mesh.height = 2.6
	tank.mesh = round_mesh
	tank.material_override = brick
	tank.position = Vector3(1.0, 2.5, -9.6)
	add_child(tank)
	for i in 5:
		_box(Vector3.ONE * (0.75 if i % 2 == 0 else 0.6), Vector3(8.4 - (i % 3) * 0.85, 0.36 + (0.7 if i == 4 else 0.0), 4.9 - (i / 3) * 0.8), brick, i * 0.3)
	for sign: Array in [[Vector3(-7.2, 2.4, -7.0), Color(1.0, 0.2, 0.5), Vector3(0.5, 2.6, 0.25)], [Vector3(5.6, 1.9, -6.6), Color(0.15, 0.85, 1.0), Vector3(3.2, 0.8, 0.2)]]:
		_box(sign[2] + Vector3(0.25, 0.25, -0.05), sign[0] - Vector3(0, 0, 0.06), metal)
		_box(sign[2], sign[0], Doll.mat(sign[1], 2.6))
		for i in 3:
			_box(Vector3(0.22, 0.34, 0.05), sign[0] + (Vector3(0, 0.8 - i * 0.8, 0.16) if sign[2].y > 1.0 else Vector3(-1.0 + i, 0, 0.14)), Doll.mat(Color.WHITE, 3.0))
		_lamp(sign[0] + Vector3(0, 0, 1.4), sign[1], 3.4, 8.0)
	for at: Vector3 in [Vector3(-9.4, 0, 6.0), Vector3(9.4, 0, 6.0), Vector3(-5.4, 0, -5.7), Vector3(-0.6, 0, -5.7)]:
		_box(Vector3(0.45, 1.1, 0.45), at + Vector3(0, 0.55, 0), metal)
		_box(Vector3(0.3, 0.3, 0.3), at + Vector3(0, 1.25, 0), Doll.mat(Color(1.0, 0.62, 0.2), 5.0))
		_lamp(at + Vector3(0, 1.9, 0), Color(1.0, 0.6, 0.25), 2.6, 6.5)
	# 아래의 도시
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	var glass: Array[StandardMaterial3D] = []
	for k in 4:
		glass.append(_windows(k))
	for i in range(-7, 8):
		for j in range(-7, 3):
			var at := Vector3(i * 6.5 + rng.randf_range(-1, 1), 0, j * 6.5 + rng.randf_range(-1, 1))
			if absf(at.x) < 13.5 and at.z > -15 and at.z < 11:
				continue
			var tall := rng.randf_range(8, 20)
			_box(Vector3(rng.randf_range(3.5, 5.5), tall, rng.randf_range(3.5, 5.5)), at + Vector3(0, tall * 0.5 - 24 - at.z * 0.12, 0), glass[rng.randi_range(0, 3)])


func _windows(seed_value: int) -> StandardMaterial3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var dark := Image.create_empty(32, 64, false, Image.FORMAT_RGB8)
	var glow := Image.create_empty(32, 64, false, Image.FORMAT_RGB8)
	dark.fill(Color(0.09, 0.1, 0.2))
	for x in range(1, 32, 4):
		for y in range(1, 64, 4):
			var lit := rng.randf() < 0.3
			var c: Color = [Color(1.0, 0.75, 0.4), Color(0.5, 0.85, 1.0), Color(1.0, 0.45, 0.7)][rng.randi_range(0, 2)]
			dark.fill_rect(Rect2i(x, y, 2, 2), c if lit else Color(0.14, 0.17, 0.3))
			glow.fill_rect(Rect2i(x, y, 2, 2), c if lit else Color.BLACK)
	var m := StandardMaterial3D.new()
	m.albedo_texture = ImageTexture.create_from_image(dark)
	m.emission_enabled = true
	m.emission_texture = ImageTexture.create_from_image(glow)
	m.emission_energy_multiplier = 1.5
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	m.uv1_triplanar = true
	m.uv1_scale = Vector3(0.12, 0.08, 0.12)
	return m


func _world() -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, 38, 0)
	sun.light_color = Color(0.72, 0.76, 1.0)
	sun.light_energy = 0.75
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 60.0
	add_child(sun)
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.1, 0.09, 0.2)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.45, 0.42, 0.75)
	e.ambient_light_energy = 0.55
	e.tonemap_mode = Environment.TONE_MAPPER_ACES
	e.tonemap_exposure = 1.15
	e.glow_enabled = true
	e.glow_intensity = 0.75
	e.glow_bloom = 0.06
	e.ssao_enabled = true
	e.ssao_intensity = 3.0
	e.fog_enabled = true
	e.fog_light_color = Color(0.25, 0.2, 0.45)
	e.fog_density = 0.004
	e.fog_height = -7.0
	e.fog_height_density = 0.09
	e.adjustment_enabled = true
	e.adjustment_saturation = 1.12
	e.adjustment_contrast = 1.05
	var node := WorldEnvironment.new()
	node.environment = e
	add_child(node)
	camera = Camera3D.new()
	var lens := CameraAttributesPractical.new()
	lens.dof_blur_far_enabled = true
	lens.dof_blur_near_enabled = true
	lens.dof_blur_amount = 0.09
	camera.attributes = lens
	add_child(camera)
	camera.current = true


func _look(pitch: float, distance: float, fov: float = 40.0) -> void:
	rig_pitch = pitch
	camera.fov = fov
	camera.rotation_degrees = Vector3(-pitch, 0, 0)
	camera.position = focus + camera.basis.z * distance
	var lens: CameraAttributesPractical = camera.attributes
	# 싸우는 자리는 언제나 또렷하고, 그 앞과 뒤만 흐려진다
	lens.dof_blur_far_distance = distance + 7.5
	lens.dof_blur_far_transition = 9.0
	lens.dof_blur_near_distance = distance - 6.5
	lens.dof_blur_near_transition = 3.0
	for actor in actors:
		actor.rotation_degrees.x = -pitch


# --- 이펙트 세 가지 ---

const PINK := Color(1.0, 0.18, 0.45)


func _plate(size: float) -> PlaneMesh:
	var m := PlaneMesh.new()
	m.size = Vector2(size, size)
	return m


## 방식 1: 미리 그린 도트 그림 한 장(여기서는 코드로 찍는다)
func _dot_slash(at: Vector3, facing: float) -> void:
	var size := 40
	var image := Image.create_empty(size, size, false, Image.FORMAT_RGBA8)
	for x in size:
		for y in size:
			var p := (Vector2(x, y) + Vector2(0.5, 0.5) - Vector2(size, size) * 0.5) / size * 5.0
			var r := p.length()
			var along := (atan2(p.x, p.y) + 1.2) / 2.4
			if along < 0.0 or along > 1.0 or r > 2.4 or r < lerpf(2.3, 1.2, along):
				continue
			image.set_pixel(x, y, Color(1, 0.96, 1) if r > 2.0 and along > 0.35 else (Color(1, 0.5, 0.65) if along > 0.45 else Color(0.8, 0.12, 0.38)))
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_texture = ImageTexture.create_from_image(image)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_effect(_plate(5.0), m, at, facing)


## 방식 2와 3: 3D 판에 식으로 그린다. grid가 0이면 매끈하고, 크면 도트
func _shader_fx(at: Vector3, facing: float, grid: float, color: Color, spread: float = 2.4, outer: float = 2.4, inner: float = 1.2, progress: float = 1.0, strength: float = 1.0) -> void:
	var m := ShaderMaterial.new()
	m.shader = load("res://fx.gdshader")
	for item: Array in [["grid", grid], ["edge", color], ["core", color.lerp(Color.WHITE, 0.85 if spread < 6.0 else 0.35)], ["spread", spread], ["outer", outer], ["inner", inner], ["progress", progress]]:
		m.set_shader_parameter(item[0], item[1])
	_effect(_plate(outer * 2.1), m, at, facing)
	m.set_shader_parameter("strength", strength)


func _effect(mesh: Mesh, m: Material, at: Vector3, facing: float) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = m
	node.position = at
	node.rotation.y = facing
	effects.add_child(node)
	return node


## 입체 도트: 작은 정육면체 조각이 튄다
func _cubes(at: Vector3, color: Color, count: int, seed_value: int, reach: float = 1.4) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	for i in count:
		var dir := Vector3(rng.randf_range(-1, 1), rng.randf_range(0.1, 1.2), rng.randf_range(-1, 1)).normalized()
		var size: float = [0.08, 0.12, 0.17][rng.randi_range(0, 2)]
		_effect(Doll.box(Vector3.ONE * size), Doll.mat(color.lerp(Color.WHITE, rng.randf() * 0.5), 1.3), at + dir * rng.randf_range(0.3, reach), 0.0)


## 무지개 방패: 회전하는 원판과 도트 잔상
func _shield(from: Vector3, to: Vector3) -> void:
	for i in 9:
		var t := i / 8.0
		var color := Color.from_hsv(t * 0.85, 0.75, 1.0)
		_shader_fx(from.lerp(to, t) + Vector3(0, 0.8, 0), t * 5.0, 12.0, color, 6.4, lerpf(0.25, 0.62, t), 0.1, 1.0, lerpf(0.15, 0.9, t))
	_lamp(to + Vector3(0, 1, 0), Color(0.9, 0.7, 1.0), 2.5, 4.0)


func _clear() -> void:
	for node in actors:
		node.queue_free()
	actors.clear()
	for node in effects.get_children():
		node.queue_free()


func _scene_battle() -> void:
	_clear()
	_actor("lisha", "attack", 1, Vector3(-0.6, 0, 1.2), PI * 0.25)
	_shader_fx(Vector3(-0.6, 0.65, 1.2), PI * 0.25, 14.0, PINK)
	_actor("robot", "idle", 0, Vector3(1.2, 0, 2.6), -PI * 0.75)
	_cubes(Vector3(1.0, 0.7, 2.4), Color(1.0, 0.55, 0.3), 26, 2)
	_actor("robot", "run", 1, Vector3(-4.4, 0, -1.6), PI * 0.25)
	_actor("robot", "run", 3, Vector3(4.6, 0, -1.2), -PI * 0.3)
	_actor("robot", "attack", 0, Vector3(3.6, 0, 1.4), -PI * 0.5)
	_shield(Vector3(-0.2, 0, 0.4), Vector3(3.3, 0, -3.2))
	_shader_fx(Vector3(-4.4, 0.05, 3.2), 0.0, 14.0, Color(0.62, 0.15, 1.0), 6.4, 1.9, 1.45, 1.0, 0.7)


func _scene_compare() -> void:
	_clear()
	var names := ["1. 도트 그림", "2. 매끈한 3D", "3. 3D로 그린 도트"]
	for i in 3:
		var at := Vector3((i - 1) * 6.0, 0, 1.2)
		_actor("lisha", "attack", 1, at, PI * 0.25)
		var hand := at + Vector3(0, 0.65, 0)
		if i == 0:
			_dot_slash(hand, PI * 0.25)
		else:
			_shader_fx(hand, PI * 0.25, 0.0 if i == 1 else 14.0, PINK)
		var label := Label3D.new()
		label.text = names[i]
		label.font_size = 64
		label.pixel_size = 0.008
		label.outline_size = 16
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.no_depth_test = true
		label.position = at + Vector3(0, 0.2, 3.6)
		effects.add_child(label)


# --- 사진과 속도 ---

func _photo(folder: String, title: String) -> void:
	for i in 4:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [folder, title])


func _speed(title: String) -> void:
	var sum := 0.0
	for i in 90:
		await RenderingServer.frame_post_draw
		if i >= 30:
			sum += RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid())
	print("%s: GPU %.2f ms" % [title, sum / 60.0])


func _photos(folder: String) -> void:
	print(RenderingServer.get_video_adapter_name(), " ", get_viewport().get_visible_rect().size)
	var sheet := Image.create_empty(SPRITE * 8, SPRITE * 8, false, Image.FORMAT_RGBA8)
	var row := 0
	for key: String in ["lisha_idle_0", "lisha_run_1", "lisha_run_3", "lisha_attack_0", "lisha_attack_1", "lisha_attack_2", "robot_idle_0", "robot_run_1"]:
		for d in 8:
			sheet.blit_rect((frames["%s_%d" % [key, d]] as ImageTexture).get_image(), Rect2i(0, 0, SPRITE, SPRITE), Vector2i(d * SPRITE, row * SPRITE))
		row += 1
	sheet.save_png(folder + "/sheet.png")
	_scene_battle()
	for pitch: float in [55.0, 45.0, 36.0]:
		_look(pitch, 19.0)
		await _photo(folder, "battle_%d" % int(pitch))
	_look(45.0, 19.0)
	await _speed("배경과 전투 장면")
	_scene_compare()
	focus = Vector3(0, 0, 1.6)
	_look(45.0, 15.0)
	await _photo(folder, "compare")
	focus = Vector3.ZERO
	_look(45.0, 19.0)
	for way in 3:
		_clear()
		for i in 60:
			var at := Vector3((i % 10) * 1.6 - 7.2, 0.6 + (i / 10) * 0.02, (i / 10) * 1.6 - 4.0)
			if way == 0:
				_dot_slash(at, i)
			else:
				_shader_fx(at, i, 0.0 if way == 1 else 14.0, PINK)
		await _speed("베기 60개, 방식 %d" % (way + 1))
