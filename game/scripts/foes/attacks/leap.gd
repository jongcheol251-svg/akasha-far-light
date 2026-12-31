extends FoeAttack
## 표시한 원으로 뛰어들어 내려앉을 때 때린다. radius

var _from: Vector3 = Vector3.ZERO
var _to: Vector3 = Vector3.ZERO
var _landed: bool = false


func build() -> void:
	add_area(spec["radius"], 360.0)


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
			var fight := foe.game
			fight.feedback.area(foe.position, spec["radius"], color(1.0))
			fight.feedback.shockwave(foe.position, float(spec["radius"]) * 1.15, color(1.0).lightened(0.2))
			fight.feedback.puff(foe.position, float(spec["radius"]) * 0.8, Color(0.85, 0.82, 0.8))
			Plume.scatter(fight, foe.position + Vector3(0, 0.2, 0), 36, float(spec["radius"]) * 0.5, color(1.0).lightened(0.2), float(spec["radius"]) * 4.0, 0.22)
			fight.feedback.shake(0.26, 0.24)
			fight.sfx.play("shock")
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
