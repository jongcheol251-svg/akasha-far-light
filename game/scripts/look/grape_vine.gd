class_name GrapeVine
extends Node3D
## 가시 정원에 두고 간 덩굴: 굽은 나무 시렁에 검은 덩굴이 감기고, 포도처럼 알이 뭉친 열매가 늘어져 있다

const BARK := Color(0.42, 0.3, 0.32)
const LEAF := Color(0.3, 0.62, 0.36)
const GRAPE := Color(0.5, 0.2, 0.72)

var _hung: Array[Node3D] = []
var _clock: float = 0.0


static func make(big: bool = true) -> GrapeVine:
	var out := GrapeVine.new()
	out._build(big)
	out.scale = Vector3.ONE * (1.3 if big else 1.0)
	return out


func _put(mesh: Mesh, at: Vector3, m: Material, turn: Vector3 = Vector3.ZERO, parent: Node3D = null) -> void:
	var node := Shapes.instance(mesh, m, at)
	node.rotation_degrees = turn
	(parent if parent != null else self).add_child(node)


func _build(big: bool) -> void:
	var bark := Trinket.paint(BARK)
	# 뒤틀린 줄기 둘이 위에서 만나 활처럼 휜다
	for side: float in [-1.0, 1.0]:
		var last := Vector3(side * 0.95, 0, 0)
		for i in range(1, 9):
			var t := i / 8.0
			var next := Vector3(side * (0.95 * cos(t * PI * 0.5) + sin(t * 9.0) * 0.07), 2.35 * sin(t * PI * 0.5), sin(t * 7.0 + side) * 0.1)
			_limb(last, next, 0.15 - t * 0.07, bark)
			last = next
	for i in 5:
		var way := i * TAU / 5.0
		_limb(Vector3(cos(way) * 0.9, 0.04, sin(way) * 0.4), Vector3(cos(way) * 1.5, 0.02, sin(way) * 0.8), 0.07, bark)
	# 잎
	for i in 13:
		var t := (i + 0.5) / 13.0 * PI
		var at := Vector3(cos(t) * 0.98, sin(t) * 2.4, 0.12 * (1 if i % 2 == 0 else -1))
		_put(Trinket.rod(0.0, 0.2, 0.05, 5), at, Trinket.paint(LEAF.lightened((i % 3) * 0.08)), Vector3(70 + i * 9, i * 47, i * 31))
	# 포도송이
	var spots := [[Vector3(0, 1.9, 0.2), 1.6], [Vector3(-0.62, 1.6, 0.15), 1.1], [Vector3(0.63, 1.5, 0.15), 1.2]] if big else [[Vector3(0, 1.95, 0.12), 1.0]]
	for item: Array in spots:
		_hung.append(_cluster(item[0], item[1]))
	var lamp := OmniLight3D.new()
	lamp.light_color = Color(0.75, 0.45, 1.0)
	lamp.light_energy = 1.8
	lamp.omni_range = 3.6
	lamp.position = Vector3(0, 1.4, 1.0)
	add_child(lamp)
	var dust := Plume.cubes(self, 10, 1.8, 0.9, Color(0.75, 0.5, 1.0), 0.25, 0.7, 0.05)
	dust.position.y = 1.0
	dust.gravity = Vector3.ZERO


func _limb(from: Vector3, to: Vector3, thick: float, m: Material) -> void:
	var node := Shapes.instance(Trinket.rod(thick * 0.85, thick, from.distance_to(to) + 0.05, 7), m, (from + to) * 0.5)
	var up := (to - from).normalized()
	node.quaternion = Quaternion(Vector3.UP, up) if absf(up.dot(Vector3.UP)) < 0.999 else Quaternion.IDENTITY
	add_child(node)


## 위는 넓고 아래로 갈수록 좁아지는 알 뭉치. 알마다 색이 조금씩 다르고 몇 알은 은은히 빛난다
func _cluster(at: Vector3, size: float) -> Node3D:
	var out := Node3D.new()
	out.position = at
	out.scale = Vector3.ONE * size
	add_child(out)
	_put(Trinket.rod(0.025, 0.035, 0.24, 6), Vector3(0, 0.02, 0), Trinket.paint(BARK.lightened(0.15)), Vector3.ZERO, out)
	_put(Trinket.rod(0.0, 0.2, 0.05, 5), Vector3(0.1, 0.06, 0.05), Trinket.paint(LEAF.lightened(0.1)), Vector3(60, 20, 30), out)
	var count := 0
	for layer: Array in [[7, 0.2, -0.14], [6, 0.17, -0.29], [5, 0.13, -0.43], [3, 0.08, -0.56], [1, 0.0, -0.68]]:
		for i in int(layer[0]):
			var way := i * TAU / float(layer[0]) + float(layer[2]) * 5.0
			var tone := GRAPE.lerp(Color(0.78, 0.45, 0.95), (count * 7 % 5) / 6.0)
			_put(Trinket.ball(0.112), Vector3(cos(way) * layer[1], layer[2], sin(way) * layer[1]), Trinket.paint(tone, 0.9) if count % 4 == 0 else Trinket.paint(tone), Vector3.ZERO, out)
			count += 1
	return out


func _process(delta: float) -> void:
	_clock += delta
	for i in _hung.size():
		_hung[i].rotation.z = snappedf(sin(_clock * 1.1 + i * 1.7) * 0.07, 0.01)
