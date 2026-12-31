class_name FoxFire
extends Foe
## 여우 무녀의 결계를 받치는 여우불. 무녀의 주위를 돌며 이따금 불씨를 쏜다.
## 체력이 다하면 쓰러지는 대신 결계로 날아가 부딪히고 사라진다

const FLIGHT := 15.0
const NEAR := 4.6
const PACE := 0.55

## 무녀에게서 본 방향
var turn: float = 0.0
var flung: bool = false
## 결계 안에 숨어 있는 시간. 그동안은 보이지도 맞지도 않는다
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
		turn += PACE * delta
		position = Shapes.clamp_room(Vector3(master.position.x + sin(turn) * 1.8, 0, master.position.z + cos(turn) * 1.8), radius)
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
	var master := caller
	var far := NEAR + 1.2 * sin(turn * 2.0)
	position = position.move_toward(Shapes.clamp_room(Vector3(master.position.x + sin(turn) * far, 0, master.position.z + cos(turn) * far), radius), 6.0 * delta)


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
