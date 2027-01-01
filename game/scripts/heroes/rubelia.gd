class_name Rubelia
extends Hero
## 루벨리아: 정령 하나와 함께 싸운다. Q로 그 정령을 풀어놓아 적을 쫓아다니며 싸우게 하고 기다리던 정령을 부르며,
## E로 곁의 정령을 무기에 깃들인다. 오닉스(물)는 빠른 쌍검, 페블스(바위)는 검기를 날리는 대검이 된다.
## 움직임은 정령에게서 나온다: Q를 다시 누르면 풀어놓은 정령과 자리를 바꾸고(자리바꿈), 마지막 타격으로 정령의 표적을 정하고(지목),
## 무장한 동안 E를 다시 누르면 깃든 정령의 힘을 한꺼번에 터뜨리며 몸을 던진다(해방)

const BOND_MAX := 100.0
const SWAP_DAMAGE := 14.0
const REACH := 7.5
const COUNTER := 18.0
## 정령 무장이 이어지는 시간. 교감이 가득하면 ARMS_BOND만큼 더 길다
const ARMS := 7.0
const ARMS_BOND := 3.0
const TWIN := 6.0
const EDGE := 15.0
## 풀어놓은 정령: 스스로 적을 쫓아다니는 시간과 빠르기, 적에게 다가서는 거리, 물줄기와 바위의 박자와 피해.
## 오닉스는 조금 떨어져서 쏘고, 페블스는 바로 앞까지 붙는다
const STAY := 5.5
const CHASE := 9.0
const CLOSE := {"onyx": 3.2, "pebbles": 0.9}
const STREAM_BEAT := 0.9
const STREAM := 8.0
const STREAM_REACH := 7.0
const STREAM_BOUNCE := 3
const ROCK_BEAT := 1.2
const ROCK := 12.0
const ROCK_REACH := 2.4
## 보낸 정령이 때릴 때마다 줄어드는 E의 대기(초)
const HASTE := 0.5
## 엇갈림: 정령을 보내는 처음 이 시간에 공격이 스치면 성공
const CROSS := 0.34
## 정령의 보살핌(회복, 보호막)은 이만큼 쉬었다가 나온다. 엇갈림에 성공하면 바로 나온다
const CARE := 20.0
## 정령 방벽으로 막았을 때: 물은 밀어내고, 대지는 보호막을 더 준다
const WATER_PUSH := 2.2
const STONE_OVER := 2.0
## 자리바꿈: 지나는 길의 피해, 빠르기, 보낸 뒤 다시 누를 수 있기까지, 정령이 더 머무는 시간 # 자체
const SWITCH := 16.0
const SWITCH_SPEED := 36.0
const SWITCH_REST := 0.22
const SWITCH_STAY := 1.5
## 지목: 달려드는 빠르기의 배율과 첫 공격의 배율
const MARK_RUSH := 2.2
const MARK_HIT := 1.8
## 해방: 몸을 던지는 거리, 바탕 피해와 끝까지 참았을 때 더해지는 피해, 무장이 끝나기 전 이만큼이 알맞은 때, 그때의 배율
const FREE_REACH := {"onyx": 7.0, "pebbles": 5.5}
const FREE := 26.0
const FREE_MORE := 44.0
const RIPE := 1.4
const RIPE_POWER := 1.5

var bond: float = 0.0
## 지금 나와 있는 정령
var spirit: String = "onyx"
var out_time: float = 0.0
var _pets: Dictionary = {}
var _leap_age: float = 9.0
var _crossed: bool = false
var care: float = 0.0
## 풀어놓은 정령 {title, at, left, beat}. at은 정령을 따라 움직인다
var sent: Dictionary = {}
var _ring: MeshInstance3D
## 지금 몸을 던진 까닭: "" 아님, "switch" 자리바꿈, "free" 해방
var _rush: String = ""
var _rush_power: float = 1.0
var _arms_full: float = ARMS
var _target_ring: MeshInstance3D


func color() -> Color:
	return Color(0.75, 0.12, 0.3)


