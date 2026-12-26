class_name Florain
extends Hero
## 플로레인: 화살이 꽂힌 자리에 향초가 돋는다. 실피의 바람으로 향초를 줍고, 세 가지를 모아 요리한다. 재료는 식물만 쓴다

const RANGE := 14.0
const TASTES := ["spicy", "sweet", "bitter"]
const TITLES := {"spicy": "매운맛", "sweet": "단맛", "bitter": "쓴맛"}
const TINTS := {"spicy": Color(1.0, 0.35, 0.2), "sweet": Color(1.0, 0.8, 0.35), "bitter": Color(0.45, 0.8, 0.4)}
const HERB_MAX := 6
const HERB_TIME := 12.0
const BAG := 3
const GUST := 6.5
const HEAT_MAX := 100.0
const E_RADIUS := 6.0
const COOK_MAX := 1.2
## 알맞게 익힘: 김이 오르는 동안 E를 놓는다
const STEAM := [0.55, 0.85]

var bag: Array[String] = []
var heat: float = 0.0
var out_time: float = 0.0
## 돋은 향초: {at, taste, left, node}
var herbs: Array[Dictionary] = []
## 이번 판에서 만들어 본 조합
var recipes: Array[String] = []
var _next: int = 0
var _steamed: bool = false
var _dish: String = ""
var _dish_time: float = 0.0


func color() -> Color:
	return Color(0.24, 0.48, 0.2)


func e_color() -> Color:
	return Color(1.0, 0.75, 0.35, 0.45)


func _reset_own() -> void:
	heat = 0.0
	out_time = 0.0
	_steamed = false
	for herb in herbs:
		herb["node"].queue_free()
	herbs.clear()


func reset() -> void:
	super()
	bag.clear()


func _carry() -> Array[StringName]:
	return [&"bag", &"heat"]


# --- 좌클릭: 장궁 ---

func attacks() -> Array:
	return [{"windup": 0.26, "active": 0.03, "recovery": 0.27, "damage": 27.0, "range": RANGE, "angle": 6.0, "step": 0.0, "kind": "heavy"}]


func attack_speed() -> float:
	return 3.4


func _show_swing(_data: Dictionary) -> void:
	pass


func _strike_began(data: Dictionary) -> void:
	game.sfx.play("bow")
	var spec := {"speed": 38.0, "range": _m("attack_range", RANGE), "size": 0.24, "damage": data["damage"], "kind": "slash", "tags": ["attack", "step3"], "color": TINTS[TASTES[_next]], "look": "arrow",
		"pierce": int(_m("arrow_pierce", 0.0)), "hit": _sprout}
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


## 맞힌 자리에 향초가 돋는다. 맛은 차례로 바뀐다
func _sprout(enemy: Enemy) -> void:
	var back := Shapes.flat_dir(enemy.position, position, facing)
	grow(enemy.position + back.rotated(Vector3.UP, 0.7) * (enemy.radius + 0.7), TASTES[_next])
	_next = (_next + 1) % TASTES.size()


func grow(at: Vector3, taste: String) -> void:
	while herbs.size() >= int(_m("herb_max", HERB_MAX)):
		herbs.pop_front()["node"].queue_free()
	at = Shapes.clamp_room(Vector3(at.x, 0, at.z), 0.5)
	var node := Node3D.new()
	node.top_level = true
	node.add_child(Shapes.sector(0.5, 360.0, Color(TINTS[taste], 0.55)))
	for i in 3:
		var leaf := Shapes.box(Vector3(0.1, 0.5, 0.1), Color(0.3, 0.65, 0.3), Vector3(0.14 * (i - 1), 0.25, 0.05 * i))
		leaf.rotation_degrees.z = -16.0 * (i - 1)
		node.add_child(leaf)
	var bud := Shapes.sphere(0.2, TINTS[taste], Vector3(0, 0.6, 0.05))
	bud.material_override = Shapes.material(TINTS[taste], true)
	node.add_child(bud)
	add_child(node)
	node.global_position = at
	herbs.append({"at": at, "taste": taste, "left": _m("herb_time", HERB_TIME), "node": node})


