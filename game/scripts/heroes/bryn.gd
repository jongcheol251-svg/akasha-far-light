class_name Bryn
extends Hero
## 브린: 계약자 한 명(혼자면 자신)을 정해, 그 둘레에 덩굴을 솟게 하고 열매의 힘을 준다. 막지 않고 받아친다.
## 낙인은 최대 3개. 얼마를 내고 무엇을 얻는지는 언제나 누르기 전에 보인다

const THORN_MAX := 5
const THORN_TIME := 6.0
## 가시는 저절로 아프지 않다. 그 적을 때릴 때마다 박힌 만큼 더 파고들고(DIG마다 한 번),
## 가득 찬 적을 세 번째 타격이나 덩굴, 열매로 때리면 가시꽃이 피어 둘레까지 찢고 가시는 사라진다
const THORN_DAMAGE := 0.8
const DIG := 0.25
const BLOOM := 3.5
const BLOOM_REACH := 2.6
const BLOOM_HOLD := 0.6
## 계약자를 고르는 거리(커서에서)와 덩굴이 솟는 넓이
const PICK := 3.0
const VINE := 4.4
const VINE_DAMAGE := 17.0
const VINE_HOLD := 0.6
## 덩굴에 맞은 적 하나마다 돌아오는 체력
const VINE_HEAL := 1.0
const VINE_AGAIN := 0.55
## 가시 계약을 맺은 뒤 이 시간 안에 우클릭을 다시 누르면 둘에게 보호막을 준다
const PLEDGE := 4.0
const WARD := 12.0
const WARD_WAIT := 9.0
const RIPOSTE := 14.0
const RIPOSTE_REACH := 2.8
const COST := 0.12
const BRAND_TIME := 18.0
## 열매를 고를 수 있는 시간
const CHOOSE := 4.0
## 부품이 낙인을 키우는 배율과, 동료에게 준 힘에서 자신에게 붙는 몫
const BETTER := 1.3
const FEE := 0.5
const BRANDS := ["might", "bark", "vigor"]
const NAMES := {"might": "힘", "bark": "견딤", "vigor": "활력"}
const GAINS := {"might": "피해 +18%", "bark": "받는 피해 -14%", "vigor": "공격 속도 +18%, 이동 속도 +14%"}
const TINTS := {"might": Color(1.0, 0.35, 0.4), "bark": Color(0.72, 0.74, 0.86), "vigor": Color(1.0, 0.8, 0.35)}
## 검은 덩굴과, 그 가시 끝의 핏빛
const INK := Color(0.13, 0.1, 0.15)
const THORN := Color(0.72, 0.12, 0.24)
## 덩굴의 이자: 대가를 낸 뒤 이 시간 안에 때리면 일부를 돌려받는다
const INTEREST := 1.5
const INTEREST_BACK := 0.45

## 새겨진 낙인: {id, left}
var brands: Array[Dictionary] = []
var picked: String = "might"
var paid: float = 0.0
var interest_time: float = 0.0
var out_time: float = 0.0
## 계약자의 자리 번호. -1이면 자신
var pact: int = -1
var pledge: float = 0.0
var ward_wait: float = 0.0
var _bound: Hero = null
## 한 번 더 솟을 덩굴 {left}
var _echo: Array[Dictionary] = []
## 마지막으로 덩굴이 솟은 자리
var _vine_at: Vector3 = Vector3.ZERO
var _sickle: VineChain = null
var _cord: VineChain = null
var _cord_time: float = 0.0
var _mark: MeshInstance3D


func color() -> Color:
	return Color(0.36, 0.14, 0.48)


func e_color() -> Color:
	return Color(TINTS[picked], 0.5)


func _reset_own() -> void:
	paid = 0.0
	interest_time = 0.0
	out_time = 0.0
	pledge = 0.0
	ward_wait = 0.0
	_echo.clear()
	_cord_time = 0.0


func reset() -> void:
	super()
	brands.clear()
	_apply_brands()