func e_color() -> Color:
	return Color(1.0, 0.5, 0.65, 0.5)


func _build() -> void:
	for item: Array in [["onyx", Color(0.2, 0.45, 0.9), 0.7], ["pebbles", Color(0.6, 0.45, 0.3), 1.0]]:
		var pet := Pet.new()
		add_child(pet)
		pet.setup(game, "spirit_" + item[0], item[1], item[2])
		_pets[item[0]] = pet
	_ring = Shapes.sector(0.75, 360.0, Color(1.0, 0.6, 0.75, 0.7), 0.6)
	_ring.top_level = true
	add_child(_ring)
	_target_ring = Shapes.sector(1.0, 360.0, Color(1.0, 0.45, 0.65, 0.9), 0.82)
	_target_ring.top_level = true
	_target_ring.visible = false
	add_child(_target_ring)


func pet() -> Pet:
	return _pets[spirit]


func _reset_own() -> void:
	bond = 0.0
	out_time = 0.0
	care = 0.0
	_crossed = false
	_leap_age = 9.0
	sent = {}
	_rush = ""
	for title: String in _pets:
		(_pets[title] as Pet).global_position = position + Vector3(0.9, 0, 0.6)


func _carry() -> Array[StringName]:
	return [&"bond"]


func add_bond(amount: float) -> void:
	bond = clampf(bond + amount * _m("bond_gain", 1.0), 0.0, BOND_MAX)


# --- 좌클릭: 협공 ---

func attacks() -> Array:
	if armed() == "onyx":
		# 쌍검: 짧고 빠르게 두 번씩
		return [
			{"windup": 0.05, "active": 0.07, "recovery": 0.07, "damage": 10.0, "range": 2.4, "angle": 130.0, "step": 0.35, "kind": "slash"},
			{"windup": 0.05, "active": 0.07, "recovery": 0.07, "damage": 11.0, "range": 2.4, "angle": 130.0, "step": 0.35, "kind": "slash"},
			{"windup": 0.10, "active": 0.09, "recovery": 0.16, "damage": 20.0, "range": 2.8, "angle": 160.0, "step": 0.6, "kind": "heavy"},
		]
	if armed() == "pebbles":
		# 대검: 조금 느리지만 넓고 무겁다
		return [
			{"windup": 0.12, "active": 0.09, "recovery": 0.13, "damage": 19.0, "range": 3.3, "angle": 140.0, "step": 0.35, "kind": "slash"},
			{"windup": 0.12, "active": 0.09, "recovery": 0.13, "damage": 20.0, "range": 3.3, "angle": 140.0, "step": 0.35, "kind": "slash"},
			{"windup": 0.20, "active": 0.11, "recovery": 0.26, "damage": 36.0, "range": 3.7, "angle": 170.0, "step": 0.6, "kind": "heavy"},
		]
	return [
		{"windup": 0.08, "active": 0.08, "recovery": 0.11, "damage": 10.0, "range": 2.4, "angle": 120.0, "step": 0.3, "kind": "slash"},
		{"windup": 0.08, "active": 0.08, "recovery": 0.11, "damage": 11.0, "range": 2.4, "angle": 120.0, "step": 0.3, "kind": "slash"},
		{"windup": 0.15, "active": 0.10, "recovery": 0.24, "damage": 20.0, "range": 2.7, "angle": 140.0, "step": 0.5, "kind": "heavy"},
	]


## 무기에 깃든 정령. 무장하지 않았으면 비어 있다
func armed() -> String:
	return spirit if e_time > 0.0 else ""


const WATER := Color(0.4, 0.8, 1.0)
const STONE := Color(0.95, 0.68, 0.36)


func _strong() -> float:
	return (1.0 + bond * 0.005) * _m("spirit_damage", 1.0)


## 쌍검은 두 번 스치고, 대검은 언제나 묵직하다
func swing_sound() -> String:
	return super() if armed() == "" else ("swing_twin" if spirit == "onyx" else "swing_big")


