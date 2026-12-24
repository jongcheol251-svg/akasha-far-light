class_name Stage
extends Node3D
## 2.5D 화면의 총괄. Game의 상태를 읽어 겉모습만 바꾸고 규칙은 건드리지 않는다. 화면이 없는 시험에서는 만들지 않는다.
## 지금은 스타폴 시티에서만 켜진다. 다른 지역은 배경을 만들 때 SETS에 더한다.

const SETS := {"starfall": preload("res://scripts/look/starfall_set.gd")}
const GRID := 16.0
const MAX_BURSTS := 20

var game: Game
## 지금 2.5D로 보이는가
var active: bool = false
var theme: String = ""
var _set: Node3D = null
var _dots: Dictionary = {}
var _seen: Array[Dictionary] = []
var _bursts: Array[CPUParticles3D] = []
var _plain: Environment
var _night: Environment
var _lens: CameraAttributesPractical


func setup(owner_game: Game) -> void:
	game = owner_game
	_plain = game.world.environment
	_night = _make_night()
	_lens = CameraAttributesPractical.new()
	_lens.dof_blur_far_enabled = true
	_lens.dof_blur_near_enabled = true
	_lens.dof_blur_amount = 0.07


## 방이 바뀔 때마다
func open_room() -> void:
	_seen.clear()
	for id: int in _dots.keys():
		if not is_instance_valid(_dots[id]):
			_dots.erase(id)
	if _set != null:
		_set.queue_free()
		_set = null
	theme = ""
	if game.host is RunDirector:
		var id: String = Regions.ALL[(game.host as RunDirector).state.region]["id"]
		theme = id if SETS.has(id) else ""
	apply()


## 설정(F2, F3)이 바뀌었거나 방이 바뀌었다
func apply() -> void:
	active = Look.on and theme != ""
	if active and _set == null:
		_set = SETS[theme].new()
		add_child(_set)
		_set.build()
	if _set != null:
		_set.visible = active
		_set.set_process(active)
	game.room_root.visible = not active
	game.world.environment = _night if active else _plain
	game.sun.rotation_degrees = Vector3(-52, 34, 0) if active else Vector3(-60, 30, 0)
	game.sun.light_color = Color(0.7, 0.75, 1.0) if active else Color.WHITE
	game.sun.light_energy = 0.7 if active else 1.0
	game.sun.shadow_enabled = active
	game.sun.directional_shadow_max_distance = 55.0
	game.sun.shadow_blur = 0.6
	RenderingServer.global_shader_parameter_set("dot_grid", GRID if active else 0.0)
	var rig := game.camera_rig
	rig.set_pitch(Look.pitch if active else Balance.CAMERA_PITCH)
	rig.camera.attributes = _lens if active else null
	# 싸우는 자리는 또렷하고 그 앞뒤만 흐리다
	_lens.dof_blur_far_distance = Balance.CAMERA_DISTANCE + 9.0
	_lens.dof_blur_far_transition = 12.0
	_lens.dof_blur_near_distance = Balance.CAMERA_DISTANCE - 7.5
	_lens.dof_blur_near_transition = 3.0
	for id: int in _dots.keys():
		var dot: Variant = _dots[id]
		if is_instance_valid(dot):
			(dot as DotActor).show_dots(active)
	game.shield._disc.visible = true
	for prop in game.props:
		if prop.has_meta("plain"):
			for node: Node3D in prop.get_meta("plain"):
				node.visible = not active
			(prop.get_meta("skin") as Node3D).visible = active
	_dress_pillars()


