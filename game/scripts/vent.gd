class_name Vent
extends Node3D
## 불길이나 물기둥이 솟는 자리의 모습. 규칙은 Zone이 맡고 여기서는 그리기만 한다.
## 늘 같은 자리에서 솟으면 쇠 격자, 자리를 옮기면 터지기 전에만 벌어지는 틈으로 보인다

const IRON := Color(0.2, 0.21, 0.25)

var _roam: bool = false
var _color: Color
var _glow: StandardMaterial3D
var _cracks: Node3D


func setup(radius: float, color: Color, roam: bool) -> void:
	_roam = roam
	_color = Color(color, 1.0)
	_glow = Shapes.material(_color, true)
	if roam:
		_cracks = Node3D.new()
		add_child(_cracks)
		# 가운데에서 밖으로 꺾이며 갈라지는 틈
		for i in 6:
			var turn := TAU * i / 6.0 + 0.35 * sin(i * 2.4)
			var from := Vector3.ZERO
			for k in 3:
				turn += 0.55 * (1 if (i + k) % 2 == 0 else -1)
				var to := from + Vector3(sin(turn), 0, cos(turn)) * radius * 0.27
				_line(_cracks, from, to, 0.16 - k * 0.045)
				from = to
		heat(0.0)
		return
	var wide := radius * 0.72
	var bed := Shapes.cylinder(wide, 0.02, _color, Vector3(0, 0.02, 0))
	bed.material_override = _glow
	add_child(bed)
	# 둥근 테와 가로지르는 살
	for i in 12:
		var a := TAU * i / 12.0
		var rim := Shapes.box(Vector3(wide * 0.56, 0.12, 0.14), IRON.lightened(0.12), Vector3(sin(a), 0.06, cos(a)) * Vector3(wide, 1, wide))
		rim.rotation.y = a
		add_child(rim)
	for i in 5:
		var x := (i - 2) * wide * 0.38
		add_child(Shapes.box(Vector3(0.1, 0.08, 2.0 * sqrt(maxf(wide * wide - x * x, 0.01))), IRON, Vector3(x, 0.05, 0)))
	heat(0.0)


func _line(parent: Node3D, from: Vector3, to: Vector3, wide: float) -> void:
	var piece := Shapes.box(Vector3(wide, 0.02, from.distance_to(to) + wide * 0.6), _color, (from + to) * 0.5 + Vector3(0, 0.07, 0))
	piece.rotation.y = atan2(to.x - from.x, to.z - from.z)
	piece.material_override = _glow
	parent.add_child(piece)


## 0이면 식은 상태, 1이면 터지기 직전
func heat(ratio: float) -> void:
	_glow.albedo_color = Color(0.07, 0.06, 0.08).lerp(_color, 0.12 + 0.6 * ratio) if ratio < 0.8 else _color.lightened((ratio - 0.8) * 2.5)
	if _roam:
		_cracks.visible = ratio > 0.0
		_cracks.scale = Vector3(maxf(ratio, 0.05), 1, maxf(ratio, 0.05))