func _show_swing(data: Dictionary) -> void:
	if armed() == "":
		super(data)
		return
	var reach := _m("attack_range", data["range"])
	var angle := _m("attack_angle", data["angle"])
	var tint := WATER if spirit == "onyx" else STONE
	game.feedback.slash(position, facing, attack_step, reach, angle, tint)
	if spirit == "onyx":
		# 반대쪽 손의 칼이 엇갈려 지난다
		game.feedback.slash(position + facing * 0.3, facing, 2 if attack_step == 1 else 1, reach * 0.85, angle, WATER.lightened(0.35))
	elif attack_step == 3:
		game.feedback.shake(0.12, 0.12)


## 쌍검의 두 번째 날. 유물은 첫 날이 부르므로 여기서는 부르지 않는다(light)
func landed_hit(hit: Combat.Hit, enemy: Enemy, dealt: float) -> void:
	super(hit, enemy, dealt)
	if hit.tags.has("attack") and not hit.tags.has("light") and attack_step == 3 and dealt > 0.0:
		_name(enemy)
	if armed() != "onyx" or enemy.dead or dealt <= 0.0 or not hit.tags.has("attack") or hit.tags.has("light"):
		return
	game.combat.apply(enemy, TWIN * _strong() * _m("e_damage", 1.0), "slash", position, self, ["attack", "light"])
	if not enemy.dead:
		Status.soak(enemy)


## 대검이 날리는 검기
func _wave() -> void:
	var last := attack_step == 3
	shoot(position + facing * 0.8, facing, {"speed": 20.0, "range": 12.0 if last else 9.0, "size": 1.3 if last else 0.9, "damage": EDGE * (1.6 if last else 1.0) * _strong() * _m("e_damage", 1.0), "kind": "slash",
		"tags": ["e", "light"], "color": STONE, "look": "crescent" if Look.can_draw() else "blade", "pierce": 9})


func _strike_began(data: Dictionary) -> void:
	super(data)
	if armed() == "pebbles":
		_wave()
	if attack_step == 3 or (attack_step == 1 and has("rubelia_eager")):
		_help(1.0 if attack_step == 3 else 0.6)


## 앞에 나온 정령이 함께 때린다. 내 세 번째 타격이 이미 유물을 부르므로 정령의 타격은 부르지 않는다(light)
func _help(power: float) -> void:
	var friend := pet()
	var target := nearest_foe(friend.global_position, 6.5)
	if target == null:
		return
	friend.look(target.position)
	friend.strike = 0.3
	var strong := _strong() * power
	if spirit == "onyx":
		shoot(friend.global_position, friend.facing, {"speed": 22.0, "range": 9.0, "size": 0.35, "damage": 10.0 * strong, "kind": "shot", "tags": ["attack", "light"], "color": Color(0.4, 0.8, 1.0), "look": "orb",
			"homing": 200.0, "pierce": 1, "hit": func(enemy: Enemy) -> void:
				if not enemy.dead:
					Status.soak(enemy)})
		if _any_near(3.2):
			heal(_m("onyx_heal", 0.25) * power)
	else:
		var at := target.position
		friend.global_position = Shapes.clamp_room(at - friend.facing * (target.radius + 0.6), 0.4)
		game.feedback.bloom("briar", at, 2.0, Color(0.9, 0.62, 0.36), [360.0])
		for enemy in blast(at, 2.0, 12.0 * strong, "heavy", ["attack", "light"]):
			if not enemy.dead:
				Status.add(game, enemy, "rupture", 0.6)
	add_bond(5.0)


func _any_near(reach: float) -> bool:
	return not foes_in(position, reach).is_empty()


# --- 우클릭: 정령 방벽 ---

## 앞에 나온 정령이 벽을 세운다: 오닉스는 물, 페블스는 바위
func guard_look() -> Array:
	return [spirit, 0]


