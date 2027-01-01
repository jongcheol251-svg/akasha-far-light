class_name Louis
extends Hero
## 루이: 마법공학자. 대검 스크류드라이버를 크게 휘둘러 전하를 모으고, 그 전하로 마법을 쓴다.
## 우클릭을 길게 누르면 술식을 겹겹이 두르고 번개의 창을 던진다. 볼트가 새긴 마법진을 창이 지나가면 마법진이 터진다.
## E는 누르고 있는 동안 겨눈 곳의 마법진에 전하를 쏟아 키우고, 놓으면 모두를 번개로 이은 뒤 그 자리에 큰 벼락을 떨어뜨린다

const CHARGE_MAX := 100.0
const CHARGE_HIT := 7.0
const VOLT_TIME := 6.0
const VOLT_RANGE := 9.0
const ARC_BEAT := 0.4
const ARC_DAMAGE := 7.0
## 바닥에 새긴 마법진: 저절로 벼락을 떨어뜨리고, 번개의 창이 지나가면 터진다
const GADGETS := 2
const GADGET_TIME := 14.0
const CIRCLE_BEAT := 2.4
const CIRCLE_REACH := 5.0
const CIRCLE_SPLASH := 1.6
const CIRCLE_DAMAGE := 20.0
const CIRCLE_BURST := 34.0
const CIRCLE_WIDE := 2.8
## 번개의 창: 누른 지 몇 초에 술식이 몇 겹인가, 겹마다의 피해와 굵기와 전하
const LAYERS := [0.5, 1.0, 1.55]
const SPEAR := [44.0, 86.0, 150.0]
const SPEAR_WIDE := [0.5, 0.7, 0.95]
const SPEAR_COST := 12.0
const SPEAR_RANGE := 14.0
## 창이 마법진을 지날 때마다 세지는 비율
const SPEAR_LIFT := 0.25
const E_DAMAGE := 26.0
## 벼락: 쏟은 전하가 없을 때와 가득할 때의 반지름, 가득 쏟는 데 걸리는 시간, 누르고 있을 수 있는 시간
const STORM := 60.0
const STORM_WAIT := 0.35
const STORM_WIDE := [2.4, 5.2]
const STORM_RANGE := 11.0
const POUR_TIME := 1.5
const POUR_MOST := 5.0
## 처음 이만큼만 맞지 않는다
const E_SAFE := 0.35
## 톱니 맞물림: 세 번째 타격의 준비 중 이 구간에서 좌클릭을 놓는다
const GEAR := [0.19, 0.38]

var charge: float = 0.0
var volt_out: bool = false
var volt_flying: bool = false
var volt_time: float = 0.0
## 새겨 둔 마법진: {at, left, beat, node}
var gadgets: Array[Dictionary] = []
## 술식을 두르는 동안 누르고 있은 시간. 두르지 않으면 0
var chant: float = 0.0
## 떨어질 벼락: {at, left, damage, node}
var storms: Array[Dictionary] = []
## 이번 E에 쏟은 전하와, 벼락이 떨어질 자리를 보여 주는 마법진
var poured: float = 0.0
var _spot: Node3D
var _seal: Node3D
var _volt: Pet
var _arc_beat: float = 0.0
var _was_held: bool = false
var _meshed: bool = false
var _tried: bool = false


func color() -> Color:
	return Color(0.16, 0.28, 0.7)


func e_color() -> Color:
	return Color(0.4, 0.9, 1.0, 0.5)


func _build() -> void:
	_volt = Pet.new()
	add_child(_volt)
	_volt.setup(game, "spirit_volt", Color(0.4, 0.85, 1.0), 0.55)


func _reset_own() -> void:
	charge = 0.0
	volt_out = false
	volt_flying = false
	_meshed = false
	for item in gadgets:
		item["node"].queue_free()
	gadgets.clear()
	for item in storms:
		item["node"].queue_free()
	storms.clear()
	chant = 0.0
	poured = 0.0
	_volt.global_position = position + Vector3(0.8, 0, 0.5)


func _carry() -> Array[StringName]:
	return [&"charge"]


