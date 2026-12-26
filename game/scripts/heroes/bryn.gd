class_name Bryn
extends Hero
## 브린: 열매를 스스로 삼켜 체력을 내고 강해진다. 덩굴로 적을 끌어오거나 자신이 끌려간다.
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
const VINE := 8.5
const COST := 0.12
const BRAND_TIME := 18.0
const BRANDS := ["might", "bark", "vigor"]
const NAMES := {"might": "힘", "bark": "견딤", "vigor": "활력"}
const GAINS := {"might": "피해 +18%", "bark": "받는 피해 -14%", "vigor": "빠르기 +14%, 체력 회복"}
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
var _held: bool = false
var _pull: Array[Dictionary] = []
## 뻗어 있는 덩굴 {to, left}. 날아가는 낫이나 걸린 적까지 이어진다
var _vines: Array[Dictionary] = []
var _cords: Array[VineChain] = []
var _sickle: VineChain = null
## 마지막에 걸린 적
var _vine_to: Node3D = null
## 무거운 적에게 끌려가는 것은 한 번에 한 번
var _leapt: bool = false


func color() -> Color:
	return Color(0.36, 0.14, 0.48)


func e_color() -> Color:
	return Color(TINTS[picked], 0.5)


func _reset_own() -> void:
	paid = 0.0
	interest_time = 0.0
	out_time = 0.0
	_pull.clear()
	_vines.clear()
	_vine_to = null


func reset() -> void:
	super()
	brands.clear()
	_apply_brands()


func _carry() -> Array[StringName]:
	return [&"brands"]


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


# --- 우클릭: 가시 갑옷 ---

## 덩굴이 온몸을 감싸므로 어느 쪽에서 온 공격이든 막는다
func guard_angle() -> float:
	return 360.0


func _blocked(hit: Combat.Hit) -> void:
	var foe := hit.attacker as Enemy
	if foe == null or foe.dead:
		return
	plant(foe, 2)
	game.feedback.along("vines", position, foe.position, 0.5, INK)
	game.feedback.bloom("thorns", position, 2.4, INK, [], 0.62)
	game.feedback.spark(foe.position + Vector3(0, 0.8, 0), THORN)
	game.combat.apply(foe, 6.0 + hit.amount * _m("thorn_reflect", 0.6), "effect", position, null, ["effect", "magic", "reflect"])
	if has("bryn_wall"):
		for enemy in foes_in(position, 3.2):
			plant(enemy, 1)
			enemy.push(Shapes.flat_dir(position, enemy.position, facing), 1.6 if not enemy.immovable else 0.0)


# --- Q: 덩굴 걸기 ---

func _fire_q() -> void:
	q_cooldown = _m("throw_cooldown", 5.0)
	game.sfx.play("throw")
	game.event("throw", {"pos": position, "dir": facing})
	_leapt = false
	for way in _ways():
		var shot := shoot(position + way * 0.4, way, {"speed": 30.0 * _m("throw_speed", 1.0), "range": _m("throw_range", VINE), "size": 0.4, "damage": 13.0, "kind": "slash", "tags": ["q", "throw"],
			"color": INK.lightened(0.12), "look": "hook"})
		shot.spec["hit"] = _hooked.bind(shot)
		_vines.append({"to": shot, "left": 0.6})


## 덩굴이 나가는 쪽. '갈라진 덩굴'이면 세 갈래가 서로 다른 적을 노리고, 적이 모자라면 부챗살로 펴진다
func _ways() -> Array[Vector3]:
	var out: Array[Vector3] = [facing]
	if not has("bryn_many"):
		return out
	var reach := _m("throw_range", VINE) + 1.0
	var near := foes_in(position, reach).filter(func(e: Enemy) -> bool: return absf(facing.angle_to(Shapes.flat_dir(position, e.position, facing))) < deg_to_rad(75.0))
	near.sort_custom(func(a: Enemy, b: Enemy) -> bool: return Shapes.flat_distance(position, a.position) < Shapes.flat_distance(position, b.position))
	# 가운데 줄기가 맞힐 적은 곁가지가 노리지 않는다
	var ahead := near.filter(func(e: Enemy) -> bool: return absf(facing.angle_to(Shapes.flat_dir(position, e.position, facing))) * Shapes.flat_distance(position, e.position) < e.radius + 0.4)
	if not ahead.is_empty():
		near.erase(ahead[0])
	for side: float in [-1.0, 1.0]:
		if near.is_empty():
			out.append(facing.rotated(Vector3.UP, deg_to_rad(16.0) * side))
		else:
			out.append(Shapes.flat_dir(position, near.pop_front().position, facing))
	return out


