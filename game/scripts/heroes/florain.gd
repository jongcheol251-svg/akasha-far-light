class_name Florain
extends Hero
## 플로레인: 우클릭으로 화살의 맛을 매운맛 → 단맛 → 쓴맛 순서로 바꾸고, 기술은 지금 맛을 따라 달라진다.
## 기본 공격과 Q로 적에게 맞힌 맛은 세 칸까지 기록에 남고(싸우지 않을 때 재료를 모으지 못하게), E는 그 조합마다 정해진 요리를 낸다. 요리는 터지거나, 바닥에 깔리거나, 누구든 주워 먹는다. 재료는 식물만 쓴다

const RANGE := 14.0
const TASTES := ["spicy", "sweet", "bitter"]
const TITLES := {"spicy": "매운맛", "sweet": "단맛", "bitter": "쓴맛"}
const TINTS := {"spicy": Color(1.0, 0.35, 0.2), "sweet": Color(1.0, 0.8, 0.35), "bitter": Color(0.45, 0.8, 0.4)}
const NOTES := 3
const GUST := 6.5
const HEAT_MAX := 100.0
const E_RADIUS := 6.0
const COOK_MAX := 1.2
## 알맞게 익힘: 김이 오르는 동안 E를 놓는다
const STEAM := [0.55, 0.85]
## 바닥에 놓은 음식이 남는 시간
const FOOD_TIME := 9.0
## 요리로 얻은 힘이 이어지는 시간
const BUFF := 12.0
## 화살, 바람, 김, 요리에 맞은 적에게 맛이 배어 0.5초마다 겹친 수만큼 다친다
const STEEP := 1.7
## 요리표. 열쇠는 매운맛, 단맛, 쓴맛의 수. [이름, 한 줄 설명, 화면에 적는 짧은 효과]
const DISHES := {
	"300": ["불벼락 볶음", "주변이 터지고 불길이 5초 동안 이어집니다", "주변에 불길"],
	"210": ["매콤달콤 꼬치", "먹으면 12초 동안 피해와 공격 속도가 늘어나는 꼬치 2개", "공격력, 공격 속도 증가"],
	"201": ["튀는 고추", "주변 곳곳에서 고추가 잇달아 터지고 불씨가 남습니다", "주변에 범위 피해"],
	"120": ["따뜻한 스튜", "먹으면 체력을 회복하고 12초 동안 빨라지는 스튜 2그릇", "회복, 이동·공격 속도 증가"],
	"030": ["꿀단지 한 상", "먹으면 체력을 채우는 음식 3개", "회복"],
	"021": ["개운한 허브차", "먹으면 12초 동안 받는 피해가 줄고 나쁜 상태가 풀리는 차 2잔", "받는 피해 감소"],
	"102": ["독버섯 폭탄", "가까운 적 다섯의 발밑에서 버섯이 터지고 독김이 남습니다", "적 다섯에 지속 피해"],
	"012": ["끈끈한 젤리", "적들을 한곳으로 끌어모아 기절시키고, 그 자리가 끈끈해집니다", "끌어모으고 지속 피해"],
	"003": ["쓰디쓴 약탕", "주변에 김이 7초 동안 깔려 적을 다치게 하고 약하게 합니다", "주변에 지속 피해, 약화"],
	"111": ["특선 요리", "터지고, 회복시키고, 약하게 하고, 일행 모두가 강해집니다", "범위 피해, 회복, 모두 강화"],
}

## 지금 화살의 맛(TASTES의 차례)
var now: int = 0
## 최근에 맞힌 맛. 새것이 뒤에 붙고 세 칸이 넘으면 오래된 것부터 빠진다
var notes: Array[String] = []
var heat: float = 0.0
var out_time: float = 0.0
## 이번 전투에서 만들어 본 조합
var recipes: Array[String] = []
var _steamed: bool = false
var _dish: String = ""
var _dish_time: float = 0.0
## 큰 냄비: 곧 한 번 더 나올 요리 {key, strong, left}
var _second: Dictionary = {}


func color() -> Color:
	return Color(0.24, 0.48, 0.2)


func e_color() -> Color:
	return Color(1.0, 0.75, 0.35, 0.45)


func _reset_own() -> void:
	heat = 0.0
	out_time = 0.0
	_steamed = false
	_second = {}


func reset() -> void:
	super()
	notes.clear()
	now = 0


func _carry() -> Array[StringName]:
	return [&"notes", &"heat", &"now"]


