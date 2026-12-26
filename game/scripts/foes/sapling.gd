extends Foe
## 파수목이 심은 묘목: data["life"]초 안에 베지 않으면 다 자라 부른 보스의 체력을 data["heal"]만큼 채우고 사라진다

var age: float = 0.0
var _ring: MeshInstance3D


func build() -> void:
	super.build()
	_ring = Shapes.sector(1.0, 360.0, Color(0.5, 1.0, 0.45, 0.75), 0.88)
	_ring.position.y = 0.05
	add_child(_ring)


func tick(delta: float) -> void:
	super.tick(delta)
	if dead or _ring == null:
		return
	age += delta
	var life: float = data["life"]
	# 고리가 몸까지 오므라들면 다 자란 것이다
	_ring.scale = Vector3.ONE * lerpf(2.6, radius, clampf(age / life, 0.0, 1.0))
	body.scale = Vector3.ONE * lerpf(0.75, 1.25, clampf(age / life, 0.0, 1.0))
	if age < life - Balance.EPS:
		return
	dead = true
	visible = false
	if is_instance_valid(caller) and not caller.dead:
		var gain := minf(caller.max_hp * float(data["heal"]), _lid() - caller.hp)
		caller.hp += maxf(gain, 0.0)
		game.feedback.heal(caller, 40.0)
		game.feedback.line(position, caller.position, Color(0.55, 1.0, 0.45))
		game.sfx.play("ring")


## 이미 지난 단계로는 되돌아가지 않는다
func _lid() -> float:
	var boss := caller as Boss
	if boss == null or boss.next_phase == 0:
		return caller.max_hp
	return caller.max_hp * float(boss._phases()[boss.next_phase - 1]["at"])
