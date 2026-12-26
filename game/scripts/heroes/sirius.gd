class_name Sirius
extends Hero
## 시리우스: 때릴 때마다 외상을 달아 두고, 붙잡아 던지고, 전액 회수로 한꺼번에 받아 낸다. 막지 않고 받아친다.
## 외상은 유물의 '채무'와 다른 것이다. 외상에는 이자가 붙고, 받으러 갈 때까지 터지지 않는다

const DEBT_RATE := 0.45
const DEBT_MAX := 130.0
## 1초마다 붙는 이자
const INTEREST := 0.05
## 막을 수 없는 공격을 받아쳤을 때 그래도 입는 피해의 비율
const ENDURE := 0.5
const PUNCH := 16.0
const RUSH := 6.5
const TOSS := 7.0
const TOSS_SPEED := 20.0
const E_RADIUS := 8.5
const E_BASE := 26.0
const REPAIR := 2.5
## 즉시 청구: 받아친 뒤 이 시간 안에 좌클릭
const CLAIM := 0.55

var claim_time: float = 0.0
var claim_amount: float = 0.0
var claim_from: Enemy = null
var out_time: float = 0.0
var _claiming: bool = false
var _grabbed: Enemy = null
## 던져진 적: {enemy, dir, left, hit}
var _tossed: Array[Dictionary] = []


func color() -> Color:
	return Color(0.3, 0.33, 0.45)


func e_color() -> Color:
	return Color(1.0, 0.72, 0.2, 0.55)


func immune() -> Array[String]:
	return ["venom", "hangover", "weak"]


## 음식과 약은 기계 몸에 잘 듣지 않는다
func heal(amount: float) -> void:
	super(amount * _m("machine_heal", 0.65))


## 수리 부품은 그대로 든다
func repair(amount: float) -> void:
	var before := hp
	hp = clampf(hp + _m("repair", amount), 0.0, max_hp())
	_glow_heal(hp - before)


func _reset_own() -> void:
	claim_time = 0.0
	claim_from = null
	out_time = 0.0
	_claiming = false
	_grabbed = null
	_tossed.clear()


# --- 좌클릭: 독촉 ---

func attacks() -> Array:
	return [
		{"windup": 0.06, "active": 0.07, "recovery": 0.08, "damage": 10.0, "range": 1.9, "angle": 110.0, "step": 0.35, "kind": "slash"},
		{"windup": 0.06, "active": 0.07, "recovery": 0.08, "damage": 10.0, "range": 1.9, "angle": 110.0, "step": 0.35, "kind": "slash"},
		{"windup": 0.15, "active": 0.09, "recovery": 0.19, "damage": 25.0, "range": 2.3, "angle": 140.0, "step": 0.7, "kind": "heavy"},
	]


func first_step() -> int:
	return 3 if claim_time > 0.0 else super()


func _start(action: StringName) -> void:
	if action == &"attack" and claim_time > 0.0:
		_claiming = true
		if is_instance_valid(claim_from) and not claim_from.dead:
			game.input.cursor = claim_from.position
	super(action)


func _strike_began(data: Dictionary) -> void:
	super(data)
	if not _claiming:
		return
	_claiming = false
	claim_time = 0.0
	perfect()
	var target: Enemy = claim_from if is_instance_valid(claim_from) and not claim_from.dead else nearest_foe(position, 5.0)
	if target != null:
		add_debt(target, maxf(claim_amount, 10.0) * _m("claim_rate", 2.0))


func landed_hit(hit: Combat.Hit, enemy: Enemy, dealt: float) -> void:
	if hit.tags.has("status") or hit.tags.has("e") or dealt <= 0.0:
		return
	var rate := _m("debt_rate", DEBT_RATE)
	if hit.tags.has("effect"):
		rate *= 0.4
	if not enemy.dead:
		add_debt(enemy, dealt * rate)
	elif has("sirius_heir") and debt_of(enemy) > 0.0:
		# 못 받은 외상은 옆 사람에게 넘어간다
		var heir := nearest_foe(enemy.position, 6.0, [enemy])
		if heir != null:
			add_debt(heir, debt_of(enemy))
			game.feedback.line(enemy.position, heir.position, Color(1.0, 0.8, 0.3), "cord")


