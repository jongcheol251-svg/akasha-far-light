extends FoeAttack
## 북소리: 주변의 다른 적이 잠시 빨라진다. radius, time


func build() -> void:
	add_mark(Shapes.sector(foe.radius + 1.2, 360.0, Color(1.0, 0.7, 0.25, 0.6), foe.radius + 0.8))


func place_marks(progress: float) -> void:
	marks[0].scale = Vector3(progress, 1, progress)


func _targets() -> Array[Enemy]:
	return foe.game.enemies.filter(func(e: Enemy) -> bool:
		return e != foe and not e.dead and not e.is_boss and e.hype <= 0.0 and Shapes.flat_distance(foe.position, e.position) <= float(spec["radius"]))


func usable() -> bool:
	return super.usable() and not _targets().is_empty()


func fire() -> void:
	stop()
	for enemy in _targets():
		enemy.excite(spec["time"])
	foe.game.feedback.area(foe.position, minf(spec["radius"], 4.0), Color(1.0, 0.7, 0.25))
	foe.game.sfx.play("shock")
