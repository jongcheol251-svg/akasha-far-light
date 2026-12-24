class_name Feedback
extends Node3D
## 흔들림과 짧게 사라지는 효과 도형

## 설정: 화면 흔들림 배율
static var shake_scale: float = 1.0

var camera_rig: CameraRig
var _effects: Array[Dictionary] = []


func shake(strength: float, time: float) -> void:
	camera_rig.shake(strength * shake_scale, time)


func _add(node: MeshInstance3D, at: Vector3, time: float, grow_from: float) -> void:
	node.position += at
	add_child(node)
	_effects.append({"node": node, "time": time, "total": time, "from": grow_from})


func slash(at: Vector3, facing: Vector3, step: int, reach: float, angle: float) -> void:
	var color := Color(1, 1, 1, 0.6) if step == 1 else Color(1.0, 0.85, 0.4, 0.65)
	var node := Shapes.sector(reach, angle, color, 0.8)
	node.material_override = Look.flat(color, -1.0 if step == 2 else 1.0)
	node.position.y = 0.5
	node.rotation.y = Shapes.yaw(facing)
	_add(node, at, 0.12, 0.85)


func shockwave(at: Vector3, radius: float = Balance.E_RADIUS) -> void:
	_add(Shapes.sector(radius, 360.0, Color(1.0, 0.55, 0.9, 0.7), radius * 0.7), at, 0.35, 0.1)


## 유물 효과용: 부채꼴(360이면 원)
func area(at: Vector3, radius: float, color: Color, facing: Vector3 = Vector3.BACK, angle: float = 360.0) -> void:
	var node := Shapes.sector(radius, angle, color)
	node.rotation.y = Shapes.yaw(facing)
	_add(node, at, 0.2, 0.6)


## 유물 효과용: 두 점을 잇는 선(번개 등)
func line(from: Vector3, to: Vector3, color: Color) -> void:
	var length := Shapes.flat_distance(from, to)
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.12, 0.05, length)
	var node := Shapes.instance(mesh, Shapes.material(color, true), Vector3(0, 0.8, 0))
	node.rotation.y = Shapes.yaw(Shapes.flat_dir(from, to, Vector3.BACK))
	_add(node, Vector3((from.x + to.x) * 0.5, 0, (from.z + to.z) * 0.5), 0.15, 1.0)


func burst(at: Vector3, size: float) -> void:
	_add(Shapes.sector(size * 2.0, 360.0, Color(1.0, 0.7, 0.2, 0.8), size), at, 0.2, 0.3)


func tick(delta: float) -> void:
	for effect in _effects.duplicate():
		effect["time"] -= delta
		var node: MeshInstance3D = effect["node"]
		if effect["time"] <= 0.0:
			node.queue_free()
			_effects.erase(effect)
			continue
		var progress: float = 1.0 - effect["time"] / effect["total"]
		var size: float = lerpf(effect["from"], 1.0, progress)
		node.scale = Vector3(size, 1, size)


func reset() -> void:
	for effect in _effects:
		effect["node"].queue_free()
	_effects.clear()
