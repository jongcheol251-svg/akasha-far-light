extends "res://scripts/foes/attacks/verse.gd"
## 난(亂): 쇠몽둥이를 좌우로 번갈아 휘두르며 모험가에게 걸어 들어온다. 마지막에는 온몸으로 한 바퀴 돌며 내려친다.
## count(휘두르는 횟수), swing(보이고 나서 휘두르기까지), step(휘두르고 다가오는 시간), stride(한 번에 다가오는 거리), range, angle

var _swung: int = 0
var _from: Vector3 = Vector3.ZERO
var _to: Vector3 = Vector3.ZERO
var _moved: float = -1.0


func _every() -> float:
	return float(spec["swing"]) + float(spec["step"])


func length() -> float:
	return _every() * (int(spec["count"]) - 1) + 0.55


func compose() -> void:
	_swung = 0
	_moved = -1.0


func write(t: float) -> void:
	var lead: float = spec["lead"]
	if _moved >= 0.0:
		var k := clampf((t - _moved) / float(spec["step"]), 0.0, 1.0)
		foe.position = foe.game.terrain.push_out(Shapes.clamp_room(_from.lerp(_to, k), foe.radius), foe.radius)
		if k >= 1.0:
			_moved = -1.0
	var many := int(spec["count"])
	while _swung < many and t >= (0.0 if _swung == 0 else lead + _every() * (_swung - 1) + float(spec["step"])):
		var last := _swung == many - 1
		var dir := Shapes.flat_dir(foe.position, prey(_swung), foe.attack_dir)
		foe.attack_dir = dir
		foe.body.rotation.y = Shapes.yaw(dir)
		var aside := deg_to_rad(28.0) * (1.0 if _swung % 2 == 0 else -1.0)
		var hit := lead + _every() * _swung + (0.4 if last and _swung > 0 else 0.0)
		if last:
			cone(foe.position, dir, 360.0, float(spec["range"]) + 1.5, t, hit, {"last": true, "power": 1.2})
		else:
			cone(foe.position, dir.rotated(Vector3.UP, aside), spec["angle"], spec["range"], t, hit, {"side": _swung % 2})
		_swung += 1


func landed(note: Dictionary) -> void:
	var game := foe.game
	var last: bool = note.get("last", false)
	game.feedback.shake(0.6 if last else 0.3, 0.3)
	game.sfx.play("shock" if last else "heavy")
	game.feedback.slash(note["at"], note["dir"], 1 + int(note.get("side", 0)), note["wide"], note["angle"], Color(1.0, 0.45, 0.25))
	if last:
		game.feedback.plainly(game.feedback.shockwave.bind(note["at"], note["wide"], Color(1.0, 0.5, 0.25)))
		Plume.scatter(game, note["at"] + Vector3(0, 0.3, 0), 50, 2.0, Color(0.8, 0.5, 0.3), 9.0, 0.26)
		return
	_from = foe.position
	var goal := prey(_swung)
	var far := Shapes.flat_distance(_from, goal)
	_to = _from + Shapes.flat_dir(_from, goal, foe.attack_dir) * clampf(far - 3.3, 0.0, float(spec["stride"]))
	_moved = now()
