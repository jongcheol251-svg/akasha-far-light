class_name Launch
extends Node
## 탐사를 떠날 때: 선착장의 배가 엔진을 달구고, 떠올라, 우주로 날아간다. 아무 키나 누르면 넘어간다.
## 항구(Harbor)에 들어선 전투 한 칸 위에서 카메라를 직접 움직인다

const HEAT := 1.3
const LIFT := 2.7
const AWAY := 4.3
const TOTAL := 7.0
## 하늘 위의 장면을 놓는 곳
const SPACE := Vector3(0, 900, 0)

## 시험용: 화면이 없어도 띄운다
static var forced: bool = false

var app: App
var clock: float = 0.0
var craft: ShipModel
var _game: Game
var _camera: Camera3D
var _from: Vector3
var _sky: Node3D = null
var _cover: ColorRect
var _words: Control
var _over: bool = false
var _went: bool = false
var _spray: CPUParticles3D
var _air: ProceduralSkyMaterial
## 함께 떠날 때만 있다. 모두가 꾹 눌러야 넘어간다
var _hold: HoldSkip = null
var _day: Environment


static func wanted() -> bool:
	return forced or (Look.can_draw() and Look.on)


func _ready() -> void:
	_game = app.game
	_game.set_frozen(true)
	_game.hud.visible = false
	_game.hero.visible = false
	for prop in _game.props:
		prop.enabled = false
	_camera = _game.camera_rig.camera
	_camera.attributes = null
	if _game.stage != null and _game.stage._set is HarborSet:
		craft = (_game.stage._set as HarborSet).craft
	else:
		craft = ShipModel.new()
		add_child(craft)
		craft.setup()
		craft.position = HarborSet.DOCK + Vector3(0, ShipModel.STAND, 0)
	_from = craft.position
	_make_spray()
	_make_air()
	var layer := CanvasLayer.new()
	layer.layer = 6
	add_child(layer)
	_cover = ColorRect.new()
	_cover.color = Color(0, 0, 0, 0)
	_cover.set_anchors_preset(Control.PRESET_FULL_RECT)
	_cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_cover)
	_words = Control.new()
	_words.set_anchors_preset(Control.PRESET_FULL_RECT)
	_words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_words.draw.connect(_draw_words)
	layer.add_child(_words)
	if app.online != null and app.online.active():
		_hold = HoldSkip.new(app.link.party.members.size(), app.link.me)
		_hold.agreed.connect(finish)
		layer.add_child(_hold)
		app.online.watch(_hold, "launch")
	_game.sfx.play("launch_hum")
	show_at(0.0)


func _process(delta: float) -> void:
	if _over:
		return
	clock += minf(delta, 0.05)
	if clock >= LIFT and not _went:
		_went = true
		_game.sfx.play("launch_go")
	if clock >= TOTAL:
		finish()
		return
	show_at(clock)


func _input(event: InputEvent) -> void:
	if _hold != null:
		_hold.hear(event)
		return
	if (event is InputEventKey and event.pressed and not event.echo) or (event is InputEventMouseButton and event.pressed) or (event is InputEventJoypadButton and event.pressed):
		if clock > 0.3:
			get_viewport().set_input_as_handled()
			finish()


func finish() -> void:
	if _over:
		return
	_over = true
	app.start_run()


# --- 장면 ---

