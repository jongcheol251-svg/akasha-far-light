class_name Rubelia
extends Hero
## 루벨리아: 정령 하나와 함께 싸우고, 정령이 있는 자리와 자기 자리를 바꾸며 다른 정령을 부른다.
## 오닉스(물)는 적시고 조금 치유한다. 페블스(대지)는 대신 받아 내고 균열을 낸다

const BOND_MAX := 100.0
const SWAP_DAMAGE := 14.0
const REACH := 7.5
const COUNTER := 18.0
const E_RADIUS := 6.0
const E_DAMAGE := 52.0
## 엇갈림: 자리를 바꾸는 처음 이 시간에 공격이 스치면 성공
const CROSS := 0.34
## 정령의 보살핌(회복, 보호막)은 이만큼 쉬었다가 나온다. 엇갈림에 성공하면 바로 나온다
const CARE := 15.0
## 정령 방벽으로 막았을 때: 물은 밀어내고, 대지는 보호막을 더 준다
const WATER_PUSH := 2.2
const STONE_OVER := 2.0

var bond: float = 0.0
## 지금 나와 있는 정령
var spirit: String = "onyx"
var out_time: float = 0.0
var _pets: Dictionary = {}
var _leap_age: float = 9.0
var _crossed: bool = false
var care: float = 0.0
var _swap_from: Vector3 = Vector3.ZERO
var _ring: MeshInstance3D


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


func pet() -> Pet:
	return _pets[spirit]


func _reset_own() -> void:
	bond = 0.0
	out_time = 0.0
	care = 0.0
	_crossed = false
	_leap_age = 9.0
	for title: String in _pets:
		(_pets[title] as Pet).global_position = position + Vector3(0.9, 0, 0.6)


func _carry() -> Array[StringName]:
	return [&"bond"]


func add_bond(amount: float) -> void:
	bond = clampf(bond + amount * _m("bond_gain", 1.0), 0.0, BOND_MAX)


# --- 좌클릭: 협공 ---

func attacks() -> Array:
	return [
		{"windup": 0.08, "active": 0.08, "recovery": 0.11, "damage": 10.0, "range": 2.4, "angle": 120.0, "step": 0.3, "kind": "slash"},
		{"windup": 0.08, "active": 0.08, "recovery": 0.11, "damage": 11.0, "range": 2.4, "angle": 120.0, "step": 0.3, "kind": "slash"},
		{"windup": 0.15, "active": 0.10, "recovery": 0.24, "damage": 20.0, "range": 2.7, "angle": 140.0, "step": 0.5, "kind": "heavy"},
	]


func _strike_began(data: Dictionary) -> void:
	super(data)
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
	var strong := (1.0 + bond * 0.005) * _m("spirit_damage", 1.0) * power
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


# --- Q: 정령 교대 ---

func q_windup() -> float:
	return 0.02


func _fire_q() -> void:
	q_cooldown = _m("throw_cooldown", 4.5)
	_swap_from = position
	_leap_age = 0.0
	_crossed = false
	game.sfx.play("swish")
	game.event("throw", {"pos": position, "dir": facing})
	leap_to(pet().global_position, SWAP_DAMAGE, 30.0, false)


func _landed(_blocker: Enemy) -> void:
	var here := position
	# 있던 정령은 물러나고, 떠난 자리에 다른 정령이 나온다
	spirit = "pebbles" if spirit == "onyx" else "onyx"
	pet().global_position = _swap_from
	pet().strike = 0.35
	out_time = _m("hover_time", 4.0)
	add_bond(12.0)
	game.event("catch", {"pos": here})
	_greet(_swap_from)
	if has("rubelia_both"):
		_greet(here)
	if game.phase == Game.Phase.FIGHT and (care <= 0.0 or _crossed):
		care = CARE
		if spirit == "onyx":
			heal(_m("onyx_heal", 0.25) * 6.0)
		else:
			_gain_over(_m("pebbles_guard", 5.0))
	if _crossed:
		q_cooldown = minf(q_cooldown, _m("throw_cooldown", 4.5) * 0.3)


## 새로 나온 정령의 인사
func _greet(at: Vector3) -> void:
	var strong := (1.0 + bond * 0.005) * _m("spirit_damage", 1.0)
	if spirit == "onyx":
		game.feedback.bloom("splash", at, 2.8, Color(0.4, 0.8, 1.0))
		for enemy in blast(at, 2.8, 11.0 * strong, "slash", ["q", "throw"]):
			if not enemy.dead:
				Status.soak(enemy)
	else:
		game.feedback.bloom("briar", at, 2.4, Color(0.9, 0.62, 0.36), [360.0])
		for enemy in blast(at, 2.4, 14.0 * strong, "heavy", ["q", "throw"]):
			if not enemy.dead:
				Status.add(game, enemy, "rupture", 1.0)


