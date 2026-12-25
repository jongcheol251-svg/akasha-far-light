class_name Look
extends RefCounted
## 화면 방식의 설정과 공통 재질. 겉모습만 다루며 전투 규칙은 여기를 보지 않는다.
## 화면이 없는 시험(--headless)에서는 모두 예전 도형 그대로다.

## 2.5D를 쓰는가(F2), 내려다보는 각도(F3). 2.5D가 아닌 곳은 언제나 Balance.CAMERA_PITCH
static var on: bool = true
static var pitch: float = 45.0
## 가벼운 화면: 배경을 작게 그려 늘리고, 그늘과 앞뒤 흐림을 끈다. 내장 그래픽을 위한 것
static var light: bool = false
const LIGHT_SCALE := 0.6
static var _can_draw: int = -1


static func can_draw() -> bool:
	if _can_draw < 0:
		_can_draw = int(DisplayServer.get_name() != "headless")
	return _can_draw == 1


## 바닥 표시와 이펙트의 재질. 2.5D에서는 1m를 dot_grid칸으로 나눈 도트로 보인다
static func flat(color: Color, slash: float = 0.0) -> Material:
	if not can_draw():
		return Shapes.material(color, true)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://scripts/look/dots.gdshader")
	mat.set_shader_parameter("tint", color)
	mat.set_shader_parameter("slash", slash)
	return mat


## 물처럼 위험하지 않은 바닥은 조용하게 그린다
static func calm(node: MeshInstance3D) -> void:
	if node.material_override is ShaderMaterial:
		(node.material_override as ShaderMaterial).set_shader_parameter("calm", 1.0)


static func tint(node: MeshInstance3D, color: Color) -> void:
	var mat := node.material_override
	if mat is ShaderMaterial:
		(mat as ShaderMaterial).set_shader_parameter("tint", color)
	else:
		(mat as StandardMaterial3D).albedo_color = color