func _process(delta: float) -> void:
	if not active:
		return
	var camera := game.camera_rig.camera
	_follow(game.lisha, game.lisha._body, "lisha", delta, camera)
	var holding := game.shield.in_hand()
	game.shield._disc.visible = not holding
	(_dots[game.lisha.get_instance_id()] as DotActor).use_sheet("lisha" if holding else "lisha_bare")
	for enemy in game.enemies:
		var sheet := DotActor.sheet_of(enemy)
		if sheet != "" and not enemy.dead:
			_follow(enemy, enemy.body, sheet, delta, camera)
		if not enemy.has_meta("seen"):
			enemy.set_meta("seen", true)
			_seen.append({"enemy": enemy, "at": enemy.position, "flash": false, "color": _color(enemy)})
	for item: Dictionary in _seen.duplicate():
		var enemy: Variant = item["enemy"]
		if not is_instance_valid(enemy) or enemy.dead:
			_seen.erase(item)
			_burst(item["at"], item["color"], 26, 4.5)
			continue
		item["at"] = enemy.position
		var hit: bool = enemy.flash > 0.0
		if hit and not item["flash"]:
			_burst(enemy.position, Color(1.0, 0.8, 0.45), 7, 3.2)
		item["flash"] = hit
	for shot in game.projectiles:
		_shine(shot, 1.8)
	for prop in game.props:
		_dress_prop(prop, camera)


func _follow(actor: Actor, body: Node3D, sheet: String, delta: float, camera: Camera3D) -> void:
	var id := actor.get_instance_id()
	if not is_instance_valid(_dots.get(id)):
		var dot := DotActor.new()
		dot.setup(actor, body, sheet)
		_dots[id] = dot
	(_dots[id] as DotActor).refresh(delta, camera)


func _color(enemy: Enemy) -> Color:
	return enemy._painted[0][1] if not enemy._painted.is_empty() else Color(0.7, 0.7, 0.8)


## 문은 빛나는 관문으로, 인물은 도트로 바꾼다. 나머지는 스스로 빛나게만 한다
func _dress_prop(prop: Prop, camera: Camera3D) -> void:
	var door: bool = prop.data.get("role", "") == "door"
	if not prop.has_meta("skin"):
		var plain := prop.get_children()
		var person := plain.size() == 1 and plain[0] is MeshInstance3D and (plain[0] as MeshInstance3D).mesh is CapsuleMesh
		if not door and not person:
			_shine(prop, 0.45)
			return
		var skin := Node3D.new()
		prop.add_child(skin)
		if door:
			_make_gate(skin)
		else:
			var sheet := "sirius" if prop.label.contains("시리우스") else ("bryn" if prop.label == "브린" else "traveller")
			skin.add_child(DotActor.still(sheet))
		for node: Node3D in plain:
			node.visible = false
		prop.set_meta("plain", plain)
		prop.set_meta("skin", skin)
	var skin: Node3D = prop.get_meta("skin")
	if door:
		# 열린 문만 빛난다
		(skin.get_node("light") as OmniLight3D).visible = prop.enabled
		(skin.get_node("panel") as MeshInstance3D).material_override = StarfallSet.light(Color(0.95, 0.62, 0.26), 0.7) if prop.enabled else StarfallSet.tiles("brick")
	else:
		(skin.get_child(0) as DotActor).stand(prop.global_position, camera)


func _make_gate(skin: Node3D) -> void:
	var metal := StarfallSet.tiles("metal")
	for item: Array in [["post_l", Vector3(0.34, 2.5, 0.5), Vector3(-1.25, 1.25, 0)], ["post_r", Vector3(0.34, 2.5, 0.5), Vector3(1.25, 1.25, 0)],
			["top", Vector3(3.0, 0.36, 0.6), Vector3(0, 2.6, 0)], ["step", Vector3(2.7, 0.06, 0.9), Vector3(0, 0.03, 0.5)], ["panel", Vector3(2.2, 2.42, 0.12), Vector3(0, 1.21, -0.06)]]:
		var mesh := BoxMesh.new()
		mesh.size = item[1]
		var node := Shapes.instance(mesh, metal, item[2])
		node.name = item[0]
		skin.add_child(node)
	var lamp := OmniLight3D.new()
	lamp.name = "light"
	lamp.light_color = Color(1.0, 0.75, 0.4)
	lamp.light_energy = 2.4
	lamp.omni_range = 5.0
	lamp.position = Vector3(0, 1.4, 1.2)
	skin.add_child(lamp)


