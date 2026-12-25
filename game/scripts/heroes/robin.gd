class_name Robin
extends Hero
## 로빈: 거리를 지키며 세 정령에게 번갈아 부탁한다. 샐러맨더(불)는 마지막 화살에, 운디네(물)는 공격을 흘릴 때, 실프(바람)는 Q에 나온다.
## 정령을 번갈아 부르면 호의가 오르고, 같은 정령만 부르면 내린다

const RANGE := 11.0
const FIRE_AT := 4
const FAVOR_MAX := 100.0
const HOP := 5.0
const WIND_SHOTS := 3
const E_RADIUS := 8.0
## 정령의 박자: 세 번째 화살을 쏜 뒤 이 구간에 다시 누른다
const BEAT := [0.2, 0.46]
const TONES := {"sala": Color(1.0, 0.5, 0.2), "undine": Color(0.35, 0.75, 1.0), "sylph": Color(0.6, 1.0, 0.6)}

var favor: float = 0.0
var last_spirit: String = ""
var wind_shots: int = 0
var out_time: float = 0.0
var _count: int = 0
var _since_third: float = 9.0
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
	return [{"windup": 0.06, "active": 0.03, "recovery": 0.22, "damage": 13.0, "range": RANGE, "angle": 6.0, "step": 0.0, "kind": "shot"}]


func attack_speed() -> float:
	return 4.2


func _strike_began(data: Dictionary) -> void:
	_count += 1
	var every := FIRE_AT - (1 if has("robin_ember") else 0)
	var fire := _count >= every
	_since_third = 0.0 if _count == every - 1 else 9.0
	var damage: float = data["damage"] * power()
	var spec := {"speed": 31.0, "range": _m("attack_range", RANGE), "size": 0.18, "kind": "shot", "tags": ["attack", "step%d" % (3 if fire else 1 + _count % 2)], "color": Color(0.95, 0.9, 0.7), "look": "arrow"}
	if wind_shots > 0:
		wind_shots -= 1
		damage *= _m("wind_power", 1.6)
		spec.merge({"pierce": 9, "range": float(spec["range"]) + 4.0, "speed": 40.0, "size": 0.3, "color": TONES["sylph"], "hit": _gust}, true)
	if fire:
		_count = 0
		ask("sala")
		damage *= 1.5 * (1.6 if _on_beat else 1.0)
		spec["tags"] = ["attack", "step3", "fire"]
		spec["kind"] = "slash"
		spec["color"] = TONES["sala"]
		spec["end"] = _flame.bind(_on_beat)
		_on_beat = false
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


func _strike(_data: Dictionary) -> void:
	pass


func _gust(enemy: Enemy) -> void:
	if not enemy.dead:
		enemy.marks["wind"] = {"time": 3.0}


## 샐러맨더의 불: 닿은 자리에서 번진다
func _flame(at: Vector3, good: bool) -> void:
	var reach := _m("flame_radius", 1.8) * (1.3 if good else 1.0)
	game.feedback.area(at, reach, Color(TONES["sala"], 0.8))
	for enemy in blast(at, reach, _m("flame_damage", 9.0) * power(), "effect", ["effect", "fire"]):
		if not enemy.dead:
			enemy.marks["ember"] = {"time": 4.0, "beat": 1.0}


## 정령의 박자
func _watch_beat(delta: float) -> void:
	_since_third += delta
	_cue(_since_third, beat_window()[0])
	if game.input.was_pressed(&"attack") and not _on_beat:
		var span := beat_window()
		if _since_third >= span[0] and _since_third <= span[1]:
			_on_beat = true
			favor = minf(favor + 8.0, FAVOR_MAX)
			perfect()


func beat_window() -> Array:
	var middle: float = (BEAT[0] + BEAT[1]) * 0.5
	var half := timing((BEAT[1] - BEAT[0]) * 0.5)
	return [middle - half, middle + half]


# --- 우클릭: 운디네의 물결 ---

## 물결을 타고 미끄러지듯 비켜선다
func guard_speed() -> float:
	return 6.4


