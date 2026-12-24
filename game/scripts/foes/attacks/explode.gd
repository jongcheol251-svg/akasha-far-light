extends "res://scripts/foes/attacks/fan.gd"
## 둘레를 터뜨리고 스스로 사라진다. range, angle(360)


func fire() -> void:
	super.fire()
	stop()
	foe.game.feedback.burst(foe.position, foe.radius * 2.0)
	foe.dead = true
	foe.visible = false
	foe.attack = Enemy.Attack.NONE
