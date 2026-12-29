extends FoeAttack
## 앞쪽 부채꼴. range, angle(360이면 회전 베기)

var _side: int = 1


func build() -> void:
	var reach: float = spec["range"] + Balance.LISHA_RADIUS
	add_area(reach, spec["angle"])


func place_marks(progress: float) -> void:
	for mark in marks:
		mark.rotation.y = Shapes.yaw(foe.attack_dir)
	marks[1].scale = Vector3(progress, 1, progress)


func fire() -> void:
	_met.clear()
	foe.game.each(_strike)


func flare() -> void:
	foe.game.feedback.slash(foe.position, foe.attack_dir, 1 + _next_side(), spec["range"] + Balance.LISHA_RADIUS, spec["angle"], color(1.0))
	if spec["angle"] >= 360.0:
		# 한 바퀴를 때리는 공격은 바닥까지 울린다
		foe.game.feedback.area(foe.position, spec["range"] + Balance.LISHA_RADIUS, color(1.0))
		Plume.scatter(foe.game, foe.position + Vector3(0, 0.2, 0), 40, float(spec["range"]) * 0.5, color(1.0).lightened(0.2), float(spec["range"]) * 3.2, 0.22)
		foe.game.feedback.shake(0.22, 0.2)
		foe.game.sfx.play("shock")


## 이어지는 베기가 서로 다른 쪽으로 기울게
func _next_side() -> int:
	_side = 1 - _side
	return _side


func during(_delta: float) -> void:
	foe.game.each(_strike)


func lands_in() -> float:
	var hero := foe.game.hero
	if met() and foe.attack == Enemy.Attack.ACTIVE or not touches(foe.position, spec["range"]):
		return INF
	if spec["angle"] < 360.0 and foe.attack_dir.angle_to(Shapes.flat_dir(foe.position, hero.position, foe.attack_dir)) > deg_to_rad(spec["angle"] * 0.5):
		return INF
	return _left()


func _strike() -> void:
	if met() or not touches(foe.position, spec["range"]):
		return
	var to := Shapes.flat_dir(foe.position, foe.game.hero.position, foe.attack_dir)
	if spec["angle"] < 360.0 and foe.attack_dir.angle_to(to) > deg_to_rad(spec["angle"] * 0.5):
		return
	hurt_once(foe.position)
