extends "res://scripts/foes/attacks/verse.gd"
## 력(力): 산을 뽑아 점점 더 큰 바위를 던진다. 박힌 바위들은 달아오르다가 던진 차례대로 터진다.
## sizes(바위가 떨어지는 반지름들), beat(다음 바위까지), swell(터질 때 더 넓어지는 만큼), burst(차례로 터지는 간격)

const TONE := Color(1.0, 0.5, 0.2)

var _thrown: int = 0
var _rocks: Array[Array] = []


func length() -> float:
	return _burst_at(_many() - 1) - float(spec["lead"]) + 0.1


func _many() -> int:
	return (spec["sizes"] as Array).size()


func _burst_at(i: int) -> float:
	return float(spec["lead"]) + float(spec["beat"]) * (_many() - 1) + 1.0 + float(spec["burst"]) * i


func compose() -> void:
	_thrown = 0
	_rocks.clear()


func write(t: float) -> void:
	var lead: float = spec["lead"]
	var beat: float = spec["beat"]
	while _thrown < _many() and t >= beat * _thrown:
		var at := Arena.clamp_walls(prey(_thrown), 1.0)
		var wide: float = spec["sizes"][_thrown]
		var hand := foe.position + Vector3(0, 4.0, 0) - at
		disc(at, wide, t, lead + beat * _thrown, {"rock": _thrown, "prop": Wraith.boulder.bind(wide * 0.42), "from": Vector3(hand.x, 5.0, hand.z), "stand": wide * 0.2})
		_thrown += 1
		foe.game.sfx.play("swing_big")


func landed(note: Dictionary) -> void:
	var game := foe.game
	var at: Vector3 = note["at"]
	game.sfx.play("shock")
	if note.has("rock"):
		game.feedback.shake(0.4 + 0.12 * int(note["rock"]), 0.3)
		disc(at, float(note["wide"]) + float(spec["swell"]), float(spec["lead"]) + float(spec["beat"]) * (_many() - 1) + 0.05, _burst_at(note["rock"]), {"power": 1.1})
		if Look.can_draw():
			var rock := Wraith.boulder(float(note["wide"]) * 0.42)
			game.add_child(rock)
			rock.position = at + Vector3(0, float(note["wide"]) * 0.2, 0)
			_rocks.append([rock, at])
			Plume.scatter(game, at + Vector3(0, 0.3, 0), 34, float(note["wide"]) * 0.5, Color(0.6, 0.46, 0.38), 7.0, 0.26)
			game.feedback.plainly(game.feedback.shockwave.bind(at, float(note["wide"]), TONE))
		return
	game.feedback.shake(0.5, 0.35)
	for pair in _rocks:
		if pair[1] == at and is_instance_valid(pair[0]):
			(pair[0] as Node3D).queue_free()
	if Look.can_draw():
		game.feedback.burst(at + Vector3(0, 0.6, 0), float(note["wide"]) * 0.8, TONE)
		game.feedback.plainly(game.feedback.shockwave.bind(at, float(note["wide"]), TONE))
		Plume.scatter(game, at + Vector3(0, 0.6, 0), 44, float(note["wide"]) * 0.4, Color(0.62, 0.42, 0.32), 10.0, 0.28)


func _wipe() -> void:
	super()
	for pair in _rocks:
		if is_instance_valid(pair[0]):
			(pair[0] as Node3D).queue_free()
	_rocks.clear()
