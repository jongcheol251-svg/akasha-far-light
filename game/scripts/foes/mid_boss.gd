class_name MidBoss
extends Foe
## 중간 보스. 체력이 GATES에 이르면 이름 있는 큰 공격을 반드시 한 번 쓴다. 아무리 큰 피해를 한 번에 받아도 그 순간을 건너뛰지 않고,
## 큰 공격을 준비하는 동안에는 피해를 적게 받는다. 자료는 data/mids.gd

const GATES: Array[float] = [0.66, 0.33]
## 큰 공격을 준비하는 동안 받는 피해의 비율
const BRACED := 0.3
const FURY := 1.12

var gate: int = 0
## 써야 하는 큰 공격의 차례. 없으면 -1
var due: int = -1
## 지금까지 보여 준 큰 공격의 수(시험과 기록용)
var shown: int = 0
var _husk: MeshInstance3D


func build() -> void:
	super()
	for head: int in data["heads"]:
		attacks[head].enabled = false


## 큰 공격을 준비하는 동안에는 맞아도 멈칫하지 않는다. 여럿이 쉬지 않고 때리면 공격을 시작하지 못한 채 버티기만 하기 때문이다
func tick(delta: float) -> void:
	if due >= 0:
		hitstop = 0.0
	super(delta)


func limit_hit(hit: Combat.Hit) -> void:
	if due >= 0:
		hit.amount *= BRACED
	var least := max_hp * GATES[gate] if gate < GATES.size() else (1.0 if due >= 0 else 0.0)
	if least > 0.0:
		hit.amount = minf(hit.amount, maxf(hp - least, 0.0))


func receive(hit: Combat.Hit) -> void:
	super.receive(hit)
	if not dead and due < 0 and gate < GATES.size() and hp <= max_hp * GATES[gate] + 0.01:
		due = gate
		gate += 1
		cancel_attack(0.0)
		cooldown = 0.0
		stun = 0.0
		stagger = 0.0
		if gate == GATES.size():
			pace *= FURY
		game.sfx.play("shock")
		game.feedback.plainly(game.feedback.shockwave.bind(position, 3.0))
		_wrap(true)


func wants_attack() -> bool:
	if due >= 0:
		return attack == Attack.NONE and stun <= 0.0
	return super()


func begin_attack() -> void:
	if due < 0:
		super()
		return
	var words: Array = data["signs"][due]
	HazardCry.shout(game, "%s!" % words[0], Color(1.0, 0.5, 0.3), words[1])
	start_attack(attacks[data["heads"][due]])


func behave(delta: float) -> void:
	super.behave(delta)
	if due >= 0 and attack == Attack.ACTIVE:
		# 한 번 보여 준 큰 공격은 이제 여느 공격처럼 다시 나온다
		attacks[data["heads"][due]].enabled = true
		attacks[data["heads"][due]].ready_in = 0.0
		due = -1
		shown += 1
		_wrap(false)


## 큰 공격을 준비하는 동안 몸을 두르는 빛
func _wrap(on: bool) -> void:
	if not Look.can_draw():
		return
	if _husk == null:
		_husk = Shapes.sphere(1.0, Color(1.0, 0.55, 0.3, 0.3), Vector3(0, 0.9, 0))
		(_husk.mesh as SphereMesh).radius = radius + 0.7
		(_husk.mesh as SphereMesh).height = (radius + 0.7) * 2.0
		_husk.material_override = Shapes.material(Color(1.0, 0.55, 0.3, 0.3), true)
		_husk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_husk)
	_husk.visible = on