func _carry() -> Array[StringName]:
	return [&"brands", &"pact"]


func enter(at: Vector3) -> void:
	super(at)
	_apply_brands()


# --- 좌클릭: 덩굴 낫 ---

func attacks() -> Array:
	return [
		{"windup": 0.11, "active": 0.09, "recovery": 0.12, "damage": 14.0, "range": 3.3, "angle": 130.0, "step": 0.25, "kind": "slash"},
		{"windup": 0.11, "active": 0.09, "recovery": 0.12, "damage": 14.0, "range": 3.3, "angle": 130.0, "step": 0.25, "kind": "slash"},
		{"windup": 0.18, "active": 0.11, "recovery": 0.22, "damage": 28.0, "range": 3.7, "angle": 170.0, "step": 0.4, "kind": "heavy"},
	]


func landed_hit(hit: Combat.Hit, enemy: Enemy, dealt: float) -> void:
	if hit.tags.has("status") or hit.tags.has("effect") or dealt <= 0.0:
		return
	var mark: Dictionary = enemy.marks.get("thorn", {})
	if not enemy.dead and not mark.is_empty():
		if mark["count"] >= _full() and (hit.tags.has("step3") or hit.tags.has("q") or hit.tags.has("e")):
			_flower(enemy)
		elif mark["beat"] <= 0.0:
			mark["beat"] = DIG
			game.combat.apply(enemy, _m("thorn_damage", THORN_DAMAGE) * mark["count"], "effect", enemy.position, null, ["status", "effect"])
	if not enemy.dead and (hit.tags.has("attack") or hit.tags.has("q")):
		plant(enemy, 2 if hit.tags.has("step3") else 1)
	if interest_time > 0.0 and paid > 0.0:
		interest_time = 0.0
		var back := paid * _m("interest_back", INTEREST_BACK)
		paid = 0.0
		hp = minf(hp + back, max_hp())
		perfect()
	if enemy.dead and has("bryn_harvest") and thorns_of(enemy) > 0:
		hp = minf(hp + 1.5, max_hp())


func plant(enemy: Enemy, amount: int) -> void:
	var mark: Dictionary = enemy.marks.get_or_add("thorn", {"count": 0, "time": 0.0, "beat": 0.0})
	mark["count"] = mini(mark["count"] + amount, _full())
	mark["time"] = _m("thorn_time", THORN_TIME)


func _full() -> int:
	return int(_m("thorn_max", THORN_MAX))


## 가시꽃: 박힌 가시가 한꺼번에 피어 둘레의 적까지 찢고, 옆의 적에게 가시를 하나씩 옮긴다
func _flower(enemy: Enemy) -> void:
	var count := thorns_of(enemy)
	enemy.marks.erase("thorn")
	var at := enemy.position
	game.feedback.bloom("thorns", at, BLOOM_REACH, INK, [], 0.7)
	game.feedback.bloom("petals", at, BLOOM_REACH, THORN, [], 0.8)
	game.sfx.play("break")
	if not enemy.is_boss and not enemy.immovable and enemy.armor <= 0.0:
		enemy.stun = maxf(enemy.stun, BLOOM_HOLD)
		enemy.cancel_attack(0.6)
	for foe in foes_in(at, BLOOM_REACH):
		game.combat.apply(foe, _m("thorn_damage", THORN_DAMAGE) * BLOOM * count, "effect", at, null, ["status", "effect"])
		if foe != enemy and not foe.dead:
			plant(foe, 1)


func thorns_of(enemy: Enemy) -> int:
	return enemy.marks.get("thorn", {}).get("count", 0)


# --- 계약자 ---

## 열매와 덩굴, 보호막을 받는 사람. 동료가 쓰러지거나 떠나면 자신으로 돌아온다
func contractor() -> Hero:
	if pact >= 0 and pact < game.seats.size():
		var who: Seat = game.seats[pact]
		if who.hero != null and not who.hero.dead and not who.away:
			return who.hero
	return self


