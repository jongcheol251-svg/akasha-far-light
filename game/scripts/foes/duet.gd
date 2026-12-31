class_name Duet
extends RefCounted
## 용병 두 사람의 협공. 창잡이가 이끌고, 둘 다 손이 비면 다섯 가지를 섞어서 하나씩 한다.
## volley: 튕긴 망치를 짝이 쳐 낸다. leash: 한쪽이 묶고 한쪽이 돌진한다(돌진이 묶은 쪽을 치면 둘 다 넘어진다).
## cover: 한쪽이 탄을 뿌리고 한쪽이 앞을 막는다. pincer: 양쪽에서 엇갈려 돌진한다. toss: 도끼잡이가 창잡이를 던진다

const ALL: Array[String] = ["volley", "leash", "cover", "pincer", "toss"]
const NAMES := {"volley": "망치 주고받기", "leash": "사슬과 돌진", "cover": "방패와 탄막", "pincer": "엇갈린 돌진", "toss": "짝 던지기"}
const FIRST := 3.5
const REST := 3.0
const FURY := 1.8
const MOST := 14.0

var lead: PackMate
var now: String = ""
var step: int = 0
var clock: float = 0.0
var rest: float = FIRST
var last: String = ""
## 지금까지 보여 준 것
var shown: Dictionary = {}
var _bag: Array[String] = []
var _rushes: int = 0


func moves() -> Array[String]:
	return ALL


## 협공 하나가 이보다 길어지면 거둔다
func longest() -> float:
	return MOST


## 짝도 공격을 참고 기다려야 하는가
func waiting() -> bool:
	return now != "" or rest <= 0.0


func _mate() -> PackMate:
	return lead.partner()


func _fury() -> bool:
	return lead.furious or _mate().furious


func tick(delta: float) -> void:
	var mate := _mate()
	clock += delta
	if now == "":
		rest -= delta
		if rest > 0.0:
			return
		lead.cooldown = maxf(lead.cooldown, 0.15)
		if lead.idle() and mate.idle() and lead.targetable and mate.targetable and lead.game.sees(lead.position):
			_begin()
		return
	lead.cooldown = maxf(lead.cooldown, 0.15)
	if clock > longest():
		_end()
		return
	call("_" + now, mate)


func _begin() -> void:
	if _bag.is_empty():
		_bag = moves().duplicate()
		for i in range(_bag.size() - 1, 0, -1):
			var k := lead.game.fight_rng.randi_range(0, i)
			var keep := _bag[i]
			_bag[i] = _bag[k]
			_bag[k] = keep
		if _bag[-1] == last:
			_bag.reverse()
	now = _bag.pop_back()
	last = now
	shown[now] = true
	step = 0
	clock = 0.0


func _end() -> void:
	now = ""
	rest = FURY if _fury() else REST
	lead.cooldown = maxf(lead.cooldown, 0.5)
	lead.shield_left = 0.0
	if _mate() != null:
		_mate().cooldown = maxf(_mate().cooldown, 0.7)
		_mate().shield_left = 0.0


func _next() -> void:
	step += 1
	clock = 0.0


func _use(who: PackMate, id: String) -> void:
	who.post_left = 0.0
	who.start_attack(who.skill(id))


func _volley(mate: PackMate) -> void:
	match step:
		0:
			_use(mate, "volley")
			_next()
		1:
			if mate.attack in [Enemy.Attack.NONE, Enemy.Attack.RECOVER]:
				_end()


func _leash(mate: PackMate) -> void:
	var held: bool = lead.attack == Enemy.Attack.ACTIVE and lead.current != null and lead.current.spec.get("id", "") == "leash"
	var free := mate.attack in [Enemy.Attack.NONE, Enemy.Attack.RECOVER]
	match step:
		0:
			_use(lead, "leash")
			# 묶는 사이에 돌진할 거리를 벌린다
			mate.go(lead.position + Shapes.flat_dir(lead.position, mate.position, Vector3.BACK) * 7.5, 2.4)
			_rushes = 3 if _fury() else 2
			_next()
		1:
			if held:
				_next()
			elif lead.attack != Enemy.Attack.WINDUP:
				_end()
		2:
			if held and mate.attack == Enemy.Attack.ACTIVE and Shapes.flat_distance(mate.position, lead.position) < lead.radius + mate.radius + 0.15:
				# 서로 부딪히면 둘 다 넘어진다
				lead.current.call("snap", 2.2)
				mate.cancel_attack(1.5)
				mate.stun = maxf(mate.stun, 2.2)
				_end()
			elif not held and free:
				_end()
			elif held and mate.attack == Enemy.Attack.NONE and mate.stun <= 0.0 and _rushes > 0:
				_rushes -= 1
				_use(mate, "rush")


func _cover(mate: PackMate) -> void:
	match step:
		0:
			_use(lead, "barrage")
			mate.guard_mate(9.0)
			_next()
		1:
			if lead.attack in [Enemy.Attack.NONE, Enemy.Attack.RECOVER]:
				_end()


func _pincer(mate: PackMate) -> void:
	var free := lead.attack == Enemy.Attack.NONE and mate.attack == Enemy.Attack.NONE and mate.stun <= 0.0
	match step:
		0:
			_rushes = 2 if _fury() else 1
			_next()
		1:
			# 사람을 사이에 두고 갈라선다
			var hero := lead.game.hero.position
			var way := lead.game.fight_rng.randf() * TAU
			var out := Vector3(sin(way), 0, cos(way)) * 6.5
			if out.dot(lead.position - mate.position) < 0.0:
				out = -out
			lead.go(hero + out, 0.75)
			mate.go(hero - out, 0.75)
			_next()
		2:
			if lead.post_left <= 0.0 and mate.post_left <= 0.0 and free:
				_use(lead, "cross")
				_use(mate, "cross")
				_rushes -= 1
				_next()
		3:
			if free:
				if _rushes > 0:
					step = 1
				else:
					_end()


func _toss(mate: PackMate) -> void:
	match step:
		0:
			var out := Shapes.flat_dir(mate.position, lead.position, Vector3.BACK)
			lead.go(mate.position + out * (mate.radius + lead.radius + 0.3), 0.7)
			mate.go(mate.position, 0.7)
			_next()
		1:
			if lead.post_left <= 0.0:
				_use(lead, "toss")
				# 던지는 쪽은 힘을 모았다가 놓은 뒤에 따라 달려든다
				mate.go(mate.position, lead.current.windup() / lead.rush())
				_next()
		2:
			if lead.attack == Enemy.Attack.ACTIVE:
				lead.game.sfx.play("throw")
				lead.game.feedback.burst(mate.position + Vector3(0, 1.2, 0), 1.6, Color(1.0, 0.7, 0.4))
				_next()
			elif lead.attack != Enemy.Attack.WINDUP:
				_end()
		3:
			if mate.attack == Enemy.Attack.NONE and mate.post_left <= 0.0 and _fury():
				_use(mate, "rush")
			step = 4
		4:
			if lead.attack == Enemy.Attack.NONE and mate.attack == Enemy.Attack.NONE:
				_end()
