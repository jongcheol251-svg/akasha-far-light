class_name Robin
extends Hero
## 로빈: 거리를 지키며 세 정령에게 번갈아 부탁한다. 샐러맨더(불)는 화살통의 마지막 화살에, 운디네(물)는 공격을 흘릴 때, 실프(바람)는 Q에 나온다.
## 정령을 번갈아 부르면 호의가 오르고, 같은 정령만 부르면 내린다

const RANGE := 11.0
## 화살통: 다 쏘면 다시 채우는 동안 쏘지 못한다
const QUIVER := 6.0
const RELOAD := 0.95
## 쏘지 않고 이만큼 지나면 저절로 가득 찬다
const REST := 1.2
const FAVOR_MAX := 100.0
const HOP := 5.0
const WIND_SHOTS := 3
## 일제 사격: 커서 자리에 떨어지고, 표식이 있는 적은 어디에 있든 함께 터진다
const E_RADIUS := 5.5
const E_REACH := 13.0
## 정령의 박자: 다시 채우는 동안 이 구간에 좌클릭을 새로 누른다. 이른 누르기 하나만 헛친 것으로 친다
const BEAT := [0.5, 0.78]
const TRY_FROM := 0.15
const TONES := {"sala": Color(1.0, 0.5, 0.2), "undine": Color(0.35, 0.75, 1.0), "sylph": Color(0.6, 1.0, 0.6)}

var favor: float = 0.0
var last_spirit: String = ""
var wind_shots: int = 0
var out_time: float = 0.0
## 다시 채우는 정도(0~1). 채우는 중이 아니면 -1
var reload: float = -1.0
var _count: int = 0
var _rest: float = 0.0
var _tried: bool = false
var _on_beat: bool = false
var _motes: Dictionary = {}
var _spin: float = 0.0


func color() -> Color:
	return Color(0.56, 0.35, 0.2)


func e_color() -> Color:
	return Color(0.7, 1.0, 0.7, 0.45)


func _build() -> void:
	for id: String in TONES:
		var mote := Shapes.sphere(0.13, TONES[id])
		mote.material_override = Shapes.material(TONES[id], true)
		mote.top_level = true
		add_child(mote)
		_motes[id] = mote


func _reset_own() -> void:
	favor = 0.0
	last_spirit = ""
	wind_shots = 0
	out_time = 0.0
	_count = 0
	reload = -1.0
	_on_beat = false


func _carry() -> Array[StringName]:
	return [&"favor", &"last_spirit"]


## 정령에게 부탁한다
func ask(who: String) -> void:
	if who != last_spirit:
		favor = minf(favor + 14.0 * _m("favor_gain", 1.0), FAVOR_MAX)
	else:
		favor = maxf(favor - _m("favor_loss", 5.0), 0.0)
	last_spirit = who
	(_motes[who] as Node3D).scale = Vector3.ONE * 2.6


func power() -> float:
	return 1.0 + favor * _m("favor_power", 0.0035)


# --- 좌클릭: 단궁 ---

func attacks() -> Array:
	return [{"windup": 0.06, "active": 0.03, "recovery": 0.17, "damage": 15.0, "range": RANGE, "angle": 6.0, "step": 0.0, "kind": "shot"}]


func attack_speed() -> float:
	return 4.2


func quiver() -> int:
	return int(_m("quiver", QUIVER))


## 화살통 끝에서 몇 발이 불화살인가
func _fires() -> int:
	return 2 if has("robin_ember") else 1


func arrows() -> int:
	return maxi(quiver() - _count, 0)


func _may_attack() -> bool:
	return reload < 0.0


func swing_sound() -> String:
	return ""


func _show_swing(_data: Dictionary) -> void:
	pass


func _strike_began(data: Dictionary) -> void:
	_count += 1
	_rest = 0.0
	var fire := _count > quiver() - _fires()
	var damage: float = data["damage"] * power()
	var spec := {"speed": 31.0, "range": _m("attack_range", RANGE), "size": 0.18, "kind": "shot", "tags": ["attack", "step%d" % (3 if fire else 1 + _count % 2)], "color": Color(0.95, 0.9, 0.7), "look": "arrow"}
	if wind_shots > 0:
		wind_shots -= 1
		damage *= _m("wind_power", 1.6)
		spec.merge({"pierce": 9, "range": float(spec["range"]) + 4.0, "speed": 40.0, "size": 0.3, "color": TONES["sylph"], "hit": _gust}, true)
	if fire:
		ask("sala")
		damage *= 1.8 * (1.6 if _on_beat else 1.0)
		spec["tags"] = ["attack", "step3", "fire"]
		spec["kind"] = "slash"
		spec["size"] = 0.34 if _on_beat else 0.26
		spec["color"] = TONES["sala"]
		spec["end"] = _flame.bind(_on_beat)
	spec["damage"] = damage
	game.sfx.play("bow")
	shoot(position + facing * 0.4, facing, spec)
	if has("robin_twin") and (fire or wind_shots > 0):
		for side: float in [-0.16, 0.16]:
			var extra := spec.duplicate()
			extra["damage"] = damage * 0.4
			extra["tags"] = ["attack", "step1", "light"]
			extra.erase("end")
			shoot(position + facing * 0.4, facing.rotated(Vector3.UP, side), extra)
	if _count >= quiver():
		reload = 0.0
		_tried = false
		_on_beat = false