func add_charge(amount: float) -> void:
	charge = clampf(charge + amount * _m("charge_gain", 1.0), 0.0, CHARGE_MAX)


# --- 좌클릭: 스크류드라이버 ---

func attacks() -> Array:
	return [
		{"windup": 0.22, "active": 0.10, "recovery": 0.20, "damage": 34.0, "range": 3.7, "angle": 190.0, "step": 0.4, "kind": "heavy"},
		{"windup": 0.22, "active": 0.10, "recovery": 0.20, "damage": 34.0, "range": 3.7, "angle": 190.0, "step": 0.4, "kind": "heavy"},
		{"windup": 0.48, "active": 0.12, "recovery": 0.28, "damage": 84.0, "range": 4.3, "angle": 210.0, "step": 0.9, "kind": "heavy"},
	]


func gear_window() -> Array:
	var middle: float = (GEAR[0] + GEAR[1]) * 0.5
	var half := timing((GEAR[1] - GEAR[0]) * 0.5)
	return [maxf(middle - half, 0.04), minf(middle + half, 0.47)]


func _winding() -> bool:
	return state == State.ATTACK and attack_step == 3 and state_time < attacks()[2]["windup"] and not _meshed


func clock() -> Array:
	return [state_time if _winding() else 0.0, gear_window()[0]]


func _watch_gear() -> void:
	var held := game.input.is_held(&"attack")
	var winding := _winding()
	_cue(clock()[0], clock()[1])
	if winding:
		if _was_held and not held and not _tried:
			_tried = true
			var span := gear_window()
			if state_time >= span[0] and state_time <= span[1]:
				# 맞물렸다: 기다리지 않고 곧바로 내려친다
				_meshed = true
				say("맞물림!", Color(1.0, 0.88, 0.4))
				state_time = attacks()[2]["windup"] - 0.001
				perfect()
			else:
				say("일찍 놓음" if state_time < span[0] else "늦게 놓음", Color(0.7, 0.72, 0.82))
	else:
		_tried = false
	_was_held = held


func swing_sound() -> String:
	return "swing_big" if attack_step == 3 else "swing_axe"


func _strike_began(data: Dictionary) -> void:
	super(data)
	if attack_step == 3:
		# 내려친 자리에서 번개가 땅을 타고 번진다
		game.feedback.bolts(position + facing * 2.0, 2.4, Color(0.5, 0.95, 1.0), 6)
	if has("louis_spear") and attack_step == 3:
		shoot(position, facing, {"speed": 32.0, "range": 9.0, "size": 0.4, "damage": 24.0, "kind": "slash", "tags": ["attack", "step3", "lightning"], "color": Color(0.6, 0.95, 1.0), "look": "spear", "pierce": 99, "lit": []})


func _strike(data: Dictionary) -> void:
	if attack_step == 3 and _meshed:
		data = data.duplicate()
		data["damage"] *= _m("gear_power", 1.4)
	super(data)


func _end_attack(input: PlayerInput) -> void:
	super(input)
	if state != State.ATTACK or attack_step != 3:
		_meshed = false


func landed_hit(hit: Combat.Hit, enemy: Enemy, dealt: float) -> void:
	if dealt <= 0.0:
		return
	if hit.tags.has("attack") and not hit.tags.has("effect"):
		add_charge(CHARGE_HIT + (8.0 if _meshed else 0.0))
	# 쓰러뜨린 기계는 해체해서 전하로 바꾼다
	if enemy.dead and enemy.tags.has("machine"):
		add_charge(12.0)


# --- 우클릭: 역전류 ---

func _blocked(_hit: Combat.Hit) -> void:
	var spent := minf(charge, _m("ground_cost", 20.0))
	charge -= spent
	var most := 3 + (2 if has("louis_ground") else 0)
	var hit := 0
	for enemy in foes_in(position, 5.0):
		if hit >= most:
			break
		hit += 1
		game.feedback.line(position, enemy.position, Color(0.5, 0.9, 1.0))
		game.combat.apply(enemy, 14.0 + spent * 0.7, "slash", position, self, ["magic", "lightning"])
	game.sfx.play("zap")