func taste() -> String:
	return TASTES[now]


## 맞힌 맛을 기록한다
func _note(what: String) -> void:
	notes.append(what)
	while notes.size() > NOTES:
		notes.pop_front()


# --- 좌클릭: 장궁 ---

func attacks() -> Array:
	return [{"windup": 0.26, "active": 0.03, "recovery": 0.27, "damage": 27.0, "range": RANGE, "angle": 6.0, "step": 0.0, "kind": "heavy"}]


func attack_speed() -> float:
	return 3.4


func swing_sound() -> String:
	return ""


func _show_swing(_data: Dictionary) -> void:
	pass


## 매운 화살은 터지고, 단 화살은 가까이 있는 가장 다친 일행을 채우고, 쓴 화살은 한 명을 더 꿰뚫으며 잠깐 약하게 한다
func _strike_began(data: Dictionary) -> void:
	game.sfx.play("bow")
	var what := taste()
	var tags: Array = ["attack", "step3"]
	if what == "spicy":
		tags.append("fire")
	var spec := {"speed": 38.0, "range": _m("attack_range", RANGE), "size": 0.24, "damage": data["damage"], "kind": "slash", "tags": tags, "color": TINTS[what], "look": "arrow",
		"pierce": int(_m("arrow_pierce", 0.0)) + (1 if what == "bitter" else 0), "hit": _tasted.bind(what, {"new": true})}
	shoot(position + facing * 0.4, facing, spec)
	if has("florain_split"):
		for side: float in [-0.2, 0.2]:
			var extra := spec.duplicate()
			extra["damage"] = data["damage"] * 0.35
			extra["tags"] = ["attack", "step1", "light"]
			extra.erase("hit")
			shoot(position + facing * 0.4, facing.rotated(Vector3.UP, side), extra)


func _strike(_data: Dictionary) -> void:
	pass


## arrow의 new: 이 화살이 아직 아무도 맞히지 않았다. 여럿을 꿰뚫어도 기록은 한 칸이다
func _tasted(enemy: Enemy, what: String, arrow: Dictionary = {}) -> void:
	if arrow.get("new", false):
		arrow["new"] = false
		_note(what)
	_steep(enemy)
	match what:
		"spicy":
			game.feedback.bloom("splash", enemy.position, 1.9, TINTS["spicy"])
			for other in foes_in(enemy.position, 1.9):
				if other != enemy:
					game.combat.apply(other, 9.0, "slash", enemy.position, self, ["attack", "light", "fire"])
		"sweet":
			_feed(0.55)
		"bitter":
			_weaken(enemy, 1.8)


## 9m 안의 가장 다친 일행을 채운다. 나도 센다
func _feed(amount: float) -> void:
	var most: Seat = null
	for who in game.standing():
		if Shapes.flat_distance(who.hero.position, position) <= 9.0 and (most == null or who.hero.hp / who.hero.max_hp() < most.hero.hp / most.hero.max_hp()):
			most = who
	if most == null:
		return
	var gain := _m("sweet_heal", amount)
	var was := game.seat
	game.take(most)
	most.hero.heal(gain)
	game.take(was)


## 맛이 배어 한동안 다친다
func _steep(enemy: Enemy, stacks: int = 1) -> void:
	if not enemy.dead:
		Status.add(game, enemy, "steeped", STEEP * _m("cook_power", 1.0), stacks)


func _weaken(enemy: Enemy, seconds: float) -> void:
	if enemy.dead:
		return
	var had: float = enemy.statuses.get("weak", {}).get("time", 0.0)
	Status.add(game, enemy, "weak", 0.0)
	if enemy.statuses.has("weak"):
		enemy.statuses["weak"]["time"] = maxf(had, seconds)


# --- 우클릭: 아지랑이 ---

## 뜨거운 김 속으로 몸을 흐리며 움직인다
func guard_speed() -> float:
	return 5.4


## 우클릭을 누를 때마다 다음 맛으로 바뀐다. 멈칫하는 동안의 누름도 듣는다
func _read_input(input: PlayerInput) -> void:
	if input.was_pressed(&"guard") and not dead:
		now = (now + 1) % TASTES.size()
		game.feedback.bloom("petals", position, 1.1, TINTS[taste()], [], 0.35)
	super(input)


