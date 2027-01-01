class_name Cheshire
extends Hero
## 체셔: 카드 세 장을 부채꼴로 던진다. 덱은 54장. 우클릭으로 덱을 새로 섞으면 문양 하나가 켜지고, 그 덱이 끝날 때까지 카드가 달라진다.
## Q는 분신을 남기고 숨고, E는 방금 쓴 우클릭이나 Q를 한 번 더 흉내 낸다(대쉬는 흉내 내지 않는다). 대쉬는 순간이동이고 있던 자리에 카드가 터진다

const DECK := 54
const RANGE := 11.0
const SPREAD := 9.0
## 문양: 스페이드(빠르고 꿰뚫음), 클로버(쫓아감), 하트(터짐), 다이아몬드(빠르고 튕김)
const SUITS := ["spade", "clover", "heart", "diamond"]
const SIGNS := {"": "", "spade": "♠", "clover": "♣", "heart": "♥", "diamond": "♦"}
const TITLES := {"": "문양 없음", "spade": "♠ 스페이드", "clover": "♣ 클로버", "heart": "♥ 하트", "diamond": "♦ 다이아몬드"}
const TINTS := {"": Color(0.55, 0.7, 1.0), "spade": Color(0.35, 0.5, 1.0), "clover": Color(0.4, 0.95, 0.55), "heart": Color(1.0, 0.36, 0.45), "diamond": Color(1.0, 0.7, 0.3)}
## 하트의 폭발과 다이아몬드의 튕김
const HEART_RADIUS := 1.7
const HEART_DAMAGE := 5.0
const BOUNCE_REACH := 6.5
## 덱을 다 쓰면 이만큼 걸려 저절로 섞인다. 이때는 문양이 켜지지 않는다
const SLOW_SHUFFLE := 1.5
## 승부수: 남은 카드가 이만큼 아래일 때 섞으면 다음 던지기 여섯 번이 강해진다
const LAST := 12
const ALL_IN := 6
const ALL_IN_POWER := 1.4
## 숨는 시간, 분신이 던지는 간격, 분신이 터지는 넓이와 피해
const HIDE := 4.0
const TWIN_BEAT := 0.42
## 장비 형태 '두 얼굴': 분신이 스스로 던지지 않고 체셔의 좌클릭을 따라 던진다. 던진 뒤 몸짓을 보여 주는 시간
const ECHO_POSE := 0.2
const TWIN_RADIUS := 3.4
const TWIN_BLAST := 34.0
const AMBUSH := 1.8
const DASH_BLAST := 2.6
## 흉내: 기술을 쓴 뒤 이만큼 지나면 다시 카드로 돌아간다
const MIMIC_TIME := 7.0
const MIMICS := {"card": "카드 뿌리기", "guard": "카드 회오리", "q": "분신"}

var cards: int = DECK
var suit: String = ""
var all_in: int = 0
var last: String = "card"
var last_left: float = 0.0
## 분신들: {at, left, beat, facing, suit, node}
var twins: Array[Dictionary] = []
var _shuffle: float = 0.0
var _orbit: float = 0.0


func color() -> Color:
	return Color(0.12, 0.12, 0.17)


func e_color() -> Color:
	return Color(0.4, 0.6, 1.0, 0.45)


func tone() -> Color:
	return TINTS[suit]


func setup(owner_game: Game) -> void:
	super(owner_game)
	dash.blink = true


func _reset_own() -> void:
	for twin in twins:
		(twin["node"] as Node).queue_free()
	twins.clear()
	cards = deck()
	suit = ""
	all_in = 0
	last = "card"
	last_left = 0.0
	_shuffle = 0.0


func ready_for_fight() -> void:
	super()
	cards = deck()


func _carry() -> Array[StringName]:
	return [&"suit"]


func deck() -> int:
	return int(_m("deck", DECK))


# --- 좌클릭: 카드 세 장 ---

