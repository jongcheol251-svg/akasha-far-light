class_name Iskazena
extends Hero
## 이스카제나: 쓰러진 적의 영혼을 램프에 모은다. 영혼은 탐사 내내 남고, 도끼에 싣거나 광애를 잇는 데 쓴다.
## 광애(E)를 켜면 체력이 계속 줄고, 체력이 적을수록 빨라지고 세진다. 체력이 30% 아래면 영혼이 대신 타며 영혼 전사가 함께 벤다

const SOUL_MAX := 30
const DROPS := {"plain": 1, "elite": 3, "boss": 8}
## 영혼 싣기: 드는 영혼, 공격이 강해지는 시간, 피해와 범위
const IMBUE_COST := 3
const IMBUE_TIME := 3.0
const IMBUE_POWER := 1.6
const IMBUE_REACH := 1.3
## 영혼을 실으며 둘레를 크게 베는 한 번. 이 동작이 끝난 뒤부터 강해지는 시간을 센다
const SWEEP := 3.8
const SWEEP_DAMAGE := 32.0
const SWEEP_TIME := 0.28
## 도끼 던지기
const THROW_RANGE := 10.0
const THROW_DAMAGE := 20.0
const WHIRL := 3.2
const WHIRL_DAMAGE := 30.0
const RAGE_TIME := 5.0
## 빗나간 도끼를 줍는 거리, 끝내 줍지 않으면 돌아오는 시간
const PICK := 1.4
const AXE_BACK := 9.0
## 광애: 1초마다 줄어드는 최대 체력의 비율, 영혼이 대신 타기 시작하는 체력, 영혼 하나가 버티는 시간
const BURN := 0.022
const EDGE_HP := 0.3
const SOUL_BURN := 1.1
## 체력을 모두 잃었을 때의 빠르기와 피해. 잃은 만큼 비례한다
const FRENZY := {"attack_speed": 0.45, "move_speed": 0.3, "damage": 0.55}
const GHOST_HIT := 0.4
## 영혼 공명: 막기를 누른 뒤 이 안에 막으면
const CHIME := 0.24
const BLOOD := Color(1.0, 0.25, 0.38)

var souls: int = 0
## 영혼을 실은 공격이 이어지는 남은 시간
var imbued: float = 0.0
## 둘레를 베는 동작의 남은 시간
var sweep: float = 0.0
## 장비 형태가 주는 영혼을 이미 받았는가
var gifted: bool = false
## 바닥에 떨어진 도끼의 자리. INF면 손에 있거나 날아가는 중이다
var axe_at: Vector3 = Vector3.INF
var axe_left: float = 0.0
var flying: bool = false
var frenzy: bool = false
var rage: float = 0.0
var _burnt: float = 0.0
var _struck: float = 0.0
var _age: float = 0.0
## 램프로 날아오는 영혼 {at, count, node}
var _wisps: Array[Dictionary] = []
var _axe: Node3D
var _ghosts: Array[Dictionary] = []
var _set: float = -1.0
var _thrown: HeroShot


func color() -> Color:
	return Color(0.9, 0.5, 0.62)


func e_color() -> Color:
	return Color(1.0, 0.25, 0.4, 0.45)


func tone() -> Color:
	return BLOOD if imbued > 0.0 or frenzy else Color(1.0, 0.72, 0.82)


func sheet() -> String:
	return "hero_iskazena" if armed() else "hero_iskazena_bare"


func sheets() -> Array[String]:
	return ["hero_iskazena", "hero_iskazena_bare"]


func _build() -> void:
	_axe = Node3D.new()
	_axe.top_level = true
	if Look.can_draw():
		_axe.add_child(Voxel.solid("axe", [BLOOD]))
	else:
		_axe.add_child(Shapes.cylinder(0.1, 0.8, BLOOD, Vector3(0, 0.1, 0)))
	_axe.add_child(Shapes.sector(0.9, 360.0, Color(1.0, 0.3, 0.42, 0.75), 0.72))
	_axe.visible = false
	add_child(_axe)


func _reset_own() -> void:
	imbued = 0.0
	sweep = 0.0
	axe_at = Vector3.INF
	flying = false
	_thrown = null
	rage = 0.0
	_burnt = 0.0
	for wisp in _wisps:
		(wisp["node"] as Node).queue_free()
	_wisps.clear()
	_calm()
	set_boon("iskazena_rage", [])


func reset() -> void:
	super()
	souls = 0
	gifted = false


