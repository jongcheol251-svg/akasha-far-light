class_name Turns
extends RefCounted
## 공격 차례: 근접 2 + 원거리 2, 예고 시작 간격 0.4, 도발된 적 우선

var game: Game
var gap: float = 0.0


func _init(owner_game: Game) -> void:
	game = owner_game


func reset() -> void:
	gap = 0.0


func count(ranged: bool) -> int:
	var n := 0
	for enemy: Enemy in game.enemies:
		if enemy.ranged == ranged and enemy.is_attacking():
			n += 1
	return n


func melee_full() -> bool:
	return count(false) >= Balance.MELEE_SLOTS


func tick(delta: float) -> void:
	gap = maxf(gap - delta, 0.0)
	if gap > Balance.EPS or game.lisha.dead:
		return
	var melee_free := count(false) < Balance.MELEE_SLOTS
	var ranged_free := count(true) < Balance.RANGED_SLOTS
	var best: Enemy = null
	for enemy: Enemy in game.enemies:
		if not (ranged_free if enemy.ranged else melee_free):
			continue
		if not enemy.wants_attack() or not game.camera_rig.is_on_screen(enemy.position):
			continue
		if best == null or _before(enemy, best):
			best = enemy
	if best != null:
		best.begin_attack()
		gap = Balance.ATTACK_GAP


func _before(a: Enemy, b: Enemy) -> bool:
	var at := a.taunt > 0.0
	var bt := b.taunt > 0.0
	if at != bt:
		return at
	return a.waited > b.waited