## 커서가 가리키는 사람을 계약자로 삼는다. 아무도 가리키지 않으면 그대로 둔다
func _choose() -> void:
	var best: Seat = null
	for who: Seat in game.standing():
		var gap := Shapes.flat_distance(game.input.point, who.hero.position)
		if gap <= PICK and (best == null or gap < Shapes.flat_distance(game.input.point, best.hero.position)):
			best = who
	if best == null:
		return
	pact = -1 if best.hero == self else best.index
	if contractor() != _bound:
		_apply_brands()
		if contractor() != self:
			_cord_time = 0.6
			contractor().say("브린과 계약", THORN.lightened(0.45), 20)


func _build() -> void:
	super()
	_mark = Shapes.sector(0.85, 360.0, Color(THORN, 0.75), 0.68)
	_mark.top_level = true
	add_child(_mark)


# --- 우클릭: 가시 계약 ---

func _guard_began() -> void:
	super()
	_choose()
	pledge = PLEDGE


## 이어서 누르는 우클릭이 보호막인가
func ward_ready() -> bool:
	return pledge > 0.0 and ward_wait <= 0.0


func _can_guard(open: bool) -> bool:
	if ward_ready() and (open or state in [State.ATTACK, State.GUARD_RECOVER]):
		return true
	return super(open)


func _guard_command() -> bool:
	if not ward_ready():
		return false
	_choose()
	pledge = 0.0
	ward_wait = _m("guard_cooldown", WARD_WAIT)
	game.sfx.play("bell")
	var mate := contractor()
	var amount := WARD * _m("brand_power", 1.0)
	_ward(self, amount)
	if mate != self:
		_ward(mate, amount)
		_cord_time = 0.6
	return true


## 보호막은 받는 사람의 차례에서 준다. 그 사람의 유물이 듣게 하기 위해서다
func _ward(who: Hero, amount: float) -> void:
	var was := game.seat
	game.take(game.seat_of(who))
	who.gain_over(amount)
	game.take(was)
	game.feedback.bloom("thorns", who.position, 1.5, INK, [], 0.6)
	game.feedback.bloom("petals", who.position, 1.5, Color(0.72, 0.74, 0.86), [], 0.6)


## 덩굴이 온몸을 감싸므로 어느 쪽에서 온 공격이든 받아친다
func guard_angle() -> float:
	return 360.0


func _blocked(hit: Combat.Hit) -> void:
	game.feedback.bloom("thorns", position, RIPOSTE_REACH, INK, [], 0.62)
	for enemy in blast(position, RIPOSTE_REACH, _m("counter_damage", RIPOSTE), "slash", ["magic"]):
		plant(enemy, 1)
	var foe := hit.attacker as Enemy
	if foe != null and not foe.dead:
		plant(foe, 2)
		game.feedback.along("vines", position, foe.position, 0.5, INK)
		game.feedback.spark(foe.position + Vector3(0, 0.8, 0), THORN)
		game.combat.apply(foe, hit.amount * _m("thorn_reflect", 0.6), "effect", position, null, ["effect", "magic", "reflect"])
	if has("bryn_wall"):
		for enemy in foes_in(position, 3.2):
			plant(enemy, 1)
			enemy.push(Shapes.flat_dir(position, enemy.position, facing), 1.6 if not enemy.immovable else 0.0)


# --- Q: 가시 화원. 계약자의 둘레에 덩굴이 솟는다 ---

func _fire_q() -> void:
	q_cooldown = _m("throw_cooldown", 6.0)
	game.sfx.play("throw")
	game.event("throw", {"pos": position, "dir": facing})
	out_time = _m("hover_time", 3.0)
	_vines(1.0)
	if has("bryn_many"):
		_echo.append({"left": VINE_AGAIN})