# --- 우클릭 길게: 번개의 창 ---

func _may_channel() -> bool:
	return true


## 지금 술식이 몇 겹인가. 전하가 모자라면 더 겹치지 않는다(첫 겹은 언제나)
func layers() -> int:
	if chant <= 0.0:
		return 0
	var pace := 1.0 + _m("chant_speed", 0.0)
	var most := clampi(int(charge / SPEAR_COST), 1, LAYERS.size())
	var out := 1
	for i in range(1, most):
		if chant >= LAYERS[0] + (LAYERS[i] - LAYERS[0]) / pace - Balance.EPS:
			out = i + 1
	return out


func _channel(input: PlayerInput) -> void:
	var was := layers()
	chant = maxf(chant, LAYERS[0]) + _tick
	_face_cursor()
	var now := layers()
	if now > was:
		game.sfx.play("zap")
		game.feedback.hoop(position, 1.0 + 0.45 * now, Color(0.5, 0.95, 1.0))
	if input.is_held(&"guard"):
		return
	_leave()
	_throw_spear(now)
	_enter(State.THROW_RECOVER)


func _leave() -> void:
	super()
	chant = 0.0
	# 벼락을 떨어뜨리지 않고 그만두면 쏟던 전하를 거둔다
	charge = minf(charge + poured, CHARGE_MAX)
	poured = 0.0


func _throw_spear(step: int) -> void:
	charge -= minf(charge, SPEAR_COST * step)
	var damage: float = SPEAR[step - 1] * _m("spear_power", 1.0)
	var wide: float = SPEAR_WIDE[step - 1]
	game.sfx.play("shock" if step == 3 else "zap")
	game.feedback.shake(0.12 * step, 0.2)
	game.feedback.bolts(position + facing * 0.8, 0.8 + 0.5 * step, Color(0.6, 1.0, 1.0), 3 + step)
	shoot(position + facing * 0.5, facing, {"speed": 36.0, "range": SPEAR_RANGE, "size": wide, "damage": damage, "kind": "heavy", "tags": ["magic", "lightning"],
		"color": Color(0.55, 0.95, 1.0), "look": "spear", "pierce": 99, "lit": []})
	hitstop = 0.03 * step


## 창이 지나가는 마법진을 터뜨린다
func _light_circles() -> void:
	for shot in shots:
		if not shot.spec.has("lit"):
			continue
		for item in gadgets:
			if shot.spec["lit"].has(item) or Shapes.flat_distance(shot.position, item["at"]) > 1.5 + shot.spec["size"]:
				continue
			shot.spec["lit"].append(item)
			shot.spec["damage"] *= 1.0 + SPEAR_LIFT
			game.feedback.bolts(item["at"], CIRCLE_WIDE, Color(0.6, 1.0, 1.0), 7)
			game.feedback.fall(item["at"], Color(0.8, 1.0, 1.0))
			game.sfx.play("shock")
			blast(item["at"], CIRCLE_WIDE, CIRCLE_BURST * _m("gadget_damage", 1.0), "heavy", ["magic", "lightning"])


## 맞아도 영창이 끊기지 않는다. 피해는 그대로 받는다
func receive(hit: Combat.Hit) -> Dictionary:
	if state == State.E_WINDUP and state_time > E_SAFE:
		return _bear(hit)
	var held := chant if state == State.GUARD_WINDUP else 0.0
	var out := super(hit)
	if held > 0.0 and state == State.HURT and not dead:
		guard_cooldown = 0.0
		_enter(State.GUARD_WINDUP)
		chant = held
	return out


## 전하를 쏟는 동안에도 맞는다. 쏟은 것과 마법진은 그대로 남는다
func _bear(hit: Combat.Hit) -> Dictionary:
	var spent := poured
	var left := charge
	var since := state_time
	state = State.FREE
	var out := super.receive(hit)
	if dead:
		return out
	_enter(State.E_WINDUP)
	state_time = since
	poured = spent
	charge = left
	return out


# --- Q: 볼트 ---

