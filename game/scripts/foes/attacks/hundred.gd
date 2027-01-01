extends "res://scripts/foes/attacks/verse.gd"
## 백(百): 백 개의 도깨비불이 해바라기 씨처럼 바닥에 내려앉아 가운데에서 바깥으로 차례차례 터지고, 이어서 바깥에서 가운데로 되돌아온다.
## many, gap(하나씩 내려앉는 간격), fuse(내려앉아 터지기까지), radius, apart(촘촘함), rounds

const GOLD := 2.39996
const TONE := Color(0.45, 0.72, 1.0)

var _laid: int = 0
var _turns: Array[float] = []
var _middle: Vector3 = Vector3.ZERO


func _span() -> float:
	return float(spec["gap"]) * int(spec["many"]) + 0.55


func length() -> float:
	return _span() * int(spec["rounds"]) - 0.55 + float(spec["fuse"]) - float(spec["lead"]) + 0.1


func compose() -> void:
	_laid = 0
	_middle = home()
	_turns.clear()
	for i in int(spec["rounds"]):
		_turns.append(spin())


func write(t: float) -> void:
	var many := int(spec["many"])
	while _laid < many * int(spec["rounds"]):
		@warning_ignore("integer_division")
		var turn := _laid / many
		var n := _laid % many
		var show := _span() * turn + float(spec["gap"]) * n
		if t < show:
			return
		_laid += 1
		if turn % 2 == 1:
			n = many - 1 - n
		var at := _middle + way(_turns[turn] + GOLD * n) * float(spec["apart"]) * sqrt(n + 0.6)
		if Shapes.flat_distance(Arena.clamp_walls(at, 0.0), at) > 0.1:
			continue
		disc(at, spec["radius"], show, show + float(spec["fuse"]), {"prop": _wisp, "from": Vector3(0, 3.2, 0), "stand": 0.35})


static func _wisp() -> Node3D:
	var out := Node3D.new()
	out.add_child(Shapes.instance(_ball(), Wraith.lit(TONE, 2.6)))
	return out


static func _ball() -> Mesh:
	if not _stock.has("wisp"):
		var mesh := SphereMesh.new()
		mesh.radius = 0.24
		mesh.height = 0.62
		mesh.radial_segments = 6
		mesh.rings = 3
		_stock["wisp"] = mesh
	return _stock["wisp"]


func landed(note: Dictionary) -> void:
	var game := foe.game
	if game.feedback.calm("hundred", 0.05):
		game.sfx.play("effect")
	if struck % 2 == 0:
		game.feedback.puff(note["at"] + Vector3(0, 0.3, 0), 0.9, TONE)
	else:
		Plume.scatter(game, note["at"] + Vector3(0, 0.2, 0), 6, 0.4, TONE, 5.0, 0.16)