func _blocked(hit: Combat.Hit) -> void:
	var reach := 3.2
	game.feedback.slash(position, facing, 3, reach, 200.0, tone())
	if spirit == "onyx":
		game.feedback.bloom("splash", position + facing * 1.2, reach * 0.8, Color(0.4, 0.8, 1.0))
	else:
		game.feedback.bloom("briar", position, reach, Color(0.9, 0.62, 0.36), [200.0], 0.5, facing)
	var struck := blast(position, reach, _m("counter_damage", COUNTER), "slash", ["magic"])
	if spirit == "onyx":
		# 물 방벽: 주변의 적을 적시고 밀어낸다
		for enemy in struck:
			if enemy.dead:
				continue
			Status.soak(enemy)
			if not enemy.immovable and enemy.armor <= 0.0:
				enemy.push(Shapes.flat_dir(position, enemy.position, facing), WATER_PUSH)
	else:
		# 대지 방벽: 단단해서 보호막이 더 쌓인다
		_gain_over(STONE_OVER)
	add_bond(8.0)
	if has("rubelia_mirror") and hit.attacker is Enemy:
		_help(1.0)


# --- Q: 정령 보내기. 곁의 정령을 커서로 보내 싸우게 하고, 기다리던 정령을 부른다 ---

func q_windup() -> float:
	return 0.02


func q_recovery() -> float:
	return 0.12


func _fire_q() -> void:
	q_cooldown = _m("throw_cooldown", 4.5)
	_leap_age = 0.0
	_crossed = false
	game.sfx.play("swish")
	game.event("throw", {"pos": position, "dir": facing})
	var goal := game.input.cursor
	var far := minf(_m("throw_range", REACH), Shapes.flat_distance(position, goal))
	goal = Shapes.clamp_room(position + Shapes.flat_dir(position, goal, facing) * far, 0.5)
	var from := pet().global_position
	sent = {"title": spirit, "at": goal, "left": STAY, "beat": 0.35, "age": 0.0, "switched": false, "foe": null, "rush": false}
	out_time = _m("hover_time", 4.0)
	pet().global_position = goal
	pet().strike = 0.35
	game.feedback.along("streak", from, goal, 0.7, _tint(spirit), [], 0.35)
	_greet(spirit, goal)
	# 기다리던 정령이 곁에 나온다. 무장 중이면 무기의 힘도 함께 바뀐다
	spirit = "pebbles" if spirit == "onyx" else "onyx"
	pet().global_position = position + facing.rotated(Vector3.UP, 0.9) * 1.3
	pet().strike = 0.35
	game.feedback.bloom("splash" if spirit == "onyx" else "briar", position, 1.6, _tint(spirit), [] if spirit == "onyx" else [360.0])
	if has("rubelia_both"):
		_greet(spirit, position)
	add_bond(12.0)
	game.event("catch", {"pos": position})
	if game.phase == Game.Phase.FIGHT and care <= 0.0:
		_care()
	if has("rubelia_errand") and game.phase == Game.Phase.FIGHT:
		var gentle: bool = sent["title"] == "onyx"
		for mate in mates(INF, "weak"):
			for_mate(mate, mate.heal.bind(1.5) if gentle else mate.gain_over.bind(5.0))
			hand_over(mate, "심부름하는 정령")


# --- Q를 다시: 자리바꿈 ---

func away() -> bool:
	return not sent.is_empty() and not sent.get("switched", true)


func can_again() -> bool:
	return away() and float(sent["age"]) >= SWITCH_REST


func _ignores(action: StringName) -> bool:
	# 보내자마자 이어 누른 것은 자리바꿈으로 치지 않는다
	return super(action) or (action == &"skill_q" and away() and float(sent["age"]) < SWITCH_REST * 0.5)