func _hooked(enemy: Enemy, shot: HeroShot) -> void:
	out_time = _m("hover_time", 3.0)
	_vines = _vines.filter(func(v: Dictionary) -> bool: return not is_same(v["to"], shot))
	if enemy.dead:
		return
	_vine_to = enemy
	_vines.append({"to": enemy, "left": 0.35})
	game.feedback.bloom("thorns", enemy.position, enemy.radius + 0.8, INK, [], 0.55)
	if enemy.immovable or enemy.is_boss or enemy.armor > 0.0:
		if not _leapt and state in [State.FREE, State.ATTACK, State.THROW_RECOVER, State.GUARD_RECOVER]:
			_leapt = true
			_leave()
			leap_to(enemy.position, 24.0, 26.0)
		return
	enemy.cancel_attack(0.8)
	enemy.stun = maxf(enemy.stun, 0.7)
	if not _pull.any(func(p: Dictionary) -> bool: return is_same(p["enemy"], enemy)):
		_pull.append({"enemy": enemy, "left": 0.4})


## 덩굴에 끌려간 길에는 가시덩굴이 뻗는다
func _show_rush(from: Vector3, to: Vector3, width: float) -> void:
	game.feedback.along("vines", from, to, width, INK, [], 0.6)
	game.feedback.bloom("thorns", to, 2.0, INK, [], 0.62)


func _show_swing(data: Dictionary) -> void:
	super(data)
	# 사슬 낫: 가시덩굴 사슬에 매달린 날이 둘레를 쓸고 돌아온다
	if Voxel.ready():
		if _sickle == null:
			_sickle = VineChain.new()
			add_child(_sickle)
		_sickle.swing(position, facing, _m("attack_range", data["range"]), _m("attack_angle", data["angle"]), attack_step)
	if attack_step == 3:
		game.feedback.bloom("thorns", position + facing * 2.4, 1.5, INK, [], 0.55)


func _landed(_blocker: Enemy) -> void:
	game.event("catch", {"pos": position})
	if has("bryn_bloom"):
		game.feedback.bloom("thorns", position, 3.0, INK, [], 0.62)
		for enemy in blast(position, 3.0, 16.0, "slash", ["q", "leap"]):
			plant(enemy, 2)


func is_out() -> bool:
	return out_time > 0.0


func away_point() -> Vector3:
	return _vine_to.position if _vine_to != null and is_instance_valid(_vine_to) else position


# --- E: 금단의 열매 ---

func e_windup() -> float:
	return 0.2


## 누른 채 좌클릭 힘, 우클릭 견딤, Q 활력. 그냥 놓으면 지난번 열매
func _wind_e(input: PlayerInput) -> void:
	for pair: Array in [[&"attack", "might"], [&"guard", "bark"], [&"skill_q", "vigor"]]:
		if input.was_pressed(pair[0]):
			picked = pair[1]
			buffer = &""
			_eat()
			return
	if (not input.is_held(&"skill_e") and _done(e_windup())) or state_time > 1.5:
		_eat()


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
	# 금단의 열매: 검은 가시밭이 솟고, 고른 낙인의 빛깔이 그 사이로 흩어진다
	Plume.scatter(game, position + Vector3(0, 0.6, 0), 14, 0.6, TINTS[picked], 5.0, 0.13)
	Plume.scatter(game, position + Vector3(0, 0.6, 0), 18, 0.7, INK, 4.0, 0.2)
	game.feedback.bloom("thorns", position, _m("e_radius", 3.2), INK, [], 0.65)
	game.feedback.bloom("swirl", position, 1.8, INK, [2.4], 0.6)
	for enemy in blast(position, _m("e_radius", 3.2), 24.0 + paid, "shock", ["e"]):
		plant(enemy, 2)
	_spend_e(_m("e_radius", 3.2))


## 열매는 다른 모험가의 E보다 자주 먹는다
func _spend_e(reach: float) -> void:
	super(reach)
	e_cooldown *= 0.3