## 밤에도 문의 색과 탄이 보이게 스스로 빛나게 한다
func _shine(node: Node3D, power: float) -> void:
	if node.has_meta("shine"):
		return
	node.set_meta("shine", true)
	for child in node.get_children():
		if child is MeshInstance3D and (child as MeshInstance3D).material_override is StandardMaterial3D:
			var mat: StandardMaterial3D = (child as MeshInstance3D).material_override
			mat.emission_enabled = true
			mat.emission = mat.albedo_color
			mat.emission_energy_multiplier = power


## 입체 도트: 작은 정육면체 조각이 튀고 떨어진다
func _burst(at: Vector3, color: Color, amount: int, speed: float) -> void:
	_bursts = _bursts.filter(func(b: Variant) -> bool: return is_instance_valid(b))
	if _bursts.size() >= MAX_BURSTS:
		return
	var out := CPUParticles3D.new()
	var cube := BoxMesh.new()
	cube.size = Vector3.ONE * 0.13
	cube.material = StarfallSet.light(color.lerp(Color.WHITE, 0.25), 0.9)
	out.mesh = cube
	out.amount = amount
	out.one_shot = true
	out.explosiveness = 1.0
	out.lifetime = 0.55
	out.direction = Vector3.UP
	out.spread = 75.0
	out.gravity = Vector3(0, -14, 0)
	out.initial_velocity_min = speed * 0.5
	out.initial_velocity_max = speed
	out.scale_amount_min = 0.6
	out.scale_amount_max = 1.4
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	out.position = at + Vector3(0, 0.7, 0)
	add_child(out)
	out.emitting = true
	out.finished.connect(out.queue_free)
	_bursts.append(out)


func _dress_pillars() -> void:
	for pillar in game.terrain._pillars:
		var mat: StandardMaterial3D = (pillar["mesh"] as MeshInstance3D).material_override
		var look: StandardMaterial3D = StarfallSet.tiles("metal")
		mat.albedo_texture = look.albedo_texture if active else null
		mat.normal_enabled = active
		mat.emission_enabled = active
		mat.emission = Color(0.05, 0.05, 0.09)
		# 몸을 숨기는 곳이므로 바닥보다 밝고, 윗면 둘레가 빛난다
		var node := pillar["mesh"] as MeshInstance3D
		if not node.has_meta("color"):
			node.set_meta("color", mat.albedo_color)
			var round_mesh := node.mesh as CylinderMesh
			var ring := TorusMesh.new()
			ring.outer_radius = round_mesh.top_radius + 0.06
			ring.inner_radius = round_mesh.top_radius - 0.06
			var rim := Shapes.instance(ring, StarfallSet.light(StarfallSet.TEAL, 0.9), Vector3(0, round_mesh.height * 0.5, 0))
			rim.name = "rim"
			node.add_child(rim)
		mat.albedo_color = Color(1.9, 1.85, 1.9) if active else node.get_meta("color")
		(node.get_node("rim") as Node3D).visible = active
		mat.normal_texture = look.normal_texture if active else null
		mat.uv1_triplanar = active
		mat.uv1_world_triplanar = active
		mat.uv1_scale = look.uv1_scale if active else Vector3.ONE
		mat.texture_filter = look.texture_filter


func _make_night() -> Environment:
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.09, 0.08, 0.19)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.46, 0.43, 0.75)
	e.ambient_light_energy = 0.6
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_exposure = 1.15
	e.tonemap_white = 2.2
	e.glow_enabled = true
	e.glow_intensity = 0.5
	e.glow_bloom = 0.03
	e.ssao_enabled = true
	e.ssao_intensity = 2.4
	e.fog_enabled = true
	e.fog_light_color = Color(0.24, 0.19, 0.44)
	e.fog_density = 0.004
	e.fog_height = -7.0
	e.fog_height_density = 0.08
	e.adjustment_enabled = true
	e.adjustment_saturation = 1.12
	e.adjustment_contrast = 1.05
	return e
