extends "res://tests/run_bot.gd"
## 리샤 말고 다른 모험가의 자동 플레이. 실력 수치(bot.gd의 PROFILES)와 피하는 방법은 그대로 두고,
## 거리와 기술을 쓰는 때만 모험가마다 다르다. 박자는 skill의 확률로 맞춘다

## keep: 지키려는 거리(0이면 붙어서 싸운다), reach: 공격을 누르는 거리
const STYLE := {
	"boden": {"keep": 5.5, "reach": 9.0}, "robin": {"keep": 6.0, "reach": 10.5}, "florain": {"keep": 6.5, "reach": 12.0},
	"sirius": {"keep": 0.0, "reach": 2.8}, "bryn": {"keep": 0.0, "reach": 4.0}, "baekha": {"keep": 0.0, "reach": 3.0},
	"rubelia": {"keep": 0.0, "reach": 3.0}, "louis": {"keep": 0.0, "reach": 3.6},
}

var again_at: float = -1.0
var release_at: float = -1.0
var cross_at: float = -1.0
var once: bool = true
## 다시 누르기를 하지 않는다(나가 있는 시간을 보는 시험용)
var stay: bool = false


func _think(p: Vector3) -> void:
	var hero := game.hero
	var style: Dictionary = STYLE[hero.id]
	if hero is Baekha:
		# 청명검을 뽑은 동안에만 붙어서 싸운다
		style = {"keep": 0.0, "reach": 3.2} if (hero as Baekha).drawn else {"keep": 4.5, "reach": 8.0}
	var target: Enemy = null
	var close := 0
	for enemy: Enemy in game.enemies:
		if not enemy.targetable:
			continue
		var gap := Shapes.flat_distance(enemy.position, p)
		if gap < Balance.E_RADIUS - 0.5:
			close += 1
		if target == null or gap < Shapes.flat_distance(target.position, p):
			target = enemy
	if target == null:
		_hold(&"attack", false)
		_move(Vector3.ZERO)
		return
	var distance := Shapes.flat_distance(target.position, p)
	aim_error = Vector3(rng.randfn(0.0, profile["aim"]), 0, rng.randfn(0.0, profile["aim"]))
	game.input.cursor_override = target.position + aim_error
	var use: bool = rng.randf() < profile["skill"]
	if use and hero.e_cooldown <= 0.0 and hero.e_time <= 0.0 and _wants_e(hero, target, close, distance):
		_tap(&"skill_e")
		return
	if use and _wants_q(hero, target, close, distance):
		_tap(&"skill_q")
	_extra(hero, target, distance, use)
	var keep: float = style["keep"]
	var seen_now := Arena.cover(p, target.position) < 0
	if keep > 0.0:
		if distance < keep - 2.0 and seen_now:
			_move(_away_from(target.position))
		elif distance > keep + 1.5 or not seen_now:
			hunting = Arena.floor != null
			_move(Shapes.flat_dir(p, target.position, Vector3.ZERO))
			hunting = false
		else:
			_move(Vector3.ZERO)
	else:
		hunting = Arena.floor != null
		_move(Shapes.flat_dir(p, target.position, Vector3.ZERO) if distance > target.radius + 1.8 else Vector3.ZERO)
		hunting = false
	_hold(&"attack", distance < target.radius + style["reach"] and seen_now)


func _wants_e(hero: Hero, target: Enemy, close: int, distance: float) -> bool:
	match hero.id:
		"boden":
			var total := 0
			for enemy in hero.foes_in(hero.position, 7.0):
				total += (hero as Boden).doubts(enemy)
			return total >= 3 or (close >= 3 and total > 0)
		"sirius":
			# 외상이 쌓인 적, 곧 쓰러질 적을 고르거나 위급할 때 무적으로 버틴다
			var sirius := hero as Sirius
			if distance > Sirius.RAID_REACH - 1.0:
				return false
			return sirius.debt_of(target) > 55.0 or target.hp < 80.0 or hero.hp < hero.max_hp() * 0.35
		"bryn":
			return hero.hp > hero.max_hp() * 0.35 and close > 0
		"baekha":
			return close >= 2 or target.is_boss or target.elite
		"rubelia":
			return (close >= 2 or target.is_boss or target.elite) and distance < 6.0
		"louis":
			return (hero as Louis).charge > 55.0 and (close >= 2 or target.is_boss)
		"robin":
			return (hero as Robin).favor > 35.0 and (close >= 2 or target.is_boss)
		"florain":
			return (hero as Florain).bag.size() >= 3 and close > 0
	return close >= 3 or (target.is_boss and distance < 5.0) or (hero.hp < 45.0 and close > 0)


func _wants_q(hero: Hero, target: Enemy, _close: int, distance: float) -> bool:
	if hero.away():
		# 다시 누르기: 적 곁에 있을 때
		return not stay and hero.can_again() and Shapes.flat_distance(hero.away_point(), target.position) < 3.0
	if hero.q_cooldown > 0.0 and not (hero is Boden and (hero as Boden).second_ride > 0.0):
		return false
	match hero.id:
		"baekha":
			# 적 곁에 꽂힌 검으로 날아든다. 청명검을 뽑았거나 곧 뽑을 수 있을 때
			var me := hero as Baekha
			if me.stuck.is_empty() or not (me.drawn or hero.e_cooldown <= 0.0 or hero.hp > hero.max_hp() * 0.6 and rng.randf() < 0.25):
				return false
			for item in me.stuck:
				if Shapes.flat_distance(item["at"], target.position) < target.radius + 2.0 and Shapes.flat_distance(item["at"], hero.position) > 2.5:
					game.input.cursor_override = item["at"]
					return true
			return false
		"boden":
			return distance < 6.0
		"sirius":
			return distance > 1.5 and distance < 7.0
		"bryn":
			return not hero.foes_in((hero as Bryn).contractor().position, Bryn.VINE - 0.6).is_empty()
		"rubelia":
			return distance < 7.0
		"robin":
			return distance < 5.0
		"florain":
			return not (hero as Florain).herbs.is_empty() and (hero as Florain).bag.size() < 3
	return distance > 2.0 and distance < 8.0


