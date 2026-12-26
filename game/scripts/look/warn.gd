class_name Warn
extends RefCounted
## 적의 공격 예고가 바닥에 그려지는 모습. 범위와 차오르는 부분을 나누어 그리고, 자리가 굳으면 테두리가 깜박인다.
## 화면이 없는 시험에서는 예전의 납작한 도형이다

const BASE := 0.2
const FILL := 0.55


static func _paint(node: MeshInstance3D, color: Color, fill: bool, strip: float, strength: float) -> MeshInstance3D:
	if not Look.can_draw():
		return node
	var mat := ShaderMaterial.new()
	mat.shader = load("res://scripts/look/warn.gdshader")
	mat.set_shader_parameter("tint", Color(color, 1.0))
	mat.set_shader_parameter("fill", 1.0 if fill else 0.0)
	mat.set_shader_parameter("strip", strip)
	mat.set_shader_parameter("strength", strength)
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node


## 부채꼴이나 원
static func area(radius: float, angle: float, color: Color, fill: bool, strength: float = 1.0) -> MeshInstance3D:
	var node := Shapes.sector(radius, angle, Color(color, FILL if fill else BASE))
	if fill:
		node.position.y = 0.05
	return _paint(node, color, fill, 0.0, strength)


## 앞으로 뻗는 띠. 길이 1짜리로 만들어 늘려 쓴다
static func strip(width: float, color: Color, fill: bool, strength: float = 1.0) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = Vector3(width, 0.03, 1.0)
	var node := Shapes.instance(mesh, Shapes.material(Color(color, FILL if fill else BASE), true))
	return _paint(node, color, fill, width * 0.5, strength)


## 자리가 굳었는가
static func lock(node: MeshInstance3D, on: bool) -> void:
	if node.material_override is ShaderMaterial:
		(node.material_override as ShaderMaterial).set_shader_parameter("locked", 1.0 if on else 0.0)
