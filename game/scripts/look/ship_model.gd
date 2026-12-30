class_name ShipModel
extends Node3D
## 탐사선의 겉모습. 뱃머리가 +x를 본다. 항구에 서 있고, 떠날 때 Launch가 움직인다. 공사를 많이 할수록 장식 불빛이 늘어난다

const COOL := Color(0.35, 0.85, 1.0)
const GOLD := Color(1.0, 0.78, 0.36)
## 가운데가 땅에서 떨어진 높이
const STAND := 2.5

## 0~1: 엔진의 불길, 접은 다리
var power: float = 0.0
var folded: float = 0.0
var _flames: Array[MeshInstance3D] = []
var _legs: Array[Node3D] = []
var _glow: OmniLight3D
var _clock: float = 0.0


static func tier_of(save: Save) -> int:
	var done := Works.ALL.keys().filter(func(id: String) -> bool: return Works.owned(save, id)).size()
	return clampi((done + 1) / 6, 0, 3)


func setup(tier: int = 0) -> void:
	var white := StageSet.painted(Color(1.0, 1.0, 1.0), 71)
	var navy := StageSet.painted(Color(0.2, 0.28, 0.58), 72)
	var steel := StageSet.painted(Color(0.55, 0.6, 0.74), 73)
	var gold := StageSet.light(GOLD, 0.35)
	var glass := StageSet.light(Color(0.12, 0.42, 0.62), 0.8)
	# 몸통: 가운데가 굵고 앞으로 갈수록 가늘다
	for part: Array in [[Vector3(7.4, 2.0, 3.0), Vector3(-0.6, 0, 0), white], [Vector3(6.4, 0.8, 3.7), Vector3(-0.8, -0.55, 0), navy], [Vector3(2.2, 1.6, 2.4), Vector3(4.0, -0.1, 0), white],
			[Vector3(1.8, 1.1, 1.7), Vector3(5.8, -0.25, 0), white], [Vector3(1.4, 0.6, 0.9), Vector3(7.2, -0.4, 0), navy], [Vector3(2.4, 2.4, 3.4), Vector3(-5.0, 0.1, 0), steel],
			[Vector3(5.2, 0.7, 1.9), Vector3(-1.6, 1.25, 0), white], [Vector3(2.4, 0.7, 1.5), Vector3(3.0, 0.95, 0), glass], [Vector3(1.0, 0.45, 1.2), Vector3(4.5, 0.75, 0), glass],
			[Vector3(7.5, 0.14, 3.06), Vector3(-0.6, 0.55, 0), gold], [Vector3(2.4, 1.9, 0.28), Vector3(-4.6, 2.0, 0), navy], [Vector3(1.4, 0.8, 0.3), Vector3(-5.2, 3.2, 0), gold]]:
		add_child(Shapes.instance(ShipSet._cube(part[0]), part[2], part[1]))
	for side: float in [-1.0, 1.0]:
		# 뒤로 젖힌 날개
		for part: Array in [[Vector3(4.2, 0.4, 1.6), Vector3(-1.6, -0.35, 2.3), white], [Vector3(3.2, 0.3, 1.6), Vector3(-2.5, -0.3, 3.7), white], [Vector3(2.2, 0.24, 1.4), Vector3(-3.3, -0.24, 5.0), navy],
				[Vector3(1.8, 1.5, 0.2), Vector3(-3.6, 0.3, 5.75), white], [Vector3(4.2, 0.1, 0.16), Vector3(-1.4, -0.1, 3.05), gold]]:
			add_child(Shapes.instance(ShipSet._cube(part[0]), part[2], part[1] * Vector3(1, 1, side)))
		add_child(Shapes.instance(ShipSet._cube(Vector3(0.5, 0.3, 0.26)), StageSet.light(Color(1.0, 0.3, 0.3) if side < 0.0 else Color(0.35, 1.0, 0.6), 2.4), Vector3(-3.6, 1.1, 5.75 * side)))
		# 옆구리의 동맹 별
		for turn: float in [0.0, PI * 0.25]:
			var mark := Shapes.instance(ShipSet._cube(Vector3(0.62, 0.62, 0.06)), gold, Vector3(1.4, -0.05, 1.53 * side))
			mark.rotation.z = turn
			add_child(mark)
		for i in 5:
			add_child(Shapes.instance(ShipSet._cube(Vector3(0.36, 0.26, 0.05)), StageSet.light(Color(1.0, 0.86, 0.6), 1.5), Vector3(-3.4 + i * 0.8, 0.1, 1.52 * side)))
		if tier > 0:
			add_child(Shapes.instance(ShipSet._cube(Vector3(6.4, 0.08, 0.06)), StageSet.light(COOL, 1.8), Vector3(-0.8, -0.2, 1.88 * side)))
		if tier > 1:
			add_child(Shapes.instance(ShipSet._cube(Vector3(2.8, 0.08, 1.5)), StageSet.light(COOL, 1.4), Vector3(-2.7, -0.12, 3.7 * side)))
		if tier > 2:
			add_child(Shapes.instance(ShipSet._cube(Vector3(1.6, 0.5, 0.1)), StageSet.light(GOLD, 1.5), Vector3(-3.6, 0.5, 5.9 * side)))
	for z: float in [-1.15, 0.0, 1.15]:
		add_child(Shapes.instance(ShipSet._cube(Vector3(0.8, 1.0, 0.95)), steel, Vector3(-6.4, 0.1, z)))
		add_child(Shapes.instance(ShipSet._cube(Vector3(0.12, 0.72, 0.68)), StageSet.light(COOL, 2.2), Vector3(-6.82, 0.1, z)))
		for layer: Array in [[0.62, COOL, 3.0, 1.0], [0.34, Color(0.92, 0.98, 1.0), 4.0, 0.72]]:
			var flame := Shapes.instance(ShipSet._cube(Vector3(1, layer[0], layer[0])), StageSet.light(layer[1], layer[2]), Vector3(-6.9, 0.1, z))
			flame.set_meta("long", layer[3])
			flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			flame.visible = false
			add_child(flame)
			_flames.append(flame)
	for at: Vector3 in [Vector3(4.2, 0, 0), Vector3(-3.0, 0, -1.5), Vector3(-3.0, 0, 1.5)]:
		var leg := Node3D.new()
		leg.position = at + Vector3(0, -0.8, 0)
		leg.add_child(Shapes.instance(ShipSet._cube(Vector3(0.3, 1.6, 0.3)), steel, Vector3(0, -0.75, 0)))
		leg.add_child(Shapes.instance(ShipSet._cube(Vector3(1.0, 0.18, 0.8)), steel, Vector3(0, -1.6, 0)))
		add_child(leg)
		_legs.append(leg)
	_glow = OmniLight3D.new()
	_glow.light_color = COOL
	_glow.omni_range = 11.0
	_glow.light_energy = 0.0
	_glow.position = Vector3(-7.5, 0.2, 0)
	add_child(_glow)
	StageSet.carry(self)


func _process(delta: float) -> void:
	_clock += delta
	for flame in _flames:
		flame.visible = power > 0.02
		var long: float = (0.4 + power * 5.0) * float(flame.get_meta("long")) * (1.0 + 0.16 * sin(_clock * 47.0 + flame.position.z * 9.0))
		flame.scale = Vector3(long, 0.6 + power * 0.5, 0.6 + power * 0.5)
		flame.position.x = -6.9 - long * 0.5
	_glow.light_energy = power * 5.0
	for leg in _legs:
		leg.visible = folded < 0.98
		leg.scale = Vector3(1, maxf(1.0 - folded, 0.02), 1)
