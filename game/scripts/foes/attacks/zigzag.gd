extends FoeAttack
## 옆걸음 돌진: 좌우로 꺾으며 모험가 쪽을 훑는다. 달릴 길이 처음부터 모두 보인다. legs(꺾는 수), aside(옆으로 벌어지는 거리), step(한 번에 다가가는 거리), speed, width(반폭). 길 위의 기둥은 부순다

var _path: Array[Vector3] = []


func build() -> void:
	for i in int(spec["legs"]):
		add_filling(float(spec["width"]) * 2.0)


func begin() -> void:
	_path = [Vector3(foe.position.x, 0, foe.position.z)]
	var to := foe.game.hero.position - foe.position
	to.y = 0.0
	var dir := Shapes.flat_dir(foe.position, foe.game.hero.position, foe.attack_dir)
	var side := Vector3(-dir.z, 0, dir.x) * (1.0 if foe.game.fight_rng.randf() < 0.5 else -1.0)
	var legs := int(spec["legs"])
	var step := maxf(float(spec["step"]), to.length() / maxf(legs - 1.0, 1.0))
	for i in legs:
		var way := side * (1.0 if i % 2 == 0 else -1.0) * float(spec["aside"])
		_path.append(Shapes.clamp_room(_path[0] + dir * step * (i + 1) + way, foe.radius))


func _long(i: int) -> float:
	return Shapes.flat_distance(_path[i], _path[i + 1])


func active() -> float:
	var all := 0.0
	for i in _path.size() - 1:
		all += _long(i)
	return all / float(spec["speed"]) + 0.05


## 처음부터 끝까지 이어서 차오른다
func place_marks(progress: float) -> void:
	var legs := _path.size() - 1
	for i in legs:
		var long := _long(i)
		place_band(i, _path[i], Shapes.flat_dir(_path[i], _path[i + 1], Vector3.BACK), maxf(long, 0.01), clampf(progress * legs - i, 0.01, 1.0))


func fire() -> void:
	_met.clear()
	stop()


## 달린 거리로 본 자리와 지금 몇 번째 길인가
func _spot(run: float) -> Array:
	for i in _path.size() - 1:
		var long := _long(i)
		if run <= long and long > 0.0:
			return [_path[i].lerp(_path[i + 1], run / long), i]
		run -= long
	return [_path[-1], _path.size() - 2]


func during(_delta: float) -> void:
	var now: Array = _spot(float(spec["speed"]) * foe.attack_time)
	var at: Vector3 = now[0]
	# 길 위의 기둥은 부수고 지나간다
	var pillar := Arena.touching(at, foe.radius + 0.1)
	if pillar >= 0:
		foe.game.terrain.break_pillar(pillar)
	foe.position = Shapes.clamp_room(Vector3(at.x, foe.position.y, at.z), foe.radius)
	foe.game.each(func() -> void:
		if not met() and touches(foe.position, maxf(float(spec["width"]), foe.radius)):
			hurt_once(foe.position))
	if Voxel.ready() and foe.game.feedback.calm("zigzag", 0.06):
		foe.game.feedback.puff(foe.position, 1.4, Color(0.8, 0.9, 0.95))


func _near(p: Vector3, more: float) -> float:
	var run := 0.0
	for i in _path.size() - 1:
		var spot := Geometry3D.get_closest_point_to_segment(p, _path[i], _path[i + 1])
		if Shapes.flat_distance(spot, p) <= maxf(float(spec["width"]), foe.radius) + more:
			return run + Shapes.flat_distance(_path[i], spot)
		run += _long(i)
	return INF


func lands_in() -> float:
	if met():
		return INF
	var run := _near(foe.game.hero.position, foe.game.hero.radius)
	if run == INF:
		return INF
	var left := run / float(spec["speed"]) - (foe.attack_time if foe.attack == Enemy.Attack.ACTIVE else 0.0)
	return INF if left < -0.1 else _left() + maxf(left, 0.0)


func refuge(p: Vector3) -> Vector3:
	return clear_spot(p, func(at: Vector3) -> bool: return _near(at, foe.game.hero.radius) != INF)
