class_name Barrage
extends Zone
## 지원 요청: 부른 사람을 따라다니며 interval마다 radius 안의 적마다 하늘에서 떨어진다.
## spec: radius, damage, time, interval, tags, color, size(떨어진 자리의 넓이)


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
	var tags: Array[String] = ["effect"]
	tags.append_array(spec.get("tags", []))
	for enemy in by.hero.foes_in(position, radius):
		game.feedback.fall(enemy.position, spec["color"])
		game.feedback.area(enemy.position, spec.get("size", 1.1), spec["color"])
		game.combat.apply(enemy, spec["damage"], "effect", position, null, tags.duplicate())