func away() -> bool:
	return volt_out or volt_flying


func can_again() -> bool:
	return volt_out


func away_point() -> Vector3:
	return Vector3(_volt.global_position.x, 0, _volt.global_position.z)


func _ignores(action: StringName) -> bool:
	return super(action) or (action == &"skill_q" and volt_flying)


func _fire_q() -> void:
	q_cooldown = _m("throw_cooldown", 5.0)
	volt_flying = true
	game.sfx.play("zap")
	game.event("throw", {"pos": position, "dir": facing})
	var reach := clampf(Shapes.flat_distance(position, game.input.point), 2.0, _m("throw_range", VOLT_RANGE))
	shoot(position + facing * 0.4, facing, {"speed": 26.0 * _m("throw_speed", 1.0), "range": reach, "size": 0.5, "damage": 16.0, "kind": "slash", "tags": ["q", "throw", "lightning"],
		"color": Color(0.5, 0.95, 1.0), "look": "orb", "pierce": 99, "end": _settle})


func _settle(at: Vector3) -> void:
	volt_flying = false
	volt_out = true
	volt_time = _m("hover_time", VOLT_TIME)
	_volt.global_position = Shapes.clamp_room(at, 0.4)
	_volt.strike = 0.3
	_place(_volt.global_position)


## 볼트가 선 자리에 번개 마법진을 새긴다
func _place(at: Vector3) -> void:
	var most := int(_m("gadget_max", GADGETS))
	while gadgets.size() >= most:
		gadgets.pop_front()["node"].queue_free()
	var node := Node3D.new()
	node.top_level = true
	node.add_child(_circle(1.5))
	add_child(node)
	node.global_position = Vector3(at.x, 0.05, at.z)
	gadgets.append({"at": Vector3(at.x, 0, at.z), "left": _m("gadget_time", GADGET_TIME), "beat": 0.6, "node": node})


## 바닥에 빛나는 마법진. 그릴 수 없으면 고리로 대신한다
func _circle(radius: float) -> Node3D:
	if Look.can_draw():
		return Voxel.solid("circle", [snappedf(radius, 0.1), Color(0.5, 0.95, 1.0)])
	return Shapes.sector(radius, 360.0, Color(0.5, 0.95, 1.0, 0.8), 0.9)


func _again() -> void:
	leap_to(away_point(), 24.0, 34.0, false)


## 볼트에게 번개처럼 옮겨 간다
func _show_rush(from: Vector3, to: Vector3, width: float) -> void:
	for i in 3:
		game.feedback.line(from, to, Color(0.5, 0.95, 1.0))
	game.feedback.along("streak", from, to, width, Color(0.5, 0.95, 1.0))
	game.feedback.bolts(to, 2.2, Color(0.6, 1.0, 1.0), 5)


func _landed(_blocker: Enemy) -> void:
	_call_back()
	if has("louis_boom"):
		game.feedback.bolts(position, 3.0, Color(0.5, 0.95, 1.0))
		blast(position, 3.0, 26.0, "heavy", ["q", "leap", "lightning"])


## 공동 배선: 이 거리 안의 동료에게도 번개를 잇는다
const WIRE_REACH := 12.0


func _call_back() -> void:
	volt_out = false
	game.event("catch", {"pos": position})


# --- E: 모든 톱니 ---

func e_over() -> float:
	return 16.0


func _nodes() -> Array[Vector3]:
	var out: Array[Vector3] = [position]
	for item in gadgets:
		out.append(item["at"])
	if volt_out:
		out.append(away_point())
	return out


## 벼락이 떨어질 바닥의 자리. 마우스나 오른쪽 스틱이 가리키는 곳이다
func storm_at() -> Vector3:
	var at := position + ((game.input.cursor - position) * Vector3(1, 0, 1)).limit_length(STORM_RANGE)
	return Arena.clamp_walls(Vector3(at.x, 0, at.z), 0.3)


func storm_wide() -> float:
	return lerpf(STORM_WIDE[0], STORM_WIDE[1], poured / CHARGE_MAX)


