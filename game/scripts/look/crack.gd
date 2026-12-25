class_name Crack
extends Node3D
## 공간의 균열: 허공이 들쭉날쭉하게 갈라지고 그 틈으로 별이 보인다. 먼 빛이 있는 곳으로 가는 길이다

const TALL := 3.3
const STEPS := 11

var _parts: Array[MeshInstance3D] = []
var _clock: float = 0.0
var _rng := RandomNumberGenerator.new()


func _init() -> void:
	_rng.seed = 31
	var edge: Array[Vector2] = []
	# 가운데가 벌어지고 위아래로 가늘어지는 갈라진 금
	for i in STEPS + 1:
		var t := float(i) / STEPS
		var lean := (0.2 if i % 2 == 0 else -0.2) * sin(t * PI) + _rng.randf_range(-0.07, 0.07)
		edge.append(Vector2(lean, 0.05 + t * TALL))
	_layer(edge, 0.98, _glow(Color(0.45, 0.2, 1.0, 0.28)), -0.03)
	_layer(edge, 0.76, _glow(Color(0.78, 0.55, 1.0, 0.85)), -0.02)
	var sky := ShaderMaterial.new()
	sky.shader = preload("res://scripts/look/cosmos.gdshader")
	sky.set_shader_parameter("noise", StageSet.noise())
	sky.set_shader_parameter("inside", 1.0)
	_layer(edge, 0.6, sky, 0.0)
	# 옆으로 번지는 잔금
	for item: Array in [[3, 1.0, 1.1], [5, -1.0, 1.35], [7, 1.0, 0.9], [8, -1.0, 0.8]]:
		var from: Vector2 = edge[item[0]]
		var points: Array[Vector2] = [from]
		for k in 3:
			points.append(points[-1] + Vector2(item[1] * item[2] / 3.0, _rng.randf_range(-0.3, 0.34)))
		_vein(points)
	var dust := Plume.cubes(self, 34, 1.1, 1.6, Color(0.75, 0.5, 1.0), 0.0, 0.2, 0.1)
	dust.position.y = TALL * 0.5
	dust.gravity = Vector3.ZERO
	# 둘레의 조각이 틈으로 빨려 든다
	dust.radial_accel_min = -4.5
	dust.radial_accel_max = -2.5
	var lamp := OmniLight3D.new()
	lamp.light_color = Color(0.68, 0.45, 1.0)
	lamp.light_energy = 3.0
	lamp.omni_range = 6.0
	lamp.position = Vector3(0, 1.5, 1.2)
	add_child(lamp)


static func _glow(color: Color) -> StandardMaterial3D:
	var m := Shapes.material(color, true)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


func _layer(edge: Array[Vector2], wide: float, m: Material, depth: float) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in STEPS:
		var a := edge[i]
		var b := edge[i + 1]
		var wa := _wide(i) * wide
		var wb := _wide(i + 1) * wide
		for p: Vector2 in [a - Vector2(wa, 0), b - Vector2(wb, 0), b + Vector2(wb, 0), a - Vector2(wa, 0), b + Vector2(wb, 0), a + Vector2(wa, 0)]:
			tool.set_normal(Vector3.BACK)
			tool.add_vertex(Vector3(p.x, p.y, 0))
	var node := Shapes.instance(tool.commit(), m, Vector3(0, 0, depth))
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	_parts.append(node)


## 가운데가 가장 넓다. 도트처럼 계단으로 끊는다
static func _wide(i: int) -> float:
	return snappedf(0.72 * pow(sin(PI * i / STEPS), 1.3), 0.06)


func _vein(points: Array[Vector2]) -> void:
	for i in points.size() - 1:
		var mesh := BoxMesh.new()
		mesh.size = Vector3(points[i].distance_to(points[i + 1]) + 0.04, 0.08 - i * 0.02, 0.03)
		var node := Shapes.instance(mesh, _glow(Color(0.8, 0.6, 1.0, 0.95)), Vector3((points[i].x + points[i + 1].x) * 0.5, (points[i].y + points[i + 1].y) * 0.5, -0.01))
		node.rotation.z = (points[i + 1] - points[i]).angle()
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)


## 숨 쉬듯 벌어졌다 오므라든다
func _process(delta: float) -> void:
	_clock += delta
	for i in _parts.size():
		_parts[i].scale.x = 1.0 + 0.07 * sin(_clock * 2.2 + i * 0.5) + (0.05 * sin(_clock * 13.0) if i == 0 else 0.0)