func _vines(power: float) -> void:
	var at := contractor().position
	var reach := _m("throw_range", VINE)
	_vine_at = at
	if contractor() != self:
		_cord_time = 0.5
	game.feedback.bloom("thorns", at, reach, INK, [], 0.75)
	game.feedback.bloom("thorns", at, reach * 0.55, INK.lightened(0.12), [], 0.6)
	game.feedback.bloom("petals", at, reach, THORN, [], 0.7)
	game.sfx.play("break")
	var pull := has("bryn_bloom")
	var struck := blast(at, reach, (VINE_DAMAGE + (10.0 if pull else 0.0)) * power, "slash", ["q", "throw"])
	if struck.is_empty():
		return
	for enemy in struck:
		if enemy.dead or enemy.is_boss or enemy.immovable or enemy.armor > 0.0:
			continue
		enemy.cancel_attack(0.6)
		enemy.stun = maxf(enemy.stun, VINE_HOLD)
		if pull:
			var gap := Shapes.flat_distance(enemy.position, at) - enemy.radius - 1.1
			if gap > 0.0:
				enemy.push(Shapes.flat_dir(enemy.position, at, facing), gap)
	heal(_m("vine_heal", VINE_HEAL) * struck.size() * power)
	game.event("catch", {"pos": at})


func swing_sound() -> String:
	return "swing_chain_big" if attack_step == 3 else "swing_chain"


func _show_swing(data: Dictionary) -> void:
	var pace := _swing_pace()
	game.feedback.slash(position, facing, attack_step, _m("attack_range", data["range"]), _m("attack_angle", data["angle"]), tone(), (0.2 if attack_step < 3 else 0.27) / pace)
	# 사슬 낫: 팽팽한 사슬에 매달린 날이 판정 구간 동안 둘레를 베고, 딱 멈췄다가 손으로 돌아온다
	if Voxel.ready():
		if _sickle == null:
			_sickle = VineChain.new()
			add_child(_sickle)
		_sickle.swing(self, _m("attack_range", data["range"]), _m("attack_angle", data["angle"]), attack_step, data["active"] / pace)
	if attack_step == 3:
		game.feedback.bloom("thorns", position + facing * 2.4, 1.5, INK, [], 0.55)


func is_out() -> bool:
	return out_time > 0.0


func away_point() -> Vector3:
	return _vine_at


# --- E: 금단의 열매 ---

func e_windup() -> float:
	return 0.2


## E를 누르면 고를 것 셋이 나온다. 좌클릭 힘, 우클릭 견딤, Q 활력, 한 번 더 E면 지난번 열매.
## 고르는 동안에도 걸을 수 있다. 대쉬하거나 CHOOSE초가 지나면 값을 치르지 않고 접는다
func _wind_e(input: PlayerInput) -> void:
	for pair: Array in [[&"attack", "might"], [&"guard", "bark"], [&"skill_q", "vigor"]]:
		if input.was_pressed(pair[0]):
			picked = pair[1]
			buffer = &""
			_eat()
			return
	if input.was_pressed(&"skill_e") and state_time > 0.05:
		buffer = &""
		_eat()
	elif state_time > CHOOSE or input.was_pressed(&"dash") and dash.cooldown <= Balance.EPS:
		_enter(State.FREE)


## 고르며 걷는 동안에는 걷는 모습으로 보인다
func pose() -> Array:
	return [] if state == State.E_WINDUP and state_time > 0.35 else super()


func _pace_of() -> float:
	return _m("move_speed", Balance.MOVE_SPEED) if state == State.E_WINDUP else super()


## 고르는 동안에도 처음 잠깐만 맞지 않는다
func receive(hit: Combat.Hit) -> Dictionary:
	if state == State.E_WINDUP and state_time > 0.35:
		state = State.FREE
		var out := super(hit)
		if state == State.FREE:
			state = State.E_WINDUP
		return out
	return super(hit)


func cost() -> float:
	return maxf(hp * _m("fruit_cost", COST), 1.0)


func e_area() -> bool:
	return false


func e_over() -> float:
	return 0.0


