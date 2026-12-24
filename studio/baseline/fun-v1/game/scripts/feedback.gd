class_name Feedback
extends Node3D
## 흔들림과 짧게 사라지는 효과 도형

var camera_rig: CameraRig
var _effects: Array[Dictionary] = []


func shake(strength: float, time: float) -> void:
	camera_rig.shake(strength, time)


func _add(node: MeshInstance3D, at: Vector3, time: float, grow_from: float) -> void:
	node.position += at
	add_child(node)
	_effects.append({"node": node, "time": time, "total": time, "from": grow_from})


func slash(at: Vector3, facing: Vector3, step: int) -> void:
	var color := Color(1, 1, 1, 0.6) if step == 1 else Color(1.0, 0.85, 0.4, 0.65)
	var data: Dictionary = Balance.ATTACKS[step - 1]
	var node := Shapes.sector(data["range"], data["angle"], color, 0.8)
	node.position.y = 0.5
	node.rotation.y = Shapes.yaw(facing)
	_add(node, at, 0.12, 0.85)


func shockwave(at: Vector3) -> void:
	_add(Shapes.sector(Balance.E_RADIUS, 360.0, Color(1.0, 0.55, 0.9, 0.7), Balance.E_RADIUS * 0.7), at, 0.35, 0.1)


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
