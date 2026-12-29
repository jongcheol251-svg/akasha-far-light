extends FoeAttack
## 독꽃: 방 가운데로 가서 사람마다 발밑에 꽃을 틔운다. 꽃이 터진 자리에는 독이 고여 점점 넓어지고 오래 남는다.
## radius, fuse, damage, pool{radius, wide(다 넓어진 크기), time, interval, damage}, count(사람마다 몇 송이)

var _start: Vector3 = Vector3.ZERO


func build() -> void:
	add_mark(Shapes.sector(foe.radius + 0.9, 360.0, Color(color(1.0), 0.7), foe.radius + 0.5))


func begin() -> void:
	_start = foe.position


func place_marks(progress: float) -> void:
	marks[0].scale = Vector3(progress, 1, progress)
	if foe.attack == Enemy.Attack.WINDUP:
		var home := foe.game.terrain.push_out(Arena.floor.center if Arena.floor != null else Vector3.ZERO, foe.radius)
		var at := _start.lerp(Vector3(home.x, 0, home.z), smoothstep(0.0, 0.75, progress))
		foe.position = Vector3(at.x, foe.position.y, at.z)


func fire() -> void:
	stop()
	aimed(_plant)
	foe.game.sfx.play("ring")


func burst() -> void:
	aimed(_plant)


func _plant() -> void:
	var game := foe.game
	for i in int(spec.get("count", 1)):
		var way := game.fight_rng.randf() * TAU
		var at := Arena.clamp_walls(game.hero.position + Vector3(sin(way), 0, cos(way)) * 5.0 * mini(i, 1), 0.5)
		var pool: Dictionary = spec["pool"].duplicate()
		pool.merge({"lisha": true, "tags": ["status", "zone"], "color": Color(0.5, 0.2, 0.72), "status": {"id": "bog", "power": 0.0}})
		var zone := game.add_zone(Vector3(at.x, 0, at.z), {"radius": spec["radius"], "damage": spec["damage"], "delay": fuse(), "warn": fuse(), "lisha": true, "tags": ["unblockable", "bloom"],
			"color": color(1.0), "attacker": foe, "then": pool})
		if Look.can_draw():
			var bud := Bud.new()
			bud.life = fuse()
			zone.add_child(bud)
