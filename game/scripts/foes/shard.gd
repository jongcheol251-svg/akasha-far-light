class_name Shard
extends Boss
## 빛의 근원에서 갈라져 나온 한 갈래. 셋이 함께 싸우지만 방을 넓게 덮는 공격(자료의 big)은 한 번에 하나만 하고,
## 남은 수가 많을수록 쉬엄쉬엄 공격한다. 하나씩 쓰러질 때마다 남은 쪽이 빨라진다

const DRAG := 0.27
const HASTE := 1.09


func music_stage() -> int:
	return 2


func _mates() -> Array[Enemy]:
	return game.enemies.filter(func(e: Enemy) -> bool: return e != self and e is Shard and not e.dead)


func usable() -> Array[FoeAttack]:
	var out := super()
	if _mates().any(func(e: Enemy) -> bool: return e.attack in [Attack.WINDUP, Attack.ACTIVE] and (e as Shard).current.spec.get("big", false)) or not game.rings.is_empty():
		return out.filter(func(a: FoeAttack) -> bool: return not a.spec.get("big", false))
	return out


func behave(delta: float) -> void:
	if attack == Attack.NONE and cooldown > 0.0:
		cooldown += delta * DRAG * _mates().size()
	super.behave(delta)


func receive(hit: Combat.Hit) -> void:
	super.receive(hit)
	if dead:
		for mate in _mates():
			mate.pace *= HASTE