func attacks() -> Array:
	return [{"windup": 0.05, "active": 0.03, "recovery": 0.2, "damage": 7.0, "range": RANGE, "angle": 24.0, "step": 0.0, "kind": "shot"},
		{"windup": 0.05, "active": 0.03, "recovery": 0.2, "damage": 7.0, "range": RANGE, "angle": 24.0, "step": 0.0, "kind": "shot"}]


func attack_speed() -> float:
	return 4.4


func _swing_pace() -> float:
	return super() * (1.25 if state == State.ATTACK and (_suited("spade") or suit == "diamond") else 1.0)


## 지금 켜진 문양인가. 조커를 쓰면 스페이드가 언제나 함께 켜진다
func _suited(what: String) -> bool:
	return suit == what or what == "spade" and suit != "" and has("cheshire_joker")


func _may_attack() -> bool:
	return cards > 0


func swing_sound() -> String:
	return ""


func _show_swing(_data: Dictionary) -> void:
	pass


func _strike_began(data: Dictionary) -> void:
	var power := 1.0
	if all_in > 0:
		all_in -= 1
		power = _m("all_in_power", ALL_IN_POWER)
	if veil_time > 0.0:
		_ambush()
		power *= _m("ambush", AMBUSH)
	game.sfx.play("swish")
	_throw(position, facing, data["damage"] * power, suit)
	if has("cheshire_echo"):
		for twin in twins:
			_twin_throw(twin)
			twin["pose"] = ECHO_POSE
	cards = maxi(cards - 3, 0)
	if cards == 0:
		_shuffle = SLOW_SHUFFLE


func _strike(_data: Dictionary) -> void:
	pass


## 카드를 부채꼴로 던진다. 가운데 한 장만 유물을 부른다
func _throw(from: Vector3, dir: Vector3, damage: float, with: String, count: int = 3, more: Dictionary = {}) -> void:
	if has("cheshire_five") and count == 3:
		count = 5
	var fast: bool = with in ["spade", "diamond"] or with != "" and has("cheshire_joker")
	for i in count:
		var side := i - (count - 1) * 0.5
		var tags: Array = ["attack", "step1"] if side == 0.0 else ["attack", "step1", "light"]
		var spec := {"speed": 38.0 if fast else 27.0, "range": _m("attack_range", RANGE), "size": 0.24, "damage": damage * (0.5 if absf(side) > 1.0 and count == 5 else 1.0), "kind": "shot",
			"tags": tags, "color": TINTS[with], "look": "card"}
		if with == "spade" or with != "" and has("cheshire_joker"):
			spec["pierce"] = 9
		match with:
			"clover":
				spec["homing"] = 420.0
				spec["range"] = float(spec["range"]) * 1.4
			"heart":
				spec["hit"] = _burst_card
			"diamond":
				spec["hit"] = _bounce.bind(damage, int(_m("bounces", 2.0)), [])
		spec.merge(more, true)
		shoot(from + dir * 0.4, dir.rotated(Vector3.UP, deg_to_rad(SPREAD) * side), spec)


## 하트: 맞은 자리가 터져 둘레까지 다친다
func _burst_card(enemy: Enemy) -> void:
	var reach := _m("heart_radius", HEART_RADIUS)
	game.feedback.bloom("splash", enemy.position, reach, TINTS["heart"], [], 0.35)
	for other in foes_in(enemy.position, reach):
		if other != enemy:
			game.combat.apply(other, HEART_DAMAGE * _m("suit_power", 1.0), "effect", enemy.position, self, ["attack", "light"])