func ready_for_fight() -> void:
	super()
	if not gifted:
		gifted = true
		souls += int(_m("soul_start", 0.0))
	axe_at = Vector3.INF
	flying = false


func _carry() -> Array[StringName]:
	return [&"souls", &"gifted"]


func soul_max() -> int:
	return int(_m("soul_max", SOUL_MAX))


# --- 영혼 ---

## 떨어진 영혼이 램프로 날아온다
func _tick_souls(delta: float) -> void:
	for wisp: Dictionary in _wisps.duplicate():
		var gap: float = Shapes.flat_distance(wisp["at"], position)
		wisp["age"] += delta
		if wisp["age"] > 0.35:
			wisp["at"] = (wisp["at"] as Vector3).move_toward(position, (6.0 + 14.0 * wisp["age"]) * delta)
		(wisp["node"] as Node3D).global_position = wisp["at"] + Vector3(0, 0.7 + 0.15 * sin(wisp["age"] * 6.0), 0)
		if gap < 0.7:
			gather(wisp["count"])
			(wisp["node"] as Node).queue_free()
			_wisps.erase(wisp)


## 이스카제나가 살아 있는 동안 쓰러진 적은 누가 쓰러뜨렸든 영혼을 남긴다
func foe_fell(enemy: Enemy) -> void:
	var count: int = DROPS["boss" if enemy.is_boss else ("elite" if enemy.elite or enemy.max_armor > 0.0 else "plain")]
	if has("iskazena_lamp") and game.fight_rng.randf() < 0.35:
		count += 1
	var node := Node3D.new()
	node.top_level = true
	var ball := Shapes.sphere(0.16 + 0.03 * count, BLOOD)
	ball.material_override = Shapes.material(BLOOD.lightened(0.25), true)
	node.add_child(ball)
	add_child(node)
	node.global_position = enemy.position + Vector3(0, 0.7, 0)
	_wisps.append({"at": Vector3(enemy.position.x, 0, enemy.position.z), "count": count, "age": 0.0, "node": node})


func gather(count: int) -> void:
	souls = mini(souls + count, soul_max())
	game.feedback.spark(position + Vector3(0, 1.0, 0), BLOOD)
	if has("iskazena_sip"):
		heal(0.5 * count)


func own_gift(amount: int) -> void:
	gather(amount)


# --- 좌클릭: 한손 도끼 ---

func attacks() -> Array:
	return [{"windup": 0.07, "active": 0.08, "recovery": 0.11, "damage": 15.0, "range": 2.7, "angle": 120.0, "step": 0.35, "kind": "slash"},
		{"windup": 0.07, "active": 0.08, "recovery": 0.11, "damage": 16.0, "range": 2.7, "angle": 120.0, "step": 0.35, "kind": "slash"},
		{"windup": 0.13, "active": 0.1, "recovery": 0.2, "damage": 27.0, "range": 3.0, "angle": 365.0, "step": 0.2, "kind": "heavy"}]


func armed() -> bool:
	return axe_at == Vector3.INF and not flying


func _may_attack() -> bool:
	return armed() and sweep <= 0.0


func swing_sound() -> String:
	return "swing_big" if attack_step == 3 else "swing_axe"


func _strike_began(data: Dictionary) -> void:
	var imbued_now := imbued > 0.0
	if imbued_now:
		_boost(IMBUE_POWER * _m("imbue_power", 1.0), IMBUE_REACH)
		game.feedback.bloom("ghosts", position, float(data["range"]) * IMBUE_REACH, BLOOD, [float(data["angle"])], 0.35, facing)
		if has("iskazena_wail"):
			for enemy in foes_in(position, 4.0):
				Status.add(game, enemy, "weak", 0.0)
	else:
		_boost(1.0, 1.0)
	super(data)
	if ghosting() or has("iskazena_army") and imbued_now:
		_ghost_strike(data)


## 영혼을 실은 휘두르기만 세지고 넓어진다
func _boost(power: float, reach: float) -> void:
	set_boon("iskazena_imbue", [] if power <= 1.0 else [{"stat": "attack_damage", "add": power - 1.0}, {"stat": "attack_range", "add": reach - 1.0}])


