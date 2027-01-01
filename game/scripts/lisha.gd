class_name Lisha
extends Hero
## 리샤: 방패를 던지고 불러들이며 버틴다. 방패 자체는 scripts/shield.gd

## 저스트 가드: 막기를 누르고 이 시간 안에 막으면 성공이다. 누르는 순간부터 세고, 바로 떼어도 이 시간 동안은 방패를 들고 있다
const JUST := 0.35
## 맞기 이만큼 전에 금빛 고리가 조여 온다. 고리를 보고 눌러도 늦지 않게 JUST보다 조금 길다
const JUST_LEAD := 0.42
const JUST_OVER := 8.0
const JUST_STAGGER := 0.6
## 저스트 가드가 돌려주는 방패 게이지
const JUST_BACK := 25.0
const JUST_STOP := 0.11

var taunt_cooldown: float = 0.0
## 막기를 누른 뒤 흐른 시간. 한 번 누를 때 성공은 한 번이다
var guard_age: float = 9.0
var just: bool = false


func sheet() -> String:
	return "lisha" if game.shield.in_hand() else "lisha_bare"


func sheets() -> Array[String]:
	return ["lisha", "lisha_bare"]


func e_color() -> Color:
	return Color(1.0, 0.6, 0.9, 0.55)


func away() -> bool:
	return not game.shield.in_hand()


func away_point() -> Vector3:
	return Vector3(game.shield.position.x, 0, game.shield.position.z)


func _reset_own() -> void:
	taunt_cooldown = 0.0
	guard_age = 9.0
	just = false


func ready_for_fight() -> void:
	taunt_cooldown = 0.0
	super()


func _ignores(action: StringName) -> bool:
	return super(action) or (action == &"skill_q" and away() and game.shield.age < Balance.LEAP_LOCK - Balance.EPS)


func _tick_timers(delta: float) -> void:
	taunt_cooldown = maxf(taunt_cooldown - delta, 0.0)
	guard_age += delta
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


## 방패 돌진: 일곱 빛깔의 띠를 끌고 가 방패로 들이받는다
func _show_rush(from: Vector3, to: Vector3, width: float) -> void:
	game.feedback.ribbons(from, to, width)
	game.feedback.slash(to, Shapes.flat_dir(from, to, facing), 3, 2.0, 220.0, tone())
	game.feedback.puff(to, 1.4, Color(1.0, 0.85, 0.95))


# 방패 불러들이기는 지금 동작을 끊지 않는 명령이다
func _guard_command() -> bool:
	if game.shield.in_hand():
		return false
	game.shield.recall()
	return true


## 맞춰 막을 수 있는 시간. 유물이 늘려 준다
func _just(seconds: float) -> float:
	return timing(_m("counter_window", seconds))


## 신호를 보고 누르면 성공할 수 있을 때만 알린다
func parry_lead() -> float:
	var ready := game.shield.in_hand() and guard_ready(0.1) and not state in [State.GUARD_WINDUP, State.GUARD_HOLD, State.HURT, State.DASH, State.LEAP, State.E_WINDUP]
	return _just(JUST_LEAD) if ready else 0.0


## 저스트 가드가 되는 동안에는 방패를 드는 중에도, 어느 쪽에서 온 공격이든 막는다
func _fresh_guard() -> bool:
	return not just and guard_age <= _just(JUST) + Balance.EPS and state in [State.GUARD_WINDUP, State.GUARD_HOLD]


func is_blocking() -> bool:
	return super() or _fresh_guard()


func _covers(source: Vector3) -> bool:
	return super(source) or _fresh_guard()


func _guard_least() -> float:
	return 0.0 if just else _just(JUST)


func _can_guard(open: bool) -> bool:
	return super(open) if game.shield.in_hand() else game.shield.can_recall()


func _holds_guard() -> bool:
	return game.shield.in_hand() or not _guard_spent


func _guard_began() -> void:
	guard_age = 0.0
	just = false
	if taunt_cooldown <= Balance.EPS:
		taunt_cooldown = Balance.TAUNT_COOLDOWN
		game.taunt(_m("taunt_radius", Balance.TAUNT_RADIUS), Balance.TAUNT_TIME)


## 저스트 가드: 보호막을 더 얻고, 근접 공격한 적은 공격이 끊겨 비틀거린다. 보스와 방어구가 남은 적은 버틴다
func _blocked(hit: Combat.Hit) -> void:
	if just or guard_age > _just(JUST) + Balance.EPS:
		return
	just = true
	facing = Shapes.flat_dir(position, hit.source, facing)
	_gain_over(_m("just_over", JUST_OVER))
	perfect()
	say("저스트 가드!", Color(1.0, 0.9, 0.55))
	var foe := hit.attacker as Enemy
	if foe != null and not foe.dead and hit.tags.has("melee"):
		foe.hitstop = maxf(foe.hitstop, JUST_STOP)
		if not foe.immovable and foe.armor <= 0.0:
			foe.cancel_attack(JUST_STAGGER)
			foe.stagger = maxf(foe.stagger, JUST_STAGGER)
	hitstop = maxf(hitstop, JUST_STOP)


## 저스트 가드로 막은 것은 게이지를 쓰지 않고 오히려 조금 채운다
func _wear_of(hit: Combat.Hit) -> float:
	if just and guard_age <= _just(JUST) + 0.1:
		guard_gauge = minf(guard_gauge + JUST_BACK, guard_most())
		return 0.0
	return super(hit)


# --- E 무지개 결속 ---

func _undying() -> bool:
	return e_time > 0.0


func _fire_e() -> void:
	e_time = _m("e_duration", Balance.E_DURATION)


func _end_e() -> void:
	var reach := _m("e_radius", Balance.E_RADIUS)
	var damage := minf(Balance.E_BASE_DAMAGE + over * Balance.E_OVER_SCALE, Balance.E_MAX_DAMAGE)
	var had := over
	over = 0.0
	game.sfx.play("shock")
	game.feedback.shake(Balance.FEEDBACK["shock"]["shake"], Balance.FEEDBACK["shock"]["shake_time"])
	game.feedback.shockwave(position, reach)
	for i in 4:
		game.feedback.bloom("splash", position, reach * (0.5 + 0.14 * i), Color.from_hsv(0.02 + 0.22 * i, 0.65, 1.0), [], 0.55 + 0.05 * i)
	hitstop = Balance.FEEDBACK["shock"]["hitstop"]
	for enemy: Enemy in game.enemies.duplicate():
		if Shapes.flat_distance(position, enemy.position) <= reach + enemy.radius:
			if game.combat.apply(enemy, damage, "shock", position, self, ["e"]) == "hit" and enemy.tags.has("machine"):
				enemy.stun = Balance.E_STUN
	game.event("e_end", {"pos": position, "radius": reach, "over": had})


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