func _pick(reach: float) -> void:
	for herb: Dictionary in herbs.duplicate():
		if Shapes.flat_distance(position, herb["at"]) > reach:
			continue
		if bag.size() >= int(_m("bag_size", BAG)):
			# 가방이 차면 가장 많은 맛을 새 맛으로 바꾼다
			if bag.has(herb["taste"]):
				continue
			for taste in bag:
				if bag.count(taste) > 1:
					bag.erase(taste)
					break
			if bag.size() >= int(_m("bag_size", BAG)):
				continue
		bag.append(herb["taste"])
		herb["node"].queue_free()
		herbs.erase(herb)
		game.sfx.play("catch")
		if has("florain_nibble"):
			heal(0.8)


# --- 우클릭: 아지랑이 ---

## 뜨거운 김 속으로 몸을 흐리며 움직인다
func guard_speed() -> float:
	return 5.4


## 공격은 김만 가르고 지나가고, 그 자리에서 김이 터진다
func _blocked(_hit: Combat.Hit) -> void:
	heat = minf(heat + _m("heat_gain_lid", 26.0), HEAT_MAX)
	game.feedback.bloom("splash", position, 3.0, Color(1.0, 0.94, 0.88))
	game.feedback.bloom("swirl", position, 1.8, Color(1.0, 0.86, 0.7), [2.2])
	game.feedback.puff(position + Vector3(0, 0.6, 0), 2.2, Color(1.0, 0.95, 0.88))
	for enemy in blast(position, 3.0, 12.0, "slash", ["magic", "fire"]):
		if not enemy.dead and not enemy.immovable and enemy.armor <= 0.0:
			enemy.push(Shapes.flat_dir(position, enemy.position, facing), 2.6)
	if has("florain_steam"):
		game.feedback.bloom("petals", position, 3.0, Color(1.0, 0.8, 0.6))
		for enemy in blast(position, 3.0, 14.0, "slash", ["magic"]):
			if not enemy.dead:
				Status.add(game, enemy, "weak", 0.0)


# --- Q: 실피의 바람 ---

func _fire_q() -> void:
	q_cooldown = _m("throw_cooldown", 4.5)
	out_time = _m("hover_time", 4.0)
	game.sfx.play("swish")
	game.event("throw", {"pos": position, "dir": facing})
	var way := facing
	leap_to(position + way * _m("throw_range", GUST), 14.0, 21.0, false)


## 실피의 바람: 꽃잎을 날리며 미끄러진다
func _show_rush(from: Vector3, to: Vector3, width: float) -> void:
	game.feedback.along("streak", from, to, width, Color(0.75, 1.0, 0.8))
	for i in 3:
		game.feedback.bloom("petals", from.lerp(to, 0.2 + 0.3 * i), 1.3, Color(1.0, 0.75, 0.8))


func _landed(_blocker: Enemy) -> void:
	_pick(2.6)
	game.event("catch", {"pos": position})
	if has("florain_breeze"):
		for i in 2:
			grow(position + facing.rotated(Vector3.UP, 1.2 * (1 if i == 0 else -1)) * 1.4, TASTES[(_next + i) % 3])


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


func _fire_e() -> void:
	var reach := _m("e_radius", E_RADIUS)
	var strong := (1.0 + heat * 0.006) * (1.3 if _steamed else 1.0) * _m("cook_power", 1.0)
	var spicy := bag.count("spicy")
	var sweet := bag.count("sweet")
	var bitter := bag.count("bitter")
	var special := spicy > 0 and sweet > 0 and bitter > 0
	if special:
		strong *= _m("special_power", 1.45)
	_dish = "맹물" if bag.is_empty() else ("특선 요리" if special else "%s 요리" % TITLES[_most()])
	_dish_time = 1.6
	var sorted := bag.duplicate()
	sorted.sort()
	var recipe := "+".join(sorted)
	if not bag.is_empty() and not recipes.has(recipe):
		recipes.append(recipe)
		if has("florain_book"):
			set_boon("florain_book", [{"stat": "damage", "add": 0.05 * recipes.size()}])
	game.sfx.play("shock")
	game.feedback.shockwave(position, reach, tone())
	# 요리: 재료의 빛깔대로 향이 피어오른다
	game.feedback.bloom("petals", position, reach, tone(), [], 0.7)
	game.feedback.bloom("swirl", position, reach * 0.55, Color(1.0, 0.45, 0.25) if spicy > 0 else Color(1.0, 0.88, 0.5), [2.6], 0.6)
	game.feedback.shake(0.3, 0.3)
	var tags: Array[String] = ["e"]
	if spicy > 0:
		tags.append("fire")
	for enemy in blast(position, reach, (16.0 + 26.0 * spicy + 10.0 * bitter + 6.0 * sweet) * strong, "shock", tags):
		if enemy.dead:
			continue
		if bitter > 0:
			Status.add(game, enemy, "weak", 0.0)
			Status.add(game, enemy, "exposed", 0.0)
		if spicy > 0:
			game.add_zone(enemy.position, {"radius": 1.2, "time": 1.6, "interval": 0.5, "damage": 5.0 * strong, "foes": true, "tags": ["fire"], "color": Color(1.0, 0.45, 0.15)})
	if sweet > 0:
		heal(_m("sweet_heal", 3.5) * sweet * strong)
	if special:
		set_boon("florain_special", [{"stat": "damage", "add": 0.15}, {"stat": "move_speed", "add": 0.15}], 8.0)
	heat *= _m("heat_keep", 0.3)
	bag.clear()
	if has("florain_leftover"):
		bag.append(TASTES[game.fight_rng.randi_range(0, 2)])
	hitstop = 0.08
	e_cooldown = 0.0
	_spend_e(reach)


