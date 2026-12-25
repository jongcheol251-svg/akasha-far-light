class_name Baekha
extends Hero
## 백하: 띄운 검 세 자루가 마지막 타격에 따라붙는다. 검을 꽂고 그 검으로 날아가며, 청명검을 뽑으면 강해지는 대신 잠식된다

const SWORDS := 3
const PLANT_TIME := 6.0
const RANGE := 8.5
const RUSH := 20.0
## 청명검
const DRAW_MAX := 100.0
const DRAW_RATE := 11.0
const DRAW_HIT := 0.6
const CALM := 9.0
## 착검: 꽂히는 순간 이 시간 안에 Q
const CATCH := 0.24

var planted: Vector3 = Vector3.INF
var planted_time: float = 0.0
var planted_age: float = 0.0
var flying: HeroShot = null
var stain: float = 0.0
var drawn: bool = false
var _swords: Array[Node3D] = []
var _stake: Node3D
var _spin: float = 0.0
## 검마다 날아간 뒤 돌아오기까지 남은 시간
var _busy: Array[float] = []
var _good: bool = false


func color() -> Color:
	return Color(0.24, 0.2, 0.26)


func e_color() -> Color:
	return Color(0.35, 0.85, 1.0, 0.45)


static func _make_sword(tone: Color) -> Node3D:
	var out := Node3D.new()
	var blade := BoxMesh.new()
	blade.size = Vector3(0.12, 0.04, 1.0)
	out.top_level = true
	if Look.can_draw():
		out.add_child(Voxel.solid("blade", [tone]))
		return out
	out.add_child(Shapes.instance(blade, Shapes.material(tone, true), Vector3(0, 0, 0.3)))
	out.add_child(Shapes.instance(blade, Shapes.material(Color(0.2, 0.35, 0.6), true), Vector3(0, 0, -0.3)))
	(out.get_child(1) as Node3D).scale = Vector3(2.4, 1.4, 0.14)
	return out


func _build() -> void:
	for i in 5:
		var sword := _make_sword(Color(0.75, 0.9, 1.0))
		add_child(sword)
		_swords.append(sword)
		_busy.append(0.0)
	_stake = _make_sword(Color(0.5, 0.95, 1.0))
	_stake.rotation_degrees = Vector3(70, 0, 0)
	add_child(_stake)
	_stake.add_child(Shapes.sector(0.7, 360.0, Color(0.4, 0.9, 1.0, 0.7), 0.55))


func _reset_own() -> void:
	planted = Vector3.INF
	flying = null
	stain = 0.0
	drawn = false
	_busy.fill(0.0)
	set_boon("baekha_drawn", [])


func swords() -> int:
	return clampi(int(_m("sword_count", SWORDS)) - (1 if away() else 0), 0, 5)


# --- 좌클릭: 검진 연격 ---

func attacks() -> Array:
	return [
		{"windup": 0.05, "active": 0.07, "recovery": 0.07, "damage": 9.0, "range": 2.4, "angle": 120.0, "step": 0.35, "kind": "slash"},
		{"windup": 0.05, "active": 0.07, "recovery": 0.07, "damage": 9.0, "range": 2.4, "angle": 120.0, "step": 0.35, "kind": "slash"},
		{"windup": 0.10, "active": 0.09, "recovery": 0.16, "damage": 16.0, "range": 2.7, "angle": 140.0, "step": 0.6, "kind": "heavy"},
	]


func _strike_began(data: Dictionary) -> void:
	super(data)
	if attack_step == 3 or (attack_step == 2 and has("baekha_second")):
		_volley(1.0 if attack_step == 3 else 0.6)


