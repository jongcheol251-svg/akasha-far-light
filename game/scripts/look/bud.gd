class_name Bud
extends Node3D
## 터지기 전에 부풀어 오르는 독꽃. 장판의 자식이라 장판이 터지면 함께 사라진다

const PETAL := Color(0.72, 0.3, 0.92)

var life: float = 1.0
var _clock: float = 0.0
var _head: Node3D
var _petals: Array[Node3D] = []


func _ready() -> void:
	add_child(Shapes.cylinder(0.12, 0.7, Color(0.3, 0.46, 0.24), Vector3(0, 0.35, 0)))
	_head = Node3D.new()
	_head.position.y = 0.75
	add_child(_head)
	for ring in 2:
		for i in 6:
			var pivot := Node3D.new()
			pivot.rotation.y = TAU * (i + 0.5 * ring) / 6.0
			_head.add_child(pivot)
			pivot.add_child(Shapes.box(Vector3(0.42, 0.08, 0.85), PETAL.lightened(0.15 * ring), Vector3(0, 0, 0.45)))
			_petals.append(pivot)
	_head.add_child(Shapes.sphere(0.24, Color(0.85, 1.0, 0.4)))


func _process(delta: float) -> void:
	_clock += delta
	var part := clampf(_clock / life, 0.0, 1.0)
	# 봉오리가 열리며 커지고, 터지기 직전에 떨린다
	scale = Vector3.ONE * (0.3 + 1.1 * smoothstep(0.0, 0.8, part)) * (1.0 + (0.08 * sin(_clock * 45.0) if part > 0.7 else 0.0))
	for i in _petals.size():
		_petals[i].rotation.x = -lerpf(1.45, 0.25 + 0.4 * (i / 6), smoothstep(0.2, 0.9, part))