func is_out() -> bool:
	return out_time > 0.0


func away_point() -> Vector3:
	return Vector3(pet().global_position.x, 0, pet().global_position.z)


func parry_lead() -> float:
	return timing(CROSS) + 0.06 if q_cooldown <= 0.1 and state in [State.FREE, State.ATTACK, State.THROW_RECOVER, State.GUARD_HOLD] else 0.0


## 엇갈림: 막 자리를 바꾸는 순간 공격이 스치면 정령이 되받아친다
func receive(hit: Combat.Hit) -> Dictionary:
	if _leap_age <= timing(CROSS) and not hit.tags.has("status") and not hit.tags.has("zone"):
		if _crossed:
			return {"result": "ignored", "dealt": 0.0}
		_crossed = true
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


# --- E: 합동 ---

func e_windup() -> float:
	return 0.35


func e_over() -> float:
	return 16.0


func _fire_e() -> void:
	var reach := _m("e_radius", E_RADIUS)
	game.sfx.play("shock")
	game.feedback.shockwave(position, reach, tone())
	# 합동 공격: 물기둥과 바위가 함께 솟는다
	game.feedback.bloom("briar", position, reach * 0.9, Color(0.9, 0.62, 0.36), [360.0], 0.6)
	game.feedback.bloom("splash", position, reach, Color(0.4, 0.8, 1.0), [], 0.65)
	game.feedback.shake(0.35, 0.35)
	for title: String in _pets:
		(_pets[title] as Pet).strike = 0.5
	for enemy in blast(position, reach, E_DAMAGE * (1.0 + bond * 0.01), "shock", ["e"]):
		if enemy.dead:
			continue
		Status.soak(enemy)
		Status.add(game, enemy, "rupture", 2.0)
	if has("rubelia_rain"):
		heal(6.0)
	bond *= _m("bond_keep", 0.4)
	hitstop = 0.1
	_spend_e(reach)


func _tick_own(delta: float) -> void:
	out_time = maxf(out_time - delta, 0.0)
	_leap_age += delta


func _tick_props(delta: float) -> void:
	care = maxf(care - delta, 0.0)
	for title: String in _pets:
		(_pets[title] as Pet).tick(delta)
	var other: Pet = _pets["pebbles" if spirit == "onyx" else "onyx"]
	other.visible = other.strike > 0.0
	var friend := pet()
	friend.visible = true
	# 정령은 조준한 쪽의 적 곁으로 간다. 그 자리가 다음에 옮겨 갈 자리다
	var goal := position + facing.rotated(Vector3.UP, 0.9) * 1.3
	if game.phase == Game.Phase.FIGHT:
		var target := nearest_foe(game.input.cursor, 4.0)
		if target != null and Shapes.flat_distance(position, target.position) <= _m("throw_range", REACH) + 1.5:
			goal = target.position + Shapes.flat_dir(position, target.position, facing) * (target.radius + 1.1)
		elif Shapes.flat_distance(position, game.input.cursor) > 2.0:
			goal = position + Shapes.flat_dir(position, game.input.cursor, facing) * minf(_m("throw_range", REACH), Shapes.flat_distance(position, game.input.cursor))
	if friend.strike <= 0.0 and state != State.LEAP:
		friend.go(Shapes.clamp_room(goal, 0.5), 11.0, delta)
	_ring.global_position = Vector3(friend.global_position.x, 0.04, friend.global_position.z)
	_ring.visible = q_cooldown <= 0.0 and not (game.host is Home)


# --- 화면 ---

func slots() -> Array[Dictionary]:
	var out := super()
	out[0]["name"] = "협공"
	out[1].merge({"name": "정령 방벽", "sub": "물" if spirit == "onyx" else "바위"}, true)
	out[2].merge({"name": "정령 교대", "sub": "→ 페블스" if spirit == "onyx" else "→ 오닉스"}, true)
	out[3]["name"] = "합동 공격"
	return out


func gauge() -> Dictionary:
	return {"value": bond, "max": BOND_MAX, "color": Color(0.4, 0.8, 1.0) if spirit == "onyx" else Color(0.95, 0.7, 0.4), "text": "교감 · %s" % ("오닉스" if spirit == "onyx" else "페블스")}


func guide() -> Array[String]:
	return ["좌클릭  협공 (마지막 타격을 정령이 돕습니다)", "우클릭  정령 방벽 (정령에 따라 물이나 바위로 막고 되받아칩니다)", "Q  정령과 자리를 바꾸며 교대", "E  두 정령의 합동 공격 (교감이 높을수록 강합니다)"]