## 영혼 전사: 같은 자리를 한 번 더 벤다
func _ghost_strike(data: Dictionary) -> void:
	var reach := _m("attack_range", data["range"]) + 0.8
	var warriors := 2 if has("iskazena_army") else 1
	for i in warriors:
		var side := facing.rotated(Vector3.UP, 1.3 if i == 0 else -1.3)
		game.feedback.slash(position + side * 0.9, facing.rotated(Vector3.UP, 0.5 if i == 0 else -0.5), attack_step, reach, 200.0, Color(1.0, 0.45, 0.6))
		_show_ghost(position + side * 1.1)
	for enemy in foes_in(position, reach):
		var to := Shapes.flat_dir(position, enemy.position, facing)
		if attack_step == 3 or facing.angle_to(to) < deg_to_rad(110.0):
			for i in warriors:
				game.combat.apply(enemy, data["damage"] * _m("ghost_power", GHOST_HIT), "effect", position, self, ["e", "light"])


func _show_ghost(at: Vector3) -> void:
	if not Look.can_draw():
		return
	var ghost := DotActor.still("hero_iskazena")
	ghost.tune("nudge", 1.0)
	ghost.transparency = 0.45
	add_child(ghost)
	_ghosts.append({"node": ghost, "at": at, "yaw": Shapes.yaw(facing), "step": attack_step, "left": 0.28})


# --- 우클릭: 영혼의 품 ---

func guard_angle() -> float:
	return 360.0


func _guard_began() -> void:
	_age = 0.0


func _holds_guard() -> bool:
	return not _guard_spent


## 막는 도중의 좌클릭: 막기를 풀고 둘레를 크게 한 번 벤 다음, 도끼에 영혼을 실어 잠깐 동안 공격이 강해진다
func _read_input(input: PlayerInput) -> void:
	super(input)
	if input.was_pressed(&"attack") and state in [State.GUARD_WINDUP, State.GUARD_HOLD] and armed() and sweep <= 0.0 and souls >= imbue_cost():
		souls -= imbue_cost()
		imbued = imbue_time()
		sweep = SWEEP_TIME
		_guard_spent = true
		_leave()
		_enter(State.FREE)
		say("영혼 싣기!", BLOOD.lightened(0.4))
		game.sfx.play("heavy")
		var reach := _m("magic_radius", SWEEP)
		game.feedback.slash(position, facing, 3, reach, 360.0, BLOOD)
		game.feedback.bloom("ghosts", position, reach, BLOOD, [360.0], 0.5)
		blast(position, reach, SWEEP_DAMAGE, "heavy", ["magic"])


func imbue_time() -> float:
	return _m("imbue_time", IMBUE_TIME)


func imbue_cost() -> int:
	return int(_m("imbue_cost", IMBUE_COST))


## 누른 직후에 막으면 영혼들이 한꺼번에 울며 둘레를 밀쳐 낸다
func _blocked(_hit: Combat.Hit) -> void:
	if _age > timing(CHIME):
		return
	_age = 100.0
	perfect()
	say("영혼 공명!", BLOOD.lightened(0.45))
	gather(1)
	game.feedback.bloom("splash", position, 3.2, BLOOD)
	for enemy in blast(position, 3.2, 18.0, "slash", ["magic"]):
		if not enemy.dead:
			Status.add(game, enemy, "weak", 0.0)
			if not enemy.immovable and enemy.armor <= 0.0:
				enemy.push(Shapes.flat_dir(position, enemy.position, facing), 1.8)


# --- Q: 도끼 던지기 ---

func q_ready() -> bool:
	return super() and armed()


func q_windup() -> float:
	return 0.12


func _fire_q() -> void:
	q_cooldown = _m("throw_cooldown", 6.0)
	flying = true
	game.sfx.play("throw")
	game.event("throw", {"pos": position, "dir": facing})
	_thrown = shoot(position + facing * 0.5, facing, {"speed": _m("throw_speed", 25.0), "range": _m("throw_range", THROW_RANGE), "size": 0.42, "damage": THROW_DAMAGE, "kind": "heavy", "tags": ["q", "throw"], "color": BLOOD, "look": "axe",
		"hit": _bitten, "end": _axe_fell})


## 맞혔다: 그 적에게 달려든다
func _bitten(enemy: Enemy) -> void:
	flying = false
	_thrown = null
	if dead:
		return
	leap_to(enemy.position, 0.0, 26.0, false)


func _axe_fell(at: Vector3) -> void:
	if not flying:
		return
	flying = false
	_thrown = null
	axe_at = Shapes.clamp_room(at, 0.8)
	axe_left = _m("axe_back", AXE_BACK)
	game.sfx.play("block")