## 풀어놓은 정령이 있는 곳으로 단숨에 옮겨 가고, 정령은 있던 자리로 온다. 지나는 길의 적을 베고, 옮기는 동안에는 다치지 않는다
func _again() -> void:
	var goal := away_point()
	var here := position
	var title: String = sent["title"]
	sent["switched"] = true
	sent["left"] = minf(float(sent["left"]) + SWITCH_STAY, STAY)
	sent["beat"] = 0.25
	_leap_age = 0.0
	_crossed = false
	_rush = "switch"
	leap_to(goal, SWITCH * _strong(), SWITCH_SPEED, false)
	var friend: Pet = _pets[title]
	friend.global_position = here
	friend.strike = 0.3
	sent["at"] = here
	_greet(title, here)
	game.sfx.play("swish" if title == "onyx" else "shock")
	add_bond(6.0)


func _grazed(enemy: Enemy) -> void:
	if enemy.dead:
		return
	var title: String = spirit if _rush == "free" else String(sent.get("title", spirit))
	if title == "onyx":
		Status.soak(enemy)
	else:
		Status.add(game, enemy, "rupture", 0.6)


func _show_rush(from: Vector3, to: Vector3, width: float) -> void:
	var tint := _tint(spirit if _rush == "free" else String(sent.get("title", spirit)))
	game.feedback.along("streak", from, to, width * 1.3, tint)
	game.feedback.ribbons(from, to, width, 4)


func _landed(_blocker: Enemy) -> void:
	if _rush == "free":
		_burst_free()
	elif _rush == "switch":
		# 옮겨 간 자리에서는 마지막 타격으로 곧장 이어진다
		combo_next = 3
		combo_time = 0.9
	_rush = ""


# --- 지목: 마지막 타격에 맞은 적에게 풀어놓은 정령이 곧장 달려든다 ---

func _name(enemy: Enemy) -> void:
	if sent.is_empty() or enemy.dead or is_same(sent.get("foe"), enemy):
		return
	sent["foe"] = enemy
	sent["rush"] = true
	sent["beat"] = minf(float(sent["beat"]), 0.12)
	(_pets[sent["title"]] as Pet).strike = 0.0


func named() -> Enemy:
	var foe: Variant = sent.get("foe")
	return foe as Enemy if is_instance_valid(foe) and not (foe as Enemy).dead and (foe as Enemy).targetable else null


static func _tint(title: String) -> Color:
	return WATER if title == "onyx" else STONE


func _care() -> void:
	care = CARE
	if spirit == "onyx":
		heal(_m("onyx_heal", 0.25) * 6.0)
	else:
		_gain_over(_m("pebbles_guard", 5.0))


## 정령이 내려앉으며 둘레를 때린다
func _greet(title: String, at: Vector3) -> void:
	if title == "onyx":
		game.feedback.bloom("splash", at, 2.8, WATER)
		for enemy in blast(at, 2.8, 11.0 * _strong(), "slash", ["q", "throw"]):
			if not enemy.dead:
				Status.soak(enemy)
	else:
		game.feedback.bloom("briar", at, 2.4, STONE, [360.0])
		for enemy in blast(at, 2.4, 14.0 * _strong(), "heavy", ["q", "throw"]):
			if not enemy.dead:
				Status.add(game, enemy, "rupture", 1.0)


## 풀어놓은 정령이 스스로 적을 찾아가 싸운다
func _tick_sent(delta: float) -> void:
	if sent.is_empty():
		return
	sent["left"] -= delta
	sent["beat"] -= delta
	sent["age"] = float(sent.get("age", 9.0)) + delta
	var friend: Pet = _pets[sent["title"]]
	if sent["left"] <= 0.0:
		game.feedback.bloom("splash" if sent["title"] == "onyx" else "briar", friend.global_position, 1.0, _tint(sent["title"]), [] if sent["title"] == "onyx" else [360.0], 0.35)
		sent = {}
		return
	_hunt(friend, delta)
	sent["at"] = Vector3(friend.global_position.x, 0, friend.global_position.z)
	if sent["beat"] > 0.0:
		return
	var hits := _stream(friend) if sent["title"] == "onyx" else _rock(friend)
	sent["beat"] = 0.2 if hits == 0 else (STREAM_BEAT if sent["title"] == "onyx" else ROCK_BEAT)
	if hits > 0:
		friend.strike = 0.3
		add_bond(1.5)
		if e_time <= 0.0:
			e_cooldown = maxf(e_cooldown - HASTE * hits, 0.0)


