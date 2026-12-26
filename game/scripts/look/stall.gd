class_name Stall
extends Node3D
## 시리우스 상점의 구조물: 천막과 진열대, 금고, 간판. 시리우스가 있든 없든 언제나 서 있다. 주인이 탐사 중이면 계산대에 안내판이 켜진다

const NAVY := Color(0.16, 0.2, 0.42)
const WHITE := Color(0.88, 0.9, 0.98)
const WOOD := Color(0.42, 0.28, 0.24)

var _sign: Node3D
var _clock: float = 0.0


static func make(empty: bool) -> Stall:
	var out := Stall.new()
	out._build(empty)
	return out


func _box(size: Vector3, at: Vector3, m: Material, turn: Vector3 = Vector3.ZERO, parent: Node3D = null) -> void:
	var node := Shapes.instance(Trinket.cube(size.x, size.y, size.z), m, at)
	node.rotation_degrees = turn
	(parent if parent != null else self).add_child(node)


func _round(mesh: Mesh, at: Vector3, m: Material, turn: Vector3 = Vector3.ZERO, parent: Node3D = null) -> void:
	var node := Shapes.instance(mesh, m, at)
	node.rotation_degrees = turn
	(parent if parent != null else self).add_child(node)


func _build(empty: bool) -> void:
	var gold := Trinket.paint(Trinket.BRASS)
	var steel := Trinket.paint(Trinket.STEEL)
	var glow := Trinket.paint(Color(1.0, 0.8, 0.4), 2.2)
	# 바닥 깔개
	_box(Vector3(5.0, 0.04, 2.9), Vector3(0, 0.03, -0.7), Trinket.paint(NAVY.darkened(0.3)))
	_box(Vector3(4.7, 0.045, 2.6), Vector3(0, 0.035, -0.7), Trinket.paint(NAVY))
	# 기둥과 줄무늬 천막. 앞이 낮게 기운다
	for x: float in [-2.2, 2.2]:
		_round(Trinket.rod(0.07, 0.09, 2.9, 8), Vector3(x, 1.45, -1.9), gold)
		_round(Trinket.rod(0.06, 0.08, 2.4, 8), Vector3(x, 1.2, -0.75), gold)
		_round(Trinket.ball(0.13), Vector3(x, 2.98, -1.9), glow)
	for i in 9:
		var tone := Trinket.paint(WHITE if i % 2 == 0 else NAVY.lightened(0.12))
		_box(Vector3(0.54, 0.07, 1.5), Vector3(-2.16 + i * 0.54, 2.68, -1.3), tone, Vector3(20, 0, 0))
		_round(Trinket.rod(0.27, 0.27, 0.07, 12), Vector3(-2.16 + i * 0.54, 2.38, -0.6), tone, Vector3(90, 0, 0))
	# 뒤쪽 선반: 병과 상자
	_box(Vector3(4.2, 0.09, 0.45), Vector3(0, 1.75, -1.95), Trinket.paint(WOOD))
	_box(Vector3(4.2, 0.09, 0.45), Vector3(0, 1.1, -1.95), Trinket.paint(WOOD))
	_box(Vector3(4.2, 1.9, 0.08), Vector3(0, 1.0, -2.18), Trinket.paint(WOOD.darkened(0.45)))
	for i in 9:
		var at := Vector3(-1.85 + i * 0.46, 1.15 + (0.65 if i % 2 == 0 else 0.0), -1.93)
		var tone: Color = [Color(0.4, 0.85, 0.95), Color(1.0, 0.55, 0.5), Color(0.7, 0.55, 1.0), Color(0.55, 0.95, 0.6)][i % 4]
		if i % 3 == 0:
			_box(Vector3(0.3, 0.26, 0.26), at + Vector3(0, 0.13, 0), Trinket.paint(tone.darkened(0.35)))
			_box(Vector3(0.32, 0.05, 0.28), at + Vector3(0, 0.18, 0), gold)
		else:
			_round(Trinket.rod(0.1, 0.13, 0.28, 10), at + Vector3(0, 0.14, 0), Trinket.paint(tone, 0.9))
			_round(Trinket.rod(0.045, 0.06, 0.12, 8), at + Vector3(0, 0.33, 0), Trinket.paint(WHITE))
	# 양옆 진열대와 금고. 가운데는 주인과 손님의 자리로 비운다
	for side: float in [-1.0, 1.0]:
		_box(Vector3(1.05, 0.72, 0.62), Vector3(side * 1.75, 0.36, -0.35), Trinket.paint(WOOD))
		_box(Vector3(1.17, 0.08, 0.74), Vector3(side * 1.75, 0.76, -0.35), gold)
		_box(Vector3(0.85, 0.4, 0.04), Vector3(side * 1.75, 0.36, -0.03), Trinket.paint(NAVY))
		_round(Trinket.rod(0.0, 0.14, 0.03, 4), Vector3(side * 1.75, 0.37, 0.0), glow, Vector3(90, 0, 0))
	for i in 3:
		_round(Trinket.rod(0.12, 0.12, 0.07 + i * 0.07, 14), Vector3(-2.02 + i * 0.27, 0.84 + i * 0.035, -0.3), glow if i == 1 else gold)
	# 천칭
	_round(Trinket.rod(0.03, 0.12, 0.5, 8), Vector3(1.75, 1.05, -0.35), gold)
	_box(Vector3(0.7, 0.04, 0.04), Vector3(1.75, 1.28, -0.35), gold, Vector3(0, 0, 7))
	for side: float in [-1.0, 1.0]:
		_round(Trinket.rod(0.15, 0.06, 0.06, 12), Vector3(1.75 + side * 0.33, 1.08 + side * 0.04, -0.35), gold)
	_box(Vector3(0.8, 0.95, 0.7), Vector3(-1.2, 0.48, -1.45), steel)
	_round(Trinket.rod(0.24, 0.24, 0.06, 20), Vector3(-1.2, 0.52, -1.08), gold, Vector3(90, 0, 0))
	_box(Vector3(0.36, 0.05, 0.05), Vector3(-1.2, 0.52, -1.04), glow, Vector3(0, 0, 35))
	# 별 모양 간판이 천천히 돈다
	_sign = Node3D.new()
	_sign.position = Vector3(0, 3.35, -1.6)
	add_child(_sign)
	for turn: float in [0.0, 45.0]:
		var wide := 0.62 if turn == 0.0 else 0.36
		for flat: float in [0.0, 90.0]:
			_box(Vector3(wide * 2.0, 0.13, 0.1), Vector3.ZERO, glow, Vector3(0, 0, turn + flat), _sign)
	_round(Trinket.hoop(0.66, 0.58), Vector3.ZERO, gold, Vector3(90, 0, 0), _sign)
	if empty:
		# 주인이 없을 때: 계산대와 안내판
		_box(Vector3(1.0, 0.8, 0.5), Vector3(0, 0.4, -0.55), Trinket.paint(NAVY.lightened(0.1)))
		_box(Vector3(1.12, 0.07, 0.62), Vector3(0, 0.83, -0.55), gold)
		_box(Vector3(0.7, 0.46, 0.06), Vector3(0, 1.15, -0.6), steel, Vector3(-12, 0, 0))
		_box(Vector3(0.6, 0.36, 0.03), Vector3(0, 1.15, -0.55), Trinket.paint(Color(0.35, 0.85, 1.0), 1.5), Vector3(-12, 0, 0))
	var lamp := OmniLight3D.new()
	lamp.light_color = Color(1.0, 0.82, 0.5)
	lamp.light_energy = 2.2
	lamp.omni_range = 5.0
	lamp.position = Vector3(0, 2.1, -0.4)
	add_child(lamp)


func _process(delta: float) -> void:
	_clock += delta
	_sign.rotation.y = snappedf(sin(_clock * 0.8) * 0.5, PI / 24.0)
