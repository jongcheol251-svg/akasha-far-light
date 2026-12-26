extends FoeAttack
## 던지는 폭탄. count, scatter(흩어짐), radius, fuse(떨어져 터지기까지), pool{radius,time,interval,damage}(남는 웅덩이)


func build() -> void:
	# 던지기 전 예고: 몸 둘레의 고리
	add_mark(Shapes.sector(foe.radius + 0.7, 360.0, Color(color(1.0), 0.7), foe.radius + 0.35))


func place_marks(progress: float) -> void:
	marks[0].scale = Vector3(progress, 1, progress)


func color(alpha: float) -> Color:
	return Color(0.65, 0.2, 1.0, alpha) if spec.get("unblockable", true) else Color(1.0, 0.1, 0.1, alpha)


func fire() -> void:
	stop()
	aimed(_throw)


func _throw() -> void:
	var game := foe.game
	for i in int(spec.get("count", 1)):
		var turn := game.fight_rng.randf() * TAU
		var away: float = spec.get("scatter", 0.0) * sqrt(game.fight_rng.randf()) if i > 0 else 0.0
		var tags: Array[String] = ["melee", "bomb"]
		if spec.get("unblockable", true):
			tags.append("unblockable")
		var zone := {"radius": spec["radius"], "damage": spec["damage"], "delay": maxf(spec.get("fuse", 0.8), FUSE_MIN if spec.get("unblockable", true) else 0.0), "lisha": true,
			"tags": tags, "color": color(1.0), "attacker": foe}
		if spec.has("pool"):
			var pool: Dictionary = spec["pool"].duplicate()
			# 웅덩이는 막을 수 없으므로 보라 계열
			pool.merge({"lisha": true, "tags": ["status", "zone"], "color": Color(0.55, 0.25, 0.75)})
			zone["then"] = pool
		game.add_zone(Arena.clamp_walls(game.hero.position + Vector3(sin(turn), 0, cos(turn)) * away, 0.0), zone)
