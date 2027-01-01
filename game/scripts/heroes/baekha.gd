class_name Baekha
extends Hero
## 백하: 띄운 검을 커서가 있는 곳에 던져 꽂고, 우클릭으로 한꺼번에 거두며 반격한다. 꽂힌 검으로 날아다닌다.
## 청명검을 뽑은 동안에만 몸으로 파고들어 벤다. 오래 뽑고 있으면 잠식된다

const SWORDS := 3
## 등 뒤에 띄울 수 있는 가장 많은 검. 셋 + 장비 형태 '다섯 자루'의 둘 + 개조 부품 '네 번째 검'의 하나
const MOST := 6
## 꽂힌 검이 남아 있는 시간, 던질 수 있는 거리, 빈손에 검이 한 자루씩 다시 차는 시간
const PLANT_TIME := 10.0
const RANGE := 9.0
const REFILL := 1.35
const RUSH := 20.0
## 거두는 검의 피해와 빠르기
const RECALL := 7.0
const RECALL_SPEED := 32.0
## 되받아치며 둘레를 베는 넓이
const CIRCLE := 3.4
## 커서가 꽂힌 검에서 이만큼 안에 있으면 그 검을 고른 것이다. 패드는 바라보는 쪽으로 고른다
const HOVER := 2.6
const LOOK := 16.0
## 이어서 날아갈 때 다음 검을 고를 시간
const CHAIN := 3.0
## 청명검
const DRAW_MAX := 100.0
const DRAW_RATE := 11.0
const DRAW_HIT := 0.6
const CALM := 9.0
## 착검: 꽂히는 순간 이 시간 안에 Q
const CATCH := 0.24
## 날아가는 검에 Q를 미리 눌러 둘 수 있다. 꽂히기 직전의 이 시간 안에 눌렀으면 착검으로 쳐 준다
const EARLY := 0.07
const EDGE := Color(0.45, 0.95, 1.0)

## 손에 띄운 검의 수와, 다음 한 자루가 차기까지
var held: int = SWORDS
var refill: float = 0.0
## 꽂힌 검 {at, left, age, node}. 앞의 것이 먼저 꽂힌 것이다
var stuck: Array[Dictionary] = []
## 손으로 돌아오는 검 {at, node, hit}
var coming: Array[Dictionary] = []
## 지금 커서가 고른 검
var aimed: Dictionary = {}
## 다시 쓸 수 있는 어검경공의 수와 남은 시간
var leaps: int = 0
var leap_time: float = 0.0
var stain: float = 0.0
var drawn: bool = false
var _air: Array[HeroShot] = []
## Q를 미리 눌러 둔 날아가는 검, 누른 뒤로 흐른 시간, 그 검이 꽂힌 것
var _booked: HeroShot = null
var _booked_for: float = 0.0
var _sure: Dictionary = {}
var _goal: Dictionary = {}
var _swords: Array[Node3D] = []
var _spin: float = 0.0
var _good: bool = false


func color() -> Color:
	return Color(0.24, 0.2, 0.26)


func e_color() -> Color:
	return Color(0.35, 0.85, 1.0, 0.45)


static func _make_sword(tone_of: Color) -> Node3D:
	var out := Node3D.new()
	var blade := BoxMesh.new()
	blade.size = Vector3(0.12, 0.04, 1.0)
	out.top_level = true
	if Look.can_draw():
		out.add_child(Voxel.solid("blade", [tone_of]))
		return out
	out.add_child(Shapes.instance(blade, Shapes.material(tone_of, true), Vector3(0, 0, 0.3)))
	out.add_child(Shapes.instance(blade, Shapes.material(Color(0.2, 0.35, 0.6), true), Vector3(0, 0, -0.3)))
	(out.get_child(1) as Node3D).scale = Vector3(2.4, 1.4, 0.14)
	return out