## 띄운 검이 차례로 날아간다
func _volley(power: float) -> void:
	var target := nearest_foe(position + facing * 2.5, 7.0)
	for i in swords():
		if _busy[i] > 0.0:
			continue
		_busy[i] = 0.55
		var from := _swords[i].global_position
		from.y = 0.0
		var dir := Shapes.flat_dir(from, target.position, facing) if target != null else facing
		shoot(from, dir, {"speed": 27.0, "range": 9.0, "size": 0.25, "damage": _m("sword_damage", 9.0) * power, "kind": "shot", "tags": ["attack", "step3", "light"] if i > 0 else ["attack", "step3"],
			"color": Color(0.6, 0.9, 1.0), "look": "blade", "homing": 200.0, "pierce": 1 if has("baekha_pierce") else 0})
	if swords() > 0:
		game.sfx.play("swish")


func landed_hit(hit: Combat.Hit, _enemy: Enemy, dealt: float) -> void:
	if drawn and dealt > 0.0 and not hit.tags.has("status"):
		stain += _m("stain_hit", DRAW_HIT)


# --- 우클릭: 흘려 베기 ---

func guard_speed() -> float:
	return 3.4


func guard_look() -> Array:
	return ["baekha", swords()]


func guard_turn() -> float:
	return _spin


## 공격을 흘리며 둘레를 베고, 띄운 검들이 때린 적에게 날아간다
func _blocked(hit: Combat.Hit) -> void:
	game.feedback.area(position, 2.6, Color(0.6, 0.95, 1.0, 0.7))
	var power := _m("riposte", 9.0)
	blast(position, 2.6, power, "slash", ["magic"])
	var foe := hit.attacker as Enemy
	var target := foe if foe != null and not foe.dead else nearest_foe(position, 9.0)
	if target != null:
		for i in maxi(swords(), 1):
			var way := Shapes.flat_dir(position, target.position, facing).rotated(Vector3.UP, (i - (swords() - 1) * 0.5) * 0.5)
			shoot(position, way, {"speed": 27.0, "range": 12.0, "size": 0.25, "damage": power, "kind": "slash", "tags": ["magic"] if i == 0 else ["magic", "light"], "color": Color(0.6, 0.9, 1.0), "look": "blade", "homing": 320.0})
	if has("baekha_calm"):
		stain = maxf(stain - 15.0, 0.0)


# --- Q: 검 꽂기 → 어검경공 ---

func away() -> bool:
	return flying != null or planted != Vector3.INF


func can_again() -> bool:
	return planted != Vector3.INF


func away_point() -> Vector3:
	return planted if planted != Vector3.INF else (Vector3(flying.position.x, 0, flying.position.z) if flying != null else position)


func _ignores(action: StringName) -> bool:
	# 날아가는 동안의 누름은 미리 담아 두지 않는다. 꽂히는 순간을 보고 눌러야 한다
	return super(action) or (action == &"skill_q" and flying != null)


func _fire_q() -> void:
	q_cooldown = _m("throw_cooldown", 5.0)
	game.sfx.play("throw")
	game.event("throw", {"pos": position, "dir": facing})
	flying = shoot(position + facing * 0.4, facing, {"speed": 24.0 * _m("throw_speed", 1.0), "range": _m("throw_range", RANGE), "size": 0.35, "damage": 17.0, "kind": "slash", "tags": ["q", "throw"],
		"color": Color(0.5, 0.95, 1.0), "look": "blade", "pierce": 99, "end": _plant})


func _plant(at: Vector3) -> void:
	flying = null
	planted = Shapes.clamp_room(at, radius)
	planted_time = _m("hover_time", PLANT_TIME)
	planted_age = 0.0
	game.sfx.play("bell")
	game.feedback.area(planted, 1.4, Color(0.4, 0.9, 1.0, 0.8))
	if has("baekha_quake"):
		blast(planted, 2.6, 20.0, "slash", ["q", "throw"])


func _again() -> void:
	_good = planted_age <= timing(CATCH)
	if _good:
		perfect()
	leap_to(planted, RUSH * (1.6 if _good else 1.0) * _m("rush_power", 1.0), 30.0)


func _landed(_blocker: Enemy) -> void:
	_take_back()
	if _good:
		q_cooldown *= 0.4
	if has("baekha_wind"):
		blast(position, 3.0, 22.0, "heavy", ["q", "leap"])


