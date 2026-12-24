extends FoeAttack
## 광선. length, width(반폭), sweep(active 동안 초당 도), arms(갈래 수), again(같은 광선에 다시 맞는 간격)

var _wait: float = 0.0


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
	_wait = 0.0
	show_mark(1.0)


func during(delta: float) -> void:
	_wait -= delta
	foe.attack_dir = foe.attack_dir.rotated(Vector3.UP, deg_to_rad(spec.get("sweep", 0.0)) * delta)
	foe.body.rotation.y = Shapes.yaw(foe.attack_dir)
	show_mark(1.0)
	if _wait > 0.0:
		return
	for dir in _dirs():
		var end: Vector3 = foe.position + dir * Arena.ray_length(foe.position, dir, spec["length"])
		var closest := Geometry3D.get_closest_point_to_segment(foe.game.lisha.position, foe.position, end)
		if touches(closest, spec["width"]):
			if hurt(foe.position, "projectile") != "ignored":
				_wait = spec.get("again", 0.6)
			return