func _apply_brands() -> void:
	var count := {"might": 0, "bark": 0, "vigor": 0}
	for brand in brands:
		count[brand["id"]] += 1
	var more := _m("brand_power", 1.0)
	var stats: Array = []
	if count["might"] > 0:
		stats.append({"stat": "damage", "add": 0.18 * count["might"] * more})
	if count["bark"] > 0:
		stats.append({"stat": "damage_taken", "mul": pow(1.0 - 0.14 * minf(more, 1.6), count["bark"])})
	if count["vigor"] > 0:
		stats.append({"stat": "attack_speed", "add": 0.14 * count["vigor"] * more})
		stats.append({"stat": "move_speed", "add": 0.1 * count["vigor"] * more})
	set_boon("bryn_brands", stats)


func _tick_own(delta: float) -> void:
	interest_time = maxf(interest_time - delta, 0.0)
	out_time = maxf(out_time - delta, 0.0)
	if game.phase != Game.Phase.FIGHT:
		return
	var before := brands.size()
	for brand: Dictionary in brands.duplicate():
		brand["left"] -= delta
		if brand["id"] == "vigor":
			hp = minf(hp + 0.35 * delta, max_hp())
		if brand["left"] <= 0.0:
			brands.erase(brand)
	if brands.size() != before:
		_apply_brands()


func _tick_props(delta: float) -> void:
	for item: Dictionary in _pull.duplicate():
		var enemy: Variant = item["enemy"]
		item["left"] -= delta
		if not is_instance_valid(enemy) or enemy.dead or item["left"] <= 0.0 or Shapes.flat_distance(enemy.position, position) < enemy.radius + 1.3:
			_pull.erase(item)
			continue
		enemy.position = Shapes.clamp_room(enemy.position + Shapes.flat_dir(enemy.position, position, facing) * 24.0 * delta, enemy.radius)
	for enemy: Enemy in game.enemies.duplicate():
		if not enemy.marks.has("thorn") or enemy.dead:
			continue
		var mark: Dictionary = enemy.marks["thorn"]
		mark["time"] -= delta
		mark["beat"] = maxf(mark["beat"] - delta, 0.0)
		if mark["time"] <= 0.0:
			enemy.marks.erase("thorn")
	for vine: Dictionary in _vines.duplicate():
		vine["left"] -= delta
		var to: Variant = vine["to"]
		if vine["left"] <= 0.0 or not is_instance_valid(to) or (to is HeroShot and to.done):
			_vines.erase(vine)
	_draw_vines()


func _draw_vines() -> void:
	if not Voxel.ready():
		return
	while _cords.size() < _vines.size():
		var cord := VineChain.new()
		add_child(cord)
		_cords.append(cord)
	for i in _cords.size():
		_cords[i].visible = i < _vines.size()
		if _cords[i].visible:
			var to: Node3D = _vines[i]["to"]
			_cords[i].reach(position + Vector3(0, 0.95, 0), Vector3(to.position.x, 0.9, to.position.z))


# --- 화면 ---

func mark_of(enemy: Enemy) -> String:
	var count := thorns_of(enemy)
	return "" if count <= 0 else ("가시꽃!" if count >= _full() else "가시 %d" % count)


func slots() -> Array[Dictionary]:
	var out := super()
	out[0]["name"] = "덩굴 낫"
	out[1]["name"] = "가시 갑옷"
	out[2]["name"] = "덩굴 걸기"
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
		note = "좌클릭 힘 · 우클릭 견딤 · Q 활력"
	elif interest_time > 0.0:
		note = "지금 때리면 체력 %d 회복" % ceili(paid * _m("interest_back", INTEREST_BACK))
	return {"value": float(brands.size()), "max": _m("brand_max", 3), "color": TINTS[picked], "text": note, "pips": true, "tints": pips}


func guide() -> Array[String]:
	return ["좌클릭  덩굴 낫 (가시를 심습니다)", "우클릭  가시 갑옷 (온몸을 감싸 막고, 막은 피해를 돌려줍니다)", "Q  덩굴 걸기 (가벼운 적은 끌어오고 무거운 적에게는 끌려갑니다)",
		"E  금단의 열매: 누른 채 좌클릭 힘 / 우클릭 견딤 / Q 활력"]