func _eat() -> void:
	_enter(State.FREE)
	_guard_spent = true
	paid = minf(cost(), hp - 1.0)
	hp -= paid
	interest_time = timing(INTEREST)
	var most := int(_m("brand_max", 3))
	brands.append({"id": picked, "left": _m("e_duration", BRAND_TIME)})
	# 가장 오래된 낙인이 밀려난다
	while brands.size() > most:
		brands.pop_front()
	for brand in brands:
		brand["left"] = maxf(brand["left"], _m("e_duration", BRAND_TIME) * 0.6)
	_apply_brands()
	game.event("e_start", {"pos": position})
	game.sfx.play("bell")
	say("%s의 열매! %s" % [NAMES[picked], GAINS[picked]], (TINTS[picked] as Color).lightened(0.3), 22)
	# 고른 낙인의 빛깔이 계약자에게서 피어오른다
	var mate := contractor()
	if mate != self:
		mate.say("%s의 낙인! %s" % [NAMES[picked], GAINS[picked]], (TINTS[picked] as Color).lightened(0.3), 22)
		_cord_time = 0.6
	Plume.scatter(game, mate.position + Vector3(0, 0.6, 0), 14, 0.6, TINTS[picked], 5.0, 0.13)
	Plume.scatter(game, position + Vector3(0, 0.6, 0), 10, 0.7, INK, 3.0, 0.16)
	game.feedback.bloom("swirl", mate.position, 1.8, TINTS[picked], [2.4], 0.6)
	_spend_e(0.0)


## 열매는 다른 모험가의 E보다 자주 먹는다
func _spend_e(reach: float) -> void:
	super(reach)
	e_cooldown *= 0.3


## 낙인을 지금의 계약자에게 옮겨 붙인다. '무르익은 열매'는 자신에게, '우대 조건'은 동료에게 준 힘을 키우고
## '중개 수수료'는 동료에게 준 힘(키운 것까지)의 절반을 자신에게도 붙인다
func _apply_brands() -> void:
	var title := "bryn_brands%d" % game.seat_of(self).index
	for who: Seat in game.seats:
		who.mods.detach("temp", title)
	_bound = contractor()
	if brands.is_empty():
		return
	var power := BETTER if has("bryn_ripe" if _bound == self else "bryn_favor") else 1.0
	_brand(_bound, title, power)
	if _bound != self and has("bryn_fee"):
		_brand(self, title, power * FEE)


func _brand(who: Hero, title: String, power: float) -> void:
	var count := {"might": 0, "bark": 0, "vigor": 0}
	var last := 0.0
	for brand in brands:
		count[brand["id"]] += 1
		last = maxf(last, brand["left"])
	var more := _m("brand_power", 1.0) * power
	var stats: Array = []
	if count["might"] > 0:
		stats.append({"stat": "damage", "add": 0.18 * count["might"] * more})
	if count["bark"] > 0:
		stats.append({"stat": "damage_taken", "mul": pow(1.0 - 0.14 * minf(more, 1.6), count["bark"])})
	if count["vigor"] > 0:
		stats.append({"stat": "attack_speed", "add": 0.18 * count["vigor"] * more})
		stats.append({"stat": "move_speed", "add": 0.14 * count["vigor"] * more})
	# 브린이 쓰러져도 남은 시간이 지나면 저절로 사라진다
	game.seat_of(who).mods.attach_data("temp", title, {"name": "", "stats": stats, "time": last + 0.5})


func _tick_own(delta: float) -> void:
	interest_time = maxf(interest_time - delta, 0.0)
	out_time = maxf(out_time - delta, 0.0)
	pledge = maxf(pledge - delta, 0.0)
	ward_wait = maxf(ward_wait - delta, 0.0)
	if contractor() != _bound:
		_apply_brands()
	if game.phase != Game.Phase.FIGHT:
		return
	for item: Dictionary in _echo.duplicate():
		item["left"] -= delta
		if item["left"] <= 0.0:
			_echo.erase(item)
			_vines(0.6)
	var before := brands.size()
	for brand: Dictionary in brands.duplicate():
		brand["left"] -= delta
		if brand["left"] <= 0.0:
			brands.erase(brand)
	if brands.size() != before:
		_apply_brands()