func _build() -> void:
	for i in MOST:
		var sword := _make_sword(Color(0.75, 0.9, 1.0))
		add_child(sword)
		_swords.append(sword)


func _reset_own() -> void:
	for item in stuck + coming:
		(item["node"] as Node).queue_free()
	stuck.clear()
	coming.clear()
	_air.clear()
	aimed = {}
	_goal = {}
	_unbook()
	leaps = 0
	leap_time = 0.0
	held = most()
	refill = 0.0
	stain = 0.0
	drawn = false
	set_boon("baekha_drawn", [])


func ready_for_fight() -> void:
	held = most()
	super()


## 가질 수 있는 검의 수. 꽂아 둘 수 있는 수와 같다
func most() -> int:
	return clampi(int(_m("sword_count", SWORDS)), 1, MOST)


# --- 좌클릭: 어검 투척, 청명검을 뽑았으면 청명검 연격 ---

func attacks() -> Array:
	if drawn:
		return [
			{"windup": 0.06, "active": 0.08, "recovery": 0.08, "damage": 15.0, "range": 3.4, "angle": 150.0, "step": 0.45, "kind": "slash"},
			{"windup": 0.06, "active": 0.08, "recovery": 0.08, "damage": 15.0, "range": 3.4, "angle": 150.0, "step": 0.45, "kind": "slash"},
			{"windup": 0.11, "active": 0.10, "recovery": 0.16, "damage": 28.0, "range": 4.0, "angle": 220.0, "step": 0.7, "kind": "heavy"},
		]
	return [
		{"windup": 0.07, "active": 0.03, "recovery": 0.18, "damage": 14.0, "range": RANGE, "angle": 6.0, "step": 0.0, "kind": "slash"},
		{"windup": 0.07, "active": 0.03, "recovery": 0.18, "damage": 14.0, "range": RANGE, "angle": 6.0, "step": 0.0, "kind": "slash"},
		{"windup": 0.10, "active": 0.03, "recovery": 0.24, "damage": 20.0, "range": RANGE, "angle": 6.0, "step": 0.0, "kind": "heavy"},
	]


func attack_speed() -> float:
	return super() if drawn else 4.4


func _may_attack() -> bool:
	return drawn or held > 0


func _strike_began(data: Dictionary) -> void:
	if not drawn:
		_throw(data)
		return
	super(data)
	if attack_step == 3 and has("baekha_second"):
		_join()


func swing_sound() -> String:
	return super() if drawn else ""


func _show_swing(data: Dictionary) -> void:
	if not drawn:
		return
	var reach := _m("attack_range", data["range"])
	var angle := _m("attack_angle", data["angle"])
	# 칼날의 궤적 바깥으로 푸른 검기가 한 겹 더 지나간다
	game.feedback.slash(position, facing, attack_step, reach, angle, EDGE)
	game.feedback.slash(position + facing * 0.25, facing, 2 if attack_step == 1 else 1, reach * 0.78, angle * 0.8, Color(0.75, 0.85, 1.0))
	if attack_step == 3:
		game.feedback.bloom("storm", position + facing * 1.6, 1.8, EDGE)


func _strike(data: Dictionary) -> void:
	if drawn:
		super(data)


## 커서가 있는 곳까지 날아가 꽂힌다. 지나가는 길의 적을 모두 꿰뚫는다
func _throw(data: Dictionary) -> void:
	held -= 1
	if refill <= 0.0:
		refill = _m("sword_refill", REFILL)
	var reach := clampf(Shapes.flat_distance(position, game.input.point) - 0.3, 1.5, _m("throw_range", _m("attack_range", RANGE)))
	game.sfx.play("throw")
	game.feedback.muzzle(position + facing * 0.7 + Vector3(0, 0.9, 0), facing, EDGE)
	var shot := shoot(position + facing * 0.3, facing, {"speed": 34.0 * _m("throw_speed", 1.0), "range": reach, "size": 0.38, "damage": _m("sword_damage", data["damage"]), "kind": data["kind"],
		"tags": ["attack", "step%d" % attack_step], "color": EDGE, "look": "blade", "pierce": 99})
	shot.spec["end"] = _plant.bind(shot)
	shot.spec["cursor"] = game.input.cursor
	_air.append(shot)