func _strike(_data: Dictionary) -> void:
	pass


func _gust(enemy: Enemy) -> void:
	if not enemy.dead:
		_mark(enemy, "wind", {"time": 4.0}, TONES["sylph"])


const KINDLE_REST := 0.5


## 함께 지피는 불: 동료가 불씨 붙은 적을 때리면 불길이 한 번 더 인다
func mate_landed(_hit: Combat.Hit, enemy: Enemy, _dealt: float) -> void:
	if not has("robin_kindle") or enemy.dead or not enemy.marks.has("ember"):
		return
	var mark: Dictionary = enemy.marks["ember"]
	if float(mark.get("kindled", 0.0)) < float(mark["time"]) + KINDLE_REST and mark.has("kindled"):
		return
	# 불씨의 남은 시간으로 잰다. 시간은 줄어들므로 다음에는 이만큼 줄어야 다시 인다
	mark["kindled"] = float(mark["time"])
	game.feedback.bloom("splash", enemy.position, 1.2, TONES["sala"], [], 0.3)
	game.combat.apply(enemy, _m("ember_damage", 3.0) * 2.0, "effect", enemy.position, null, ["status", "effect", "fire"])


## 정령의 표식. 몸에서 그 정령의 빛깔 조각이 피어오른다
func _mark(enemy: Enemy, title: String, data: Dictionary, tone_of: Color) -> void:
	var old: Dictionary = enemy.marks.get(title, {})
	if old.has("look"):
		data["look"] = old["look"]
	elif Look.can_draw():
		var look := Plume.cubes(enemy, 9 if title == "ember" else 12, 0.7, enemy.radius * 0.9, tone_of, 1.0 if title == "ember" else 0.4, 2.2 if title == "ember" else 1.0, 0.13)
		look.position.y = 0.4 if title == "ember" else 1.0
		look.gravity = Vector3(0, 0.6, 0)
		if title == "wind":
			look.orbit_velocity_min = 0.6
			look.orbit_velocity_max = 0.9
		data["look"] = look
	enemy.marks[title] = data


func _unmark(enemy: Enemy, title: String) -> void:
	var look: Variant = enemy.marks[title].get("look")
	if is_instance_valid(look):
		(look as Node).queue_free()
	enemy.marks.erase(title)


## 샐러맨더의 불: 닿은 자리에서 번진다
func _flame(at: Vector3, good: bool) -> void:
	var reach := _m("flame_radius", 1.8) * (1.3 if good else 1.0)
	game.feedback.bloom("splash", at, reach, TONES["sala"])
	for enemy in blast(at, reach, _m("flame_damage", 9.0) * power(), "effect", ["effect", "fire"]):
		if not enemy.dead:
			_mark(enemy, "ember", {"time": 5.0, "beat": 1.0}, TONES["sala"])


## 화살통 다시 채우기와 정령의 박자
func _tick_quiver(delta: float) -> void:
	if reload < 0.0:
		_cue(clock()[0], clock()[1])
		_rest += delta
		if _count > 0 and _rest >= REST:
			_fill(false)
		return
	reload += delta * _m("attack_speed", 1.0) / _m("reload_time", RELOAD)
	var span := beat_window()
	_cue(clock()[0], clock()[1])
	if game.input.was_pressed(&"attack") and not _tried and reload >= TRY_FROM:
		_tried = true
		if reload >= span[0] and reload <= span[1]:
			_fill(true)
			favor = minf(favor + 8.0, FAVOR_MAX)
			perfect()
			say("정령의 박자!", TONES["sala"].lightened(0.3))
			return
	if reload >= 1.0:
		_fill(false)


func clock() -> Array:
	return [maxf(reload, 0.0), beat_window()[0]]


func foreseen() -> Array[StringName]:
	return [&"reload"]


func foresee(delta: float) -> void:
	if reload >= 0.0:
		reload = minf(reload + delta * _m("attack_speed", 1.0) / _m("reload_time", RELOAD), 0.99)


func _fill(good: bool) -> void:
	_count = 0
	reload = -1.0
	_on_beat = good
	if not good:
		game.sfx.play("catch")


func beat_window() -> Array:
	var middle: float = (BEAT[0] + BEAT[1]) * 0.5
	var half := timing((BEAT[1] - BEAT[0]) * 0.5)
	return [middle - half, minf(middle + half, 0.97)]


