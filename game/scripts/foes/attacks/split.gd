extends FoeAttack
## 분신: 모험가를 둘러싼 자리에 자신과 분신이 함께 나타나 차례로 공격한다. 진짜를 때리면 분신이 모두 사라진다.
## kind(분신), count(분신의 수), distance

var _spots: Array[Vector3] = []


func build() -> void:
	for i in int(spec["count"]) + 1:
		add_mark(Shapes.sector(foe.radius + 0.4, 360.0, Color(1.0, 1.0, 1.0, 0.6), foe.radius + 0.05))


func usable() -> bool:
	return super.usable() and not foe.game.enemies.any(func(e: Enemy) -> bool: return e.kind == spec["kind"] and not e.dead)


func begin() -> void:
	_spots.clear()
	var turn := foe.game.fight_rng.randf() * TAU
	for i in marks.size():
		var way := turn + TAU * i / marks.size()
		_spots.append(Shapes.clamp_room(foe.game.hero.position + Vector3(sin(way), 0, cos(way)) * float(spec.get("distance", 5.0)), foe.radius))


func place_marks(_progress: float) -> void:
	for i in marks.size():
		marks[i].position = Vector3(_spots[i].x - foe.position.x, 0.05, _spots[i].z - foe.position.z)


func fire() -> void:
	stop()
	var game := foe.game
	var mine := game.fight_rng.randi_range(0, _spots.size() - 1)
	game.feedback.puff(foe.position, 1.4, Color(1.0, 0.95, 0.8))
	foe.position = _spots[mine]
	for i in _spots.size():
		game.feedback.puff(_spots[i], 1.4, Color(1.0, 0.95, 0.8))
		if i != mine:
			var shade := game.spawn_enemy(spec["kind"], _spots[i])
			shade.caller = foe
			shade.cooldown = 0.35 + 0.35 * i
	game.sfx.play("ring")