## 다이아몬드: 아직 맞지 않은 가까운 적에게 튕긴다
func _bounce(enemy: Enemy, damage: float, left: int, done: Array) -> void:
	done = done + [enemy]
	var next := nearest_foe(enemy.position, BOUNCE_REACH, done)
	if left <= 0 or next == null:
		return
	var shot := shoot(enemy.position, Shapes.flat_dir(enemy.position, next.position, facing), {"speed": 38.0, "range": BOUNCE_REACH + 1.5, "size": 0.26, "damage": damage * 0.6 * _m("suit_power", 1.0), "kind": "shot",
		"tags": ["attack", "step1", "light"], "color": TINTS["diamond"], "look": "card", "hit": _bounce.bind(damage, left - 1, done)})
	shot.hit_list = done.duplicate()


# --- 우클릭: 셔플 ---

## 나눠 주는 카드: 켜진 문양에 따라 동료가 얻는 것
const DEAL := {"spade": {"stat": "damage", "add": 0.15}, "clover": {"stat": "move_speed", "add": 0.2}, "heart": {"stat": "damage_taken", "add": -0.15}, "diamond": {"stat": "attack_speed", "add": 0.15}}

## 패링 자세를 잡으며 덱을 새로 섞는다. 방금 쓰던 문양은 다시 나오지 않는다
func _guard_began() -> void:
	if cards > 0 and cards <= int(_m("last_cards", LAST)):
		all_in = ALL_IN
		perfect()
		say("승부수!", Color(1.0, 0.85, 0.45))
	_shuffle_deck(true)
	if has("cheshire_lucky"):
		set_boon("cheshire_lucky", [{"stat": "attack_speed", "add": 0.25}], 4.0)
	_used("guard")


func _shuffle_deck(lucky: bool) -> void:
	cards = deck()
	_shuffle = 0.0
	if lucky:
		var pool := SUITS.filter(func(what: String) -> bool: return what != suit)
		suit = pool[game.fight_rng.randi_range(0, pool.size() - 1)]
		say(TITLES[suit], TINTS[suit].lightened(0.35))
		if has("cheshire_deal"):
			for mate in mates():
				for_mate(mate, mate.set_boon.bind("cheshire_deal", [DEAL[suit]], 5.0))
				hand_over(mate, TITLES[suit])
		game.feedback.bloom("petals", position, 1.8, TINTS[suit], [], 0.4)
	else:
		suit = ""
	game.sfx.play("throw")


## 맴돌던 카드가 공격을 튕겨 내며 사방으로 흩어진다
func _blocked(_hit: Combat.Hit) -> void:
	_whirl(3.2, 22.0)


func _whirl(reach: float, damage: float) -> void:
	game.feedback.bloom("cards", position, reach, TINTS[suit], [360.0], 0.4)
	game.feedback.bloom("swirl", position, reach * 0.6, TINTS[suit], [2.0], 0.4)
	for enemy in blast(position, reach, damage, "slash", ["magic"]):
		if not enemy.dead and not enemy.immovable and enemy.armor <= 0.0:
			enemy.push(Shapes.flat_dir(position, enemy.position, facing), 2.2)


# --- Q: 분신과 은신 ---

func q_windup() -> float:
	return 0.08


func _fire_q() -> void:
	q_cooldown = _m("throw_cooldown", 8.0)
	game.event("throw", {"pos": position, "dir": facing})
	_twin(position)
	hide_for(_m("hover_time", HIDE))
	set_boon("cheshire_hide", [{"stat": "move_speed", "add": 0.35}], veil_time)
	game.sfx.play("swish")
	game.feedback.puff(position + Vector3(0, 0.8, 0), 1.6, Color(0.2, 0.25, 0.5))
	_used("q")


func _twin(at: Vector3) -> void:
	var node := Node3D.new()
	node.top_level = true
	if Look.can_draw():
		var ghost := DotActor.still("hero_cheshire")
		node.add_child(ghost)
		node.set_meta("ghost", ghost)
	else:
		node.add_child(Shapes.cylinder(0.3, 1.5, Color(0.3, 0.45, 0.9), Vector3(0, 0.75, 0)))
	node.add_child(Shapes.sector(0.7, 360.0, Color(0.4, 0.6, 1.0, 0.5), 0.55))
	add_child(node)
	node.global_position = at
	twins.append({"at": at, "left": _m("hover_time", HIDE), "beat": 0.25, "pose": 0.0, "facing": facing, "suit": suit, "node": node})


