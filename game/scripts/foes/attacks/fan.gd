extends FoeAttack
## 앞쪽 부채꼴. range, angle(360이면 회전 베기)

var _struck: bool = false
var _side: int = 1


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


func flare() -> void:
	foe.game.feedback.slash(foe.position, foe.attack_dir, 1 + _next_side(), spec["range"] + Balance.LISHA_RADIUS, spec["angle"], color(1.0))


## 이어지는 베기가 서로 다른 쪽으로 기울게
func _next_side() -> int:
	_side = 1 - _side
	return _side


func during(_delta: float) -> void:
	_strike()


func lands_in() -> float:
	var hero := foe.game.hero
	if _struck and foe.attack == Enemy.Attack.ACTIVE or not touches(foe.position, spec["range"]):
		return INF
	if spec["angle"] < 360.0 and foe.attack_dir.angle_to(Shapes.flat_dir(foe.position, hero.position, foe.attack_dir)) > deg_to_rad(spec["angle"] * 0.5):
		return INF
	return _left()


func _strike() -> void:
	if _struck or not touches(foe.position, spec["range"]):
		return
	var to := Shapes.flat_dir(foe.position, foe.game.hero.position, foe.attack_dir)
	if spec["angle"] < 360.0 and foe.attack_dir.angle_to(to) > deg_to_rad(spec["angle"] * 0.5):
		return
	_struck = hurt(foe.position) != "ignored"