## 공격은 김만 가르고 지나가고, 그 자리에서 지금 맛의 김이 터진다
func _blocked(_hit: Combat.Hit) -> void:
	var what := taste()
	heat = minf(heat + _m("heat_gain_lid", 26.0), HEAT_MAX)
	game.feedback.bloom("splash", position, 3.0, TINTS[what].lerp(Color.WHITE, 0.6))
	game.feedback.bloom("swirl", position, 1.8, TINTS[what], [2.2])
	game.feedback.puff(position + Vector3(0, 0.6, 0), 2.2, Color(1.0, 0.95, 0.88))
	var tags: Array[String] = ["magic"]
	if what == "spicy":
		tags.append("fire")
	for enemy in blast(position, 3.0, 24.0 if what == "spicy" else 12.0, "slash", tags):
		if enemy.dead:
			continue
		_steep(enemy, 2)
		if what == "bitter":
			_weaken(enemy, 4.0)
		if not enemy.immovable and enemy.armor <= 0.0:
			enemy.push(Shapes.flat_dir(position, enemy.position, facing), 4.0 if what == "bitter" else 2.6)
	if what == "sweet":
		_feed(4.0)
	if has("florain_steam"):
		game.feedback.bloom("petals", position, 3.0, Color(1.0, 0.8, 0.6))
		for enemy in blast(position, 3.0, 14.0, "slash", ["magic"]):
			_weaken(enemy, 4.0)


# --- Q: 실피의 바람 ---

func _fire_q() -> void:
	q_cooldown = _m("throw_cooldown", 4.5)
	out_time = _m("hover_time", 4.0)
	game.sfx.play("swish")
	game.event("throw", {"pos": position, "dir": facing})
	leap_to(position + facing * _m("throw_range", GUST), 14.0, 21.0, false)


## 처음 맞힌 적에게서 맛을 얻는다. 쓴맛의 바람에 스친 적은 약해지고 자세가 드러난다
func _grazed(enemy: Enemy) -> void:
	if hit_list.size() == 1:
		_note(taste())
		if has("florain_breeze"):
			_note(taste())
	_steep(enemy, 2)
	if taste() == "bitter" and not enemy.dead:
		_weaken(enemy, 4.0)
		Status.add(game, enemy, "exposed", 0.0)


## 실피의 바람: 지금 맛의 꽃잎을 날리며 미끄러진다
func _show_rush(from: Vector3, to: Vector3, width: float) -> void:
	game.feedback.along("streak", from, to, width, Color(0.75, 1.0, 0.8))
	for i in 3:
		game.feedback.bloom("petals", from.lerp(to, 0.2 + 0.3 * i), 1.3, TINTS[taste()])


## 매운맛은 지나온 길에 불을, 단맛은 내린 자리에 꿀을 남긴다. 꿀은 싸울 때만 나온다
func _landed(_blocker: Enemy) -> void:
	var what := taste()
	game.event("catch", {"pos": position})
	match what:
		"spicy":
			for i in 3:
				game.add_zone(leap_from.lerp(position, 0.15 + 0.35 * i), {"radius": _m("dish_size", 1.4), "time": _m("dish_time", 3.0), "interval": 0.5, "damage": 6.0, "foes": true, "tags": ["fire"], "color": TINTS["spicy"], "taste": "spicy"})
		"sweet" when game.phase == Game.Phase.FIGHT:
			_serve(1, 3.0, "꿀", func(who: Hero, gain: float) -> Array:
				who.heal(gain)
				return [], 1.6)


func is_out() -> bool:
	return out_time > 0.0


# --- E: 요리 ---

func e_windup() -> float:
	return 0.22


## 갑옷도 방패도 없으므로 보호막을 얻지 않는다
func e_over() -> float:
	return 0.0


func steam_window() -> Array:
	var middle: float = (STEAM[0] + STEAM[1]) * 0.5
	var half := timing((STEAM[1] - STEAM[0]) * 0.5)
	return [middle - half, minf(middle + half, COOK_MAX - 0.05)]


func clock() -> Array:
	return [state_time if state == State.E_WINDUP else 0.0, steam_window()[0]]


func _wind_e(input: PlayerInput) -> void:
	if (not input.is_held(&"skill_e") and _done(e_windup())) or state_time >= COOK_MAX:
		var span := steam_window()
		_steamed = state_time >= span[0] and state_time <= span[1]
		if _steamed:
			perfect()
		super(input)


func receive(hit: Combat.Hit) -> Dictionary:
	if state == State.E_WINDUP and state_time > 0.35:
		state = State.FREE
		var out := super(hit)
		if state == State.FREE:
			state = State.E_WINDUP
		return out
	return super(hit)