## 숨어 있다가 던지는 첫 카드
func _ambush() -> void:
	veil_time = 0.0
	set_boon("cheshire_hide", [])
	say("뒤야!", TINTS["spade"].lightened(0.4))
	for enemy in foes_in(position, RANGE):
		Status.add(game, enemy, "exposed", 0.0)


func is_out() -> bool:
	return not twins.is_empty()


func away_point() -> Vector3:
	return twins[0]["at"] if not twins.is_empty() else position


func away_points() -> Array[Vector3]:
	var out: Array[Vector3] = []
	for twin in twins:
		out.append(twin["at"])
	return out


func _tick_twins(delta: float) -> void:
	for twin: Dictionary in twins.duplicate():
		twin["left"] -= delta
		twin["beat"] -= delta
		twin["pose"] -= delta
		var foe := nearest_foe(twin["at"], RANGE)
		if foe != null:
			twin["facing"] = Shapes.flat_dir(twin["at"], foe.position, twin["facing"])
			if twin["beat"] <= 0.0 and not has("cheshire_echo"):
				twin["beat"] = TWIN_BEAT / _m("twin_speed", 1.0)
				twin["pose"] = TWIN_BEAT * 0.5
				_twin_throw(twin)
		if twin["left"] <= 0.0:
			twins.erase(twin)
			(twin["node"] as Node).queue_free()
			_burst_twin(twin["at"])


## 분신이 카드를 던진다. 체셔를 따라 던질 때는 박자가 체셔의 것이므로, 분신을 빠르게 하는 힘은 피해로 바뀐다
func _twin_throw(twin: Dictionary) -> void:
	var foe := nearest_foe(twin["at"], RANGE)
	twin["facing"] = Shapes.flat_dir(twin["at"], foe.position if foe != null else game.input.point, twin["facing"])
	var power := _m("twin_power", 1.0) * (_m("twin_speed", 1.0) if has("cheshire_echo") else 1.0)
	_throw(twin["at"], twin["facing"], attacks()[0]["damage"] * 0.5 * power, twin["suit"], 3, {"tags": ["q", "light"]})


func _burst_twin(at: Vector3) -> void:
	var reach := _m("twin_radius", TWIN_RADIUS)
	game.sfx.play("shock")
	game.feedback.shockwave(at, reach, TINTS[suit])
	game.feedback.bloom("cards", at, reach, TINTS[suit], [360.0], 0.45)
	game.feedback.bloom("petals", at, reach, Color(0.95, 0.96, 1.0), [], 0.6)
	blast(at, reach, TWIN_BLAST * _m("twin_power", 1.0), "slash", ["q"])
	game.event("catch", {"pos": at})


# --- 대쉬: 순간이동 ---

func _dashed() -> void:
	_pop(position)
	if has("cheshire_encore"):
		_popping = true


var _popping: bool = false


## 있던 자리에서 카드가 터져 나온다
func _pop(at: Vector3) -> void:
	game.sfx.play("swish")
	game.feedback.bloom("cards", at, DASH_BLAST, TINTS[suit], [360.0], 0.35)
	game.feedback.puff(at + Vector3(0, 0.7, 0), 1.2, Color(0.25, 0.35, 0.7))
	blast(at, _m("dash_radius", DASH_BLAST), 13.0 * _m("dash_blast", 1.0), "slash", ["dash"])


# --- E: 카피 캣 ---

## 방금 쓴 우클릭이나 Q를 기억한다. 대쉬는 급할 때 저절로 쓰게 되므로 세지 않는다
func _used(what: String) -> void:
	last = what
	last_left = MIMIC_TIME


func e_area() -> bool:
	return false


