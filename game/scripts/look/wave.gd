class_name Wave
extends MeshInstance3D
## 밀려오는 파도의 모습: 말리는 마루, 흐르는 물결, 거품과 물보라. 규칙은 이것을 부르는 쪽(RollingWall, 밀물)이 맡는다.
## 로컬 +Z가 나아가는 쪽이다. 화면이 있을 때만 만든다

const ACROSS := 110
const PROFILE := 30

static var _grid: ArrayMesh

var _mat: ShaderMaterial
var _drops: CPUParticles3D
var _mist: CPUParticles3D


static func make(wide: float, tall: float = 2.1, tone: Color = Color(0, 0, 0, 0)) -> Wave:
	var out := Wave.new()
	out.mesh = _net()
	out.top_level = true
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	out.custom_aabb = AABB(Vector3(-wide - 1, -1, -5), Vector3(wide * 2 + 2, tall + 3, 9))
	out._mat = ShaderMaterial.new()
	out._mat.shader = load("res://scripts/look/wave.gdshader")
	out._mat.set_shader_parameter("wide", wide)
	out._mat.set_shader_parameter("tall", tall)
	out._mat.set_shader_parameter("tone", tone)
	out.material_override = out._mat
	var white := Color(0.9, 0.98, 1.0) if tone.a <= 0.0 else tone.lightened(0.5)
	out._drops = Spray.make(out, roundi(wide * 16.0), 0.85, Vector3(wide, 0.15, 0.25), Color(white, 0.95), 0.17, Vector3(0, 1.0, 0.75), 2.0, 5.6)
	out._drops.position = Vector3(0, tall * 0.95, 0.3)
	out._mist = Spray.make(out, roundi(wide * 4.0), 1.1, Vector3(wide, 0.2, 0.3), Color(white, 0.22), 1.1, Vector3(0, 0.6, -0.2), 0.6, 1.8, 0.4)
	out._mist.position = Vector3(0, tall * 0.8, 0.0)
	return out


static func _net() -> ArrayMesh:
	if _grid != null:
		return _grid
	var points := PackedVector3Array()
	var uv := PackedVector2Array()
	var order := PackedInt32Array()
	for j in PROFILE + 1:
		for i in ACROSS + 1:
			points.append(Vector3(float(i) / ACROSS, float(j) / PROFILE, 0))
			uv.append(Vector2(float(i) / ACROSS, float(j) / PROFILE))
	for j in PROFILE:
		for i in ACROSS:
			var a := j * (ACROSS + 1) + i
			order.append_array([a, a + 1, a + ACROSS + 1, a + 1, a + ACROSS + 2, a + ACROSS + 1])
	var parts := []
	parts.resize(Mesh.ARRAY_MAX)
	parts[Mesh.ARRAY_VERTEX] = points
	parts[Mesh.ARRAY_TEX_UV] = uv
	parts[Mesh.ARRAY_INDEX] = order
	_grid = ArrayMesh.new()
	_grid.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, parts)
	return _grid


## 곧 닿는다: 마루가 하얗게 빛난다. 이때 대쉬하면 통과한다
func cue(on: bool) -> void:
	_mat.set_shader_parameter("cue", 1.0 if on else 0.0)


## middle: 앞머리의 가운데. covers: 기둥에 가려 끊긴 곳 [로컬 옆 자리, 반폭, 그 기둥의 앞뒤 자리]
func put(middle: Vector3, dir: Vector3, risen: float, along: float, covers: Array[Vector3] = []) -> void:
	global_transform = Transform3D(Basis(Vector3.UP, Shapes.yaw(dir)), Vector3(middle.x, 0.02, middle.z))
	_mat.set_shader_parameter("risen", risen)
	_mat.set_shader_parameter("ahead", along)
	var list := PackedVector3Array(covers.slice(0, 8))
	_mat.set_shader_parameter("covers", list.size())
	while list.size() < 8:
		list.append(Vector3.ZERO)
	_mat.set_shader_parameter("cover", list)
	_drops.emitting = risen > 0.35
	_mist.emitting = risen > 0.2