## 지금 기록으로 나올 요리의 열쇠. 세 칸이 차지 않았으면 빈 글
func dish() -> String:
	if notes.size() < NOTES:
		return ""
	return "%d%d%d" % [notes.count("spicy"), notes.count("sweet"), notes.count("bitter")]


## 기록이 세 칸 차야 요리할 수 있다
func _can_start(action: StringName) -> bool:
	if action == &"skill_e" and dish() == "":
		return false
	return super(action)


func _fire_e() -> void:
	var key := dish()
	if key == "":
		return
	var reach := _m("e_radius", E_RADIUS)
	var strong := (1.0 + heat * 0.006) * (1.3 if _steamed else 1.0) * _m("cook_power", 1.0)
	_dish = DISHES[key][0]
	_dish_time = 1.8
	say(_dish + "!", TINTS[_most()].lightened(0.35))
	if not recipes.has(key):
		recipes.append(key)
		if has("florain_book"):
			set_boon("florain_book", [{"stat": "damage", "add": 0.05 * recipes.size()}])
	game.sfx.play("shock")
	game.feedback.shockwave(position, reach, TINTS[_most()])
	game.feedback.bloom("swirl", position, reach * 0.55, TINTS[_most()], [2.6], 0.6)
	game.feedback.shake(0.22, 0.25)
	_cook(key, strong, reach)
	if has("florain_big"):
		_second = {"key": key, "strong": strong * 0.4, "left": 1.0}
	heat *= _m("heat_keep", 0.3)
	var last: String = notes[-1]
	notes.clear()
	if has("florain_leftover"):
		notes.append(last)
	hitstop = 0.06
	e_cooldown = 0.0
	_spend_e(reach)