func _plant(at: Vector3, shot: HeroShot = null) -> void:
	_air.erase(shot)
	while stuck.size() >= most():
		_drop(stuck[0])
	var spot := Shapes.clamp_room(at, radius)
	var node := _make_sword(Color(0.5, 0.95, 1.0))
	node.rotation = Vector3(deg_to_rad(68.0), Shapes.yaw(shot.direction) if shot != null else 0.0, 0)
	add_child(node)
	node.global_position = spot + Vector3(0, 0.55, 0)
	var ring := Shapes.sector(0.62, 360.0, Color(EDGE, 0.75), 0.48)
	ring.top_level = true
	node.add_child(ring)
	ring.global_position = spot + Vector3(0, 0.05, 0)
	ring.global_rotation = Vector3.ZERO
	stuck.append({"at": spot, "left": _m("hover_time", PLANT_TIME), "age": 0.0, "node": node, "ring": ring})
	game.feedback.spark(spot + Vector3(0, 0.3, 0), EDGE)
	if shot != null and shot == _booked:
		# 미리 눌러 둔 Q를 지금 누른 것으로 친다
		_unbook(false)
		_sure = stuck[-1]
		_sure["early"] = _booked_for > timing(EARLY)
		buffer = &"skill_q"
		buffer_time = Balance.BUFFER
	if has("baekha_quake"):
		SwordFall.rain(game.feedback, spot, 1.9, 7, Color(0.5, 0.95, 1.0))
		blast(spot, 1.9, 8.0, "slash", ["attack", "light"])


func _drop(item: Dictionary) -> void:
	stuck.erase(item)
	if is_same(aimed, item):
		aimed = {}
	game.feedback.puff(item["at"], 0.6, EDGE)
	(item["node"] as Node).queue_free()


## 청명검의 마지막 타격에 가진 검과 꽂힌 검이 모두 검기를 보탠다. 검은 제자리에 남는다
func _join() -> void:
	var from: Array[Vector3] = []
	for i in held:
		from.append(position + facing.rotated(Vector3.UP, PI * 0.5) * (i - (held - 1) * 0.5) * 0.6)
	for item in stuck:
		from.append(item["at"])
	for at in from:
		var target := nearest_foe(at, 8.0)
		if target != null:
			shoot(at, Shapes.flat_dir(at, target.position, facing), {"speed": 27.0, "range": 9.0, "size": 0.25, "damage": _m("sword_damage", 6.0), "kind": "shot", "tags": ["attack", "step3", "light"],
				"color": Color(0.6, 0.9, 1.0), "look": "blade", "homing": 200.0})


func landed_hit(hit: Combat.Hit, _enemy: Enemy, dealt: float) -> void:
	if drawn and dealt > 0.0 and not hit.tags.has("status"):
		stain += _m("stain_hit", DRAW_HIT)


# --- 우클릭: 흘려 베기 ---

func guard_speed() -> float:
	return 3.4


func guard_look() -> Array:
	return ["baekha", clampi(held + coming.size(), 1, MOST)]


func guard_turn() -> float:
	return _spin


## 날아간 검을 모두 불러들인다. 돌아오는 길의 적을 벤다
func _guard_began() -> void:
	if stuck.is_empty() and _air.is_empty():
		return
	for shot in _air:
		shot.done = true
		_call_in(Vector3(shot.position.x, 0, shot.position.z))
	_air.clear()
	_unbook()
	for item in stuck:
		_call_in(item["at"])
		(item["node"] as Node).queue_free()
	stuck.clear()
	aimed = {}
	game.sfx.play("swish")


