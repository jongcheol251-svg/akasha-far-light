class_name Turns
extends RefCounted
## 공격 차례: 근접 2 + 원거리 2, 예고 시작 간격 0.4, 도발된 적 우선. 함께면 사람마다 따로 센다

var game: Game
## 사람마다 다음 예고까지 남은 시간(자리 번호 → 초)
var gaps: Dictionary = {}
var gap: float:
	get:
		return gaps.get(game.seat.index, 0.0)
	set(value):
		gaps[game.seat.index] = value


func _init(owner_game: Game) -> void:
	game = owner_game


func reset() -> void:
	gaps.clear()


## 이 적이 지금 차례인 사람을 노리는가
func _mine(enemy: Enemy) -> bool:
	return enemy.prey == null or enemy.prey == game.seat


func count(ranged: bool) -> int:
	var n := 0
	for enemy: Enemy in game.enemies:
		if enemy.ranged == ranged and enemy.is_attacking() and _mine(enemy):
			n += 1
	return n


func melee_full() -> bool:
	return count(false) >= Balance.MELEE_SLOTS


func tick(delta: float) -> void:
	for who in game.seats:
		game.take(who)
		_tick_one(delta)
	game.take(game.seats[0])


func _tick_one(delta: float) -> void:
	gap = maxf(gap - delta, 0.0)
	if gap > Balance.EPS or game.hero.dead:
		return
	var melee_free := count(false) < Balance.MELEE_SLOTS
	var ranged_free := count(true) < Balance.RANGED_SLOTS
	var best: Enemy = null
	for enemy: Enemy in game.enemies:
		if not (ranged_free if enemy.ranged else melee_free):
			continue
		if not _mine(enemy) or not enemy.wants_attack() or not game.sees(enemy.position):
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