## 요리 하나하나. 수치는 모두 strong배
func _cook(key: String, strong: float, reach: float) -> void:
	match key:
		"300":
			for enemy in blast(position, reach, 44.0 * strong, "shock", ["e", "fire"]):
				_steep(enemy, 3)
			_burn(position, reach * 0.8, 5.0, 8.5 * strong)
			game.feedback.bloom("petals", position, reach, TINTS["spicy"], [], 0.7)
		"210":
			_serve(2, 0.26 * strong, DISHES[key][0], func(who: Hero, gain: float) -> Array:
				who.set_boon("dish_power", [{"stat": "damage", "add": gain}, {"stat": "attack_speed", "add": 0.15}], BUFF)
				return ["%d초 동안 주는 피해 +%d%%, 공격 속도 +15%%" % [BUFF, roundi(gain * 100.0)]])
		"201":
			var foes := foes_in(position, reach + 2.0)
			for i in 7:
				# 셋에 둘은 적이 있는 쪽으로 튄다
				var at := position + Vector3.BACK.rotated(Vector3.UP, game.fight_rng.randf() * TAU) * game.fight_rng.randf_range(1.5, reach)
				if not foes.is_empty() and i % 3 != 2:
					at = foes[game.fight_rng.randi_range(0, foes.size() - 1)].position + Vector3(game.fight_rng.randf_range(-0.8, 0.8), 0, game.fight_rng.randf_range(-0.8, 0.8))
				game.add_zone(Shapes.clamp_room(at, 0.5), {"radius": _m("dish_size", 1.7), "delay": 0.25 + 0.13 * i, "damage": 19.0 * strong, "foes": true, "tags": ["e", "fire"], "color": TINTS["spicy"], "status": {"id": "steeped", "power": STEEP}, "plume": TINTS["spicy"], "bare": true})
				if i % 2 == 0:
					_burn(Shapes.clamp_room(at, 0.5), 1.5, 4.0, 5.0 * strong)
		"120":
			_serve(2, 5.0 * strong, DISHES[key][0], func(who: Hero, gain: float) -> Array:
				who.heal(gain)
				who.set_boon("dish_speed", [{"stat": "move_speed", "add": 0.2}, {"stat": "attack_speed", "add": 0.2}], BUFF)
				return ["%d초 동안 이동 속도 +20%%, 공격 속도 +20%%" % BUFF], 1.0, true)
		"030":
			_serve(3, 6.0 * strong, DISHES[key][0], func(who: Hero, gain: float) -> Array:
				who.heal(gain)
				return [], 1.0, true)
		"021":
			_serve(2, minf(0.2 * strong, 0.45), DISHES[key][0], func(who: Hero, gain: float) -> Array:
				who.statuses.clear()
				who.set_boon("dish_calm", [{"stat": "damage_taken", "add": -gain}], BUFF)
				return ["%d초 동안 받는 피해 -%d%%" % [BUFF, roundi(gain * 100.0)], "걸려 있던 나쁜 상태가 풀림"])
		"102":
			var left := 5
			for enemy in foes_in(position, reach + 3.0):
				if left <= 0:
					break
				left -= 1
				game.add_zone(enemy.position, {"radius": _m("dish_size", 2.2), "delay": 0.7, "damage": 24.0 * strong, "foes": true, "tags": ["e"], "status": {"id": "steeped", "power": STEEP * 1.6}, "color": TINTS["bitter"], "plume": TINTS["bitter"], "bare": true})
				_steep(enemy, 2)
				game.add_zone(enemy.position, {"radius": _m("dish_size", 1.9), "time": _m("dish_time", 5.0), "interval": 0.5, "damage": 6.0 * strong, "foes": true, "tags": ["e"], "status": {"id": "weak", "power": 0.0}, "color": TINTS["bitter"], "taste": "bitter"})
		"012":
			var near_foe := nearest_foe(position, reach + 3.0)
			var at := near_foe.position if near_foe != null else position + facing * 3.0
			game.feedback.shockwave(at, 5.0, TINTS["bitter"])
			for enemy in blast(at, 5.0, 20.0 * strong, "shock", ["e"]):
				if enemy.dead:
					continue
				Status.add(game, enemy, "exposed", 0.0)
				_steep(enemy, 3)
				if not enemy.immovable and enemy.armor <= 0.0:
					enemy.push(Shapes.flat_dir(enemy.position, at, facing), maxf(Shapes.flat_distance(enemy.position, at) - enemy.radius, 0.0))
				if not enemy.is_boss:
					enemy.cancel_attack(0.6)
					enemy.stun = maxf(enemy.stun, minf(1.2 * strong, 2.2))
			game.add_zone(at, {"radius": _m("dish_size", 3.0), "time": _m("dish_time", 5.0), "interval": 0.5, "damage": 6.0 * strong, "foes": true, "tags": ["e"], "color": TINTS["sweet"].lerp(TINTS["bitter"], 0.5), "taste": "sweet"})
		"003":
			for enemy in foes_in(position, reach):
				_steep(enemy, 3)
			game.add_zone(position, {"radius": reach, "time": _m("dish_time", 7.0), "interval": 0.5, "damage": 8.5 * strong, "foes": true, "tags": ["e"], "status": {"id": "weak", "power": 0.0}, "color": TINTS["bitter"], "taste": "bitter"})
		"111":
			var more := strong * _m("special_power", 1.3)
			for enemy in blast(position, reach, 38.0 * more, "shock", ["e", "fire"]):
				_weaken(enemy, 4.0)
				_steep(enemy, 4)
			_serve(1, 5.0 * more, "특선 요리 한 그릇", func(who: Hero, gain: float) -> Array:
				who.heal(gain)
				return [], 1.0, true)
			for tint: Color in TINTS.values():
				game.feedback.bloom("petals", position, reach, tint, [], 0.7)
			var was := game.seat
			for who in game.standing():
				game.take(who)
				who.hero.set_boon("dish_special", [{"stat": "damage", "add": 0.16 * more}, {"stat": "move_speed", "add": 0.1}], BUFF)
				who.hero.tell(DISHES[key][0], TINTS["sweet"].lightened(0.35), ["%d초 동안 주는 피해 +%d%%, 이동 속도 +10%%" % [BUFF, roundi(16.0 * more)]])
			game.take(was)


func _burn(at: Vector3, radius_now: float, seconds: float, damage: float) -> void:
	game.add_zone(at, {"radius": _m("dish_size", radius_now), "time": _m("dish_time", seconds), "interval": 0.5, "damage": damage, "foes": true, "tags": ["fire"], "color": TINTS["spicy"], "taste": "spicy"})


