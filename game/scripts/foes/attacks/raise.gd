extends "res://scripts/foes/attacks/bomb.gd"
## 바위나 잔해를 떨어뜨려 기둥을 세운다. 떨어질 때는 다치지만 그 뒤로는 몸을 숨길 곳이 된다. count, scatter, radius, fuse, size(기둥 반지름)

var _spots: Array[Vector3] = []


func color(alpha: float) -> Color:
	return Color(1.0, 0.1, 0.1, alpha)


func usable() -> bool:
	return super.usable() and Arena.pillars.size() < Terrain.RAISE_MOST


func active() -> float:
	return float(spec["fuse"]) * foe.pace + 0.1


func fire() -> void:
	stop()
	_spots.clear()
	var game := foe.game
	for i in int(spec.get("count", 1)):
		var turn := game.fight_rng.randf() * TAU
		var away: float = 1.2 if i == 0 else game.fight_rng.randf_range(3.5, spec.get("scatter", 6.0))
		var at := Arena.clamp_walls(game.hero.position + Vector3(sin(turn), 0, cos(turn)) * away, 1.8)
		at.y = 0.0
		if Arena.touching(at, 2.4) >= 0 or _spots.any(func(p: Vector3) -> bool: return p.distance_to(at) < 3.4) or Shapes.flat_distance(at, foe.position) < foe.radius + 1.6:
			continue
		_spots.append(at)
		game.add_zone(at, {"radius": spec["radius"], "damage": spec["damage"], "delay": spec["fuse"], "lisha": true, "tags": ["melee", "bomb"], "color": color(1.0), "attacker": foe})


func during(_delta: float) -> void:
	if _spots.is_empty() or foe.attack_time < float(spec["fuse"]) * foe.pace - Balance.EPS:
		return
	for at in _spots:
		foe.game.terrain.raise(at, spec.get("size", 0.8))
	_spots.clear()
