class_name Enemy
extends Actor
## 적 공통. 종류별 동작은 robot.gd, drone.gd, pod.gd

enum Attack { NONE, WINDUP, ACTIVE, RECOVER }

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
	attack_dir = Shapes.flat_dir(position, game.lisha.position, attack_dir)


func cancel_attack(interval: float) -> void:
	if attack != Attack.NONE:
		attack = Attack.NONE
		cooldown = interval
		update_telegraph()


func update_telegraph() -> void:
	pass


func tick(delta: float) -> void:
	tick_flash(delta)
	if dead or consume_hitstop(delta):
		return
	tick_knock(delta)
	taunt = maxf(taunt - delta, 0.0)
	if stun > Balance.EPS:
		stun -= delta
		return
	if stagger > Balance.EPS:
		stagger -= delta
		return
	if attack == Attack.NONE:
		cooldown = maxf(cooldown - delta, 0.0)
		waited += delta
	behave(delta)
	update_telegraph()


func behave(_delta: float) -> void:
	pass


func receive(hit: Combat.Hit) -> void:
	hp -= hit.amount
	if hp <= Balance.EPS:
		hp = 0.0
		dead = true
		visible = false
		attack = Attack.NONE
		return
	react(hit)


func react(_hit: Combat.Hit) -> void:
	pass


func walk(dir: Vector3, delta: float) -> void:
	position = Shapes.clamp_room(position + dir * speed * delta, radius)
