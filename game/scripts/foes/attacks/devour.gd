extends "res://scripts/foes/attacks/gravity.gd"
## 블랙홀을 찢는 손: 찢어진 블랙홀이 방의 잔해를 빨아들인다. 밖에서 밀려드는 고리마다 빈틈이 하나씩 있다. 다 삼키고 나면 가운데가 크게 터진다.
## rings(밀려드는 고리의 수), beat, pieces(고리를 이루는 잔해), gap(빈틈의 각도), speed, size, blast(마지막에 터지는 반지름), fuse

const TONE := Color(0.7, 0.42, 1.0)
const FAR := 17.0
const NEAR := 1.3

## {go, hole, parts}
var _rings: Array[Dictionary] = []
var _sent: int = 0
var _hole: float = 0.0
var _burst: bool = false


func length() -> float:
	return _blast_at() - float(spec["lead"]) + 0.1


func _blast_at() -> float:
	return float(spec["lead"]) + float(spec["beat"]) * (int(spec["rings"]) - 1) + (FAR - NEAR) / float(spec["speed"]) * 0.62 + float(spec["fuse"])


func pulls(t: float) -> bool:
	return super(t) and t < _blast_at() - float(spec["fuse"])


func compose() -> void:
	_rings.clear()
	_sent = 0
	_burst = false
	_hole = Shapes.yaw(Shapes.flat_dir(_middle, prey(), Vector3.BACK)) + foe.game.fight_rng.randf_range(-0.5, 0.5)


func write(t: float) -> void:
	super(t)
	var game := foe.game
	while _sent < int(spec["rings"]) and t >= float(spec["lead"]) * 0.5 + float(spec["beat"]) * _sent:
		var ring := {"go": t, "hole": _hole, "parts": []}
		var many := int(spec["pieces"])
		if Look.can_draw():
			for i in many:
				if _open(ring, TAU * i / many):
					ring["parts"].append([i, _junk(i)])
		_rings.append(ring)
		_sent += 1
		_hole += deg_to_rad(game.fight_rng.randf_range(38.0, 75.0)) * (1.0 if game.fight_rng.randf() < 0.5 else -1.0)
		game.sfx.play("throw")
	for ring in _rings:
		var far := _reach(ring, t)
		for pair: Array in ring["parts"]:
			if not is_instance_valid(pair[1]):
				continue
			var at := _middle + way(TAU * pair[0] / int(spec["pieces"])) * far
			pair[1].position = at + Vector3(0, 0.7, 0)
			pair[1].visible = far > NEAR and not Arena.outside(at)
			pair[1].rotation += Vector3(0.05, 0.08, 0.03)
	if not _burst and t >= _blast_at() - float(spec["fuse"]):
		_burst = true
		disc(_middle, spec["blast"], t, _blast_at(), {"power": 1.3})
		HazardCry.shout(game, "블랙홀이 터집니다", TONE, "가운데에서 멀리 벗어나세요", 1.6)


func _junk(i: int) -> Node3D:
	var made := Wraith.boulder(float(spec["size"]) * 0.9) if i % 2 == 0 else orb(float(spec["size"]) * 0.7, TONE)
	foe.game.add_child(made)
	var under := shade(float(spec["size"]))
	under.get_parent().remove_child(under)
	made.add_child(under)
	under.top_level = false
	under.position = Vector3(0, -0.64, 0)
	return made


func _open(ring: Dictionary, turn: float) -> bool:
	return absf(angle_difference(turn, ring["hole"])) > deg_to_rad(float(spec["gap"]) * 0.5)


func _reach(ring: Dictionary, when: float) -> float:
	return FAR - float(spec["speed"]) * (when - float(ring["go"]))


func burns(p: Vector3, room: float, when: float) -> bool:
	var to := Vector2(p.x - _middle.x, p.z - _middle.z)
	var far := to.length()
	var part := TAU / int(spec["pieces"])
	var size := float(spec["size"]) + room
	for ring in _rings:
		var reach := _reach(ring, when)
		if reach < NEAR or absf(reach - far) > size:
			continue
		var i := roundi(atan2(to.x, to.y) / part)
		for k in [i - 1, i, i + 1]:
			if _open(ring, part * k) and (Vector2(sin(part * k), cos(part * k)) * reach).distance_to(to) < size:
				return true
	return false


func landed(note: Dictionary) -> void:
	var game := foe.game
	game.feedback.shake(1.0, 0.7)
	game.sfx.play("shock")
	if Look.can_draw():
		game.feedback.flare(_middle + Vector3(0, 2, 0), TONE, 18.0, 5.0)
		game.feedback.plainly(game.feedback.shockwave.bind(_middle, note["wide"], TONE))
		Plume.scatter(game, _middle + Vector3(0, 0.6, 0), 90, 3.0, TONE, 14.0, 0.3)
	if is_instance_valid(_core):
		_core.queue_free()
	_core = null


func tells() -> bool:
	return not _rings.is_empty()


func _wipe() -> void:
	super()
	for ring in _rings:
		for pair: Array in ring["parts"]:
			if is_instance_valid(pair[1]):
				pair[1].queue_free()
	_rings.clear()
