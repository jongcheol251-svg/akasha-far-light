class_name SpawnMark
extends Node3D
## 적이 나타날 자리. 공격 예고(빨강, 보라)와 헷갈리지 않게 주황빛 기둥과, 바깥에서 오므라드는 고리로 보인다.
## 고리가 안쪽 원과 만나는 순간 적이 나온다. 정예는 금빛이고 더 크다

const TONE := Color(1.0, 0.5, 0.12)
const ELITE := Color(1.0, 0.84, 0.25)
const TALL := 5.5

static var _shader: Shader

var tone: Color = TONE
var size: float = 0.9
var _close: MeshInstance3D
var _beam: MeshInstance3D
var _paint: ShaderMaterial
var _dust: CPUParticles3D


func setup(at: Vector3, elite: bool) -> void:
	position = at + Vector3(0, 0.04, 0)
	if elite:
		tone = ELITE
		size = 1.2
	add_child(Shapes.sector(size, 360.0, Color(tone, 0.4)))
	if not Look.can_draw():
		return
	var ring := Shapes.sector(size, 360.0, Color(tone.lightened(0.25), 0.95), size - 0.14)
	ring.position.y = 0.05
	add_child(ring)
	_close = Shapes.sector(1.0, 360.0, Color(1.0, 0.95, 0.75, 0.9), 0.86)
	_close.position.y = 0.06
	add_child(_close)
	_beam = MeshInstance3D.new()
	var tube := CylinderMesh.new()
	tube.top_radius = size * 0.62
	tube.bottom_radius = size * 0.8
	tube.height = TALL
	tube.cap_top = false
	tube.cap_bottom = false
	tube.radial_segments = 16
	tube.rings = 1
	_beam.mesh = tube
	_beam.position.y = TALL * 0.5
	_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if _shader == null:
		_shader = load("res://scripts/look/spawn_beam.gdshader")
	_paint = ShaderMaterial.new()
	_paint.shader = _shader
	_paint.set_shader_parameter("tint", tone)
	_beam.material_override = _paint
	add_child(_beam)
	_dust = Plume.cubes(self, 22, 0.8, size * 0.75, tone, 2.4, 5.0, 0.14)
	_dust.gravity = Vector3.ZERO
	show_at(0.0)


## ratio: 0에서 시작해 1이면 적이 나온다
func show_at(ratio: float) -> void:
	if _close == null:
		return
	var wide := lerpf(size * 2.6, size, ratio)
	_close.scale = Vector3(wide, 1, wide)
	_paint.set_shader_parameter("power", 0.35 + 0.65 * ratio)
	_beam.scale = Vector3(lerpf(0.45, 1.0, ratio), 1, lerpf(0.45, 1.0, ratio))


## 적이 나오는 순간
static func arrive(game: Game, at: Vector3, elite: bool) -> void:
	if Voxel.ready():
		game.feedback.plainly(game.feedback.burst.bind(at, 1.1 if elite else 0.8, ELITE if elite else TONE))