func _take_back() -> void:
	planted = Vector3.INF
	game.sfx.play("catch")
	game.event("catch", {"pos": position})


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
	game.sfx.play("zap")
	game.feedback.area(position, 3.0, Color(0.35, 0.85, 1.0, 0.8))
	set_boon("baekha_drawn", [{"stat": "damage", "add": _m("drawn_power", 0.4)}, {"stat": "attack_speed", "add": 0.2}, {"stat": "move_speed", "add": 0.1}])


## 스스로 거두면 쌓인 만큼 베고, 못 거두면 체력을 잃는다
func _sheathe(willing: bool) -> void:
	drawn = false
	e_time = 0.0
	e_cooldown = _m("e_cooldown", 16.0)
	set_boon("baekha_drawn", [])
	var reach := _m("e_radius", 4.5)
	if willing:
		game.feedback.shockwave(position, reach, tone())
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
	if drawn:
		stain += _m("stain_rate", DRAW_RATE) * delta
		if stain >= DRAW_MAX:
			_sheathe(false)
		elif game.phase == Game.Phase.READY and game.host != null:
			_sheathe(true)
	else:
		stain = maxf(stain - CALM * delta, 0.0)


func _tick_props(delta: float) -> void:
	for i in _busy.size():
		_busy[i] = maxf(_busy[i] - delta, 0.0)
	if planted != Vector3.INF:
		planted_time -= delta
		planted_age += delta
		if planted_time <= 0.0 and state != State.LEAP:
			_take_back()
	_stake.visible = planted != Vector3.INF
	if _stake.visible:
		_stake.global_position = planted + Vector3(0, 0.5, 0)
	_spin += delta * (9.0 if is_blocking() else 1.6)
	var count := swords()
	for i in _swords.size():
		var sword := _swords[i]
		sword.visible = i < count and _busy[i] <= 0.0
		var goal: Vector3
		if is_blocking():
			var a := _spin + TAU * i / maxi(count, 1)
			goal = position + Vector3(sin(a), 0, cos(a)) * 1.2 + Vector3(0, 0.9, 0)
			sword.rotation = Vector3(0, a + PI * 0.5, 0)
		else:
			var side := (i - (count - 1) * 0.5) * 0.55
			goal = position - facing * 0.75 + facing.rotated(Vector3.UP, PI * 0.5) * side + Vector3(0, 1.5 + sin(_spin + i) * 0.08, 0)
			sword.rotation = Vector3(0, Shapes.yaw(facing), 0)
		sword.global_position = goal if sword.global_position.distance_to(goal) > 6.0 or is_blocking() else sword.global_position.lerp(goal, minf(delta * 14.0, 1.0))


# --- 화면 ---

func slots() -> Array[Dictionary]:
	var out := super()
	out[0].merge({"name": "검진 연격", "sub": "검 %d" % swords()}, true)
	out[1]["name"] = "흘려 베기"
	out[2]["name"] = "검 꽂기"
	if planted != Vector3.INF:
		out[2].merge({"name": "어검경공", "icon": "flight", "bright": true, "left": 0.0, "sub": "%.1f" % planted_time}, true)
	out[3].merge({"name": "청명검 해방", "sub": "거두기" if drawn else ""}, true)
	return out


func gauge() -> Dictionary:
	return {"value": stain, "max": DRAW_MAX, "color": Color(0.35, 0.85, 1.0) if stain < 70.0 else Color(1.0, 0.35, 0.45),
		"text": "잠식 — E로 거두지 않으면 체력을 잃습니다" if drawn and stain >= 70.0 else "잠식", "marks": [70.0]}


func guide() -> Array[String]:
	return ["좌클릭  검진 연격 (마지막 타격에 띄운 검이 따라붙습니다)", "우클릭  흘려 베기 (금빛 고리가 조여 올 때 누르면 공격을 흘리고 베어 냅니다)", "Q  검 꽂기 → 다시 누르면 검으로 날아가기", "E  청명검 해방 → 다시 누르면 거두기"]
