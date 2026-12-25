class_name Prop
extends Node3D
## F로 쓰는 장치, 문, 보상. spec: label, sub, color, reach, enabled, action, alt(T), shape(box/door/orb)

var label: String = ""
var sub: String = ""
var color: Color = Color.WHITE
var reach: float = 2.2
## 이미 쓴 사람의 자리 번호. 상점처럼 각자 쓰는 것에만 적힌다
var done_by: Dictionary = {}
var enabled: bool = true
var action: Callable = Callable()
var alt: Callable = Callable()
var data: Dictionary = {}


func setup(at: Vector3, spec: Dictionary) -> void:
	position = Vector3(at.x, 0, at.z)
	label = spec.get("label", "")
	sub = spec.get("sub", "")
	color = spec.get("color", Color(0.4, 0.75, 0.9))
	reach = spec.get("reach", 2.2)
	enabled = spec.get("enabled", true)
	action = spec.get("action", Callable())
	alt = spec.get("alt", Callable())
	data = spec.get("data", {})
	match spec.get("shape", "box"):
		"door":
			add_child(Shapes.box(Vector3(2.4, 2.2, 0.3), color.darkened(0.3), Vector3(0, 1.1, 0)))
			add_child(Shapes.box(Vector3(2.8, 0.05, 0.8), color, Vector3(0, 0.03, 0.5)))
		"orb":
			add_child(Shapes.sphere(0.45, color, Vector3(0, 0.9, 0)))
			add_child(Shapes.sector(0.9, 360.0, Color(color, 0.5), 0.7))
		"person":
			add_child(Shapes.capsule(0.4, 1.6, color, Vector3(0, 0.8, 0)))
		_:
			add_child(Shapes.box(Vector3(1.1, 0.9, 0.9), color, Vector3(0, 0.45, 0)))


func use() -> void:
	if enabled and action.is_valid():
		action.call()
