extends "res://scripts/foes/attacks/leap.gd"
## 모습을 감췄다가 표시한 원에서 나타나며 때린다. 감춘 동안은 맞지 않는다. radius

var _hidden: bool = false


func fire() -> void:
	super.fire()
	_hidden = true
	foe.targetable = false
	foe.body.visible = false


func during(_delta: float) -> void:
	# 원이 차오르는 동안이 예고다
	var progress := clampf(foe.attack_time / spec["active"], 0.0, 1.0)
	show_mark(progress)
	if progress >= 1.0 - Balance.EPS:
		foe.position = _to
		_show_body()
		show_mark(1.0)
		if touches(foe.position, spec["radius"]):
			hurt(foe.position)


func stop() -> void:
	super.stop()
	_show_body()


## 자기가 감춘 때에만 되돌린다(단계 전환의 무적은 건드리지 않는다)
func _show_body() -> void:
	if _hidden:
		_hidden = false
		foe.targetable = true
		foe.body.visible = true