## 그 시각의 모습. 시험과 화면 찍기에서도 쓴다
func show_at(time: float) -> void:
	_words.queue_redraw()
	if time >= AWAY:
		_show_space(time - AWAY)
		return
	craft.folded = smoothstep(HEAT + 0.4, HEAT + 1.2, time)
	craft.power = smoothstep(0.2, HEAT, time) * 0.22 + smoothstep(LIFT - 0.1, LIFT + 0.35, time) * 0.78
	var tremble := smoothstep(0.3, HEAT, time) * (1.0 - smoothstep(HEAT + 0.6, LIFT, time)) * 0.035
	var rise := smoothstep(HEAT, LIFT + 0.4, time) * 4.6
	var go := maxf(time - LIFT, 0.0)
	var at := _from + Vector3(sin(time * 71.0) * tremble, rise + cos(time * 83.0) * tremble, 0)
	at += Vector3(20.0, 13.0, -7.0) * go * go * 1.25
	craft.position = at
	craft.rotation = Vector3(sin(time * 1.6) * 0.03 + smoothstep(LIFT, LIFT + 0.9, time) * -0.22, smoothstep(LIFT, LIFT + 1.2, time) * 0.28, smoothstep(LIFT - 0.3, LIFT + 0.6, time) * 0.42)
	_spray.emitting = time > 0.4 and time < LIFT + 0.5
	# 카메라: 선착장 난간 옆 낮은 곳에서 올려다보다가, 날아가는 배를 따라 고개를 든다
	var eye := Vector3(15.6, 1.7, 1.4).lerp(Vector3(18.4, 2.6, 2.2), smoothstep(0.0, LIFT, time))
	var shake := (tremble * 1.2 + smoothstep(LIFT, LIFT + 0.1, time) * (1.0 - smoothstep(LIFT + 0.2, LIFT + 1.0, time)) * 0.14) * Feedback.shake_scale
	eye += Vector3(sin(time * 63.0), cos(time * 57.0), 0) * shake
	_camera.global_position = eye
	_camera.look_at(at + Vector3(1.0, -0.4, 0) * (1.0 - clampf(go, 0.0, 1.0)))
	_camera.fov = 50.0 - smoothstep(LIFT + 0.3, AWAY, time) * 18.0
	# 높이 오를수록 하늘이 짙어진다
	var high := smoothstep(LIFT + 0.2, AWAY, time)
	_air.sky_top_color = Color(0.3, 0.6, 0.78).lerp(Color(0.03, 0.05, 0.2), high)
	_air.sky_horizon_color = Color(1.0, 0.82, 0.62).lerp(Color(0.24, 0.36, 0.62), high)
	_air.ground_horizon_color = _air.sky_horizon_color
	_cover.color = Color(1.0, 0.97, 0.9, smoothstep(AWAY - 0.35, AWAY, time))


## 하늘 위: 에메랄드빛 행성을 등지고 먼 빛을 향해 날아간다
func _show_space(time: float) -> void:
	if _sky == null:
		_make_space()
	var span := TOTAL - AWAY
	var part := clampf(time / span, 0.0, 1.0)
	craft.folded = 1.0
	craft.power = 1.0
	_camera.global_position = SPACE
	_camera.basis = Basis.looking_at(Vector3(0.0, 0.05, -1.0).rotated(Vector3.UP, -0.06 * part))
	_camera.fov = 55.0
	# 뱃머리(+x)가 화면 안쪽(-z)의 먼 빛을 향한다
	var goal := SPACE + Vector3(26, 22, -160)
	var start := SPACE + Vector3(-9.5, -5.2, -7.0)
	var way := pow(part, 1.9)
	craft.global_position = start.lerp(goal, way)
	var dir := (goal - start).normalized()
	craft.global_basis = Basis(dir, Vector3.UP.slide(dir).normalized(), dir.cross(Vector3.UP.slide(dir).normalized())).rotated(dir, 0.5 * (1.0 - part))
	(_sky.get_node("far") as Node3D).scale = Vector3.ONE * (1.0 + smoothstep(0.75, 1.0, part) * 5.0)
	_cover.color = Color(1.0, 0.97, 0.9, 1.0 - smoothstep(0.0, 0.3, time)) if part < 0.6 else Color(0.92, 0.95, 1.0, smoothstep(0.86, 1.0, part))


func _make_space() -> void:
	_sky = Node3D.new()
	_sky.position = SPACE
	add_child(_sky)
	var env := _game.world.environment.duplicate() as Environment
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.008, 0.01, 0.035)
	env.fog_enabled = false
	env.ambient_light_color = Color(0.5, 0.56, 0.8)
	env.glow_intensity = 0.8
	_game.world.environment = env
	if _spray != null:
		_spray.emitting = false
	_camera.far = 1200.0
	# 별
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var stars: Array[Transform3D] = []
	var big: Array[Transform3D] = []
	for i in 700:
		var dir := Vector3(rng.randf_range(-1.0, 1.0), rng.randf_range(-0.7, 0.8), -rng.randf_range(0.35, 1.0)).normalized()
		(big if i % 14 == 0 else stars).append(Transform3D(Basis.from_scale(Vector3.ONE * rng.randf_range(0.5, 1.2) * (2.0 if i % 14 == 0 else 1.0)), dir * 420.0))
	_sky.add_child(RoomView._many(stars, StageSet.light(Color(0.72, 0.8, 1.0), 0.9)))
	_sky.add_child(RoomView._many(big, StageSet.light(Color(1.0, 0.9, 0.7), 1.6)))
	# 가르간투아: 에메랄드해와 붉은 숲
	var ball := SphereMesh.new()
	ball.radius = 120.0
	ball.height = 240.0
	ball.radial_segments = 96
	ball.rings = 48
	var skin := ShaderMaterial.new()
	skin.shader = preload("res://scripts/look/planet.gdshader")
	skin.set_shader_parameter("noise", StageSet.noise())
	var planet := Shapes.instance(ball, skin, Vector3(-95, -128, -150))
	planet.rotation = Vector3(0.5, 0.4, 0.2)
	_sky.add_child(planet)
	# 먼 빛
	var far := Node3D.new()
	far.name = "far"
	far.position = Vector3(26, 22, -165)
	_sky.add_child(far)
	for turn: float in [0.0, PI * 0.5]:
		var ray := Shapes.instance(ShipSet._cube(Vector3(9.0, 0.35, 0.35)), StageSet.light(Color(0.9, 0.95, 1.0), 4.0))
		ray.rotation.z = turn
		far.add_child(ray)
	var heart := Shapes.instance(ShipSet._cube(Vector3.ONE * 1.6), StageSet.light(Color.WHITE, 6.0))
	heart.rotation = Vector3(0.6, 0.7, 0)
	far.add_child(heart)


