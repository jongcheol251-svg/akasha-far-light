class_name Spray
extends RefCounted
## 물방울, 물안개, 연기처럼 둥글고 부드러운 조각. 네모난 조각(Plume.cubes)이 어울리지 않는 곳에 쓴다

static var _dot: GradientTexture2D


static func dot() -> GradientTexture2D:
	if _dot == null:
		var ramp := Gradient.new()
		ramp.offsets = PackedFloat32Array([0.0, 0.35, 0.7, 1.0])
		ramp.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.65), Color(1, 1, 1, 0.18), Color(1, 1, 1, 0)])
		_dot = GradientTexture2D.new()
		_dot.gradient = ramp
		_dot.fill = GradientTexture2D.FILL_RADIAL
		_dot.fill_from = Vector2(0.5, 0.5)
		_dot.fill_to = Vector2(1.0, 0.5)
		_dot.width = 32
		_dot.height = 32
	return _dot


static func paint(add: bool = false) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.albedo_texture = dot()
	if add:
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	return mat


## box: 나오는 자리의 반크기. way: 튀는 방향
static func make(parent: Node3D, count: int, life: float, box: Vector3, color: Color, size: float, way: Vector3, slow: float, fast: float, pull: float = -9.0, add: bool = false) -> CPUParticles3D:
	var out := CPUParticles3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * size
	quad.material = paint(add)
	out.mesh = quad
	out.amount = maxi(count, 1)
	out.lifetime = life
	out.randomness = 0.6
	out.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	out.emission_box_extents = box
	out.direction = way
	out.spread = 38.0
	out.gravity = Vector3(0, pull, 0)
	out.initial_velocity_min = slow
	out.initial_velocity_max = fast
	out.scale_amount_min = 0.5
	out.scale_amount_max = 1.5
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.6, 1.0])
	ramp.colors = PackedColorArray([color, Color(color, color.a * 0.8), Color(color, 0.0)])
	out.color_ramp = ramp
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(out)
	return out


## 한 번 솟구치고 사라지는 물기둥이나 폭발
static func gush(game: Game, at: Vector3, size: float, color: Color, count: int = 46, add: bool = false) -> void:
	if not Look.can_draw():
		return
	var out := make(game, count, 0.75, Vector3(size * 0.3, 0.1, size * 0.3), color, 0.2 * size, Vector3.UP, 3.0 * size, 7.0 * size, -13.0, add)
	out.global_position = at
	out.one_shot = true
	out.explosiveness = 0.85
	out.finished.connect(out.queue_free)
