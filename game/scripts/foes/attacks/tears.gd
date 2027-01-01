extends "res://scripts/foes/attacks/verse.gd"
## 찢어지는 공간: 모험가가 선 곳을 지나는 금이 차례로 벌어져, 기술이 끝날 때까지 닫히지 않는다. 금은 넘어갈 수 없으므로 어느 쪽에 남을지 고른다.
## count, beat, ahead(미리 보이는 시간), width(반폭), hold(마지막 금이 벌어지고 닫히기까지)

const TONE := Color(0.75, 0.4, 1.0)

var _cut: int = 0
var _turn: float = 0.0
var _walls: Array[Node3D] = []


func length() -> float:
	return float(spec["beat"]) * (int(spec["count"]) - 1) + float(spec["hold"])


func compose() -> void:
	_cut = 0
	_turn = spin()


func write(t: float) -> void:
	while _cut < int(spec["count"]):
		var hit := float(spec["lead"]) + float(spec["beat"]) * _cut
		if t < maxf(hit - float(spec["ahead"]), 0.0):
			return
		var ends := across(prey(_cut), way(_turn))
		strip(ends[0], ends[1], spec["width"], t, hit, {"end": ends[1], "stay": finish() - hit - 0.05})
		_turn += deg_to_rad(foe.game.fight_rng.randf_range(50.0, 85.0))
		_cut += 1


func landed(note: Dictionary) -> void:
	var game := foe.game
	game.feedback.shake(0.32, 0.2)
	game.sfx.play("break")
	if not Look.can_draw():
		return
	StrikeLine.strike(game, note["at"], note["end"], spec["width"], "cut", TONE, 1.6)
	var points := PackedVector3Array()
	var long: float = note["long"]
	var side := Vector3(note["dir"].z, 0, -note["dir"].x)
	var many := maxi(int(long / 0.7), 2)
	for i in many + 1:
		points.append(note["at"] + note["dir"] * long * i / many + side * (0.0 if i in [0, many] else randf_range(-0.16, 0.16)) + Vector3(0, 0.06, 0))
	var rim := Wraith.ribbon(points, float(spec["width"]) * 1.1, Color(0.8, 0.45, 1.0, 0.9))
	var deep := Wraith.ribbon(points, float(spec["width"]) * 0.72, Color(0.03, 0.0, 0.08, 1.0))
	deep.position.y = 0.02
	rim.add_child(deep)
	game.add_child(rim)
	_walls.append(rim)
	var sparks := Plume.cubes(rim, clampi(int(long * 2.0), 10, 60), 0.9, 0.5, TONE, 0.6, 2.0, 0.13)
	sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_POINTS
	sparks.emission_points = points
	sparks.gravity = Vector3(0, 1.0, 0)


func _wipe() -> void:
	super()
	for wall in _walls:
		if is_instance_valid(wall):
			wall.queue_free()
	_walls.clear()