## 공격이 지나간 자리에서 물결이 터지고, 때린 적에게 화살을 되쏜다
func _blocked(hit: Combat.Hit) -> void:
	ask("undine")
	var reach := _m("undine_radius", 3.4)
	game.feedback.area(position, reach, Color(TONES["undine"], 0.8))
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
	out_time = _m("hover_time", 3.0)
	game.sfx.play("swish")
	game.event("throw", {"pos": position, "dir": facing})
	var way := game.input.move_dir()
	if way == Vector3.ZERO:
		way = -facing
	var front := facing
	if has("robin_storm"):
		blast(position, 3.0, 18.0, "slash", ["q", "throw"])
		game.feedback.area(position, 3.0, Color(TONES["sylph"], 0.8))
	leap_to(position + way * _m("hop_range", HOP), 10.0, 22.0, false)
	facing = front


func _landed(_blocker: Enemy) -> void:
	_face_cursor()
	game.event("catch", {"pos": position})


func is_out() -> bool:
	return out_time > 0.0


# --- E: 세 정령의 일제 사격 ---

func e_over() -> float:
	return 12.0


func _fire_e() -> void:
	var reach := _m("e_radius", E_RADIUS)
	game.sfx.play("shock")
	game.feedback.shake(0.3, 0.3)
	game.feedback.shockwave(position, reach, tone())
	for id: String in TONES:
		(_motes[id] as Node3D).scale = Vector3.ONE * 4.0
	for enemy in foes_in(position, reach):
		var damage := _m("volley", 46.0) * power()
		var wet := enemy.statuses.has("wet")
		var windy := enemy.marks.has("wind")
		var burning := enemy.marks.has("ember")
		for i in 3:
			game.feedback.line(position, enemy.position + Vector3(0.3 * (i - 1), 0, 0), TONES.values()[i])
		# 젖은 적은 얼어붙듯 느려지고, 바람을 맞은 적은 멈추고, 불붙은 적은 터진다
		if wet:
			damage *= 1.35
		game.combat.apply(enemy, damage, "shock", position, self, ["e"])
		if burning:
			game.feedback.area(enemy.position, 2.6, Color(TONES["sala"], 0.8))
			blast(enemy.position, 2.6, 20.0, "effect", ["effect", "fire"])
		if enemy.dead:
			continue
		if wet:
			Status.add(game, enemy, "chill", 0.0, 4)
		if windy:
			enemy.stun = maxf(enemy.stun, 1.3)
	favor = favor * _m("favor_keep", 0.5)
	last_spirit = ""
	hitstop = 0.08
	_spend_e(reach)


func _tick_own(delta: float) -> void:
	out_time = maxf(out_time - delta, 0.0)
	_watch_beat(delta)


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
				enemy.marks.erase(title)


# --- 화면 ---

func mark_of(enemy: Enemy) -> String:
	var out: PackedStringArray = []
	if enemy.marks.has("wind"):
		out.append("바람")
	if enemy.marks.has("ember"):
		out.append("불씨")
	return " ".join(out)


func slots() -> Array[Dictionary]:
	var out := super()
	var left := FIRE_AT - (1 if has("robin_ember") else 0) - _count
	out[0].merge({"name": "정령의 활", "bright": left <= 1, "sub": "불 %d" % left if left > 1 else "불화살"}, true)
	out[1]["name"] = "운디네의 물결"
	out[2].merge({"name": "실프의 바람", "sub": "바람 화살 %d" % wind_shots if wind_shots > 0 else ""}, true)
	out[3]["name"] = "일제 사격"
	return out


func gauge() -> Dictionary:
	if _since_third < beat_window()[1] + 0.05 and not _on_beat:
		return {"value": _since_third, "max": beat_window()[1] + 0.05, "color": TONES["sala"], "text": "정령의 박자", "window": beat_window()}
	return {"value": favor, "max": FAVOR_MAX, "color": TONES.get(last_spirit, Color(0.8, 0.9, 0.7)), "text": "정령의 호의"}


func guide() -> Array[String]:
	return ["좌클릭  단궁 (네 번째 화살에 샐러맨더의 불)", "우클릭  운디네의 물결 (금빛 고리가 조여 올 때 누르면 공격을 흘리고 물결을 터뜨립니다)", "Q  실프의 바람으로 뛰기 (다음 화살이 꿰뚫습니다)", "E  세 정령의 일제 사격"]