# --- 우클릭: 운디네의 물결 ---

## 물결을 타고 미끄러지듯 비켜선다
func guard_speed() -> float:
	return 6.4


## 공격이 지나간 자리에서 물결이 터지고, 때린 적에게 화살을 되쏜다
func _blocked(hit: Combat.Hit) -> void:
	ask("undine")
	var reach := _m("undine_radius", 3.4)
	game.feedback.bloom("splash", position, reach, TONES["undine"])
	game.feedback.bloom("swirl", position, reach * 0.5, TONES["undine"], [1.6])
	for enemy in blast(position, reach, 11.0 * power(), "slash", ["magic"]):
		if enemy.dead:
			continue
		Status.soak(enemy)
		if not enemy.immovable and enemy.armor <= 0.0:
			enemy.push(Shapes.flat_dir(position, enemy.position, facing), 3.2)
	var foe := hit.attacker as Enemy
	if foe != null and not foe.dead:
		shoot(position, Shapes.flat_dir(position, foe.position, facing), {"speed": 34.0, "range": 16.0, "size": 0.25, "damage": 14.0 * power(), "kind": "shot", "tags": ["magic", "light"], "color": TONES["undine"], "look": "arrow", "homing": 260.0})
	if has("robin_spring"):
		heal(1.0)


# --- Q: 실프의 바람 ---

func _fire_q() -> void:
	q_cooldown = _m("throw_cooldown", 4.5)
	ask("sylph")
	wind_shots = int(_m("wind_shots", WIND_SHOTS))
	# 바람이 화살을 실어 온다
	_fill(_on_beat)
	out_time = _m("hover_time", 3.0)
	game.sfx.play("swish")
	game.event("throw", {"pos": position, "dir": facing})
	var way := game.input.move_dir()
	if way == Vector3.ZERO:
		way = -facing
	var front := facing
	if has("robin_storm"):
		blast(position, 3.0, 18.0, "slash", ["q", "throw"])
		game.feedback.bloom("swirl", position, 3.0, TONES["sylph"], [2.4])
	leap_to(position + way * _m("hop_range", HOP), 10.0, 22.0, false)
	facing = front


## 실프의 바람: 초록 바람 줄기를 타고 물러난다
func _show_rush(from: Vector3, to: Vector3, width: float) -> void:
	game.feedback.along("streak", from, to, width, TONES["sylph"])
	game.feedback.bloom("swirl", from, 1.3, TONES["sylph"], [1.8])


func _landed(_blocker: Enemy) -> void:
	_face_cursor()
	game.event("catch", {"pos": position})


func is_out() -> bool:
	return out_time > 0.0


# --- E: 세 정령의 일제 사격 ---

## 갑옷도 방패도 없으므로 보호막을 얻지 않는다
func e_over() -> float:
	return 0.0


## 화살비가 떨어질 자리
func rain_spot() -> Vector3:
	var way: Vector3 = (game.input.cursor - position) * Vector3(1, 0, 1)
	return Shapes.clamp_room(position + way.limit_length(E_REACH), 0.5)


func _fire_e() -> void:
	var reach := _m("e_radius", E_RADIUS)
	var at := rain_spot()
	game.sfx.play("shock")
	game.feedback.shake(0.3, 0.3)
	game.feedback.shockwave(at, reach, tone())
	for id: String in TONES:
		(_motes[id] as Node3D).scale = Vector3.ONE * 4.0
	# 세 정령의 화살이 원 안에 고루 떨어진다
	for i in 12:
		var spot := at + Vector3(0, 0, sqrt((i + 0.5) / 12.0) * reach).rotated(Vector3.UP, i * 2.4)
		game.feedback.fall(spot, TONES.values()[i % 3])
	var struck := foes_in(at, reach)
	for enemy in struck:
		var wet := enemy.statuses.has("wet")
		game.combat.apply(enemy, _m("volley", 46.0) * power() * (1.35 if wet else 1.0), "shock", at, self, ["e"])
	# 표식은 원 밖에 있는 적의 것까지 모두 터진다
	for enemy: Enemy in game.enemies.duplicate():
		if enemy.targetable and not enemy.dead:
			_burst_marks(enemy, struck.has(enemy))
	favor = favor * _m("favor_keep", 0.5)
	last_spirit = ""
	hitstop = 0.08
	_spend_e(reach)


