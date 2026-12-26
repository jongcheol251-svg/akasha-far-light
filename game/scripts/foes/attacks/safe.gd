extends FoeAttack
## 방 전체를 때린다. 밝은 원 안에 서 있으면 다치지 않는다. count(원의 수), radius(원의 크기)
## 첫 원은 언제나 걸어서 닿을 만큼 가까이 생긴다

const LIGHT := Color(0.45, 1.0, 0.85)

var _spots: Array[Vector3] = []


func build() -> void:
	add_mark(Shapes.instance(PlaneMesh.new(), Shapes.material(color(0.26), true)))
	for i in int(spec.get("count", 2)):
		add_mark(Shapes.sector(spec["radius"], 360.0, Color(LIGHT, 0.95), float(spec["radius"]) - 0.16))
		add_mark(Shapes.sector(spec["radius"], 360.0, Color(LIGHT, 0.45)))


func begin() -> void:
	if Arena.floor != null:
		marks[0].mesh = Arena.floor.mesh()
	else:
		(marks[0].mesh as PlaneMesh).size = Arena.half * 2.0
	_spots.clear()
	var size: float = spec["radius"]
	var game := foe.game
	var from := game.hero.position
	var turn := game.fight_rng.randf() * TAU
	for i in int(spec.get("count", 2)):
		var best := Vector3.INF
		for n in 14:
			var way := turn + TAU * (float(i) / int(spec.get("count", 2)) + n * 0.37)
			var far := size + 1.6 + (0.0 if i == 0 else 3.5) + 0.12 * n
			var at := Arena.clamp_walls(Vector3(from.x + sin(way) * far, 0, from.z + cos(way) * far), size * 0.7)
			at.y = 0.0
			if Shapes.flat_distance(at, from) < size + 0.7 or Arena.touching(at, size * 0.6) >= 0 \
					or _spots.any(func(p: Vector3) -> bool: return p.distance_to(at) < size * 2.0):
				continue
			best = at
			break
		if best != Vector3.INF:
			_spots.append(best)
	if _spots.is_empty():
		_spots.append(Arena.clamp_point(Vector3.ZERO, size))


func place_marks(progress: float) -> void:
	var back := -Vector3(foe.position.x, 0, foe.position.z)
	marks[0].position = back + Vector3(0, 0.045, 0)
	for i in int(spec.get("count", 2)):
		for k in 2:
			var mark := marks[1 + i * 2 + k]
			mark.visible = i < _spots.size()
			if mark.visible:
				mark.position = back + _spots[i] + Vector3(0, 0.06 + 0.01 * k, 0)
		marks[2 + i * 2].scale = Vector3(progress, 1, progress)


func inside(p: Vector3) -> bool:
	return _spots.any(func(at: Vector3) -> bool: return Shapes.flat_distance(at, p) <= float(spec["radius"]))


func fire() -> void:
	stop()
	foe.game.each(func() -> void:
		if not inside(foe.game.hero.position):
			hurt(foe.position))
	foe.game.feedback.shake(0.35, 0.3)
	foe.game.sfx.play("shock")


func flare() -> void:
	for i in 10:
		var at := foe.position + Vector3(sin(i * TAU / 10.0), 0, cos(i * TAU / 10.0)) * (2.5 + 2.5 * (i % 3))
		at = Arena.clamp_walls(at, 0.5)
		if not inside(at):
			foe.game.feedback.puff(at, 1.8, color(1.0))
	for at in _spots:
		foe.game.feedback.area(at, spec["radius"], LIGHT)


func lands_in() -> float:
	return INF if inside(foe.game.hero.position) else _left()


func refuge(p: Vector3) -> Vector3:
	if foe.attack != Enemy.Attack.WINDUP or inside(p):
		return Vector3.INF
	var best := _spots[0]
	for at in _spots:
		if p.distance_to(at) < p.distance_to(best):
			best = at
	return best