## 올려다볼 때 보이는 하늘과 구름, 카메라 쪽에서 배를 밝히는 빛
func _make_air() -> void:
	_air = ProceduralSkyMaterial.new()
	_air.sky_curve = 0.22
	_air.ground_bottom_color = Color(0.9, 0.74, 0.58)
	_air.sun_angle_max = 0.0
	_air.use_debanding = true
	var sky := Sky.new()
	sky.sky_material = _air
	sky.radiance_size = Sky.RADIANCE_SIZE_32
	_day = _game.world.environment.duplicate() as Environment
	_day.background_mode = Environment.BG_SKY
	_day.sky = sky
	_day.fog_density = 0.001
	_day.fog_sky_affect = 0.0
	_game.world.environment = _day
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-12, -14, 0)
	fill.light_color = Color(0.86, 0.92, 1.0)
	fill.light_energy = 0.5
	add_child(fill)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var puffs: Array[Transform3D] = []
	for i in 13:
		var middle := Vector3(rng.randf_range(-60, 190), rng.randf_range(20, 95), rng.randf_range(-190, -110))
		for k in 7:
			puffs.append(Transform3D(Basis.from_scale(Vector3(rng.randf_range(8, 20), rng.randf_range(3, 6), 6)), middle + Vector3(rng.randf_range(-15, 15), rng.randf_range(-2, 3), rng.randf_range(-4, 4))))
	add_child(RoomView._many(puffs, StageSet.light(Color(1.0, 0.93, 0.86), 0.22)))


## 물보라와 먼지: 엔진 바람에 날리는 조각
func _make_spray() -> void:
	_spray = CPUParticles3D.new()
	var cube := BoxMesh.new()
	cube.size = Vector3.ONE * 0.22
	cube.material = StageSet.light(Color(0.85, 0.97, 0.95), 0.4)
	_spray.mesh = cube
	_spray.amount = 90
	_spray.lifetime = 1.1
	_spray.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_spray.emission_box_extents = Vector3(6.0, 0.1, 3.4)
	_spray.direction = Vector3(0, 0.6, 0)
	_spray.spread = 80.0
	_spray.gravity = Vector3(0, -5, 0)
	_spray.initial_velocity_min = 2.0
	_spray.initial_velocity_max = 5.5
	_spray.scale_amount_min = 0.4
	_spray.scale_amount_max = 1.3
	_spray.emitting = false
	_spray.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_spray.position = HarborSet.DOCK + Vector3(0, 0.2, 0)
	add_child(_spray)


func _draw_words() -> void:
	var area := _words.size
	var show := smoothstep(0.3, 0.8, clock) * (1.0 - smoothstep(AWAY - 0.5, AWAY - 0.1, clock))
	if clock >= AWAY:
		show = smoothstep(AWAY + 0.4, AWAY + 0.8, clock) * (1.0 - smoothstep(TOTAL - 0.6, TOTAL - 0.2, clock))
	var title := "탐사선, 출항합니다" if clock < AWAY else "먼 빛을 향해"
	_words.draw_rect(Rect2(0, 0, area.x, area.y * 0.085), Color(0, 0, 0, 0.9))
	_words.draw_rect(Rect2(0, area.y * 0.915, area.x, area.y * 0.085), Color(0, 0, 0, 0.9))
	_words.draw_string_outline(Chart.serif(), Vector2(0, area.y * 0.87), title, HORIZONTAL_ALIGNMENT_CENTER, area.x, 30, 8, Color(0, 0, 0, 0.6 * show))
	_words.draw_string(Chart.serif(), Vector2(0, area.y * 0.87), title, HORIZONTAL_ALIGNMENT_CENTER, area.x, 30, Color(1.0, 0.93, 0.78, show))
	_words.draw_string(Chart.body(), Vector2(0, area.y * 0.965), "아무 키나 누르면 넘어갑니다", HORIZONTAL_ALIGNMENT_CENTER, area.x, 15, Color(1, 1, 1, 0.5))
