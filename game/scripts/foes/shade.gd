extends Foe
## 분신. life 뒤에 저절로 사라지고, 부른 진짜가 다치면 바로 사라진다

var age: float = 0.0
## 진짜의 체력. 이보다 줄면 진짜가 맞은 것이다
var _whole: float = 0.0


func tick(delta: float) -> void:
	super.tick(delta)
	if dead:
		return
	age += delta
	var real := caller if is_instance_valid(caller) else null
	if real == null or real.dead or age >= float(data["life"]) or real.hp < _whole - 0.5:
		cancel_attack(9.0)
		dead = true
		visible = false
		game.feedback.puff(position, 1.4, Color(1.0, 0.95, 0.8))
		return
	_whole = real.hp