func add_debt(enemy: Enemy, amount: float) -> void:
	var mark: Dictionary = enemy.marks.get_or_add("bill", {"sum": 0.0})
	mark["sum"] = minf(mark["sum"] + amount, _m("debt_cap", DEBT_MAX))


func debt_of(enemy: Enemy) -> float:
	return enemy.marks.get("bill", {}).get("sum", 0.0)


# --- 우클릭: 받아치기 ---

func guard_speed() -> float:
	return 2.8


## 막을 수 없는 공격도 받아치지만, 절반은 맞는다
func _stops(_hit: Combat.Hit) -> bool:
	return true


func _block(hit: Combat.Hit) -> Dictionary:
	if not hit.tags.has("unblockable"):
		return super(hit)
	var lost := hit.amount * ENDURE
	var absorbed := minf(over, lost)
	over -= absorbed
	hp = maxf(hp - (lost - absorbed), 0.0)
	game.stats["taken"] += lost
	_check_death()
	return {"result": "blocked", "dealt": lost}


func _blocked(hit: Combat.Hit) -> void:
	claim_time = timing(CLAIM)
	claim_amount = hit.amount
	claim_from = hit.attacker as Enemy
	var wide := has("sirius_fine")
	var reach := 3.8 if wide else 2.6
	game.feedback.thrust(position, facing, 2.6, 1.6, tone())
	game.feedback.bloom("splash", position, reach, Color(1.0, 0.8, 0.3))
	blast(position, reach, _m("punch", PUNCH) + (12.0 if wide else 0.0), "heavy", ["magic"])
	if claim_from != null and not claim_from.dead:
		add_debt(claim_from, hit.amount)
	if has("sirius_plate"):
		set_boon("sirius_plate", [{"stat": "damage_taken", "mul": 0.7}], 4.0)


# --- Q: 방문 수금 ---

func _fire_q() -> void:
	q_cooldown = _m("throw_cooldown", 5.5)
	_grabbed = null
	game.sfx.play("swish")
	game.event("throw", {"pos": position, "dir": facing})
	leap_to(position + facing * _m("throw_range", RUSH), 14.0, 22.0)


func _grazed(enemy: Enemy) -> void:
	if _grabbed != null or enemy.dead:
		return
	if enemy.immovable or enemy.armor > 0.0 or enemy.is_boss:
		# 붙잡을 수 없으면 그 자리에서 후려친다
		add_debt(enemy, 22.0)
		if state == State.LEAP:
			game.combat.apply(enemy, _m("slam_hit", 20.0), "heavy", position, self, ["q", "slam"])
			leap_target = position
		return
	_grabbed = enemy
	enemy.cancel_attack(0.6)
	leap_target = position


func _landed(_blocker: Enemy) -> void:
	out_time = _m("hover_time", 3.0)
	if _grabbed == null or not is_instance_valid(_grabbed) or _grabbed.dead:
		_grabbed = null
		return
	_face_cursor()
	_grabbed.stun = maxf(_grabbed.stun, 0.9)
	_tossed.append({"enemy": _grabbed, "dir": facing, "left": _m("toss_range", TOSS), "hit": [_grabbed]})
	game.sfx.play("throw")
	_grabbed = null


func is_out() -> bool:
	return out_time > 0.0


func away_point() -> Vector3:
	return _tossed[0]["enemy"].position if not _tossed.is_empty() and is_instance_valid(_tossed[0]["enemy"]) else position


