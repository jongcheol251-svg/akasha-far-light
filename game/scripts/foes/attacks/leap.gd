extends FoeAttack
## 표시한 원으로 뛰어들어 내려앉을 때 때린다. radius

var _from: Vector3 = Vector3.ZERO
var _to: Vector3 = Vector3.ZERO
var _landed: bool = false


func build() -> void:
	add_mark(Shapes.sector(spec["radius"], 360.0, color(0.18)))
	add_mark(Shapes.sector(spec["radius"], 360.0, color(0.55))).position.y = 0.05


func begin() -> void:
	aim()


func aim() -> void:
	_to = Shapes.clamp_room(foe.game.hero.position, foe.radius)


func place_marks(progress: float) -> void:
	for mark in marks:
		mark.position = Vector3(_to.x - foe.position.x, mark.position.y, _to.z - foe.position.z)
	marks[1].scale = Vector3(progress, 1, progress)


## 내려앉는 순간이 닿는 때이므로 뛰는 시간을 뺀다
func cue_lead() -> float:
	return maxf(PURPLE_CUE - float(spec["active"]), 0.0)


func fire() -> void:
	_landed = false
	_from = foe.position


func during(_delta: float) -> void:
	var progress := clampf(foe.attack_time / spec["active"], 0.0, 1.0)
	foe.position = _from.lerp(_to, progress)
	foe.body.position.y = sin(progress * PI) * 1.5
	place_marks(1.0)
	if purple() and foe.attack == Enemy.Attack.ACTIVE:
		cue(float(spec["active"]) - foe.attack_time <= PURPLE_CUE)
	if progress >= 1.0 - Balance.EPS:
		foe.body.position.y = 0.0
		if Voxel.ready() and not _landed:
			_landed = true
			foe.game.feedback.area(foe.position, spec["radius"], color(1.0))
		foe.game.each(_land)


func lands_in() -> float:
	if not touches(_to, spec["radius"]):
		return INF
	return _left() + float(spec["active"]) - (foe.attack_time if foe.attack == Enemy.Attack.ACTIVE else 0.0)


func stop() -> void:
	super.stop()
	foe.body.position.y = 0.0


func _land() -> void:
	if touches(foe.position, spec["radius"]):
		hurt(foe.position)