func _call_in(from: Vector3) -> void:
	var node := _make_sword(EDGE)
	add_child(node)
	node.global_position = from + Vector3(0, 0.9, 0)
	if Look.can_draw():
		Voxel.trail(node, EDGE, 0.12, 12, 0.26)
	coming.append({"at": from, "node": node, "hit": []})


## 공격을 흘리며 둘레를 원으로 베고, 가진 검들이 때린 적에게 날아간다
func _blocked(hit: Combat.Hit) -> void:
	var reach := _m("riposte_radius", CIRCLE)
	game.feedback.slash(position, facing, 1, reach, 360.0, EDGE)
	game.feedback.slash(position, -facing, 2, reach * 0.8, 360.0, Color(0.8, 0.9, 1.0))
	game.feedback.bloom("swirl", position, reach * 0.7, EDGE, [1.8])
	var power := _m("riposte", 11.0)
	blast(position, reach, power, "slash", ["magic"])
	var foe := hit.attacker as Enemy
	var target := foe if foe != null and not foe.dead else nearest_foe(position, 9.0)
	var many := clampi(held + coming.size(), 1, most())
	if target != null:
		for i in many:
			var way := Shapes.flat_dir(position, target.position, facing).rotated(Vector3.UP, (i - (many - 1) * 0.5) * 0.5)
			shoot(position, way, {"speed": 27.0, "range": 12.0, "size": 0.25, "damage": power, "kind": "slash", "tags": ["magic"] if i == 0 else ["magic", "light"], "color": Color(0.6, 0.9, 1.0), "look": "blade", "homing": 320.0})
	if has("baekha_calm"):
		stain = maxf(stain - 15.0, 0.0)


# --- Q: 어검경공 ---

func is_out() -> bool:
	return not stuck.is_empty() or not _air.is_empty()


## 가장 나중에 꽂힌 검의 자리
func away_point() -> Vector3:
	return stuck[-1]["at"] if not stuck.is_empty() else position


func away_points() -> Array[Vector3]:
	var out: Array[Vector3] = []
	for sword in stuck:
		out.append(sword["at"])
	return out


func q_windup() -> float:
	return 0.0


## 커서가 올라간 검. 없으면 바라보는 쪽에 놓인 검
func pick() -> Dictionary:
	if not _sure.is_empty() and stuck.has(_sure):
		return _sure
	var best := {}
	var near_by := HOVER
	for item in stuck:
		var gap := Shapes.flat_distance(item["at"], game.input.cursor)
		if gap < near_by:
			near_by = gap
			best = item
	if not best.is_empty():
		return best
	var most_turn := deg_to_rad(LOOK)
	for item in stuck:
		var turn := facing.angle_to(Shapes.flat_dir(position, item["at"], -facing))
		if turn < most_turn:
			most_turn = turn
			best = item
	return best


func q_ready() -> bool:
	return (leaps > 0 or q_cooldown <= Balance.EPS) and not pick().is_empty()


func _ignores(action: StringName) -> bool:
	# 날아가는 검에 눌러 둔 Q는 _book이 따로 들고 있다가 꽂히는 순간에 쓴다
	return super(action) or (action == &"skill_q" and (_booked != null or stuck.is_empty() and not _air.is_empty()))


func _read_input(input: PlayerInput) -> void:
	if input.was_pressed(&"skill_q") and _booked == null and not super._ignores(&"skill_q") and not dead and state != State.LEAP:
		_book(_flying())
	super(input)


