class_name Plume
extends Node3D
## 바닥에서 솟는 불길이나 물기둥의 모습. 규칙은 Zone이 맡고 여기서는 그리기만 한다.
## 터지기 전에는 작은 불티가 피어올라 '아래에서 무언가 온다'는 것을 알리고, 터지면 아래에서 위로 뿜는다

const TIME := 0.35

static var _paint: StandardMaterial3D
var _core: Node3D
var _rise: CPUParticles3D
var _hint: CPUParticles3D
var _age: float = 9.0
var _solid: bool = true


func setup(radius: float, color: Color) -> void:
	_core = Node3D.new()
	add_child(_core)
	# 위로 갈수록 좁아지는 층 세 개
	for i in 3:
		_core.add_child(Shapes.cylinder(radius * (0.55 - i * 0.15), 1.0, Color(color.lightened(0.18 * i), color.a), Vector3(0, 0.5 + i * 0.8, 0)))
	_core.visible = false
	if not Look.can_draw():
		return
	# 그릴 수 있으면 원통 대신 솟는 조각만으로 보인다
	_core.hide()
	_solid = false
	_rise = cubes(self, 64, 0.5, radius * 0.42, color, 4.0, 10.5, 0.3)
	_rise.one_shot = true
	_rise.explosiveness = 0.75
	_rise.emitting = false
	_hint = cubes(self, 9, 0.5, radius * 0.7, color, 1.4, 2.6, 0.11)
	_hint.emitting = false


static func cubes(parent: Node3D, count: int, life: float, wide: float, color: Color, slow: float, fast: float, size: float) -> CPUParticles3D:
	var out := CPUParticles3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3.ONE * size
	mesh.material = _glow()
	out.mesh = mesh
	# 뜨거운 가운데 빛에서 제 색을 지나 어둡게 식는다
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.25, 0.65, 1.0])
	ramp.colors = PackedColorArray([Color(color.lightened(0.45), 1.0), Color(color.lightened(0.12), 1.0), Color(color.darkened(0.12), 1.0), Color(color.darkened(0.65), 1.0)])
	out.color_ramp = ramp
	out.amount = count
	out.lifetime = life
	out.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	out.emission_sphere_radius = wide
	out.direction = Vector3.UP
	out.spread = 10.0
	out.gravity = Vector3(0, -7.0, 0)
	out.initial_velocity_min = slow
	out.initial_velocity_max = fast
	var shrink := Curve.new()
	shrink.add_point(Vector2(0, 1))
	shrink.add_point(Vector2(1, 0.1))
	out.scale_amount_curve = shrink
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(out)
	return out


## 터지거나 부딪힌 자리에서 사방으로 튀는 조각. 다 튀면 스스로 사라진다
static func scatter(parent: Node3D, at: Vector3, count: int, wide: float, color: Color, fast: float, size: float) -> void:
	if not Look.can_draw():
		return
	var out := cubes(parent, count, 0.55, wide, color, fast * 0.35, fast, size)
	out.position = at
	out.spread = 75.0
	out.gravity = Vector3(0, -16.0, 0)
	out.one_shot = true
	out.explosiveness = 1.0
	out.finished.connect(out.queue_free)
	out.restart()


static func _glow() -> StandardMaterial3D:
	if _paint == null:
		_paint = StandardMaterial3D.new()
		_paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_paint.vertex_color_use_as_albedo = true
		_paint.vertex_color_is_srgb = true
	return _paint


func burst() -> void:
	_age = 0.0
	if _rise != null:
		_rise.restart()


func tick(delta: float, warning: bool) -> void:
	_age += delta
	_core.visible = _solid and _age < TIME
	# 순식간에 솟았다가 가늘어지며 사라진다. 위에서 내려오는 것처럼 보이지 않게 키는 줄이지 않는다
	var thin := maxf(1.0 - maxf(_age - 0.1, 0.0) / (TIME - 0.1), 0.05)
	_core.scale = Vector3(thin, clampf(_age / 0.07, 0.1, 1.0), thin)
	if _hint != null and _hint.emitting != warning:
		_hint.emitting = warning
