class_name Lisha
extends Hero
## 리샤: 방패를 던지고 불러들이며 버틴다. 방패 자체는 scripts/shield.gd

var taunt_cooldown: float = 0.0


func sheet() -> String:
	return "lisha" if game.shield.in_hand() else "lisha_bare"


func e_color() -> Color:
	return Color(1.0, 0.6, 0.9, 0.55)


func away() -> bool:
	return not game.shield.in_hand()


func away_point() -> Vector3:
	return Vector3(game.shield.position.x, 0, game.shield.position.z)


func _reset_own() -> void:
	taunt_cooldown = 0.0


func ready_for_fight() -> void:
	taunt_cooldown = 0.0
	super()


func _ignores(action: StringName) -> bool:
	return super(action) or (action == &"skill_q" and away() and game.shield.age < Balance.LEAP_LOCK - Balance.EPS)


func _tick_timers(delta: float) -> void:
	taunt_cooldown = maxf(taunt_cooldown - delta, 0.0)
	super(delta)


func _fire_q() -> void:
	game.shield.throw_shield(facing)
	q_cooldown = _m("throw_cooldown", Balance.THROW_COOLDOWN)


func _again() -> void:
	_start_leap()


## 방패 돌진: 도착하거나 포드에 막히면 방패를 잡는다
func _start_leap() -> void:
	game.shield.anchored = true
	leap_to(game.shield.position, Balance.LEAP_DAMAGE)


func _landed(_blocker: Enemy) -> void:
	game.shield.catch_shield()


# 방패 불러들이기는 지금 동작을 끊지 않는 명령이다
func _guard_command() -> bool:
	if game.shield.in_hand():
		return false
	game.shield.recall()
	return true


func _can_guard(open: bool) -> bool:
	return super(open) if game.shield.in_hand() else game.shield.can_recall()


func _holds_guard() -> bool:
	return game.shield.in_hand() or not _guard_spent


func _guard_began() -> void:
	if taunt_cooldown <= Balance.EPS:
		taunt_cooldown = Balance.TAUNT_COOLDOWN
		game.taunt(_m("taunt_radius", Balance.TAUNT_RADIUS), Balance.TAUNT_TIME)


# --- E 무지개 결속 ---

func _undying() -> bool:
	return e_time > 0.0


func _fire_e() -> void:
	e_time = _m("e_duration", Balance.E_DURATION)


func _end_e() -> void:
	var reach := _m("e_radius", Balance.E_RADIUS)
	var damage := minf(Balance.E_BASE_DAMAGE + over * Balance.E_OVER_SCALE, Balance.E_MAX_DAMAGE)
	over = 0.0
	game.sfx.play("shock")
	game.feedback.shake(Balance.FEEDBACK["shock"]["shake"], Balance.FEEDBACK["shock"]["shake_time"])
	game.feedback.shockwave(position, reach)
	hitstop = Balance.FEEDBACK["shock"]["hitstop"]
	for enemy: Enemy in game.enemies.duplicate():
		if Shapes.flat_distance(position, enemy.position) <= reach + enemy.radius:
			if game.combat.apply(enemy, damage, "shock", position, self, ["e"]) == "hit" and enemy.tags.has("machine"):
				enemy.stun = Balance.E_STUN
	game.event("e_end", {"pos": position, "radius": reach})


# --- 화면 ---

func slots() -> Array[Dictionary]:
	var out := super()
	var gone := away()
	out[0]["name"] = "검격"
	out[1].merge({"name": "불러들이기", "icon": "recall", "left": 0.0, "bright": true} if gone else {"name": "막기"}, true)
	out[2].merge({"name": "방패로 돌진", "icon": "leap", "left": 0.0, "bright": true} if gone else {"name": "방패 던지기"}, true)
	out[3]["name"] = "무지개 결속"
	return out


func guide() -> Array[String]:
	return ["좌클릭  공격 (누르고 있으면 연속)", "우클릭  막기 / 방패 불러들이기", "Q  방패 던지기 / 방패로 돌진", "E  무지개 결속"]
