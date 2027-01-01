class_name Enemy
extends Actor
## 적 공통. 종류별 동작은 robot.gd, drone.gd, pod.gd

enum Attack { NONE, WINDUP, ACTIVE, RECOVER }

const HURRY_FROM := 9.0
const HURRY := 1.5
const HYPE := 1.3

## 이 구역에서 몇 번째로 나타났는가. 함께할 때 같은 적을 가리키는 이름이다
var serial: int = 0
var game: Game
var kind: String = ""
var tags: Array[String] = ["machine"]
var hp: float = 1.0
var max_hp: float = 1.0
var speed: float = 0.0
var dead: bool = false
var targetable: bool = true
var immovable: bool = false
var ranged: bool = false
var stun: float = 0.0
var stagger: float = 0.0
var taunt: float = 0.0
var cooldown: float = 0.3
var waited: float = 0.0
var attack: Attack = Attack.NONE
var attack_time: float = 0.0
var attack_dir: Vector3 = Vector3.FORWARD
var body: Node3D
## 이 로봇을 부른 포드
var caller: Enemy = null
## 정예의 방어구. 남아 있으면 경직과 밀림이 없다
var armor: float = 0.0
var max_armor: float = 0.0
## 깨져도 기절하지 않는 얇은 보호막
var barrier: float = 0.0
## 떠올라 있어 사람이 밑으로 지나갈 수 있다(beats.gd의 aloft)
var hollow: bool = false
var elite: bool = false
## 정예의 특성(Affixes). 없으면 null
var affix: Affix = null
## 차례와 상관없이 스스로 공격하는 적(보스)
var is_boss: bool = false
## 행동 속도와 주는 피해의 배율
var pace: float = 1.0
var power: float = 1.0
## 북소리에 흥분한 시간. 그동안 모든 행동이 빠르다
var hype: float = 0.0
var _spur: MeshInstance3D
## 공격 예고가 흐르는 빠르기
var tell: float = 1.0
var _warned: bool = false
## 모험가가 붙인 표시(의혹, 외상, 가시 등): 이름 → {count, time, …}
var marks: Dictionary = {}
## 매운맛과 정령꼬임의 절정이 다시 일어날 수 있을 때까지 남은 시간(Status)
var peaks: Dictionary = {}
## 정령에게 붙들린 시간. 겉모습에만 쓴다
var frozen: float = 0.0
## 매혹된 시간(브린의 유물). 멈추는 것은 stun이 한다
var charm: float = 0.0
## 노리는 사람과, 다시 고를 틱. 고르는 일은 Game이 한다
var prey: Seat = null
var rethink: int = 0
var taunter: Seat = null
## 마지막으로 때린 사람
var striker: Seat = null
var _route: Dictionary = {}
var _route_left: int = 0


func setup(owner_game: Game, data: Dictionary) -> void:
	game = owner_game
	max_hp = data["hp"]
	hp = max_hp
	radius = data["radius"]
	speed = data.get("speed", 0.0)
	body = Node3D.new()
	add_child(body)
	build()


func build() -> void:
	pass


func solid() -> bool:
	return false


func bar_height() -> float:
	return 1.6


func is_attacking() -> bool:
	return attack == Attack.WINDUP or attack == Attack.ACTIVE


## 공격 차례를 받으면 시작할 수 있는 상태인가
func wants_attack() -> bool:
	return false


func begin_attack() -> void:
	attack = Attack.WINDUP
	attack_time = 0.0
	waited = 0.0
	attack_dir = Shapes.flat_dir(position, game.hero.position, attack_dir)


func cancel_attack(interval: float) -> void:
	if attack != Attack.NONE:
		attack = Attack.NONE
		cooldown = interval
		update_telegraph()


func update_telegraph() -> void:
	pass


func tick(delta: float) -> void:
	tick_flash(delta)
	var poise := game.crowd("poise")
	if dead or consume_hitstop(delta * poise):
		return
	tick_knock(delta)
	delta *= pace
	if hype > 0.0:
		hype -= delta
		delta *= HYPE
		_spur.visible = hype > 0.0
	if not statuses.is_empty():
		delta *= Status.factor(self, "pace")
	taunt = maxf(taunt - delta, 0.0)
	for id: String in peaks:
		peaks[id] = float(peaks[id]) - delta
	frozen = maxf(frozen - delta * poise, 0.0) if stun > 0.0 else 0.0
	charm = maxf(charm - delta * poise, 0.0) if stun > 0.0 else 0.0
	if stun > Balance.EPS:
		stun -= delta * poise
		# 소수점 오차가 남으면 기절이 끝나지 않은 것으로 여겨 다시는 공격하지 못한다
		if stun <= Balance.EPS:
			stun = 0.0
		return
	if stagger > Balance.EPS:
		stagger -= delta * poise
		if stagger <= Balance.EPS:
			stagger = 0.0
		return
	# 예고가 느려진 적(보든의 의혹)
	if attack == Attack.WINDUP:
		delta *= tell
	if attack == Attack.NONE:
		cooldown = maxf(cooldown - delta * game.crowd("tempo"), 0.0)
		waited += delta
	behave(delta)
	update_telegraph()
	_warn_parry()


