extends FoeAttack
## 광선. length, width(반폭), sweep(active 동안 초당 도), arms(갈래 수), again(같은 광선에 다시 맞는 간격),
## turns([[초당 도, 초], …]): 멈췄다가 반대로 돌기. 0이면 멈춰 있고, 다음에 돌 방향을 화살표로 알린다

## 모험가 → 다시 맞을 때까지 남은 시간
var _wait: Dictionary = {}
## 2.5D: 바닥의 띠 위로 지나는 입체 광선
var _rays: Array[Voxel] = []
var _arrows: Array[MeshInstance3D] = []


func build() -> void:
	for i in int(spec.get("arms", 1)):
		add_filling(spec["width"] * 2.0)
	if spec.has("turns") or absf(spec.get("sweep", 0.0)) > 0.0:
		for i in 3:
			var arrow := Shapes.sector(1.0, 22.0, Color(1.0, 0.95, 0.6, 0.9), 0.0)
			arrow.position.y = 0.09
			foe.add_child(arrow)
			_arrows.append(arrow)


## 도는 시간의 합
func active() -> float:
	if not spec.has("turns"):
		return super()
	var total := 0.0
	for turn: Array in spec["turns"]:
		total += turn[1]
	return total


## 지금 도는 빠르기와 다음에 돌 쪽(1 왼쪽, -1 오른쪽)
func turning() -> Array:
	if not spec.has("turns"):
		var one: float = spec.get("sweep", 0.0)
		return [one, signf(one)]
	var at := foe.attack_time if foe.attack == Enemy.Attack.ACTIVE else 0.0
	for i in spec["turns"].size():
		var turn: Array = spec["turns"][i]
		if at < turn[1] or i == spec["turns"].size() - 1:
			var next: float = turn[0] if turn[0] != 0.0 or i + 1 >= spec["turns"].size() else spec["turns"][i + 1][0]
			return [turn[0], signf(next)]
		at -= turn[1]
	return [0.0, 0.0]


## 몸 둘레의 화살촉 셋이 도는 쪽을 가리킨다
func _point(way: float) -> void:
	for i in _arrows.size():
		var side := foe.attack_dir.rotated(Vector3.UP, TAU * i / _arrows.size() + way * 0.45)
		_arrows[i].visible = way != 0.0
		_arrows[i].position = side * (foe.radius + 1.1) + Vector3(0, 0.09, 0)
		# 부채꼴의 뾰족한 끝이 도는 쪽을 향한다
		_arrows[i].rotation.y = Shapes.yaw(-side.rotated(Vector3.UP, PI * 0.5 * way))


func _dirs() -> Array[Vector3]:
	var out: Array[Vector3] = []
	var arms := int(spec.get("arms", 1))
	for i in arms:
		out.append(foe.attack_dir.rotated(Vector3.UP, TAU * i / arms))
	return out


func place_marks(progress: float) -> void:
	var dirs := _dirs()
	_point(turning()[1])
	for i in dirs.size():
		place_filling(i, dirs[i], Arena.ray_length(foe.position, dirs[i], spec["length"]), progress)


func fire() -> void:
	_wait.clear()
	show_mark(1.0)


func flare() -> void:
	if _rays.is_empty():
		for i in int(spec.get("arms", 1)):
			var ray := Voxel.steady("beam", [spec["width"], ceilf(spec["length"])], color(1.0))
			foe.add_child(ray)
			_rays.append(ray)
	_aim_rays()


func _aim_rays() -> void:
	var dirs := _dirs()
	for i in _rays.size():
		_rays[i].visible = true
		_rays[i].rotation.y = Shapes.yaw(dirs[i])
		_rays[i].set_instance_shader_parameter("clip", Arena.ray_length(foe.position, dirs[i], spec["length"]))


func stop() -> void:
	super.stop()
	for arrow in _arrows:
		arrow.visible = false
	for ray in _rays:
		ray.visible = false


func lands_in() -> float:
	for dir in _dirs():
		var end: Vector3 = foe.position + dir * Arena.ray_length(foe.position, dir, spec["length"])
		if touches(Geometry3D.get_closest_point_to_segment(foe.game.hero.position, foe.position, end), spec["width"]):
			return _left()
	return INF


func during(delta: float) -> void:
	foe.attack_dir = foe.attack_dir.rotated(Vector3.UP, deg_to_rad(turning()[0]) * delta)
	foe.body.rotation.y = Shapes.yaw(foe.attack_dir)
	show_mark(1.0)
	_aim_rays()
	foe.game.each(_burn.bind(delta))


func _burn(delta: float) -> void:
	var who := foe.game.hero
	_wait[who] = float(_wait.get(who, 0.0)) - delta
	if _wait[who] > 0.0:
		return
	for dir in _dirs():
		var end: Vector3 = foe.position + dir * Arena.ray_length(foe.position, dir, spec["length"])
		var closest := Geometry3D.get_closest_point_to_segment(foe.game.hero.position, foe.position, end)
		if touches(closest, spec["width"]):
			if hurt(foe.position, "projectile") != "ignored":
				_wait[who] = spec.get("again", 0.6)
			return