func _tick_tossed(delta: float) -> void:
	for item: Dictionary in _tossed.duplicate():
		var enemy: Variant = item["enemy"]
		if not is_instance_valid(enemy) or enemy.dead:
			_tossed.erase(item)
			continue
		var step := minf(TOSS_SPEED * delta, item["left"])
		var want: Vector3 = enemy.position + item["dir"] * step
		var got := Shapes.clamp_room(want, enemy.radius)
		var wall := Shapes.flat_distance(want, got) > 0.03
		enemy.position = got
		item["left"] -= step
		for other: Enemy in foes_in(got, enemy.radius + 0.4):
			if item["hit"].has(other):
				continue
			item["hit"].append(other)
			game.combat.apply(other, _m("toss_damage", 26.0), "heavy", got - item["dir"], self, ["q", "throw"])
			if has("sirius_group") and not other.dead:
				other.stun = maxf(other.stun, 1.0)
		if wall or item["left"] <= Balance.EPS:
			_tossed.erase(item)
			game.combat.apply(enemy, _m("toss_damage", 26.0) * (1.6 if wall else 1.0), "heavy", got - item["dir"], self, ["q", "throw"])
			game.event("catch", {"pos": got})
			if has("sirius_crash"):
				blast(got, 3.0, 24.0, "shock", ["q", "throw"])


# --- E: 전액 회수 ---

func e_over() -> float:
	return 14.0


func _fire_e() -> void:
	var reach := _m("e_radius", E_RADIUS)
	game.sfx.play("shock")
	game.feedback.shockwave(position, reach, tone())
	# 전액 회수: 외상이 금화가 되어 쏟아진다
	game.feedback.bloom("petals", position, reach, Color(1.0, 0.82, 0.25), [], 0.7)
	game.feedback.shake(0.35, 0.35)
	var paid := 0
	for enemy in foes_in(position, reach):
		var owed := debt_of(enemy)
		game.feedback.line(enemy.position, position, Color(1.0, 0.82, 0.3), "cord")
		game.feedback.fall(enemy.position, Color(1.0, 0.85, 0.35))
		game.combat.apply(enemy, E_BASE + owed * _m("collect", 1.0), "shock", position, self, ["e"])
		if enemy.dead:
			paid += 1
		else:
			enemy.marks.get_or_add("bill", {"sum": 0.0})["sum"] = owed * _m("collect_keep", 0.0)
	if paid > 0:
		repair(REPAIR * paid)
		game.sfx.play("catch")
	hitstop = 0.1
	_spend_e(reach)
	if has("sirius_early"):
		e_cooldown = maxf(e_cooldown - 1.5 * paid, 1.0)


func _tick_own(delta: float) -> void:
	claim_time = maxf(claim_time - delta, 0.0)
	out_time = maxf(out_time - delta, 0.0)


func _tick_props(delta: float) -> void:
	_tick_tossed(delta)
	for enemy: Enemy in game.enemies:
		if enemy.marks.has("bill"):
			enemy.marks["bill"]["sum"] = minf(enemy.marks["bill"]["sum"] * (1.0 + _m("interest", INTEREST) * delta), _m("debt_cap", DEBT_MAX))


# --- 화면 ---

func mark_of(enemy: Enemy) -> String:
	var owed := debt_of(enemy)
	return "외상 %d" % roundi(owed) if owed >= 1.0 else ""


func slots() -> Array[Dictionary]:
	var out := super()
	out[0].merge({"name": "독촉", "bright": claim_time > 0.0}, true)
	out[1]["name"] = "받아치기"
	out[2]["name"] = "방문 수금"
	out[3]["name"] = "전액 회수"
	return out


func gauge() -> Dictionary:
	var total := 0.0
	for enemy: Enemy in game.enemies:
		if Shapes.flat_distance(position, enemy.position) <= _m("e_radius", E_RADIUS) + enemy.radius:
			total += debt_of(enemy)
	return {"value": minf(total, 300.0), "max": 300.0, "color": Color(1.0, 0.78, 0.3), "text": "지금 회수하면  %d" % roundi(total)}


func guide() -> Array[String]:
	return ["좌클릭  독촉 (때릴수록 외상이 쌓입니다)", "우클릭  받아치기 (금빛 고리가 조여 올 때 누르면 공격을 흘리고 되받아칩니다)", "Q  달려가 붙잡아 던지기", "E  전액 회수 (쌓인 외상만큼 피해)"]
