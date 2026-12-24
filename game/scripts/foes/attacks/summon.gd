extends FoeAttack
## 다른 적을 부른다. kinds{이름: 수}, alive_max(부른 적이 이보다 많으면 쓰지 않음)


func build() -> void:
	add_mark(Shapes.sector(foe.radius + 2.0, 360.0, Color(1.0, 1.0, 1.0, 0.4), foe.radius + 1.6))


func place_marks(progress: float) -> void:
	marks[0].scale = Vector3(progress, 1, progress)


func usable() -> bool:
	var alive := 0
	for enemy: Enemy in foe.game.enemies:
		if enemy.caller == foe and not enemy.dead:
			alive += 1
	return super.usable() and alive < spec.get("alive_max", 4)


func fire() -> void:
	stop()
	foe.call_in(spec["kinds"])
