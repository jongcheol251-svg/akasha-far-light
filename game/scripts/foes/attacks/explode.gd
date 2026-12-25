extends "res://scripts/foes/attacks/fan.gd"
## 둘레를 터뜨리고 스스로 사라진다. range, angle(360)


func fire() -> void:
	super.fire()
	stop()
	foe.game.feedback.burst(foe.position, foe.radius * 2.0, color(1.0) if purple() else Color(1.0, 0.5, 0.14))
	foe.dead = true
	foe.visible = false
	foe.attack = Enemy.Attack.NONE


## 폭발이 따로 있으므로 베기는 그리지 않는다
func flare() -> void:
	pass
