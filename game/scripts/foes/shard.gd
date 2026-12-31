class_name Shard
extends Boss
## 빛의 근원에서 갈라져 나온 한 갈래. 셋이 함께 싸우지만 방을 넓게 덮는 공격(자료의 big)은 한 번에 하나만 하고,
## 남은 수가 많을수록 쉬엄쉬엄 공격한다. 하나씩 쓰러질 때마다 남은 쪽이 빨라진다.
## 체력이 GATE에 이르면 그 큰 공격을 반드시 한 번 보여 준다. 보여 줄 때까지는 피해를 적게 받고 쓰러지지 않는다(자료의 sign: [이름, 설명])

const DRAG := 0.27
const HASTE := 1.09
const GATE := 0.5

## 큰 공격을 보여 줄 차례인가
var due: bool = false
var shown: int = 0
var _passed: bool = false
var _shell: MeshInstance3D


func _big() -> FoeAttack:
	for item in attacks:
		if item.spec.get("big", false):
			return item
	return null


func music_stage() -> int:
	return 2


func _mates() -> Array[Enemy]:
	return game.enemies.filter(func(e: Enemy) -> bool: return e != self and e is Shard and not e.dead)


func usable() -> Array[FoeAttack]:
	var out := super()
	if due and not _mates().any(_sweeping) and game.rings.is_empty():
		return [_big()]
	if due or _mates().any(_sweeping) or not game.rings.is_empty():
		return out.filter(func(a: FoeAttack) -> bool: return not a.spec.get("big", false))
	return out


## 넓은 공격을 하고 있는가
static func _sweeping(who: Enemy) -> bool:
	return who.attack in [Attack.WINDUP, Attack.ACTIVE] and (who as Shard).current.spec.get("big", false)


func begin_attack() -> void:
	super()
	if due and current == _big():
		HazardCry.shout(game, "%s!" % data["sign"][0], Color(1.0, 0.8, 0.4), data["sign"][1])


## 큰 공격을 준비하는 동안에는 맞아도 멈칫하지 않는다. 여럿이 쉬지 않고 때리면 공격을 시작하지 못한 채 버티기만 하기 때문이다
func tick(delta: float) -> void:
	if due:
		hitstop = 0.0
	super(delta)


func limit_hit(hit: Combat.Hit) -> void:
	if due:
		hit.amount *= MidBoss.BRACED
	var least := max_hp * GATE if not _passed else (1.0 if due else 0.0)
	if least > 0.0:
		hit.amount = minf(hit.amount, maxf(hp - least, 0.0))


func behave(delta: float) -> void:
	if attack == Attack.NONE and cooldown > 0.0:
		cooldown += delta * DRAG * _mates().size()
	super.behave(delta)
	if due and attack == Attack.ACTIVE and current == _big():
		due = false
		shown += 1
		_brace(false)


func receive(hit: Combat.Hit) -> void:
	super.receive(hit)
	if not dead and not _passed and hp <= max_hp * GATE + 0.01:
		_passed = true
		due = true
		if not _sweeping(self):
			cancel_attack(0.0)
			cooldown = 0.0
		stun = 0.0
		game.sfx.play("shock")
		game.feedback.plainly(game.feedback.shockwave.bind(position, 3.0, Color(1.0, 0.85, 0.45)))
		_brace(true)
	if dead:
		for mate in _mates():
			mate.pace *= HASTE


## 큰 공격을 준비하는 동안 몸을 두르는 빛
func _brace(on: bool) -> void:
	if not Look.can_draw():
		return
	if _shell == null:
		_shell = Shapes.sphere(1.0, Color(1.0, 0.86, 0.45, 0.26), Vector3(0, 1.3, 0))
		(_shell.mesh as SphereMesh).radius = radius + 0.9
		(_shell.mesh as SphereMesh).height = (radius + 0.9) * 2.0
		_shell.material_override = Shapes.material(Color(1.0, 0.86, 0.45, 0.26), true)
		_shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_shell)
	_shell.visible = on
