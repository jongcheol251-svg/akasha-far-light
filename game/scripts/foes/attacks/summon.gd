extends FoeAttack
## 다른 적을 부른다. kinds{이름: 수}, alive_max(부른 적이 이보다 많으면 쓰지 않음), aside(좌우로 떨어뜨리는 거리), cry(외침)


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
	foe.call_in(spec["kinds"], spec.get("aside", 0.0))
	if spec.has("cry"):
		HazardCry.shout(foe.game, spec["cry"][0], Color(1.0, 0.55, 0.2), spec["cry"][1], 2.8)