## Q를 미리 걸 수 있는 날아가는 검. 커서가 꽂힌 검에 더 가까우면 그 검을 고른 것이므로 없다
func _flying() -> HeroShot:
	var best: HeroShot = null
	var near_by := HOVER
	for shot in _air:
		# 사거리보다 먼 곳에 커서를 두고 던졌으면 던질 때의 커서와도 견준다
		var gap := minf(Shapes.flat_distance(_landing(shot), game.input.cursor), Shapes.flat_distance(shot.spec["cursor"], game.input.cursor))
		if gap < near_by:
			near_by = gap
			best = shot
	for item in stuck:
		if Shapes.flat_distance(item["at"], game.input.cursor) < near_by:
			return null
	if best != null:
		return best
	for i in range(_air.size() - 1, -1, -1):
		if facing.angle_to(Shapes.flat_dir(position, _landing(_air[i]), -facing)) < deg_to_rad(LOOK):
			return _air[i]
	return _air[-1] if not _air.is_empty() and pick().is_empty() else null


## 날아가는 검이 꽂힐 자리
func _landing(shot: HeroShot) -> Vector3:
	var at := shot.position + shot.direction * maxf(float(shot.spec["range"]) - shot.travelled, 0.0)
	return Shapes.clamp_room(Vector3(at.x, 0, at.z), radius)


func _book(shot: HeroShot) -> void:
	if shot == null or not (leaps > 0 or q_cooldown <= Balance.EPS):
		return
	_booked = shot
	_booked_for = 0.0
	deeds += 1
	game.feedback.hoop(_landing(shot), 0.9, EDGE)


func _unbook(all: bool = true) -> void:
	_booked = null
	if all:
		_sure = {}


func _fire_q() -> void:
	var item := pick()
	if item.is_empty():
		return
	if leaps <= 0:
		# 처음 쓰는 순간 꽂혀 있던 검의 수만큼 이어 쓸 수 있다
		leaps = stuck.size()
		q_cooldown = _m("throw_cooldown", 5.0)
		game.event("throw", {"pos": position, "dir": facing})
	leaps -= 1
	leap_time = CHAIN
	_goal = item
	_sure = {}
	_good = item["age"] <= timing(CATCH) and not item.get("early", false)
	if _good:
		perfect()
	game.sfx.play("swish")
	leap_to(item["at"], RUSH * (1.6 if _good else 1.0) * _m("rush_power", 1.0), 32.0)


## 어검경공: 지나간 길에 검격이 어지럽게 그어진다
func _show_rush(from: Vector3, to: Vector3, width: float) -> void:
	game.feedback.cuts(from, to, width, EDGE)
	game.feedback.slash(to, Shapes.flat_dir(from, to, facing), 3, 2.2, 260.0, Color(0.8, 0.95, 1.0))


func _landed(_blocker: Enemy) -> void:
	if stuck.has(_goal):
		stuck.erase(_goal)
		(_goal["node"] as Node).queue_free()
		held = mini(held + 1, most())
	_goal = {}
	game.sfx.play("catch")
	game.event("catch", {"pos": position})
	if _good:
		q_cooldown *= 0.4
	if has("baekha_wind"):
		game.feedback.bloom("swirl", position, 3.0, EDGE, [1.4])
		blast(position, 3.0, 22.0, "heavy", ["q", "leap"])


# --- E: 청명검 해방 ---

func e_over() -> float:
	return 8.0


func _can_start(action: StringName) -> bool:
	if action == &"skill_e" and drawn and not dead and state != State.LEAP:
		return true
	return super(action)


func _start(action: StringName) -> void:
	if action == &"skill_e" and drawn:
		buffer = &""
		_sheathe(true)
		return
	super(action)


func _fire_e() -> void:
	drawn = true
	e_time = 60.0
	combo_next = 1
	game.sfx.play("zap")
	game.feedback.bloom("swirl", position, 2.4, EDGE, [2.8], 0.6)
	game.feedback.bolts(position, 2.6, EDGE, 5)
	set_boon("baekha_drawn", [{"stat": "damage", "add": _m("drawn_power", 0.4)}, {"stat": "attack_speed", "add": 0.2}, {"stat": "move_speed", "add": 0.1}])