## 음식을 둘레에 차린다. 채우는 음식의 양(fills)은 단맛의 회복을 따른다. eat은 얻은 효과의 글을 돌려주고, 먹은 사람의 머리 위에 이름과 함께 뜬다
func _serve(count: int, gain: float, title: String, eat: Callable, far: float = 1.0, fills: bool = false) -> void:
	var heals := fills or far > 1.0
	if heals:
		gain = _m("sweet_heal", gain)
	var nibble := has("florain_nibble")
	var tint: Color = TINTS[_most()] if not notes.is_empty() else TINTS[taste()]
	var served := func(who: Hero) -> void:
		var before := who.hp
		var got: Array = eat.call(who, gain)
		if nibble:
			who.heal(1.5)
		who.tell(title, tint.lightened(0.35), got, who.hp - before if heals or nibble else -1.0)
	var turn := game.fight_rng.randf() * TAU
	for i in count:
		var way := Vector3.BACK.rotated(Vector3.UP, turn + TAU * i / count)
		drop_treat(position + way * 2.2 * far, tint, _m("dish_time", FOOD_TIME), served)
	if has("florain_deliver"):
		for mate in mates(INF, "far"):
			drop_treat(mate.position + facing * 0.4, tint, _m("dish_time", FOOD_TIME), served)
			hand_over(mate, "배달 요리")


func _spend_e(reach: float) -> void:
	super(reach)
	# 요리는 다른 모험가의 E보다 자주 한다
	e_cooldown *= 0.46


func _most() -> String:
	var best := taste()
	for what: String in TASTES:
		if notes.count(what) > notes.count(best):
			best = what
	return best


func _tick_own(delta: float) -> void:
	_cue(clock()[0], clock()[1])
	out_time = maxf(out_time - delta, 0.0)
	_dish_time = maxf(_dish_time - delta, 0.0)
	if has("florain_simmer") and game.phase == Game.Phase.FIGHT:
		heat = minf(heat + 5.0 * delta, HEAT_MAX)


func _tick_props(delta: float) -> void:
	_tick_treats(delta)
	if not _second.is_empty():
		_second["left"] -= delta
		if _second["left"] <= 0.0:
			var again := _second
			_second = {}
			game.feedback.bloom("swirl", position, 2.4, TINTS[taste()], [2.2], 0.5)
			_cook(again["key"], again["strong"], _m("e_radius", E_RADIUS))


# --- 화면 ---

func slots() -> Array[Dictionary]:
	var out := super()
	var key := dish()
	out[0].merge({"name": "장궁", "sub": TITLES[taste()]}, true)
	out[1].merge({"name": "아지랑이", "sub": "다음 " + TITLES[TASTES[(now + 1) % 3]]}, true)
	out[2].merge({"name": "실피의 바람", "sub": TITLES[taste()]}, true)
	out[3].merge({"name": "요리", "full": _m("e_cooldown", Balance.E_COOLDOWN) * 0.46, "sub": DISHES[key][0] if key != "" else "기록 %d/%d" % [notes.size(), NOTES],
		"bright": key != "" and e_cooldown <= 0.0, "off": key == ""}, true)
	return out


## 발밑의 맛 기록, 요리하는 동안에는 불 조절 막대
func near() -> Array[Dictionary]:
	if state == State.E_WINDUP:
		var span := steam_window()
		return [{"bar": state_time / COOK_MAX, "color": Color(1.0, 0.7, 0.35), "text": "밝은 칸에서 E 놓기", "window": [span[0] / COOK_MAX, span[1] / COOK_MAX]}]
	if notes.is_empty():
		return []
	return [{"pips": NOTES, "value": float(notes.size()), "tints": notes.map(func(what: String) -> Color: return TINTS[what])}]


func gauge() -> Dictionary:
	var tints: Array = notes.map(func(what: String) -> Color: return TINTS[what])
	var key := dish()
	var note := "맛의 기록이 비었습니다"
	if key != "":
		note = "E  %s · %s" % [DISHES[key][0], DISHES[key][2]]
	elif not notes.is_empty():
		note = " + ".join(notes.map(func(what: String) -> String: return TITLES[what]))
	if _dish_time > 0.0:
		note = _dish + "!"
	if heat >= 10.0:
		note += "   불 %d" % roundi(heat)
	return {"value": float(notes.size()), "max": float(NOTES), "color": Color(0.7, 0.7, 0.7), "text": note, "pips": true, "tints": tints}


func guide() -> Array[String]:
	return ["좌클릭  장궁 (매운맛은 터지고, 단맛은 회복시키고, 쓴맛은 약하게 합니다)", "우클릭  맛 바꾸기와 아지랑이 (금빛 고리가 조여 올 때 누르면 공격을 흘립니다)", "Q  실피의 바람 (지금 맛에 따라 불길, 꿀, 약화)", "E  적에게 맞힌 세 가지 맛으로 요리 (누르고 있다가 김이 오를 때 놓기)"]