func _landed(_blocker: Enemy) -> void:
	var reach := _m("whirl_radius", WHIRL)
	game.sfx.play("heavy")
	game.feedback.slash(position, facing, 3, reach, 360.0, BLOOD)
	game.feedback.bloom("ghosts", position, reach, BLOOD, [360.0], 0.4)
	blast(position, reach, WHIRL_DAMAGE, "heavy", ["q", "leap"])
	rage = _m("rage_time", RAGE_TIME)
	set_boon("iskazena_rage", [{"stat": "damage", "add": 0.15}, {"stat": "attack_speed", "add": 0.18}], rage)
	if has("iskazena_twice"):
		q_cooldown *= 0.5
	game.event("catch", {"pos": position})


func is_out() -> bool:
	return not armed() or rage > 0.0


func away_point() -> Vector3:
	return axe_at if axe_at != Vector3.INF else position


func _tick_axe(delta: float) -> void:
	# 던진 도끼가 사라졌는데 떨어진 자리를 모르면(방을 옮기는 등) 손에 돌아온 것으로 한다
	if flying and (_thrown == null or not is_instance_valid(_thrown) or _thrown.done):
		flying = false
	if axe_at == Vector3.INF:
		return
	axe_left -= delta
	if axe_left <= 0.0 or Shapes.flat_distance(position, axe_at) <= _m("pick_reach", PICK):
		axe_at = Vector3.INF
		q_cooldown = minf(q_cooldown, 1.5)
		game.sfx.play("catch")
		game.event("catch", {"pos": position})


# --- E: 광애 ---

func e_windup() -> float:
	return 0.14


## 켜고 끄는 것으로 보호막을 쌓을 수 없다
func e_over() -> float:
	return 0.0


func e_area() -> bool:
	return false


func _fire_e() -> void:
	if frenzy:
		_calm()
		e_cooldown = 0.0
		_spend_e(3.0)
		e_cooldown *= 0.25
		return
	frenzy = true
	_burnt = 0.0
	_set = -1.0
	e_cooldown = 0.6
	say("광애", BLOOD.lightened(0.3), 28)
	game.sfx.play("shock")
	game.feedback.bloom("swirl", position, 2.4, BLOOD, [2.8], 0.6)
	if has("iskazena_embrace"):
		for enemy in blast(position, 3.6, 30.0, "shock", ["e"]):
			if not enemy.dead:
				Status.add(game, enemy, "weak", 0.0)


func _calm() -> void:
	frenzy = false
	_set = -1.0
	set_boon("iskazena_frenzy", [])


## 영혼이 대신 타고 있는가
func ghosting() -> bool:
	return frenzy and souls > 0 and hp <= max_hp() * edge()


func edge() -> float:
	return _m("edge_hp", EDGE_HP)


func _tick_frenzy(delta: float) -> void:
	if not frenzy:
		return
	if game.phase != Game.Phase.FIGHT or dead:
		# 싸움이 끝나면 저절로 가라앉는다
		if game.host != null:
			_calm()
		return
	if ghosting():
		_burnt += delta
		if _burnt >= _m("soul_burn", SOUL_BURN):
			_burnt = 0.0
			souls -= 1
			game.feedback.spark(position + Vector3(0, 1.2, 0), BLOOD)
	else:
		# 광애로 쓰러지지는 않는다
		hp = maxf(hp - max_hp() * _m("frenzy_burn", BURN) * delta, minf(hp, 1.0))
	var lost := clampf(1.0 - hp / max_hp(), 0.0, 1.0)
	# 조금씩 바뀌는 값을 매 틱 새로 붙이지 않는다
	if absf(lost - _set) > 0.02:
		_set = lost
		var power := 0.12 + lost * _m("frenzy_power", 1.0)
		set_boon("iskazena_frenzy", FRENZY.keys().map(func(stat: String) -> Dictionary: return {"stat": stat, "add": FRENZY[stat] * power}))


# --- 매 틱 ---

func _tick_own(delta: float) -> void:
	_age += delta
	rage = maxf(rage - delta, 0.0)
	if sweep > 0.0:
		sweep = maxf(sweep - delta, 0.0)
	else:
		imbued = maxf(imbued - delta, 0.0)
	_tick_frenzy(delta)
	if imbued <= 0.0 and state != State.ATTACK and not game.mods.find("temp", "iskazena_imbue").is_empty():
		_boost(1.0, 1.0)


## 함께 비추는 램프와 곁을 지키는 원혼
const SHARE_REACH := 7.0
const VIGIL_HP := 0.35
const VIGIL_COST := 3
const VIGIL_REST := 10.0
var _share: float = 0.0
var _vigil: Dictionary = {}