## 가장 가까운 적에게 달려간다. 때리는 동안에는 멈추고, 적이 없으면 루벨리아 곁으로 온다
func _hunt(friend: Pet, delta: float) -> void:
	if friend.strike > 0.0:
		return
	var from := friend.global_position
	var target := named()
	if target == null:
		target = nearest_foe(from, 99.0)
	if target == null:
		var home := position - facing.rotated(Vector3.UP, 0.9) * 1.6
		if Shapes.flat_distance(from, home) > 1.0:
			friend.go(Shapes.clamp_room(home, 0.5), CHASE, delta)
		return
	var near: float = target.radius + CLOSE[sent["title"]]
	if Shapes.flat_distance(from, target.position) > near + 0.3:
		friend.go(Shapes.clamp_room(target.position + Shapes.flat_dir(target.position, from, -facing) * near, 0.5), CHASE * (MARK_RUSH if sent.get("rush", false) else 1.0), delta)


## 물줄기: 서로 다른 적 셋까지 튕긴다
func _stream(friend: Pet) -> int:
	var from := friend.global_position
	var struck: Array = []
	while struck.size() < STREAM_BOUNCE:
		var target := named() if struck.is_empty() else null
		if target == null or Shapes.flat_distance(from, target.position) > STREAM_REACH + target.radius:
			target = nearest_foe(from, STREAM_REACH if struck.is_empty() else STREAM_REACH * 0.7, struck)
		if target == null:
			break
		if struck.is_empty():
			friend.look(target.position)
		struck.append(target)
		game.feedback.line(from, target.position, WATER, "cord")
		game.feedback.bloom("splash", target.position, 1.0, WATER, [], 0.35)
		from = target.position
		if game.combat.apply(target, STREAM * _strong() * _marked(), "shot", friend.global_position, self, ["q", "light"]) == "hit" and not target.dead:
			Status.soak(target)
	sent["rush"] = false
	return struck.size()


## 지목받고 달려든 첫 공격은 더 아프다
func _marked() -> float:
	return MARK_HIT if sent.get("rush", false) and named() != null else 1.0


## 바위: 가까운 적의 발밑에서 솟아 둘레까지 친다
func _rock(friend: Pet) -> int:
	var target := named()
	if target == null or Shapes.flat_distance(friend.global_position, target.position) > ROCK_REACH + 0.6:
		target = nearest_foe(friend.global_position, ROCK_REACH + 0.6)
	if target == null:
		return 0
	friend.look(target.position)
	var at := target.position
	game.feedback.bloom("briar", at, ROCK_REACH, STONE, [360.0])
	var struck := blast(at, ROCK_REACH, ROCK * _strong() * _marked(), "heavy", ["q", "light"])
	sent["rush"] = false
	for enemy in struck:
		if not enemy.dead:
			Status.add(game, enemy, "rupture", 0.6)
	return struck.size()


func is_out() -> bool:
	return out_time > 0.0


func away_point() -> Vector3:
	if not sent.is_empty():
		return Vector3(sent["at"].x, 0, sent["at"].z)
	return Vector3(pet().global_position.x, 0, pet().global_position.z)


func parry_lead() -> float:
	return timing(CROSS) + 0.06 if q_cooldown <= 0.1 and state in [State.FREE, State.ATTACK, State.THROW_RECOVER, State.GUARD_HOLD] else 0.0


## 엇갈림: 정령을 막 보내는 순간 공격이 스치면 정령이 대신 받아친다
func receive(hit: Combat.Hit) -> Dictionary:
	if _leap_age <= timing(CROSS) and not hit.tags.has("status") and not hit.tags.has("zone"):
		if _crossed:
			return {"result": "ignored", "dealt": 0.0}
		_crossed = true
		_care()
		q_cooldown = minf(q_cooldown, _m("throw_cooldown", 4.5) * 0.3)
		perfect()
		var foe := hit.attacker as Enemy
		if foe == null or foe.dead:
			foe = nearest_foe(position, 8.0)
		if foe != null:
			game.feedback.line(position, foe.position, Color(1.0, 0.6, 0.75), "cord")
			game.combat.apply(foe, _m("counter_damage", COUNTER) * 1.8, "heavy", position, self, ["magic"])
		return {"result": "ignored", "dealt": 0.0}
	return super(hit)