## 게임패드의 오른쪽 스틱이 적에게 붙지 않고 바닥의 자리를 자유롭게 옮긴다
func placing() -> float:
	return STORM_RANGE if state == State.E_WINDUP else 0.0


## 누르고 있는 동안 전하를 쏟는다. 마법진이 커지고 벼락이 세진다. 놓으면 떨어진다
func _wind_e(input: PlayerInput) -> void:
	var held := input.is_held(&"skill_e")
	if held:
		var more := minf(charge, CHARGE_MAX / POUR_TIME * (1.0 + _m("chant_speed", 0.0)) * _tick)
		if charge > 0.0 and charge - more <= 0.0:
			game.sfx.play("zap")
		charge -= more
		poured += more
	if state_time >= POUR_MOST or not held and _done(e_windup()):
		super(input)


func _pace_of() -> float:
	return _m("move_speed", attack_speed()) if state == State.E_WINDUP else super()


## 쏟다가도 대쉬로 그만둘 수 있다
func _can_start(action: StringName) -> bool:
	if action == &"dash" and state == State.E_WINDUP and state_time > E_SAFE and not dead:
		return dash.cooldown <= Balance.EPS
	return super(action)


## 쏟는 동안에는 팔을 든 채로 있는다
func pose() -> Array:
	return ["burst", mini(super()[1], 1)] if state == State.E_WINDUP else super()


func _fire_e() -> void:
	var points := _nodes()
	var power: float = poured * _m("charge_power", 0.4)
	var at := storm_at()
	var wide := storm_wide()
	var damage := E_DAMAGE + power
	var hit := {}
	for i in points.size():
		var a := points[i]
		var b := points[(i + 1) % points.size()]
		if points.size() > 1:
			game.feedback.line(a, b, Color(0.6, 1.0, 1.0))
		game.feedback.bolts(a, _m("e_radius", 4.2), Color(0.5, 0.95, 1.0), 8)
		game.feedback.fall(a, Color(0.8, 1.0, 1.0))
		for enemy: Enemy in game.enemies:
			if not enemy.targetable or enemy.dead:
				continue
			var close := Geometry3D.get_closest_point_to_segment(Vector3(enemy.position.x, 0, enemy.position.z), a, b)
			if Shapes.flat_distance(close, enemy.position) <= 1.2 + enemy.radius or Shapes.flat_distance(a, enemy.position) <= _m("e_radius", 4.2) + enemy.radius:
				hit[enemy] = int(hit.get(enemy, 0)) + 1
	game.sfx.play("shock")
	game.feedback.shake(0.4, 0.4)
	for enemy: Enemy in hit:
		# 여러 줄에 걸리면 줄마다 조금씩 더 아프다
		game.combat.apply(enemy, damage * (1.0 + 0.25 * mini(hit[enemy] - 1, 3)), "shock", position, self, ["e", "lightning"])
		if not enemy.dead and enemy.tags.has("machine"):
			enemy.stun = maxf(enemy.stun, 1.0)
	var node := Node3D.new()
	node.top_level = true
	node.add_child(_circle(wide))
	add_child(node)
	node.global_position = Vector3(at.x, 0.06, at.z)
	storms.append({"at": Vector3(at.x, 0, at.z), "left": STORM_WAIT, "damage": STORM + power * 2.6, "wide": wide, "node": node})
	charge = minf(charge + poured * _m("charge_keep", 0.0), CHARGE_MAX)
	poured = 0.0
	if has("louis_restart"):
		q_cooldown = 0.0
	hitstop = 0.1
	_spend_e(_m("e_radius", 4.2))


## 겨눈 곳에 떨어지는 큰 벼락
func _tick_storms(delta: float) -> void:
	for item: Dictionary in storms.duplicate():
		item["left"] -= delta
		(item["node"] as Node3D).rotation.y += delta * 3.0
		if item["left"] > 0.0:
			continue
		storms.erase(item)
		item["node"].queue_free()
		for i in 3:
			game.feedback.fall(item["at"] + Vector3(0.5, 0, 0).rotated(Vector3.UP, TAU * i / 3.0), Color(0.85, 1.0, 1.0))
		game.feedback.bolts(item["at"], item["wide"], Color(0.6, 1.0, 1.0), 10)
		game.feedback.shockwave(item["at"], item["wide"], Color(0.5, 0.9, 1.0))
		game.feedback.shake(0.5, 0.4)
		game.sfx.play("shock")
		blast(item["at"], item["wide"], item["damage"], "shock", ["e", "lightning"])


