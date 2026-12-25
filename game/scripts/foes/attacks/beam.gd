extends FoeAttack
## 광선. length, width(반폭), sweep(active 동안 초당 도), arms(갈래 수), again(같은 광선에 다시 맞는 간격)

## 모험가 → 다시 맞을 때까지 남은 시간
var _wait: Dictionary = {}
## 2.5D: 바닥의 띠 위로 지나는 입체 광선
var _rays: Array[Voxel] = []


func build() -> void:
	for i in int(spec.get("arms", 1)):
		add_strip(spec["width"] * 2.0, 0.45)


func _dirs() -> Array[Vector3]:
	var out: Array[Vector3] = []
	for i in marks.size():
		out.append(foe.attack_dir.rotated(Vector3.UP, TAU * i / marks.size()))
	return out


func place_marks(progress: float) -> void:
	var dirs := _dirs()
	for i in marks.size():
		place_strip(marks[i], dirs[i], Arena.ray_length(foe.position, dirs[i], spec["length"]))
		marks[i].scale.x = 0.25 if progress < 1.0 else 1.0


func fire() -> void:
	_wait.clear()
	show_mark(1.0)


func flare() -> void:
	if _rays.is_empty():
		for i in marks.size():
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
	for ray in _rays:
		ray.visible = false


func lands_in() -> float:
	for dir in _dirs():
		var end: Vector3 = foe.position + dir * Arena.ray_length(foe.position, dir, spec["length"])
		if touches(Geometry3D.get_closest_point_to_segment(foe.game.hero.position, foe.position, end), spec["width"]):
			return _left()
	return INF


func during(delta: float) -> void:
	foe.attack_dir = foe.attack_dir.rotated(Vector3.UP, deg_to_rad(spec.get("sweep", 0.0)) * delta)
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
