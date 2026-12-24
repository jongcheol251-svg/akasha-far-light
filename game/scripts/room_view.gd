class_name RoomView
extends RefCounted
## 직사각형이 아닌 방(RoomFloor)의 생김새: 바닥, 난간, 옆면, 아래로 보이는 도시의 불빛

const RAIL := Color(0.42, 0.45, 0.52)
const DEPTH := 2.4


static func build(root: Node3D, floor: RoomFloor, color: Color, line: Color, sea: bool = false) -> void:
	root.add_child(Shapes.instance(floor.mesh(), Shapes.material(color)))
	for i in range(-int(floor.half.x / 2.0), int(floor.half.x / 2.0) + 1):
		_lines(root, floor, i * 2.0, false, line)
	for i in range(-int(floor.half.y / 2.0), int(floor.half.y / 2.0) + 1):
		_lines(root, floor, i * 2.0, true, line)
	for loop: PackedVector2Array in [floor.outer] + floor.holes:
		for i in loop.size():
			_edge(root, loop[i], loop[(i + 1) % loop.size()], color)
	if sea:
		root.add_child(Shapes.box(Vector3(160, 0.1, 120), Color(0.03, 0.12, 0.2), Vector3(0, -1.6, 0)))
	else:
		_city(root, floor)


static func _lines(root: Node3D, floor: RoomFloor, at: float, along_x: bool, line: Color) -> void:
	for part: PackedVector2Array in floor.spans(at, along_x):
		var a := part[0]
		var b := part[-1]
		var size := Vector3(absf(b.x - a.x), 0.01, 0.03) if along_x else Vector3(0.03, 0.01, absf(b.y - a.y))
		root.add_child(Shapes.box(size, line, Vector3((a.x + b.x) * 0.5, 0.005, (a.y + b.y) * 0.5)))


## 난간과 그 아래의 옆면
static func _edge(root: Node3D, a: Vector2, b: Vector2, color: Color) -> void:
	var length := a.distance_to(b)
	var node := Node3D.new()
	node.position = Vector3((a.x + b.x) * 0.5, 0, (a.y + b.y) * 0.5)
	node.rotation.y = -(b - a).angle()
	node.add_child(Shapes.box(Vector3(length + 0.2, 0.1, 0.16), RAIL.lightened(0.25), Vector3(0, 0.6, 0)))
	node.add_child(Shapes.box(Vector3(length + 0.2, 0.22, 0.24), RAIL, Vector3(0, 0.1, 0)))
	var posts := maxi(int(length / 2.5), 1)
	for i in posts + 1:
		node.add_child(Shapes.box(Vector3(0.14, 0.6, 0.14), RAIL, Vector3((float(i) / posts - 0.5) * length, 0.3, 0)))
	node.add_child(Shapes.box(Vector3(length, DEPTH, 0.1), color.darkened(0.45), Vector3(0, -DEPTH * 0.5 - 0.02, 0)))
	root.add_child(node)


## 멀리 아래의 건물 지붕과 창문 불빛. 바닥보다 훨씬 어두워 갈 수 있는 곳으로 보이지 않는다
static func _city(root: Node3D, floor: RoomFloor) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([floor.half, floor.area])
	var roofs: Array[Transform3D] = []
	var lights: Array[Transform3D] = []
	for i in range(-5, 6):
		for j in range(-4, 4):
			var size := Vector3(rng.randf_range(4.0, 7.0), 12.0, rng.randf_range(4.0, 7.0))
			var top := rng.randf_range(-15.0, -9.0)
			var at := Vector3(i * 8.0 + rng.randf_range(-1.0, 1.0), top - 6.0, j * 8.0 + rng.randf_range(-1.0, 1.0))
			roofs.append(Transform3D(Basis.from_scale(size), at))
			for k in rng.randi_range(2, 6):
				# 화면 쪽을 보는 벽의 창문
				var spot := at + Vector3(rng.randf_range(-0.42, 0.42) * size.x, 6.0 - rng.randf_range(0.5, 5.0), size.z * 0.5 + 0.05)
				lights.append(Transform3D(Basis.from_scale(Vector3(rng.randf_range(0.3, 0.9), 0.3, 0.05)), spot))
	root.add_child(_many(roofs, Shapes.material(Color(0.07, 0.085, 0.13))))
	root.add_child(_many(lights, Shapes.material(Color(0.62, 0.5, 0.28), true)))


static func _many(places: Array[Transform3D], mat: Material) -> MultiMeshInstance3D:
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	var box := BoxMesh.new()
	box.material = mat
	multi.mesh = box
	multi.instance_count = places.size()
	for i in places.size():
		multi.set_instance_transform(i, places[i])
	var node := MultiMeshInstance3D.new()
	node.multimesh = multi
	return node
