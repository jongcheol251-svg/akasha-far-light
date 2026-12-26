extends FoeAttack
## 물뱀 부리기: 발밑의 물에서 물뱀이 나와 바닥을 기며 쫓아온다. 옆으로 돌면 지나친다. 막을 수 있다. count, life, speed, bend


func build() -> void:
	add_area(1.1, 360.0)
	for i in int(spec.get("count", 1)):
		add_filling(1.0, 0.8)


func _ways() -> Array[Vector3]:
	var out: Array[Vector3] = []
	var many := int(spec.get("count", 1))
	for i in many:
		out.append(foe.attack_dir.rotated(Vector3.UP, deg_to_rad(56.0) * (i - (many - 1) * 0.5)))
	return out


func place_marks(progress: float) -> void:
	marks[1].scale = Vector3(progress, 1, progress)
	var ways := _ways()
	for i in ways.size():
		for k in 2:
			place_strip(marks[2 + i * 2 + k], ways[i], 4.0 * (1.0 if k == 0 else clampf(progress, 0.01, 1.0)))
			marks[2 + i * 2 + k].position.y = 0.05 + 0.02 * k


func fire() -> void:
	stop()
	for way in _ways():
		var snake := WaterSnake.new()
		snake.dir = way
		snake.damage = float(spec["damage"]) * foe.power
		snake.speed = spec.get("speed", 5.4)
		snake.life = spec.get("life", 4.5)
		snake.bend = spec.get("bend", 95.0)
		snake.attacker = foe
		snake.target = foe.game.hero
		foe.game.add_child(snake)
		snake.setup(foe.game, Arena.clamp_point(foe.position + way * 0.8, 0.6))
		foe.game.rings.append(snake)
	foe.game.sfx.play("ring")
	if Voxel.ready():
		foe.game.feedback.bloom("splash", foe.position, 1.6, Color(0.35, 0.8, 1.0))