## 스스로 거두면 쌓인 만큼 베고, 못 거두면 체력을 잃는다
func _sheathe(willing: bool) -> void:
	drawn = false
	e_time = 0.0
	if state == State.ATTACK:
		_enter(State.FREE)
	combo_next = 1
	e_cooldown = _m("e_cooldown", 16.0)
	set_boon("baekha_drawn", [])
	var reach := _m("e_radius", 4.5)
	if willing:
		game.feedback.shockwave(position, reach, tone())
		game.feedback.bloom("storm", position, reach, EDGE, [], 0.6)
		game.feedback.shake(0.3, 0.3)
		game.sfx.play("shock")
		blast(position, reach, 24.0 + stain * _m("sheathe_power", 0.9), "shock", ["e"])
		hitstop = 0.08
		if has("baekha_clean"):
			heal(stain * 0.06)
		stain *= 0.4
	else:
		var lost := minf(max_hp() * _m("stain_price", 0.18), hp - 1.0)
		hp -= lost
		game.stats["taken"] += lost
		start_flash(Color(0.3, 0.9, 1.0), 0.2)
		game.sfx.play("hurt")
		stain = 40.0
	game.event("e_end", {"pos": position, "radius": reach})


func _tick_own(delta: float) -> void:
	if _booked != null:
		_booked_for += delta
		if not _booked in _air:
			_unbook()
	if buffer != &"skill_q":
		_sure = {}
	if held < most():
		refill -= delta
		if refill <= 0.0:
			held += 1
			refill = _m("sword_refill", REFILL) if held < most() else 0.0
	leap_time = maxf(leap_time - delta, 0.0)
	if leap_time <= 0.0 or stuck.is_empty() and _air.is_empty():
		leaps = 0
	aimed = pick()
	if drawn:
		stain += _m("stain_rate", DRAW_RATE) * delta
		if stain >= DRAW_MAX:
			_sheathe(false)
		elif game.phase == Game.Phase.READY and game.host != null:
			_sheathe(true)
	else:
		stain = maxf(stain - CALM * delta, 0.0)


## 빌려주는 검: 꽂힌 검 곁에 선 동료가 강해진다
var _lend: float = 0.0
const LEND_REACH := 3.5


func _tick_lend(delta: float) -> void:
	_lend -= delta
	if _lend > 0.0 or not has("baekha_lend"):
		return
	_lend = 0.3
	for mate in mates():
		if stuck.any(func(item: Dictionary) -> bool: return Shapes.flat_distance(item["at"], mate.position) <= LEND_REACH):
			for_mate(mate, mate.set_boon.bind("baekha_lend", [{"stat": "damage", "add": 0.18}], 0.5))
			if game.feedback.calm("lend_%d" % game.seat_of(mate).index, 2.0):
				hand_over(mate, "빌려주는 검")


func _tick_props(delta: float) -> void:
	_tick_lend(delta)
	for item: Dictionary in stuck.duplicate():
		item["left"] -= delta
		item["age"] += delta
		if item["left"] <= 0.0 and not (state == State.LEAP and is_same(item, _goal)):
			_drop(item)
			continue
		var ring: Node3D = item["ring"]
		var on: bool = is_same(item, aimed)
		ring.scale = Vector3.ONE * ((1.55 + 0.12 * sin(_spin * 3.0)) if on else 1.0)
		# 곧 사라질 검은 깜박인다
		(item["node"] as Node3D).visible = item["left"] > 2.0 or fmod(item["left"], 0.3) > 0.1
	for item: Dictionary in coming.duplicate():
		_bring(item, delta)
	_spin += delta * (9.0 if is_blocking() else 1.6)
	_float(delta)


