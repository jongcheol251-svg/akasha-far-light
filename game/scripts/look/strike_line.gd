class_name StrikeLine
extends Node3D
## 줄이나 띠를 때리는 공격이 떨어지는 순간의 모습. 예고 표시가 사라진 자리를 한쪽 끝에서 다른 끝까지 훑으며 솟는다. 보이기만 한다.
## 종류: shell(포격이 줄지어 터진다), light(하늘의 빛이 칼날처럼 내리꽂힌다), cut(칼자국이 벌어진다), fox(여우불이 일어난다), wind(바람이 할퀸다), water(물기둥이 솟는다), earth(땅이 갈라져 튄다)

const KINDS := {
	"shell": {"kind": 0, "tall": 2.3, "tone": Color(1.0, 0.52, 0.16), "bits": 5.0, "speed": 7.5, "size": 0.24},
	"light": {"kind": 1, "tall": 3.4, "tone": Color(1.0, 0.8, 0.36), "bits": 3.0, "speed": 5.0, "size": 0.16},
	"cut": {"kind": 2, "tall": 1.5, "tone": Color(1.0, 0.35, 0.42), "bits": 3.0, "speed": 6.0, "size": 0.15},
	"fox": {"kind": 3, "tall": 2.5, "tone": Color(0.5, 0.66, 1.0), "bits": 3.5, "speed": 4.0, "size": 0.18},
	"water": {"kind": 0, "tall": 2.6, "tone": Color(0.3, 0.75, 1.0), "bits": 5.0, "speed": 7.5, "size": 0.2},
	"earth": {"kind": 0, "tall": 1.7, "tone": Color(0.78, 0.56, 0.3), "bits": 5.0, "speed": 6.5, "size": 0.26},
	"wind": {"kind": 2, "tall": 1.8, "tone": Color(0.6, 0.95, 0.85), "bits": 3.0, "speed": 6.0, "size": 0.15},
}
const LIFE := 0.62
## 한쪽 끝에서 다른 끝까지 번지는 시간
const RUN := 0.12

static var _nets: Dictionary = {}

var _mats: Array[ShaderMaterial] = []
var _age: float = 0.0


const OF_REGION := {"starfall": "shell", "ohsone": "water", "mutulus": "light", "akitsu": "fox", "outer": "light"}


## 어떤 적의 줄이 어떤 모습인가. 공격이나 적의 자료에 strike가 적혀 있으면 그것을 쓴다
static func style_of(foe: Foe, spec: Dictionary) -> String:
	var said: String = spec.get("strike", foe.data.get("strike", ""))
	if KINDS.has(said):
		return said
	return "shell" if "machine" in foe.data.get("tags", []) else "light"


## 안전한 원들을 뺀 방 전체를 줄지어 때린다. 맵 전체 공격이 터지는 순간에 쓴다
static func flood(game: Game, holes: Array[Vector3], radius: float, style: String) -> void:
	fill(game, func(at: Vector3) -> bool: return not holes.any(func(p: Vector3) -> bool: return Shapes.flat_distance(p, at) < radius + 0.8), style)


## hit이 참인 바닥을 줄지어 때린다
static func fill(game: Game, hit: Callable, style: String) -> void:
	if not Voxel.ready():
		return
	const STEP := 2.3
	var z := -Arena.half.y + STEP * 0.5
	while z < Arena.half.y:
		var from := INF
		var x := -Arena.half.x
		while x <= Arena.half.x + 0.51:
			var at := Vector3(x, 0, z)
			var open: bool = x <= Arena.half.x and Shapes.flat_distance(Arena.clamp_walls(at, 0.0), at) < 0.05 and hit.call(at)
			if open and from == INF:
				from = x
			elif not open and from != INF:
				strike(game, Vector3(from, 0, z), Vector3(x - 0.5, 0, z), 0.8, style)
				from = INF
			x += 0.5
		z += STEP


## tone을 주면 그 색으로 그린다
static func strike(game: Game, from: Vector3, to: Vector3, width: float, style: String, tone: Color = Color(0, 0, 0, 0), tall: float = 1.0) -> void:
	var long := Shapes.flat_distance(from, to)
	if long < 0.3 or not Voxel.ready():
		return
	var out := StrikeLine.new()
	var look: Dictionary = KINDS[style]
	if tone.a > 0.0 or tall != 1.0:
		look = look.duplicate()
		look["tone"] = tone if tone.a > 0.0 else look["tone"]
		look["tall"] = float(look["tall"]) * tall
	out._build(long, width, look)
	out.rotation.y = Shapes.yaw(Shapes.flat_dir(from, to, Vector3.BACK))
	game.feedback._add(out, Vector3(from.x, 0, from.z), LIFE, 1.0)


func _build(long: float, width: float, look: Dictionary) -> void:
	var tone: Color = look["tone"]
	# 바닥의 자국 하나와, 위에서 비스듬히 보아도 얇아지지 않게 서로 기운 벽 두 장
	_sheet(Vector2(width * 2.0, long), Vector3(0, 0.07, 0), PI * 0.5, look, true)
	for side: float in [-1.0, 1.0]:
		_sheet(Vector2(look["tall"], long), Vector3(side * width * 0.4, 0.05, 0), side * 0.3, look, false)
	var bits := Plume.cubes(self, clampi(int(long * float(look["bits"])), 6, 90), 0.5, 0.5, tone, float(look["speed"]) * 0.4, look["speed"], look["size"])
	bits.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	bits.emission_box_extents = Vector3(width * 0.8, 0.1, long * 0.5)
	bits.position = Vector3(0, 0.15, long * 0.5)
	bits.spread = 38.0
	bits.gravity = Vector3(0, -13.0, 0)
	bits.one_shot = true
	bits.explosiveness = 0.85
	bits.emitting = true


## 로컬 +Z로 뻗는 한 장. 세운 벽은 lean만큼 기운다. size.x는 높이(바닥이면 너비)
func _sheet(size: Vector2, at: Vector3, lean: float, look: Dictionary, flat: bool) -> void:
	var node := MeshInstance3D.new()
	node.mesh = _net()
	var mat := ShaderMaterial.new()
	mat.shader = load("res://scripts/look/strike_line.gdshader")
	mat.set_shader_parameter("tone", look["tone"])
	mat.set_shader_parameter("kind", look["kind"])
	mat.set_shader_parameter("long", size.y)
	mat.set_shader_parameter("flat_one", flat)
	mat.set_shader_parameter("seed", randf() * 40.0)
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.position = at - (Vector3(size.x * 0.5, 0, 0) if flat else Vector3.ZERO)
	node.rotation.z = -PI * 0.5 if flat else lean
	node.scale = Vector3(1, size.x, size.y)
	add_child(node)
	_mats.append(mat)
	_process(0.0)


## 세로(y) 0~1, 앞(z) 0~1
static func _net() -> ArrayMesh:
	if _nets.has("net"):
		return _nets["net"]
	var parts := []
	parts.resize(Mesh.ARRAY_MAX)
	parts[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(0, 0, 0), Vector3(0, 0, 1), Vector3(0, 1, 1), Vector3(0, 1, 0)])
	parts[Mesh.ARRAY_TEX_UV] = PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)])
	parts[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, parts)
	_nets["net"] = out
	return out


func _process(delta: float) -> void:
	_age += delta
	for mat in _mats:
		mat.set_shader_parameter("age", _age / LIFE)
