class_name Affix
extends RefCounted
## 정예 하나에 붙은 특성이 하는 일. 값은 모두 # 자체

const BLAST := {"radius": 2.3, "damage": 12.0, "delay": 1.15}
const SWIFT_SPEED := 1.35
const SWIFT_PACE := 1.2
const MEND_WAIT := 2.5
const MEND_RATE := 0.04
const EMBER_EVERY := 0.55
const SPORE_EVERY := 2.6
const LURE_REACH := 6.5
const LURE_PULL := 1.3
const FLICKER_REST := 3.5

var id: String = ""
var foe: Enemy
var _wait: float = 0.0
var _hp: float = 0.0
var _last: Vector3
var _was: Enemy.Attack = Enemy.Attack.NONE


func _init(owner: Enemy, new_id: String) -> void:
	foe = owner
	id = new_id
	_hp = foe.hp + foe.armor
	_last = foe.position
	if id == "swift":
		foe.speed *= SWIFT_SPEED
		foe.pace *= SWIFT_PACE


func tick(delta: float) -> void:
	var game := foe.game
	_wait = maxf(_wait - delta, 0.0)
	var now := foe.hp + foe.armor
	var struck := now < _hp - 0.01
	_hp = now
	match id:
		"mend":
			if struck:
				_wait = MEND_WAIT
			elif _wait <= 0.0 and foe.armor <= 0.0:
				foe.hp = minf(foe.hp + foe.max_hp * MEND_RATE * delta, foe.max_hp)
				_hp = foe.hp + foe.armor
		"spray":
			if foe.attack == Enemy.Attack.ACTIVE and _was != Enemy.Attack.ACTIVE:
				var turn := game.fight_rng.randf() * TAU
				for i in 5:
					var way := Vector3(sin(turn + i * TAU / 5.0), 0, cos(turn + i * TAU / 5.0))
					game.add_zone(Arena.clamp_walls(foe.position + way * 2.6, 0.2), {"radius": 0.95, "damage": 8.0, "delay": 0.7, "warn": 0.7, "lisha": true, "wet": true, "bare": true,
						"tags": ["melee", "march"], "color": Color(1.0, 0.1, 0.1), "plume": Color(0.5, 0.8, 1.0, 0.7), "attacker": foe})
			_was = foe.attack
		"spore":
			if struck and _wait <= 0.0:
				_wait = SPORE_EVERY
				for i in 3:
					var turn := game.fight_rng.randf() * TAU
					game.add_zone(Arena.clamp_walls(foe.position + Vector3(sin(turn), 0, cos(turn)) * 2.2, 0.3), {"radius": 0.9, "damage": 9.0, "delay": 1.1, "warn": 1.1, "lisha": true,
						"tags": ["melee", "march"], "bare": true, "color": Color(1.0, 0.1, 0.1), "plume": Color(0.75, 0.95, 0.35, 0.75), "attacker": foe})
		"ember":
			if _wait <= 0.0 and Shapes.flat_distance(_last, foe.position) > 0.9:
				_wait = EMBER_EVERY
				game.add_zone(_last, {"radius": 0.75, "damage": 3.0, "delay": 0.35, "time": 2.2, "interval": 0.5, "lisha": true, "tags": ["status", "zone", "fire"], "color": Color(1.0, 0.45, 0.1)})
				_last = foe.position
		"lure":
			game.each(_draw_in.bind(delta))
		"flicker":
			if struck and _wait <= 0.0 and foe.attack == Enemy.Attack.NONE and not foe.immovable:
				_wait = FLICKER_REST
				var turn := game.fight_rng.randf() * TAU
				game.feedback.puff(foe.position, 1.0, Affixes.ALL[id]["color"])
				foe.position = game.terrain.push_out(Shapes.clamp_room(foe.position + Vector3(sin(turn), 0, cos(turn)) * 4.0, foe.radius), foe.radius)
				game.feedback.puff(foe.position, 1.0, Affixes.ALL[id]["color"])


func _draw_in(delta: float) -> void:
	var hero := foe.game.hero
	var away := Shapes.flat_distance(foe.position, hero.position)
	if away > LURE_REACH or away < 1.6 or hero.dead or hero.state in [Hero.State.DASH, Hero.State.LEAP]:
		return
	hero.position = Shapes.clamp_room(hero.position.move_toward(Vector3(foe.position.x, hero.position.y, foe.position.z), LURE_PULL * delta), hero.radius)


## 쓰러졌을 때
func fall() -> void:
	var game := foe.game
	if game.phase != Game.Phase.FIGHT:
		return
	match id:
		"blast":
			game.add_zone(foe.position, BLAST.merged({"warn": BLAST["delay"], "lisha": true, "foes": true, "tags": ["unblockable", "trap"], "color": Color(0.65, 0.2, 1.0)}))
		"split":
			for i in 2:
				var piece := game.spawn_enemy("mote", Shapes.clamp_room(foe.position + Vector3(1.2 if i == 0 else -1.2, 0, 0), 0.4))
				piece.cooldown = 0.8
				# 불러낸 적처럼 크레딧을 주지 않는다
				piece.caller = piece
