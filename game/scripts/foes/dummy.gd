class_name Dummy
extends Foe
## 훈련장의 허수아비. 자리를 지키고, 켜 두었을 때만 막을 수 있는 공격을 한다. 규칙은 다른 적과 같아 유물과 상태 이상이 모두 듣는다.

## 이만큼 맞지 않으면 체력이 다시 찬다(초)
const MEND := 3.0

## 공격하는가, 쓰러지는가. 훈련장(Training)이 정한다
var strikes: bool = false
var falls: bool = false
var _calm: float = 0.0
var _arm: Node3D
var _wobble: float = 0.0


func build() -> void:
	super()
	var straw := HarborSet.straw()
	var wood := HarborSet.wood()
	for part: Array in [[Vector3(0.16, 1.8, 0.16), Vector3(0, 0.9, 0), wood], [Vector3(0.8, 0.9, 0.5), Vector3(0, 1.05, 0), straw], [Vector3(0.48, 0.46, 0.46), Vector3(0, 1.75, 0), straw],
			[Vector3(0.5, 0.08, 0.52), Vector3(0, 1.3, 0), wood], [Vector3(0.5, 0.08, 0.52), Vector3(0, 0.8, 0), wood], [Vector3(0.34, 0.34, 0.05), Vector3(0, 1.05, 0.26), StageSet.flat(Color(0.8, 0.25, 0.2))],
			[Vector3(0.9, 0.12, 0.9), Vector3(0, 0.06, 0), wood], [Vector3(0.62, 0.1, 0.6), Vector3(0, 1.98, 0), StageSet.flat(Color(0.5, 0.28, 0.2))], [Vector3(0.36, 0.2, 0.36), Vector3(0, 2.1, 0), StageSet.flat(Color(0.5, 0.28, 0.2))]]:
		body.add_child(Shapes.instance(Forms.block(part[0]), part[2], part[1]))
	# 나무칼을 쥔 팔. 때릴 때 휘두른다
	_arm = Node3D.new()
	_arm.position = Vector3(0, 1.3, 0)
	body.add_child(_arm)
	_arm.add_child(Shapes.instance(Forms.block(Vector3(1.7, 0.13, 0.13)), wood, Vector3.ZERO))
	_arm.add_child(Shapes.instance(Forms.block(Vector3(0.12, 0.1, 1.1)), wood, Vector3(0.82, 0, 0.6)))


func bar_height() -> float:
	return 2.6


## 가장 가까운 허수아비 하나만 공격한다. 셋이 한꺼번에 때리면 박자를 익힐 수 없다
func wants_attack() -> bool:
	if not strikes or not super():
		return false
	var mine := Shapes.flat_distance(position, game.hero.position)
	return not game.enemies.any(func(other: Enemy) -> bool: return other != self and other is Dummy and (other.attack != Attack.NONE or Shapes.flat_distance(other.position, game.hero.position) < mine))


func tick(delta: float) -> void:
	if hp <= 1.0 and not falls and not dead:
		hp = max_hp
	_calm += delta
	if _calm >= MEND and hp < max_hp:
		hp = max_hp
	super(delta)
	_wobble = maxf(_wobble - delta * 2.6, 0.0)
	body.rotation.x = sin(_wobble * 26.0) * _wobble * 0.22
	var swing := 0.0
	if attack == Attack.WINDUP and current != null:
		swing = -1.7 * clampf(attack_time / current.windup() * 1.6, 0.0, 1.0)
	elif attack == Attack.ACTIVE or attack == Attack.RECOVER:
		swing = 1.1
	_arm.rotation.y = lerp_angle(_arm.rotation.y, swing, minf(delta * (26.0 if swing > 0.0 else 9.0), 1.0))


## 쓰러지지 않게 두었으면 1을 남기고 버틴 뒤 다음 틱에 모두 채운다. 그래야 준 피해가 제대로 적힌다
func receive(hit: Combat.Hit) -> void:
	_calm = 0.0
	_wobble = 1.0
	if not falls and armor <= 0.0:
		hit.amount = minf(hit.amount, maxf(hp - 1.0, 0.0) + barrier)
	super(hit)
