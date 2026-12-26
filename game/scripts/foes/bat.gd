extends Foe
## 달아나는 박쥐, 또는 제자리의 별씨앗(speed 0). life 안에 못 잡으면 data["back"]이 절반 체력으로 되살아난다

var age: float = 0.0


func tick(delta: float) -> void:
	super.tick(delta)
	if dead:
		return
	age += delta
	if age >= data["life"] - Balance.EPS:
		dead = true
		visible = false
		var back := game.spawn_enemy(data["back"], position)
		back.set("revived", true)
		back.hp = back.max_hp * 0.5
		back.cooldown = 1.0


func behave(delta: float) -> void:
	if speed <= 0.0:
		return
	var away := Shapes.flat_dir(game.hero.position, position, attack_dir)
	body.rotation.y = Shapes.yaw(away)
	var before := position
	walk(away, delta)
	# 벽에 몰리면 옆으로 빠진다
	if Shapes.flat_distance(before, position) < speed * delta * 0.5:
		position = before
		var side := away.rotated(Vector3.UP, PI * 0.5)
		if side.dot(-position) < 0.0:
			side = -side
		walk(side, delta)