func _tick_company(delta: float) -> void:
	_share -= delta
	for index: int in _vigil.keys():
		_vigil[index] -= delta
		if _vigil[index] <= 0.0:
			_vigil.erase(index)
	if _share > 0.0:
		return
	_share = 0.3
	if imbued > 0.0 and has("iskazena_share"):
		for mate in mates(SHARE_REACH):
			for_mate(mate, mate.set_boon.bind("iskazena_share", [{"stat": "damage", "add": 0.18}], 0.5))
			if game.feedback.calm("share_%d" % game.seat_of(mate).index, 2.0):
				hand_over(mate, "함께 비추는 램프")
	if has("iskazena_vigil"):
		for mate in mates():
			var index := game.seat_of(mate).index
			if souls < VIGIL_COST or _vigil.has(index) or mate.hp / mate.max_hp() > VIGIL_HP:
				continue
			souls -= VIGIL_COST
			_vigil[index] = VIGIL_REST
			for_mate(mate, mate.gain_over.bind(12.0))
			hand_over(mate, "곁을 지키는 원혼")


func _tick_props(delta: float) -> void:
	if game.seats.size() > 1:
		_tick_company(delta)
	_tick_treats(delta)
	_tick_souls(delta)
	_tick_axe(delta)
	for ghost: Dictionary in _ghosts.duplicate():
		ghost["left"] -= delta
		if ghost["left"] <= 0.0:
			(ghost["node"] as Node).queue_free()
			_ghosts.erase(ghost)


func _update_visual() -> void:
	super()
	_axe.visible = axe_at != Vector3.INF
	if _axe.visible:
		_axe.global_position = axe_at + Vector3(0, 0.12, 0)
	if not _ghosts.is_empty():
		var camera := get_viewport().get_camera_3d()
		for ghost in _ghosts:
			if camera != null:
				(ghost["node"] as DotActor).place(ghost["at"], ghost["yaw"], ["slash_a", "slash_b", "smash"][ghost["step"] - 1], 2, camera, 0.8)


func foreseen() -> Array[StringName]:
	return [&"imbued", &"souls", &"sweep"]


func foresee(delta: float) -> void:
	super(delta)
	sweep = maxf(sweep - delta, 0.0)


## 둘레를 베는 동안은 세 번째 공격의 동작이다
func pose() -> Array:
	if sweep > 0.0 and state == State.FREE:
		return ["smash", _beat(SWEEP_TIME - sweep, SWEEP_TIME, DotActor.frames(sheet(), "smash"))]
	return super()


## 발밑: 영혼을 실은 공격이 이어지는 시간
func near() -> Array[Dictionary]:
	if imbued <= 0.0:
		return super()
	return [{"bar": clampf(imbued / imbue_time(), 0.0, 1.0), "color": BLOOD, "text": ""}]


# --- 화면 ---

func slots() -> Array[Dictionary]:
	var out := super()
	out[0].merge({"name": "한손 도끼", "sub": "영혼 %.1f초" % imbued if imbued > 0.0 else ("도끼 없음" if not armed() else ""), "off": not armed(), "bright": imbued > 0.0}, true)
	out[1].merge({"name": "영혼의 품", "sub": "좌클릭: 싣기" if souls >= imbue_cost() else ""}, true)
	out[2].merge({"name": "도끼 투척", "active": axe_at != Vector3.INF, "off": not armed(), "sub": "주우러 가기" if axe_at != Vector3.INF else ""}, true)
	out[3].merge({"name": "광애", "full": _m("e_cooldown", Balance.E_COOLDOWN) * 0.25, "active": frenzy, "sub": "끄기" if frenzy else ""}, true)
	return out


func gauge() -> Dictionary:
	var note := "영혼 %d" % souls
	if ghosting():
		note += "   영혼 전사가 함께 싸웁니다"
	elif frenzy:
		note += "   광애: 체력이 줄어듭니다"
	return {"value": float(souls), "max": float(soul_max()), "color": BLOOD, "text": note, "marks": [float(imbue_cost())]}


func guide() -> Array[String]:
	return ["좌클릭  한손 도끼 (세 번째는 주변을 모두 벱니다)", "우클릭  영혼의 품: 모든 방향을 막습니다. 막는 도중 좌클릭하면 영혼 %d개로 주변을 크게 베고, %d초 동안 좌클릭이 강해집니다" % [IMBUE_COST, int(IMBUE_TIME)], "Q  도끼 투척: 맞히면 달려들고, 빗나가면 주우러 가야 합니다", "E  광애 켜기와 끄기 (체력이 적을수록 강해집니다)"]
