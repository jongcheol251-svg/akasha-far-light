extends "res://scripts/foes/attacks/verse.gd"
## 야(夜): 밤이 내려앉고, 어둠 속에서 커다란 눈이 뜬다. 눈이 바라보는 부채꼴을 보이지 않는 발톱이 차례로 할퀸다.
## waves, eyes(한 번에 뜨는 눈), beat(다음 밤까지), fuse(눈을 뜨고 할퀴기까지), step(눈마다의 간격), angle

const TONE := Color(1.0, 0.82, 0.3)

var _waves: int = 0
var _shade: TextureRect = null


func length() -> float:
	return float(spec["beat"]) * (int(spec["waves"]) - 1) + float(spec["fuse"]) + float(spec["step"]) * (int(spec["eyes"]) - 1) - float(spec["lead"]) + 0.35


func compose() -> void:
	_waves = 0
	if Look.can_draw() and foe.game.hud != null:
		_shade = Wraith.dusk(foe.game, Color(0.02, 0.0, 0.09))


func write(t: float) -> void:
	while _waves < int(spec["waves"]) and t >= float(spec["beat"]) * _waves:
		var turn := spin()
		var many := int(spec["eyes"])
		for i in many:
			var from := wall_at(home(), way(turn + TAU * i / many + foe.game.fight_rng.randf_range(-0.35, 0.35)))
			if i == 0:
				# 모험가를 노리는 눈은 너무 멀리서 뜨지 않는다. 멀수록 넓어져 구석에서는 벗어날 수 없다
				for k in 12:
					var near := wall_at(home(), way(turn + TAU * k / 12.0))
					if absf(Shapes.flat_distance(near, prey(_waves)) - 9.0) < absf(Shapes.flat_distance(from, prey(_waves)) - 9.0):
						from = near
			var goal := prey(_waves) if i == 0 else home() + way(spin()) * foe.game.fight_rng.randf_range(1.0, 5.5)
			var hit := float(spec["beat"]) * _waves + float(spec["fuse"]) + float(spec["step"]) * i
			cone(from, Shapes.flat_dir(from, goal, Vector3.BACK), spec["angle"], 34.0, t, hit, {"prop": Wraith.eyes.bind(TONE), "from": Vector3.ZERO, "stand": 0.0, "face": true})
		_waves += 1
		foe.game.sfx.play("cue")


func landed(note: Dictionary) -> void:
	var game := foe.game
	game.feedback.shake(0.26, 0.18)
	game.sfx.play("slash")
	if not Look.can_draw():
		return
	for i in 3:
		var dir: Vector3 = note["dir"].rotated(Vector3.UP, deg_to_rad(float(note["angle"]) * 0.3 * (i - 1)))
		StrikeLine.strike(game, note["at"], wall_at(note["at"] + dir * 0.6, dir), 0.5, "cut", TONE, 1.2)


func _wipe() -> void:
	super()
	Wraith.dawn(_shade)
	_shade = null