## 지금 공격이 몇 초 뒤에 모험가에게 닿는가. 닿지 않으면 INF
func lands_in() -> float:
	return INF


## 막을 수 있는 공격이 곧 닿으면 저스트 가드의 때를 한 번 알린다
func _warn_parry() -> void:
	if attack == Attack.NONE or attack == Attack.RECOVER:
		_warned = false
		return
	if _warned:
		return
	var lead := game.hero.parry_lead()
	if lead <= 0.0:
		return
	var left := lands_in() / maxf(pace * (tell if attack == Attack.WINDUP else 1.0), 0.05)
	if left <= lead:
		_warned = true
		game.hero.parry_cue(left)


func behave(_delta: float) -> void:
	pass


## 북소리: 잠시 빨라진다. 발밑의 주황색 고리로 알 수 있다
func excite(time: float) -> void:
	hype = time
	if _spur == null:
		_spur = Shapes.sector(radius + 0.25, 360.0, Color(1.0, 0.6, 0.15, 0.85), radius + 0.05)
		_spur.position.y = 0.05
		add_child(_spur)
	_spur.visible = true


## 지금 행동이 빨라진 배율. 예고의 최소 시간은 여기에 맞춰 늘어난다
func rush() -> float:
	return pace * (HYPE if hype > 0.0 else 1.0)


## 정예로 만든다: 체력과 같은 양의 방어구
func make_elite() -> void:
	elite = true
	max_armor = max_hp
	armor = max_armor
	# 화면이 있으면 특성마다 다른 기운을 두른다(look/elite_aura.gd)
	if not Look.can_draw():
		add_child(Shapes.sector(radius + 0.35, 360.0, Color(1.0, 0.8, 0.2, 0.7), radius + 0.15))


func receive(hit: Combat.Hit) -> void:
	if barrier > 0.0:
		var soaked := minf(barrier, hit.amount)
		barrier -= soaked
		hit.amount -= soaked
	if armor > 0.0:
		armor -= hit.amount
		if armor <= Balance.EPS:
			# 넘친 피해는 버린다
			armor = 0.0
			stun = maxf(stun, 1.0)
			cancel_attack(1.0)
			game.sfx.play("break")
			game.event("armor_break", {"target": self, "pos": position})
		return
	hp -= hit.amount
	if hp <= Balance.EPS:
		hp = 0.0
		dead = true
		visible = false
		attack = Attack.NONE
		return
	if hit.kind != "effect" and hit.kind != "shot":
		react(hit)


func react(_hit: Combat.Hit) -> void:
	pass


func forget_route() -> void:
	_route.clear()


## 리샤에게 걸어가는 방향. 오목한 방에서는 모퉁이를 돌아간다. direct는 곧장 가는 방향
func path(direct: Vector3) -> Vector3:
	if Arena.floor == null:
		return direct
	_route_left -= 1
	if _route_left <= 0 or _route.is_empty():
		_route_left = RoomFloor.REROUTE
		_route = Arena.floor.route(position, game.hero.position, radius)
		_route["direct"] = _route["goal"] == game.hero.position
	return direct if _route["direct"] else Shapes.flat_dir(position, _route["goal"], direct)


func walk(dir: Vector3, delta: float) -> void:
	if statuses.has("hangover"):
		dir = dir.rotated(Vector3.UP, Status.sway(self) * 2.6)
	dir = game.terrain.steer(self, dir)
	var step := speed * delta
	# 넓은 방에서 멀리 떨어지면 서두른다
	if Arena.floor != null and Shapes.flat_distance(position, game.hero.position) > HURRY_FROM:
		step *= HURRY
	if not statuses.is_empty():
		step *= Status.factor(self, "speed")
	position = game.terrain.keep(position, Shapes.clamp_room(position + dir * step, radius))


## 몸이 향한 방향(등 뒤 판정)
func heading() -> Vector3:
	return Vector3(sin(body.rotation.y), 0, cos(body.rotation.y))