func _tick_props(delta: float) -> void:
	for enemy: Enemy in game.enemies.duplicate():
		if not enemy.marks.has("thorn") or enemy.dead:
			continue
		var mark: Dictionary = enemy.marks["thorn"]
		mark["time"] -= delta
		mark["beat"] = maxf(mark["beat"] - delta, 0.0)
		if mark["time"] <= 0.0:
			enemy.marks.erase("thorn")
	_cord_time = maxf(_cord_time - delta, 0.0)
	var mate := contractor()
	_mark.visible = mate != self and not dead
	_mark.global_position = Vector3(mate.position.x, 0.04, mate.position.z)
	if not Voxel.ready():
		return
	var tied := _cord_time > 0.0 and mate != self
	if tied and _cord == null:
		_cord = VineChain.new()
		add_child(_cord)
	if _cord != null:
		_cord.visible = tied
		if tied:
			_cord.reach(position + Vector3(0, 0.95, 0), Vector3(mate.position.x, 0.9, mate.position.z))


# --- 화면 ---

func mark_of(enemy: Enemy) -> String:
	var count := thorns_of(enemy)
	return "" if count <= 0 else ("가시꽃!" if count >= _full() else "가시 %d" % count)


func slots() -> Array[Dictionary]:
	var out := super()
	out[0]["name"] = "덩굴 낫"
	out[1].merge({"name": "보호막" if ward_ready() else "가시 계약", "sub": "다시 누르기" if ward_ready() else ""}, true)
	if ward_ready():
		out[1]["left"] = 0.0
	out[2]["name"] = "가시 화원"
	out[3].merge({"name": "금단의 열매", "full": _m("e_cooldown", Balance.E_COOLDOWN) * 0.3, "sub": "체력 -%d" % ceili(cost())}, true)
	return out


## 발밑의 낙인 세 칸
func near() -> Array[Dictionary]:
	if brands.is_empty() or state == State.E_WINDUP:
		return []
	return [{"pips": int(_m("brand_max", 3)), "value": float(brands.size()), "tints": brands.map(func(b: Dictionary) -> Color: return TINTS[b["id"]])}]


## 열매를 고르는 동안
func choices() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if state == State.E_WINDUP:
		for pair: Array in [["attack", "might"], ["guard", "bark"], ["skill_q", "vigor"]]:
			out.append({"action": pair[0], "name": NAMES[pair[1]], "note": GAINS[pair[1]], "color": TINTS[pair[1]], "on": picked == pair[1]})
	return out


func gauge() -> Dictionary:
	var pips: Array = []
	var titles: PackedStringArray = []
	for brand in brands:
		pips.append(TINTS[brand["id"]])
		titles.append("%s %d초" % [NAMES[brand["id"]], ceili(brand["left"])])
	var note := "  ".join(titles) if not titles.is_empty() else "낙인 없음"
	if state == State.E_WINDUP:
		note = "좌클릭 힘 · 우클릭 견딤 · Q 활력 · E %s" % NAMES[picked]
	elif interest_time > 0.0:
		note = "지금 때리면 체력 %d 회복" % ceili(paid * _m("interest_back", INTEREST_BACK))
	return {"value": float(brands.size()), "max": _m("brand_max", 3), "color": TINTS[picked], "text": note, "pips": true, "tints": pips}


func guide() -> Array[String]:
	return ["좌클릭  덩굴 낫 (가시를 심습니다)", "우클릭  가시 계약 (공격을 받아치고, 커서 가까이의 동료를 계약자로 삼습니다. 다시 누르면 보호막)", "Q  가시 화원 (계약자의 주변에 덩굴이 솟고, 맞은 적만큼 회복합니다)",
		"E  금단의 열매 (계약자를 강하게 합니다): 누른 뒤 좌클릭 힘 / 우클릭 견딤 / Q 활력 / E 지난번 열매"]
