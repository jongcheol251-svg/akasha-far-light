class_name Barrage
extends Zone
## 지원 요청: 부른 사람을 따라다니며 interval마다 radius 안의 적마다 하늘에서 떨어진다.
## spec: radius, damage, time, interval, tags, color, line(유물 계열. 겉모습)


func setup(owner_game: Game, at: Vector3, new_spec: Dictionary) -> void:
	game = owner_game
	by = game.seat
	spec = new_spec
	position = Vector3(at.x, 0, at.z)
	radius = spec["radius"]
	left = spec["time"]


func tick(delta: float) -> void:
	position = by.hero.position
	left -= delta
	beat -= delta
	if beat <= Balance.EPS:
		beat += float(spec["interval"])
		_pulse()
	if left <= Balance.EPS:
		done = true


func _pulse() -> void:
	# 저마다 부르는 지원과 달리, E의 먹구름은 머리 위에 떠 있다
	if spec["line"] == "storm" and "e" in spec.get("tags", []):
		game.feedback.voxel("cloud", [1.9], Color(0.5, 0.47, 0.68), position, 0.0, float(spec["interval"]) + 0.12)
	var tags: Array[String] = ["effect"]
	tags.append_array(spec.get("tags", []))
	for enemy in by.hero.foes_in(position, radius):
		RelicFx.dart(game.feedback, spec["line"], position, enemy.position)
		game.combat.apply(enemy, spec["damage"], "effect", position, null, tags.duplicate())