var _tick: float = 0.0


func _tick_own(delta: float) -> void:
	_tick = delta
	_watch_gear()
	_show_seal(delta)
	_show_spot(delta)


## 영창하는 동안 발밑에서 겹겹이 커지는 마법진
func _show_seal(delta: float) -> void:
	var step := layers()
	if step == 0:
		if _seal != null:
			_seal.queue_free()
			_seal = null
		return
	if _seal == null or int(_seal.get_meta("step")) != step:
		if _seal != null:
			_seal.queue_free()
		_seal = Node3D.new()
		_seal.set_meta("step", step)
		for i in step:
			var ring := _circle(0.9 + 0.5 * i)
			ring.position.y = 0.05 + 0.02 * i
			_seal.add_child(ring)
		add_child(_seal)
	for i in _seal.get_child_count():
		(_seal.get_child(i) as Node3D).rotation.y += delta * (1.6 if i % 2 == 0 else -1.2)


## 벼락이 떨어질 자리의 마법진. 쏟은 만큼 커진다
func _show_spot(delta: float) -> void:
	if state != State.E_WINDUP:
		if _spot != null:
			_spot.queue_free()
			_spot = null
		return
	if _spot == null:
		_spot = Node3D.new()
		_spot.top_level = true
		_spot.add_child(_circle(STORM_WIDE[0]))
		var rim := Shapes.sector(1.0, 360.0, Color(0.75, 1.0, 1.0, 0.9), 0.95)
		rim.name = "rim"
		_spot.add_child(rim)
		add_child(_spot)
	var at := storm_at()
	_spot.global_position = Vector3(at.x, 0.08, at.z)
	var wide := storm_wide()
	(_spot.get_child(0) as Node3D).scale = Vector3.ONE * (wide / STORM_WIDE[0])
	(_spot.get_child(0) as Node3D).rotation.y += delta * (1.5 + 5.0 * poured / CHARGE_MAX)
	(_spot.get_node("rim") as Node3D).scale = Vector3(wide, 1, wide)


func _tick_props(delta: float) -> void:
	_light_circles()
	_tick_storms(delta)
	_volt.tick(delta)
	if volt_out:
		volt_time -= delta
		if volt_time <= 0.0 and state != State.LEAP:
			_call_back()
		_arc_beat -= delta
		if _arc_beat <= 0.0:
			_arc_beat = ARC_BEAT
			_arc(position, away_point(), _m("arc_damage", ARC_DAMAGE), ["q", "lightning", "light"])
			if has("louis_wire"):
				for mate in mates(WIRE_REACH):
					_arc(position, mate.position, _m("arc_damage", ARC_DAMAGE), ["q", "lightning", "light"])
	elif volt_flying:
		for shot in shots:
			if shot.spec.get("look", "") == "orb":
				_volt.global_position = Vector3(shot.position.x, 0, shot.position.z)
	else:
		_volt.go(position - facing * 0.9 + facing.rotated(Vector3.UP, PI * 0.5) * 0.7, 9.0, delta)
	for item: Dictionary in gadgets.duplicate():
		item["left"] -= delta
		item["beat"] -= delta
		if item["left"] <= 0.0:
			item["node"].queue_free()
			gadgets.erase(item)
			continue
		if item["beat"] > 0.0:
			continue
		var target := nearest_foe(item["at"], CIRCLE_REACH)
		item["beat"] = CIRCLE_BEAT * _m("gadget_beat", 1.0) if target != null else 0.2
		if target != null:
			var spot := target.position
			game.feedback.fall(spot, Color(0.7, 1.0, 1.0))
			game.feedback.bolts(spot, CIRCLE_SPLASH, Color(0.5, 0.95, 1.0), 4)
			for enemy in foes_in(spot, CIRCLE_SPLASH):
				game.combat.apply(enemy, _m("gadget_damage", CIRCLE_DAMAGE), "effect", item["at"], null, ["effect", "lightning"])