# --- E: 정령 무장 ---

func e_windup() -> float:
	return 0.2


func e_area() -> bool:
	return false


func e_over() -> float:
	return 5.0


func _fire_e() -> void:
	e_time = _m("e_duration", ARMS + ARMS_BOND * bond / BOND_MAX)
	_arms_full = e_time
	bond *= _m("bond_keep", 0.4)
	game.sfx.play("shock")
	pet().strike = 0.5
	game.feedback.bloom("splash" if spirit == "onyx" else "briar", position, _m("e_radius", 3.0), _tint(spirit), [] if spirit == "onyx" else [360.0], 0.6)
	game.feedback.bloom("swirl", position, 1.7, _tint(spirit), [2.4], 0.6)
	say("물의 쌍검!" if spirit == "onyx" else "바위의 대검!", _tint(spirit).lightened(0.3))
	for enemy in blast(position, _m("e_radius", 3.0), 16.0 * _strong(), "shock", ["e"]):
		if enemy.dead:
			continue
		if spirit == "onyx":
			Status.soak(enemy)
		else:
			Status.add(game, enemy, "rupture", 1.0)
	if has("rubelia_rain"):
		heal(6.0)


# --- E를 다시: 해방 ---

func _can_start(action: StringName) -> bool:
	if action == &"skill_e" and e_time > 0.0:
		return not dead and not state in [State.LEAP, State.LEAP_RECOVER, State.E_WINDUP] and _arms_full - e_time > 0.35
	return super(action)


func _start(action: StringName) -> void:
	if action == &"skill_e" and e_time > 0.0:
		buffer = &""
		_free()
		return
	super(action)


## 지금 터뜨리면 알맞은 때인가: 무장이 끝나기 직전
func ripe() -> bool:
	return e_time > 0.0 and e_time <= timing(RIPE)


## 깃든 정령을 풀어 커서 쪽으로 몸을 던진다. 오닉스는 물결을 타고 적을 꿰뚫고, 페블스는 뛰어올라 내리찍는다. 오래 참을수록 강하다
func _free() -> void:
	var held := clampf(1.0 - e_time / maxf(_arms_full, 0.1), 0.0, 1.0)
	_rush_power = (FREE + FREE_MORE * held) * _strong() * _m("e_damage", 1.0) * (RIPE_POWER if ripe() else 1.0)
	if ripe():
		perfect()
	_leave()
	_face_cursor()
	var goal := game.input.cursor
	var far := minf(FREE_REACH[spirit], Shapes.flat_distance(position, goal))
	_rush = "free"
	e_time = 0.0
	e_cooldown = _m("e_cooldown", Balance.E_COOLDOWN)
	game.sfx.play("swish")
	pet().strike = 0.5
	leap_to(position + Shapes.flat_dir(position, goal, facing) * far, _rush_power * 0.5 if spirit == "onyx" else 0.0, 24.0 if spirit == "onyx" else 17.0, false)
	_end_e()


func _burst_free() -> void:
	var wide := 3.0 if spirit == "onyx" else 3.6
	game.feedback.bloom("splash" if spirit == "onyx" else "briar", position, wide, _tint(spirit), [] if spirit == "onyx" else [360.0], 0.6)
	game.feedback.shake(0.18, 0.2)
	for enemy in blast(position, wide, _rush_power * (0.7 if spirit == "onyx" else 1.0), "heavy", ["e"]):
		if enemy.dead:
			continue
		if spirit == "onyx":
			Status.soak(enemy)
			if not enemy.immovable and enemy.armor <= 0.0:
				enemy.push(Shapes.flat_dir(position, enemy.position, facing), WATER_PUSH)
		else:
			Status.add(game, enemy, "rupture", 1.5)
	if spirit == "pebbles":
		_gain_over(STONE_OVER * 2.0)


