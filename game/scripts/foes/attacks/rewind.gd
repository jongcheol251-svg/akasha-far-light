extends "res://scripts/foes/attacks/verse.gd"
## 되감기는 발자취: 모험가가 걸어온 자리가 바닥에 빛으로 남는다. 시간이 되감기면 마지막 발자국부터 거꾸로 터진다. 걸어온 길로 되돌아가지 않는다.
## watch(발자국을 남기는 시간), every(발자국 사이), fuse(되감기 시작하고 첫 발자국이 터지기까지), step(다음 발자국까지), radius, rounds

const TONE := Color(0.5, 0.85, 1.0)
const MOST := 16

## 사람마다의 발자국
var _tracks: Dictionary = {}
var _round: int = 0
var _next: float = 0.0
var _prints: Array[Node3D] = []


func _span() -> float:
	return float(spec["watch"]) + float(spec["fuse"]) + float(spec["step"]) * MOST


func windup() -> float:
	return float(spec["watch"]) * foe.rush()


func now() -> float:
	return foe.attack_time / _rate + (0.0 if foe.attack == Enemy.Attack.WINDUP else float(spec["watch"]))


func length() -> float:
	return _span() * int(spec["rounds"]) - float(spec["watch"])


func compose() -> void:
	_tracks.clear()
	_round = 0
	_next = 0.0


func write(t: float) -> void:
	if _round >= int(spec["rounds"]):
		return
	var game := foe.game
	var start := _span() * _round
	if t < start:
		return
	if t < start + float(spec["watch"]):
		if t >= _next:
			_next = t + float(spec["every"])
			game.each(func() -> void:
				var hero := game.hero
				if hero.dead:
					return
				var track: Array = _tracks.get(hero.get_instance_id(), [])
				if track.is_empty() or Shapes.flat_distance(track[-1], hero.position) > 0.35:
					track.append(Vector3(hero.position.x, 0, hero.position.z))
					_print(track[-1])
				_tracks[hero.get_instance_id()] = track)
		return
	_round += 1
	game.sfx.play("ring")
	for id: int in _tracks:
		var track: Array = _tracks[id]
		track.reverse()
		for k in mini(track.size(), MOST):
			disc(track[k], spec["radius"], t + 0.03 * k, t + float(spec["fuse"]) + float(spec["step"]) * k)
	_tracks.clear()
	_next = _span() * _round


func _print(at: Vector3) -> void:
	if not Look.can_draw():
		return
	var mark := Shapes.sector(0.42, 360.0, Color(TONE, 0.85), 0.26)
	foe.game.add_child(mark)
	mark.position = at + Vector3(0, 0.06, 0)
	_prints.append(mark)


func landed(note: Dictionary) -> void:
	var game := foe.game
	game.feedback.shake(0.16, 0.1)
	if game.feedback.calm("rewind", 0.06):
		game.sfx.play("effect")
	if not _prints.is_empty():
		var mark: Node3D = _prints.pop_back()
		if is_instance_valid(mark):
			mark.queue_free()
	if Look.can_draw():
		game.feedback.hoop(note["at"], note["wide"], TONE)
		Plume.scatter(game, note["at"] + Vector3(0, 0.2, 0), 9, 0.6, TONE, 6.0, 0.18)


func tells() -> bool:
	return not _tracks.is_empty()


func _wipe() -> void:
	super()
	for mark in _prints:
		if is_instance_valid(mark):
			mark.queue_free()
	_prints.clear()