## 루이와 볼트 사이에 흐르는 번개
func _arc(from: Vector3, to: Vector3, damage: float, tags: Array[String]) -> void:
	if Shapes.flat_distance(from, to) < 0.6:
		return
	game.feedback.line(from, to, Color(0.45, 0.9, 1.0, 0.8))
	for enemy: Enemy in game.enemies.duplicate():
		if not enemy.targetable or enemy.dead:
			continue
		var close := Geometry3D.get_closest_point_to_segment(Vector3(enemy.position.x, 0, enemy.position.z), Vector3(from.x, 0, from.z), Vector3(to.x, 0, to.z))
		if Shapes.flat_distance(close, enemy.position) <= 0.5 + enemy.radius:
			game.combat.apply(enemy, damage, "shot", from, null, tags.duplicate())


# --- 화면 ---

func slots() -> Array[Dictionary]:
	var out := super()
	out[0]["name"] = "스크류드라이버"
	out[1]["name"] = "역전류"
	if chant > 0.0:
		out[1].merge({"name": "번개의 창", "bright": true, "sub": "%d겹" % layers()}, true)
	out[2]["name"] = "가라, 볼트"
	if volt_out:
		out[2].merge({"name": "번개 이동", "icon": "flash", "bright": true, "left": 0.0, "sub": "%.1f" % volt_time}, true)
	out[3].merge({"name": "모든 톱니", "sub": "마법진 %d" % gadgets.size()}, true)
	if state == State.E_WINDUP:
		out[3].merge({"bright": true, "sub": "%d%%" % roundi(poured)}, true)
	return out


## 몸을 두르는 톱니 고리. 바늘이 금빛 칸에 들어왔을 때 놓는다
func near() -> Array[Dictionary]:
	if chant > 0.0:
		var step := layers()
		var most := clampi(int(charge / SPEAR_COST), 1, LAYERS.size())
		return [{"pips": LAYERS.size(), "value": step, "tints": [Color(0.4, 0.8, 1.0), Color(0.5, 0.95, 1.0), Color(1.0, 0.9, 0.5)]},
			{"bar": clampf((chant - LAYERS[0]) * (1.0 + _m("chant_speed", 0.0)) / (LAYERS[2] - LAYERS[0]), 0.0, 1.0), "color": Color(0.5, 0.95, 1.0), "text": "놓으면 번개의 창" if step < most or step == LAYERS.size() else "전하가 모자랍니다"}]
	if state == State.E_WINDUP:
		return [{"bar": poured / CHARGE_MAX, "color": Color(0.5, 0.95, 1.0), "text": "놓으면 벼락" if charge > 0.0 else "전하를 모두 쏟았습니다"}]
	var full: float = attacks()[2]["windup"]
	if state != State.ATTACK or attack_step != 3 or state_time >= full:
		return []
	var span := gear_window()
	return [{"ring": true, "missed": _tried and not _meshed, "bar": state_time / full, "color": Color(1.0, 0.8, 0.4), "text": "금빛 칸에서 좌클릭 놓기", "window": [span[0] / full, span[1] / full]}]


func gauge() -> Dictionary:
	return {"value": charge, "max": CHARGE_MAX, "color": Color(0.4, 0.9, 1.0), "text": "전하"}


func guide() -> Array[String]:
	return ["좌클릭  대검 (맞히면 전하가 모입니다)", "우클릭  역전류 (금빛 고리가 조여 올 때 누르면 공격을 흘립니다)  길게 누르면 번개의 창", "Q  볼트가 마법진 새기기 → 다시 누르면 볼트에게 이동", "E  모든 톱니 (누르고 있으면 전하를 쏟아 마법진이 커지고, 놓으면 겨눈 곳에 큰 벼락이 떨어집니다)"]
