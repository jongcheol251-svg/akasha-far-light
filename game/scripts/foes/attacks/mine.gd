extends "res://scripts/foes/attacks/bomb.gd"
## 바닥에 지뢰를 뿌린다. 다가가면 깜박이다 터지고, 시간이 지나면 꺼진다.
## count, scatter, radius, near(반응하는 거리), life(남아 있는 시간), fuse


func fire() -> void:
	stop()
	aimed(_sow)
	foe.game.sfx.play("effect")


func _sow() -> void:
	var game := foe.game
	var many := int(spec.get("count", 3))
	var turn := game.fight_rng.randf() * TAU
	for i in many:
		var way := turn + TAU * i / many
		var away: float = 0.9 if i == 0 else game.fight_rng.randf_range(2.2, spec.get("scatter", 4.0))
		game.add_zone(Arena.clamp_walls(game.hero.position + Vector3(sin(way), 0, cos(way)) * away, 0.3), {"radius": spec["radius"], "damage": spec["damage"], "delay": maxf(spec.get("fuse", 1.2), FUSE_MIN), "warn": 1.0,
			"near": spec.get("near", 1.3), "life": spec.get("life", 8.0), "lisha": true, "tags": ["melee", "bomb", "unblockable"], "color": color(1.0), "attacker": foe})