## 모험가마다 다른 것: 박자, 이어 누르기, 재장전
func _extra(hero: Hero, target: Enemy, _distance: float, use: bool) -> void:
	match hero.id:
		"boden":
			var boden := hero as Boden
			if boden.ammo < 1.0 and clock >= guard_until and not hero.has("boden_door"):
				# 재장전. 솜씨가 좋을수록 밝은 칸에서 놓는다
				var full := boden._reload_time() + 0.1
				if rng.randf() < profile["skill"]:
					full = boden._reload_time() * 0.66 + rng.randfn(0.0, profile["react"] * 0.3)
				guard_at = target.position
				guard_until = clock + maxf(full, 0.2)
		"florain":
			if use and hero.q_cooldown <= 0.0 and not (hero as Florain).herbs.is_empty():
				game.input.cursor_override = (hero as Florain).herbs[-1]["at"]
		"baekha":
			var stain: float = (hero as Baekha).stain
			if (hero as Baekha).drawn and (stain > 90.0 - 60.0 * profile["react"]) and rng.randf() < 0.35 + profile["skill"]:
				_tap(&"skill_e")
			var me := hero as Baekha
			if me.held == 0 and me.stuck.size() >= 2 and hero.guard_ready() and clock >= guard_until and not me.drawn:
				_tap(&"guard")


func tick(delta: float) -> void:
	super(delta)
	var hero := game.hero
	match hero.id:
		"boden":
			if hero.is_blocking() and hero.has("boden_peek"):
				_hold(&"attack", true)
		"sirius":
			if (hero as Sirius).claim_time > 0.0:
				if once and rng.randf() < profile["skill"]:
					again_at = clock + maxf(rng.randfn(profile["react"], 0.06), 0.08)
				once = false
				if again_at > 0.0 and clock >= again_at:
					again_at = -1.0
					guard_until = 0.0
					_hold(&"guard", false)
					_tap(&"attack")
			else:
				once = true
		"bryn":
			if rng.randf() < profile["skill"] and (hero as Bryn).ward_ready() and hero.state == Hero.State.FREE and hero.over < 10.0:
				_tap(&"guard")
			if hero.state == Hero.State.E_WINDUP and hero.state_time > 0.1:
				var pick: StringName = [&"attack", &"attack", &"guard", &"skill_q"][rng.randi_range(0, 3)]
				_tap(&"guard" if _hp_ratio() < 0.5 and rng.randf() < 0.6 else pick)
		"baekha":
			var me := hero as Baekha
			# 착검: 청명검을 뽑기 전, 검이 꽂히는 순간을 노려 날아든다
			if me.stuck.is_empty() or me.stuck[-1]["age"] > 0.1:
				once = true
			elif once and hero.q_ready() and hero.e_cooldown <= 0.0:
				once = false
				if rng.randf() < profile["skill"]:
					again_at = clock + maxf(rng.randfn(profile["react"] * 0.55, 0.05), 0.02)
			if again_at > 0.0 and clock >= again_at:
				again_at = -1.0
				if not me.stuck.is_empty():
					game.input.cursor_override = me.stuck[-1]["at"]
					_tap(&"skill_q")
		"louis":
			if hero.state == Hero.State.ATTACK and hero.attack_step == 3:
				if once:
					once = false
					release_at = clock + 0.25 + rng.randfn(0.0, profile["react"] * 0.25) if rng.randf() < profile["skill"] else -1.0
				if release_at > 0.0 and clock >= release_at:
					release_at = -1.0
					_hold(&"attack", false)
			else:
				once = true
		"robin":
			var me := hero as Robin
			if me.reload >= 0.0 and once:
				once = false
				if rng.randf() < profile["skill"]:
					again_at = clock + 0.64 * Robin.RELOAD + rng.randfn(0.0, profile["react"] * 0.3)
			elif me.reload < 0.0:
				once = true
				again_at = -1.0
			if again_at > 0.0 and clock >= again_at:
				again_at = -1.0
				_tap(&"attack")
		"florain":
			if hero.state == Hero.State.E_WINDUP:
				if once:
					once = false
					release_at = clock + (0.7 + rng.randfn(0.0, profile["react"] * 0.3) if rng.randf() < profile["skill"] else 0.05)
				_hold(&"skill_e", clock < release_at)
			else:
				_hold(&"skill_e", false)
				once = true


func _respond(from: Vector3, time: float) -> void:
	# 루벨리아: 맞기 직전에 정령과 자리를 바꾼다
	if game.hero.id == "rubelia" and game.hero.q_cooldown <= 0.0 and rng.randf() < profile["skill"] * 0.6:
		cross_at = clock + maxf(time - 0.22 + rng.randfn(0.0, profile["react"] * 0.3), 0.0)
		return
	super(from, time)


func _watch_attacks(p: Vector3) -> void:
	super(p)
	if cross_at > 0.0 and clock >= cross_at:
		cross_at = -1.0
		_tap(&"skill_q")
