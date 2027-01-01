class_name FoxFire
extends Foe
## 여우 무녀의 결계를 받치는 여우불. 방 곳곳에 흩어져 제자리를 맴돈다. 공격은 하지 않는다.
## 체력이 다하면 쓰러지는 대신 결계로 날아가 부딪히고 사라진다

const FLIGHT := 26.0
## 맴도는 반지름과 빠르기
const NEAR := 0.9
const PACE := 1.3

## 맴도는 가운데와 지금 방향
var home: Vector3 = Vector3.ZERO
var turn: float = 0.0
var flung: bool = false
## 나타나기까지. 그동안은 보이지도 맞지도 않는다
var hidden: float = 0.0


func hide_for(seconds: float) -> void:
	hidden = seconds
	targetable = false
	visible = false


func tick(delta: float) -> void:
	var master := caller as Miko if is_instance_valid(caller) else null
	if master == null or master.dead or master.card.is_empty():
		_leave()
		return
	if hidden > 0.0:
		hidden -= delta
		if hidden <= 0.0:
			_come_out()
		return
	if not flung:
		super.tick(delta)
		return
	position = position.move_toward(Vector3(master.position.x, 0, master.position.z), FLIGHT * delta)
	if Shapes.flat_distance(position, master.position) <= 1.6:
		_leave()
		master.crack()


func _come_out() -> void:
	targetable = true
	visible = true
	game.feedback.puff(position, 1.2, Color(1.0, 0.7, 0.35))
	game.feedback.hoop(position, 1.4, Color(1.0, 0.7, 0.3))
	game.sfx.play("blaze")


func _leave() -> void:
	cancel_attack(9.0)
	dead = true
	visible = false
	game.feedback.puff(position, 1.0, Color(1.0, 0.7, 0.35))


func roam(delta: float) -> void:
	turn += PACE * delta
	position = position.move_toward(Shapes.clamp_room(home + Vector3(sin(turn), 0, cos(turn * 2.0) * 0.6) * NEAR, radius), 3.0 * delta)


func wants_attack() -> bool:
	return false


func receive(hit: Combat.Hit) -> void:
	if flung:
		hit.amount = 0.0
		return
	var last := hit.amount >= hp
	hit.amount = minf(hit.amount, maxf(hp - 1.0, 0.0))
	super.receive(hit)
	if last and not dead:
		flung = true
		targetable = false
		cancel_attack(9.0)
		game.sfx.play("swish")