func _fire_e() -> void:
	var power := _m("e_damage", 1.0) * _m("mimic_power", 1.0)
	say(MIMICS[last] + "!", TINTS[suit].lightened(0.3))
	game.feedback.bloom("swirl", position, 2.0, TINTS[suit], [2.4], 0.45)
	match last:
		"guard":
			_whirl(5.0, 52.0 * power)
			_shuffle_deck(true)
			all_in = maxi(all_in, 3)
		"q":
			# 커서 자리에 분신을 하나 더 세우고 다시 숨는다
			var at := game.input.cursor
			if Shapes.flat_distance(at, position) > 7.0:
				at = position + Shapes.flat_dir(position, at, facing) * 7.0
			_twin(Shapes.clamp_room(at, radius))
			hide_for(_m("hover_time", HIDE) * 0.6, twins[-1]["at"])
			set_boon("cheshire_hide", [{"stat": "move_speed", "add": 0.35}], veil_time)
		_:
			for ring in 2:
				_throw(position, facing.rotated(Vector3.UP, 0.06 * ring), 8.0 * power, suit, 9, {"pierce": 9, "tags": ["e", "light"], "speed": 32.0 - 5.0 * ring})
	e_cooldown = 0.0
	_spend_e(E_REACH)
	e_cooldown *= 0.42


const E_REACH := 5.0


# --- 매 틱 ---

func _tick_own(delta: float) -> void:
	if last_left > 0.0:
		last_left -= delta
		if last_left <= 0.0:
			last = "card"
	if _popping and state != State.DASH:
		_popping = false
		_pop(position)
	if cards == 0 and _shuffle > 0.0:
		_shuffle -= delta
		if _shuffle <= 0.0:
			_shuffle_deck(false)


func _tick_props(delta: float) -> void:
	_tick_treats(delta)
	_tick_twins(delta)


func _was_hurt(_hit: Combat.Hit, _dealt: float) -> void:
	veil_time = 0.0
	set_boon("cheshire_hide", [])


func _update_visual() -> void:
	super()
	for twin in twins:
		var node: Node3D = twin["node"]
		if node.has_meta("ghost"):
			var camera := get_viewport().get_camera_3d()
			if camera != null:
				(node.get_meta("ghost") as DotActor).place(twin["at"], Shapes.yaw(twin["facing"]), "slash_a" if twin["pose"] > 0.0 else "idle", 1 if twin["pose"] > 0.0 else 0, camera, 1.0)


# --- 화면 ---

func slots() -> Array[Dictionary]:
	var out := super()
	out[0].merge({"name": "카드 투척", "sub": "%d장" % cards, "off": cards == 0}, true)
	out[1].merge({"name": "셔플", "sub": TITLES[suit]}, true)
	out[2].merge({"name": "검은 고양이", "active": veil_time > 0.0, "sub": "은신 %.1f" % veil_time if veil_time > 0.0 else ""}, true)
	out[3].merge({"name": "카피 캣", "full": _m("e_cooldown", Balance.E_COOLDOWN) * 0.42, "sub": MIMICS[last]}, true)
	return out


func gauge() -> Dictionary:
	var note: String = TITLES[suit] + "  %d장" % cards
	if cards == 0:
		note = "덱을 섞는 중"
	elif all_in > 0:
		note += "   승부수 %d번" % all_in
	elif cards <= int(_m("last_cards", LAST)):
		note += "   지금 섞으면 승부수"
	return {"value": float(cards), "max": float(deck()), "color": TINTS[suit], "text": note, "marks": [_m("last_cards", LAST)]}


func guide() -> Array[String]:
	return ["좌클릭  카드 세 장 던지기 (덱은 54장)", "우클릭  셔플: 패링하면서 덱을 새로 섞고 문양 하나를 켭니다", "Q  분신을 남기고 숨기 (숨어 있다가 던지는 첫 카드가 강합니다)", "E  카피 캣: 방금 쓴 우클릭이나 Q를 더 크게 흉내 냅니다"]
