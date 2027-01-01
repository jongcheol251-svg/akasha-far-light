extends "res://scripts/foes/attacks/verse.gd"
## 신(神): 산만 한 귀신이 모험가가 선 곳을 지나 방을 밟고 건너간다. 발자국은 좌우로 번갈아 찍힌다. 마지막에는 주먹 하나가 하늘에서 떨어진다.
## rounds(건너는 횟수), steps(한 번의 발자국 수), stride(발자국 사이), beat(다음 발자국까지), ahead(발자국이 미리 보이는 시간), radius, fist(주먹의 반지름)

const TONE := Color(1.0, 0.8, 0.4)

var _trips: int = 0
var _dir: Vector3 = Vector3.BACK
var _giant: Wraith = null
var _fist: bool = false


func _trip_span() -> float:
	return float(spec["beat"]) * int(spec["steps"]) + 0.35


func length() -> float:
	return _trip_span() * int(spec["rounds"]) - float(spec["beat"]) + 1.25


func compose() -> void:
	_trips = 0
	_fist = false
	_dir = way(spin())


func write(t: float) -> void:
	var lead: float = spec["lead"]
	while _trips < int(spec["rounds"]) and t >= _trip_span() * _trips:
		var goal := prey(_trips)
		var side := Vector3(_dir.z, 0, -_dir.x)
		var many := int(spec["steps"])
		for i in many:
			var at := goal + _dir * float(spec["stride"]) * (i - (many - 1) * 0.5) + side * (0.9 if i % 2 == 0 else -0.9)
			if Shapes.flat_distance(Arena.clamp_walls(at, 0.0), at) > 1.2:
				continue
			var hit := lead + _trip_span() * _trips + float(spec["beat"]) * i
			disc(at, spec["radius"], maxf(hit - float(spec["ahead"]), t), hit)
		_trips += 1
		_stand(goal - _dir * float(spec["stride"]) * many * 0.5, goal + _dir * float(spec["stride"]) * many * 0.5, lead, float(spec["beat"]) * many)
		_dir = _dir.rotated(Vector3.UP, PI * (0.5 + 0.2 * (foe.game.fight_rng.randf() - 0.5)))
	var last := lead + length() - 0.1
	if not _fist and t >= last - 1.15:
		_fist = true
		disc(prey(_trips), spec["fist"], t, last, {"fist": true, "power": 1.25, "prop": Wraith.boulder.bind(1.6), "from": Vector3(0, 11, 0), "stand": 1.0})


func _stand(from: Vector3, to: Vector3, wait: float, span: float) -> void:
	if not Look.can_draw():
		return
	if _giant != null and is_instance_valid(_giant):
		_giant.leave()
	_giant = Wraith.sheet(foe.game, "oni_boss_2", 2.5, TONE, 0.55, 0.6)
	_giant.position = from
	_giant.rotation.y = Shapes.yaw(Shapes.flat_dir(from, to, Vector3.BACK))
	_giant.action = "run"
	var walk := _giant.create_tween()
	walk.tween_interval(maxf(wait - 0.2, 0.0))
	walk.tween_property(_giant, "position", to, span)


func landed(note: Dictionary) -> void:
	var game := foe.game
	var fist: bool = note.get("fist", false)
	game.feedback.shake(0.8 if fist else 0.36, 0.4 if fist else 0.2)
	game.sfx.play("shock")
	if not Look.can_draw():
		return
	game.feedback.plainly(game.feedback.shockwave.bind(note["at"], note["wide"], TONE))
	Plume.scatter(game, note["at"] + Vector3(0, 0.2, 0), 60 if fist else 22, float(note["wide"]) * 0.5, TONE, 9.0 if fist else 6.0, 0.24)
	if fist:
		game.feedback.flare(note["at"] + Vector3(0, 2, 0), TONE, 14.0, 4.0)


func _wipe() -> void:
	super()
	if is_instance_valid(_giant):
		_giant.leave()
	_giant = null
