extends "res://scripts/foes/attacks/verse.gd"
## 행(行): 요괴들의 행렬이 구불구불 물결치며 방을 가로지른다. 두 번째 행렬은 옆에서 엇갈려 들어온다. 행렬과 행렬 사이를 걸어 지난다.
## waves, later(다음 행렬까지), lines(나란한 줄), apart(줄 사이), many(한 줄의 요괴), gap(앞뒤 간격), speed, sway(물결의 폭)

const BODY := 0.62
const SHEETS: Array[String] = ["guard", "katana", "drummer", "chakram", "mirror", "oni_boss_2", "sniper"]
const TONES: Array[Color] = [Color(0.45, 0.7, 1.0), Color(1.0, 0.5, 0.3), Color(0.7, 0.5, 1.0), Color(0.4, 0.95, 0.75)]

## {start, dir, side, off, phase, go, long}
var _lines: Array[Dictionary] = []
var _calls: int = 0
var _marks: Array[Node3D] = []


func length() -> float:
	return float(spec["later"]) * (int(spec["waves"]) - 1) + (Arena.half.length() * 2.0 + float(spec["gap"]) * int(spec["many"])) / float(spec["speed"])


func compose() -> void:
	_lines.clear()
	_calls = 0


func write(t: float) -> void:
	while _calls < int(spec["waves"]) and t >= float(spec["later"]) * _calls:
		_call(t)
		_calls += 1
	for line in _lines:
		if t >= float(line["go"]) and is_instance_valid(line.get("mark")):
			line["mark"].queue_free()
		for i in (line["looks"] as Array).size():
			var s := _along(line, i, t)
			var look: Wraith = line["looks"][i]
			look.visible = s >= 0.0 and s <= float(line["long"])
			if look.visible:
				var at := _spot(line, s, t)
				look.rotation.y = Shapes.yaw(Shapes.flat_dir(at, _spot(line, s + 0.3, t), line["dir"]))
				look.position = at
				look.high = 0.18 * absf(sin(t * 9.0 + i))


func _call(t: float) -> void:
	var game := foe.game
	var dir := wall_dir(foe.position)
	if _calls % 2 == 1:
		dir = Vector3(dir.z, 0, dir.x)
	if game.fight_rng.randf() < 0.5:
		dir = -dir
	var side := Vector3(-dir.z, 0, dir.x)
	var many := int(spec["lines"])
	var mine := prey(_calls).dot(side)
	var deep := along_half(dir)
	# 한 줄은 언제나 모험가가 선 곳을 지난다
	var first := mine - float(spec["apart"]) * game.fight_rng.randi_range(0, many - 1)
	for i in many:
		var line := {"dir": dir, "side": side, "off": first + float(spec["apart"]) * i, "start": -dir * deep, "phase": spin(), "go": t + float(spec["lead"]), "long": deep * 2.0, "looks": [], "tall": game.fight_rng.randi_range(0, 3)}
		_lines.append(line)
		if not Look.can_draw():
			continue
		for k in int(spec["many"]):
			var title: String = SHEETS[(k * 3 + i) % SHEETS.size()]
			var look := Wraith.sheet(game, title, 0.55 if title == "oni_boss_2" else 1.0, TONES[(i + _calls) % 4], 0.22, 0.45)
			look.action = "run"
			look.visible = false
			line["looks"].append(look)
		var points := PackedVector3Array()
		for k in 40:
			points.append(_spot(line, deep * 2.0 * k / 39.0, t) + Vector3(0, 0.05, 0))
		line["mark"] = Wraith.ribbon(points, BODY + 0.25, Color(color(1.0), 0.34))
		game.add_child(line["mark"])
	game.sfx.play("bell")


func _along(line: Dictionary, i: int, when: float) -> float:
	return (when - float(line["go"])) * float(spec["speed"]) - float(spec["gap"]) * i


func _spot(line: Dictionary, s: float, when: float) -> Vector3:
	return line["start"] + line["dir"] * s + line["side"] * (float(line["off"]) + float(spec["sway"]) * sin(s * 0.42 + float(line["phase"]) + maxf(when - float(line["go"]), 0.0) * 1.1))


func burns(p: Vector3, room: float, when: float) -> bool:
	for line in _lines:
		if when < float(line["go"]):
			# 길이 그려진 동안에는 곧 지나갈 자리도 비운다
			if float(line["go"]) - when < 0.3 and _near(line, p, room, float(line["go"])):
				return foe.attack != Enemy.Attack.ACTIVE or when > now() + 0.05
			continue
		var s: float = (p - line["start"]).dot(line["dir"])
		var i := roundi(((when - float(line["go"])) * float(spec["speed"]) - s) / float(spec["gap"]))
		for k in [i - 1, i, i + 1]:
			if k < 0 or k >= int(spec["many"]):
				continue
			var at := _along(line, k, when)
			if at >= 0.0 and at <= float(line["long"]) and Shapes.flat_distance(_spot(line, at, when), p) < BODY + room:
				return true
	return false


func _near(line: Dictionary, p: Vector3, room: float, when: float) -> bool:
	return Shapes.flat_distance(_spot(line, (p - line["start"]).dot(line["dir"]), when), p) < BODY + room


func tells() -> bool:
	return not _lines.is_empty()


func _wipe() -> void:
	super()
	for line in _lines:
		for look: Variant in line["looks"]:
			if is_instance_valid(look):
				look.queue_free()
		if is_instance_valid(line.get("mark")):
			line["mark"].queue_free()
	_lines.clear()
