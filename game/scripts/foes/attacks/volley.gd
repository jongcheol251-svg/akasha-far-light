extends "res://scripts/foes/attacks/ricochet.gd"
## 주고받는 망치: 던진 망치의 길 끝에 짝이 뛰어들어 사람 쪽으로 쳐 낸다. 쳐 내기 전에 새 길이 바닥에 보인다.
## returns(쳐 내는 횟수), far(짝에게 가는 길이). 짝이 없으면 그냥 튕긴다

const HOLD := 0.85
const LOCK := 0.4
const QUICKER := 1.12

var _left_to: int = 0
var _hold: float = 0.0
var _clock: float = 0.0
var _catcher: PackMate = null
var _fast: float = 1.0
var _over: bool = false


func begin() -> void:
	_left_to = int(spec.get("returns", 1)) if _partner(foe) != null else 0
	_fast = 1.0
	_over = false
	super()


func _partner(of: Foe) -> PackMate:
	return (of as PackMate).partner() if of is PackMate else null


func _plan() -> void:
	super()
	if _left_to > 0:
		_cut(float(spec.get("far", 9.0)))


## 길을 이만큼에서 끊는다
func _cut(most: float) -> void:
	var left := most
	for i in range(1, _turns.size()):
		var long := _turns[i].distance_to(_turns[i - 1])
		if long >= left:
			_turns[i] = _turns[i - 1].lerp(_turns[i], left / maxf(long, 0.01))
			_turns.resize(i + 1)
			return
		left -= long


func active() -> float:
	return 0.0 if _over else 60.0


func fire() -> void:
	super()
	_clock = 0.0
	_hold = 0.0
	_call(_partner(foe))


## 이 사람이 길 끝으로 뛰어간다
func _call(who: PackMate) -> void:
	_catcher = who if _left_to > 0 else null
	if _catcher != null:
		_catcher.go(_turns[-1], _long() / (float(spec["speed"]) * _fast) + HOLD + 0.25)


func _where(time: float) -> Array:
	return super(time * _fast)


func during(delta: float) -> void:
	if _hold > 0.0:
		_wait_turn(delta)
		return
	_clock += delta
	foe.attack_time = _clock
	super(delta)
	if _clock < _long() / (float(spec["speed"]) * _fast):
		return
	_met.clear()
	if _left_to > 0 and _catcher != null and is_instance_valid(_catcher) and not _catcher.dead and _catcher.stun <= 0.0:
		_left_to -= 1
		_hold = HOLD
		foe.game.sfx.play("block")
		return
	_over = true
	foe.attack_time = 0.0


## 받아 든 채로 노리다가 쳐 낸다
func _wait_turn(delta: float) -> void:
	_hold -= delta
	var hub := _turns[0] if _clock < 0.0 else _turns[-1]
	if _clock >= 0.0 or _hold > LOCK:
		_clock = -1.0
		foe.attack_dir = Shapes.flat_dir(hub, foe.game.hero.position, foe.attack_dir)
		var was := foe.position
		foe.position = hub
		_replan()
		foe.position = was
	var spin := Basis(Vector3.UP, _hold * 30.0)
	_axe.put_basis(0, spin.scaled_local(Vector3(0.16, 0.16, 1.9)), hub + Vector3(0, 1.3, 0))
	show_mark(1.0 - _hold / HOLD)
	if _hold > 0.0:
		return
	_clock = 0.0
	_leg = 0
	_fast *= QUICKER
	foe.game.sfx.play("throw")
	foe.game.feedback.burst(hub + Vector3(0, 0.9, 0), 1.2, Color(1.0, 0.75, 0.4))
	var next: PackMate = _partner(_catcher) if is_instance_valid(_catcher) else null
	_call(next if next != foe else null)
	if _left_to > 0 and next == foe:
		# 던진 쪽이 다시 받으러 간다
		_catcher = foe as PackMate
		_catcher.go(_turns[-1], _long() / (float(spec["speed"]) * _fast) + HOLD)


func _replan() -> void:
	var most: float = spec["reach"]
	super._plan()
	if _left_to > 0:
		_cut(maxf(Shapes.flat_distance(_turns[0], foe.game.hero.position) + 3.0, float(spec.get("far", 9.0))))
	elif most > 0.0:
		_cut(Shapes.flat_distance(_turns[0], foe.game.hero.position) + 9.0)


func lands_in() -> float:
	if foe.attack == Enemy.Attack.ACTIVE and _hold > 0.0:
		return INF
	return super()


func refuge(p: Vector3) -> Vector3:
	if foe.attack == Enemy.Attack.ACTIVE and _hold > 0.0:
		if _hold > LOCK or _turns.size() < 2:
			return Vector3.INF
		var way := Shapes.flat_dir(_turns[0], _turns[1], Vector3.BACK)
		var side := Vector3(-way.z, 0, way.x)
		var off := (p - _turns[0]).dot(side)
		return p + side * (1.8 if off >= 0.0 else -1.8) if absf(off) < float(spec["width"]) + 0.9 else Vector3.INF
	return super(p)
