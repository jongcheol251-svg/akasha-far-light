class_name Louis
extends Hero
## 루이: 대검 스크류드라이버로 전하를 모으고, 번개 여우 볼트를 보내 번개로 잇고, 모든 톱니로 한꺼번에 연결한다

const CHARGE_MAX := 100.0
const CHARGE_HIT := 7.0
const VOLT_TIME := 6.0
const VOLT_RANGE := 9.0
const ARC_BEAT := 0.4
const ARC_DAMAGE := 7.0
const GADGETS := 2
const GADGET_TIME := 14.0
const E_DAMAGE := 34.0
## 톱니 맞물림: 세 번째 타격의 준비 중 이 구간에서 좌클릭을 놓는다
const GEAR := [0.16, 0.34]

var charge: float = 0.0
var volt_out: bool = false
var volt_flying: bool = false
var volt_time: float = 0.0
## 놓아둔 장치: {at, left, beat, node}
var gadgets: Array[Dictionary] = []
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
	_volt.global_position = position + Vector3(0.8, 0, 0.5)


func _carry() -> Array[StringName]:
	return [&"charge"]


func add_charge(amount: float) -> void:
	charge = clampf(charge + amount * _m("charge_gain", 1.0), 0.0, CHARGE_MAX)


# --- 좌클릭: 스크류드라이버 ---

func attacks() -> Array:
	return [
		{"windup": 0.14, "active": 0.10, "recovery": 0.13, "damage": 20.0, "range": 3.0, "angle": 140.0, "step": 0.35, "kind": "heavy"},
		{"windup": 0.14, "active": 0.10, "recovery": 0.13, "damage": 20.0, "range": 3.0, "angle": 140.0, "step": 0.35, "kind": "heavy"},
		{"windup": 0.42, "active": 0.11, "recovery": 0.24, "damage": 46.0, "range": 3.5, "angle": 120.0, "step": 0.8, "kind": "heavy"},
	]


func gear_window() -> Array:
	var middle: float = (GEAR[0] + GEAR[1]) * 0.5
	var half := timing((GEAR[1] - GEAR[0]) * 0.5)
	return [maxf(middle - half, 0.04), minf(middle + half, 0.41)]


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
	if has("louis_spear") and attack_step == 3:
		shoot(position, facing, {"speed": 32.0, "range": 9.0, "size": 0.35, "damage": 24.0, "kind": "slash", "tags": ["attack", "step3", "lightning"], "color": Color(0.6, 0.95, 1.0), "look": "blade", "pierce": 9})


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


## 볼트가 선 자리에 번개 장치를 놓는다
func _place(at: Vector3) -> void:
	var most := int(_m("gadget_max", GADGETS))
	while gadgets.size() >= most:
		gadgets.pop_front()["node"].queue_free()
	var node := Node3D.new()
	node.top_level = true
	node.add_child(Shapes.cylinder(0.32, 0.3, Color(0.75, 0.55, 0.28), Vector3(0, 0.15, 0)))
	node.add_child(Shapes.cylinder(0.09, 0.9, Color(0.5, 0.55, 0.65), Vector3(0, 0.6, 0)))
	var orb := Shapes.sphere(0.2, Color(0.5, 0.95, 1.0), Vector3(0, 1.15, 0))
	orb.material_override = Shapes.material(Color(0.5, 0.95, 1.0), true)
	node.add_child(orb)
	add_child(node)
	node.global_position = Vector3(at.x, 0, at.z)
	gadgets.append({"at": Vector3(at.x, 0, at.z), "left": _m("gadget_time", GADGET_TIME), "beat": 0.6, "node": node})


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


func _fire_e() -> void:
	var points := _nodes()
	var damage := E_DAMAGE + charge * _m("charge_power", 0.4)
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
	charge = charge * _m("charge_keep", 0.0)
	if has("louis_restart"):
		q_cooldown = 0.0
	hitstop = 0.1
	_spend_e(_m("e_radius", 4.2))


func _tick_own(_delta: float) -> void:
	_watch_gear()


func _tick_props(delta: float) -> void:
	_volt.tick(delta)
	if volt_out:
		volt_time -= delta
		if volt_time <= 0.0 and state != State.LEAP:
			_call_back()
		_arc_beat -= delta
		if _arc_beat <= 0.0:
			_arc_beat = ARC_BEAT
			_arc(position, away_point(), _m("arc_damage", ARC_DAMAGE), ["q", "lightning", "light"])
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
		var target := nearest_foe(item["at"], 5.0)
		item["beat"] = 1.2 * _m("gadget_beat", 1.0) if target != null else 0.2
		if target != null:
			game.feedback.line(item["at"], target.position, Color(0.5, 0.9, 1.0))
			game.combat.apply(target, _m("gadget_damage", 9.0), "effect", item["at"], null, ["effect", "lightning"])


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
	out[2]["name"] = "가라, 볼트"
	if volt_out:
		out[2].merge({"name": "번개 이동", "icon": "flash", "bright": true, "left": 0.0, "sub": "%.1f" % volt_time}, true)
	out[3].merge({"name": "모든 톱니", "sub": "장치 %d" % gadgets.size()}, true)
	return out


## 몸을 두르는 톱니 고리. 바늘이 금빛 칸에 들어왔을 때 놓는다
func near() -> Array[Dictionary]:
	var full: float = attacks()[2]["windup"]
	if state != State.ATTACK or attack_step != 3 or state_time >= full:
		return []
	var span := gear_window()
	return [{"ring": true, "missed": _tried and not _meshed, "bar": state_time / full, "color": Color(1.0, 0.8, 0.4), "text": "금빛 칸에서 좌클릭 놓기", "window": [span[0] / full, span[1] / full]}]


func gauge() -> Dictionary:
	return {"value": charge, "max": CHARGE_MAX, "color": Color(0.4, 0.9, 1.0), "text": "전하"}


func guide() -> Array[String]:
	return ["좌클릭  대검 (맞히면 전하가 모입니다)", "우클릭  역전류 (금빛 고리가 조여 올 때 누르면 공격을 흘리고 번개로 되돌려 줍니다)", "Q  볼트 보내기 → 다시 누르면 볼트에게 이동", "E  모든 톱니 (볼트와 장치를 번개로 잇습니다)"]
