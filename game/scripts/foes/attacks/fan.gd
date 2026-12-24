extends FoeAttack
## 앞쪽 부채꼴. range, angle(360이면 회전 베기)

var _struck: bool = false


func build() -> void:
	var reach: float = spec["range"] + Balance.LISHA_RADIUS
	add_mark(Shapes.sector(reach, spec["angle"], color(0.18)))
	add_mark(Shapes.sector(reach, spec["angle"], color(0.55))).position.y = 0.05


func place_marks(progress: float) -> void:
	for mark in marks:
		mark.rotation.y = Shapes.yaw(foe.attack_dir)
	marks[1].scale = Vector3(progress, 1, progress)


func fire() -> void:
	_struck = false
	_strike()


func during(_delta: float) -> void:
	_strike()


func _strike() -> void:
	if _struck or not touches(foe.position, spec["range"]):
		return
	var to := Shapes.flat_dir(foe.position, foe.game.lisha.position, foe.attack_dir)
	if spec["angle"] < 360.0 and foe.attack_dir.angle_to(to) > deg_to_rad(spec["angle"] * 0.5):
		return
	_struck = hurt(foe.position) != "ignored"