## 무장이 이어지는 동안 발밑의 막대. 금빛 칸에서 E를 다시 누르면 가장 강하게 터진다
func near() -> Array[Dictionary]:
	if e_time <= 0.0:
		return super()
	return [{"bar": e_time / maxf(_arms_full, 0.1), "color": _tint(spirit), "text": "지금 E!" if ripe() else "", "window": [0.0, timing(RIPE) / maxf(_arms_full, 0.1)]}]


func _end_e() -> void:
	game.event("e_end", {"pos": position, "radius": _m("e_radius", 3.0)})


func _tick_own(delta: float) -> void:
	out_time = maxf(out_time - delta, 0.0)
	_leap_age += delta


func _tick_props(delta: float) -> void:
	care = maxf(care - delta, 0.0)
	_tick_sent(delta)
	for title: String in _pets:
		(_pets[title] as Pet).tick(delta)
	var other: Pet = _pets["pebbles" if spirit == "onyx" else "onyx"]
	other.visible = other.strike > 0.0 or not sent.is_empty()
	var friend := pet()
	friend.visible = true
	# 정령은 겨눈 적 곁에서 함께 싸운다
	var goal := position + facing.rotated(Vector3.UP, 0.9) * 1.3
	if game.phase == Game.Phase.FIGHT:
		var target := nearest_foe(game.input.point, 4.0)
		if target != null and Shapes.flat_distance(position, target.position) <= 5.0:
			goal = target.position + Shapes.flat_dir(position, target.position, facing) * (target.radius + 1.1)
	if friend.strike <= 0.0:
		friend.go(Shapes.clamp_room(goal, 0.5), 11.0, delta)
	# 풀어놓은 정령의 발밑
	_ring.visible = not sent.is_empty()
	if not sent.is_empty():
		_ring.global_position = Vector3(sent["at"].x, 0.04, sent["at"].z)
		# 자리를 바꿀 수 있는 동안에는 크게 보인다
		_ring.scale = Vector3.ONE * (1.35 if can_again() else 0.8)
	var foe := named()
	_target_ring.visible = foe != null
	if foe != null:
		_target_ring.global_position = Vector3(foe.position.x, 0.05, foe.position.z)
		_target_ring.scale = Vector3.ONE * (foe.radius + 0.55)


# --- 화면 ---

func slots() -> Array[Dictionary]:
	var out := super()
	out[0]["name"] = "협공"
	out[1].merge({"name": "정령 방벽", "sub": "물" if spirit == "onyx" else "바위"}, true)
	out[2].merge({"name": "자리바꿈", "sub": "Q를 다시"} if can_again() else {"name": "정령 보내기", "sub": "→ 페블스" if spirit == "onyx" else "→ 오닉스"}, true)
	out[3]["name"] = "정령 무장" if e_time <= 0.0 else "해방"
	if e_time <= 0.0:
		out[3]["sub"] = "쌍검" if spirit == "onyx" else "대검"
	return out


func gauge() -> Dictionary:
	return {"value": bond, "max": BOND_MAX, "color": Color(0.4, 0.8, 1.0) if spirit == "onyx" else Color(0.95, 0.7, 0.4), "text": "교감 · %s" % ("오닉스" if spirit == "onyx" else "페블스")}


func guide() -> Array[String]:
	return ["좌클릭  협공 (마지막 타격에 맞은 적에게 풀어놓은 정령이 달려듭니다)", "우클릭  정령 방벽 (정령에 따라 물이나 바위로 막고 되받아칩니다)", "Q  곁의 정령을 풀어놓고 다른 정령을 부릅니다. 다시 누르면 풀어놓은 정령과 자리를 바꿉니다", "E  정령 무장. 다시 누르면 깃든 힘을 터뜨리며 커서 쪽으로 몸을 던집니다"]