func _spend_e(reach: float) -> void:
	super(reach)
	# 요리는 다른 모험가의 E보다 자주 한다
	e_cooldown *= 0.46


func _most() -> String:
	var best := "spicy"
	for taste: String in TASTES:
		if bag.count(taste) > bag.count(best):
			best = taste
	return best


func _tick_own(delta: float) -> void:
	_cue(clock()[0], clock()[1])
	out_time = maxf(out_time - delta, 0.0)
	_dish_time = maxf(_dish_time - delta, 0.0)
	_pick(2.2 if state == State.LEAP else _m("pick_reach", 0.9))
	if has("florain_simmer") and game.phase == Game.Phase.FIGHT:
		heat = minf(heat + 5.0 * delta, HEAT_MAX)


func _tick_props(delta: float) -> void:
	for herb: Dictionary in herbs.duplicate():
		herb["left"] -= delta
		(herb["node"] as Node3D).visible = herb["left"] > 2.0 or int(herb["left"] * 8.0) % 2 == 0
		if herb["left"] <= 0.0:
			herb["node"].queue_free()
			herbs.erase(herb)


# --- 화면 ---

func slots() -> Array[Dictionary]:
	var out := super()
	out[0].merge({"name": "장궁", "sub": "다음 %s" % TITLES[TASTES[_next]]}, true)
	out[1]["name"] = "아지랑이"
	out[2]["name"] = "실피의 바람"
	out[3].merge({"name": "요리", "full": _m("e_cooldown", Balance.E_COOLDOWN) * 0.46, "sub": "재료 %d" % bag.size(), "bright": bag.size() >= 3 and e_cooldown <= 0.0}, true)
	return out


## 발밑의 향초 가방, 요리하는 동안에는 불 조절 막대
func near() -> Array[Dictionary]:
	if state == State.E_WINDUP:
		var span := steam_window()
		return [{"bar": state_time / COOK_MAX, "color": Color(1.0, 0.7, 0.35), "text": "밝은 칸에서 E 놓기", "window": [span[0] / COOK_MAX, span[1] / COOK_MAX]}]
	if bag.is_empty():
		return []
	return [{"pips": int(_m("bag_size", BAG)), "value": float(bag.size()), "tints": bag.map(func(taste: String) -> Color: return TINTS[taste])}]


func gauge() -> Dictionary:
	var tints: Array = bag.map(func(taste: String) -> Color: return TINTS[taste])
	var note := " + ".join(bag.map(func(taste: String) -> String: return TITLES[taste])) if not bag.is_empty() else "가방이 비었습니다"
	if _dish_time > 0.0:
		note = _dish + "!"
	if heat >= 10.0:
		note += "   불 %d" % roundi(heat)
	return {"value": float(bag.size()), "max": _m("bag_size", BAG), "color": Color(0.7, 0.7, 0.7), "text": note, "pips": true, "tints": tints}


func guide() -> Array[String]:
	return ["좌클릭  장궁 (맞힌 자리에 향초가 돋습니다)", "우클릭  아지랑이 (금빛 고리가 조여 올 때 누르면 공격을 흘리고 뜨거운 김을 터뜨립니다)", "Q  실피의 바람을 타고 향초 줍기", "E  요리 (누르고 있다가 김이 오를 때 놓기)"]