func _bring(item: Dictionary, delta: float) -> void:
	var from: Vector3 = item["at"]
	var here := Vector3(position.x, 0, position.z)
	var to := from.move_toward(here, RECALL_SPEED * delta)
	item["at"] = to
	var node: Node3D = item["node"]
	node.global_position = to + Vector3(0, 0.9, 0)
	node.rotation.y = Shapes.yaw(Shapes.flat_dir(from, here, facing))
	for enemy: Enemy in game.enemies.duplicate():
		if not enemy.targetable or enemy.dead or (item["hit"] as Array).has(enemy):
			continue
		var close := Geometry3D.get_closest_point_to_segment(Vector3(enemy.position.x, 0, enemy.position.z), from, to)
		if Shapes.flat_distance(close, enemy.position) <= 0.5 + enemy.radius:
			(item["hit"] as Array).append(enemy)
			game.combat.apply(enemy, _m("sword_damage", _m("recall_damage", RECALL)), "slash", from, self, ["magic", "light"])
	if to.distance_to(here) < 0.3:
		coming.erase(item)
		node.queue_free()
		held = mini(held + 1, most())
		game.sfx.play("catch")


## 가진 검은 등 뒤에 떠 있고, 막는 동안에는 둘레를 돈다
func _float(delta: float) -> void:
	for i in _swords.size():
		var sword := _swords[i]
		sword.visible = i < held
		var goal: Vector3
		if is_blocking():
			var a := _spin + TAU * i / maxi(held, 1)
			goal = position + Vector3(sin(a), 0, cos(a)) * 1.2 + Vector3(0, 0.9, 0)
			sword.rotation = Vector3(0, a + PI * 0.5, 0)
		else:
			var side := (i - (held - 1) * 0.5) * 0.55
			goal = position - facing * 0.75 + facing.rotated(Vector3.UP, PI * 0.5) * side + Vector3(0, 1.5 + sin(_spin + i) * 0.08, 0)
			sword.rotation = Vector3(0, Shapes.yaw(facing), 0)
		sword.global_position = goal if sword.global_position.distance_to(goal) > 6.0 or is_blocking() else sword.global_position.lerp(goal, minf(delta * 14.0, 1.0))


# --- 화면 ---

func slots() -> Array[Dictionary]:
	var out := super()
	out[0].merge({"name": "청명검 연격", "bright": true} if drawn else {"name": "어검 투척", "sub": "검 %d" % held}, true)
	out[1].merge({"name": "흘려 베기", "sub": "회수 %d" % stuck.size() if not stuck.is_empty() else ""}, true)
	out[2]["name"] = "어검경공"
	if leaps > 0:
		out[2]["left"] = 0.0
	if not stuck.is_empty() and out[2]["left"] <= 0.0:
		out[2].merge({"icon": "flight", "bright": not aimed.is_empty(), "sub": "%d번" % (leaps if leaps > 0 else stuck.size())}, true)
	out[3].merge({"name": "청명검 해방", "sub": "거두기" if drawn else ""}, true)
	return out


## 발밑의 검: 가진 검은 밝고, 차오르는 칸은 어둡다
func near() -> Array[Dictionary]:
	var tints: Array = []
	tints.resize(held)
	tints.fill(EDGE)
	return [{"pips": most(), "value": float(held), "tints": tints}]


func gauge() -> Dictionary:
	return {"value": stain, "max": DRAW_MAX, "color": Color(0.35, 0.85, 1.0) if stain < 70.0 else Color(1.0, 0.35, 0.45),
		"text": "잠식 — E로 거두지 않으면 체력을 잃습니다" if drawn and stain >= 70.0 else "잠식", "marks": [70.0]}


func guide() -> Array[String]:
	return ["좌클릭  어검 투척 (커서가 있는 곳에 검을 던져 꽂습니다)", "우클릭  흘려 베기 (꽂힌 검을 모두 거두고, 금빛 고리가 조여 올 때 누르면 공격을 흘리며 주변을 벱니다)", "Q  어검경공 (꽂힌 검에 커서를 올리고 누르면 그 검으로 날아갑니다. 날아가는 검에 미리 눌러 두면 꽂히자마자 날아갑니다)", "E  청명검 해방 → 좌클릭이 강한 검격으로 바뀝니다. 다시 누르면 거두기"]