## 불씨는 폭발하고, 바람은 회오리로 묶고, 물은 얼어붙는다
func _burst_marks(enemy: Enemy, struck: bool) -> void:
	var wet := enemy.statuses.has("wet")
	var windy := enemy.marks.has("wind")
	var burning := enemy.marks.has("ember")
	if not (wet or windy or burning):
		return
	if not struck:
		game.feedback.line(position, enemy.position, TONES["sala"] if burning else (TONES["sylph"] if windy else TONES["undine"]))
	if burning:
		_unmark(enemy, "ember")
		game.feedback.bloom("splash", enemy.position, 2.8, TONES["sala"])
		game.feedback.burst(enemy.position, 1.2, TONES["sala"])
		blast(enemy.position, 2.8, 26.0 * power(), "effect", ["effect", "fire"])
	if windy:
		_unmark(enemy, "wind")
		if not enemy.dead:
			game.feedback.bloom("swirl", enemy.position, 1.6, TONES["sylph"], [2.4])
			game.combat.apply(enemy, 14.0 * power(), "effect", enemy.position, null, ["effect"])
			enemy.stun = maxf(enemy.stun, 1.3)
	if wet and not enemy.dead:
		game.combat.apply(enemy, 14.0 * power(), "effect", enemy.position, null, ["effect"])
		if not enemy.dead:
			Status.add(game, enemy, "chill", 0.0, 4)


func _tick_own(delta: float) -> void:
	out_time = maxf(out_time - delta, 0.0)
	_tick_quiver(delta)


func _tick_props(delta: float) -> void:
	_spin += delta * 1.5
	var i := 0
	for id: String in _motes:
		var mote: Node3D = _motes[id]
		var a := _spin + TAU * i / 3.0
		mote.global_position = position + Vector3(sin(a) * 0.9, 1.5 + 0.1 * sin(_spin * 2.0 + i), cos(a) * 0.9)
		mote.scale = mote.scale.lerp(Vector3.ONE * (0.8 + favor * 0.006), minf(delta * 5.0, 1.0))
		i += 1
	for enemy: Enemy in game.enemies.duplicate():
		for title: String in ["wind", "ember"]:
			if not enemy.marks.has(title) or enemy.dead:
				continue
			var mark: Dictionary = enemy.marks[title]
			mark["time"] -= delta
			if title == "ember":
				mark["beat"] -= delta
				if mark["beat"] <= 0.0:
					mark["beat"] += 1.0
					game.combat.apply(enemy, _m("ember_damage", 3.0), "effect", enemy.position, null, ["status", "effect", "fire"])
			if mark["time"] <= 0.0:
				_unmark(enemy, title)


# --- 화면 ---

func mark_list(enemy: Enemy) -> Array:
	var out := []
	if enemy.marks.has("ember"):
		out.append(["불씨", TONES["sala"].lightened(0.25)])
	if enemy.marks.has("wind"):
		out.append(["바람", TONES["sylph"].lightened(0.2)])
	return out


func slots() -> Array[Dictionary]:
	var out := super()
	out[0].merge({"name": "정령의 활", "bright": arrows() <= _fires() and reload < 0.0, "off": reload >= 0.0, "sub": "재장전" if reload >= 0.0 else ("불화살" if arrows() <= _fires() else "화살 %d" % arrows())}, true)
	out[1]["name"] = "운디네의 물결"
	out[2].merge({"name": "실프의 바람", "sub": "바람 화살 %d" % wind_shots if wind_shots > 0 else ""}, true)
	out[3]["name"] = "일제 사격"
	return out


func gauge() -> Dictionary:
	return {"value": favor, "max": FAVOR_MAX, "color": TONES.get(last_spirit, Color(0.8, 0.9, 0.7)), "text": "정령의 호의 · 피해 +%d%%" % roundi((power() - 1.0) * 100.0)}


## 발밑의 화살통. 불화살은 주황색, 바람 화살은 풀색이다
func near() -> Array[Dictionary]:
	if reload >= 0.0:
		var out: Dictionary = {"bar": reload, "color": Color(0.95, 0.85, 0.6), "text": "재장전"}
		if not _tried:
			out.merge({"window": beat_window(), "text": "밝은 칸에 좌클릭"}, true)
		return [out]
	var tints: Array[Color] = []
	for i in quiver():
		var shot := _count + i
		var fire := shot >= quiver() - _fires()
		tints.append((TONES["sala"].lightened(0.3) if _on_beat else TONES["sala"]) if fire else (TONES["sylph"] if i < wind_shots else Color(0.95, 0.9, 0.72)))
	return [{"pips": quiver(), "value": float(arrows()), "tints": tints}]


func guide() -> Array[String]:
	return ["좌클릭  단궁 (누르고 있으면 이어서 쏘고, 마지막 화살에 샐러맨더의 불이 붙습니다)", "우클릭  운디네의 물결 (금빛 고리가 조여 올 때 누르면 공격을 흘리고 물결을 터뜨립니다)", "Q  실프의 바람으로 뛰기 (다음 화살이 꿰뚫습니다)", "E  커서 자리에 화살비 (불씨, 바람, 젖음이 있는 적은 멀리 있어도 함께 터집니다)"]
