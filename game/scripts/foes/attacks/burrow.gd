extends "res://scripts/foes/attacks/vanish.gd"
## 바닥 밑으로 숨어 쫓아오다가, 멈춘 자리에서 솟아오르며 문다. chase(쫓는 시간의 비율), radius


func during(delta: float) -> void:
	var progress := clampf(foe.attack_time / float(spec["active"]), 0.0, 1.0)
	# 솟기 전에는 자리가 굳어 있다
	var chase := minf(spec.get("chase", 0.6), 1.0 - (Balance.AIM_LOCK + 0.1) * foe.rush() / float(spec["active"]))
	if progress < chase:
		# 걷는 것보다 조금 느리게 쫓으므로, 끝까지 움직이면 벗어난다
		var goal := Shapes.clamp_room(foe.game.hero.position, foe.radius)
		_to = Shapes.clamp_room(_to.move_toward(goal, float(spec.get("speed", 5.0)) * delta), foe.radius)
	super.during(delta)
	show_mark(clampf((progress - chase) / (1.0 - chase), 0.05, 1.0))
