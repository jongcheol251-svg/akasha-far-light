extends FoeAttack
## 바닥에서 솟는 것이 줄지어 다가온다. count(한 줄의 수), gap(사이), step(다음 것이 솟기까지), radius, arms(줄 수), spread(줄이 벌어진 각도), plume(색)
## 막을 수 있지만 줄 사이로 비켜서는 편이 쉽다

const FUSE := 0.45


func build() -> void:
	for i in int(spec.get("arms", 1)):
		add_filling(float(spec["radius"]) * 2.0)


func _dirs() -> Array[Vector3]:
	var out: Array[Vector3] = []
	var arms := int(spec.get("arms", 1))
	for i in arms:
		out.append(foe.attack_dir.rotated(Vector3.UP, deg_to_rad(float(spec.get("spread", 40.0)) * (i - (arms - 1) * 0.5))))
	return out


func _length() -> float:
	return foe.radius + float(spec["gap"]) * int(spec["count"]) + float(spec["radius"])


func place_marks(progress: float) -> void:
	var dirs := _dirs()
	for i in dirs.size():
		place_filling(i, dirs[i], _length(), progress)


func fire() -> void:
	stop()
	for dir in _dirs():
		for i in int(spec["count"]):
			var at := foe.position + dir * (foe.radius + float(spec["gap"]) * (i + 0.6))
			if Shapes.flat_distance(Arena.clamp_walls(at, 0.0), at) > 0.1:
				break
			foe.game.add_zone(at, {"radius": spec["radius"], "damage": spec["damage"], "delay": FUSE + i * float(spec["step"]), "warn": FUSE, "lisha": true, "tags": ["melee", "march"],
				"color": color(1.0), "plume": spec.get("plume", Color(1.0, 0.8, 0.5, 0.8)), "bare": true, "from": foe.position, "attacker": foe})
	foe.game.sfx.play("shock")
