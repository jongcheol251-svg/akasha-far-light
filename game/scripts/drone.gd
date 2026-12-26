class_name Drone
extends Enemy
## 감염 경비 드론: 거리를 유지하며 직선탄

var _aim: Node3D
var _fill: MeshInstance3D
var _line: MeshInstance3D


func build() -> void:
	kind = "drone"
	ranged = true
	body.add_child(paint(Shapes.sphere(Balance.DRONE["radius"], Color(1.0, 0.85, 0.1), Vector3(0, 1.0, 0))))
	body.add_child(paint(Shapes.box(Vector3(0.15, 0.15, 0.3), Color(0.2, 0.2, 0.2), Vector3(0, 1.0, 0.42))))
	_aim = Node3D.new()
	var length: float = Balance.DRONE["range"]
	var wide := float(Balance.DRONE["shot_radius"]) * 2.0
	_line = Warn.strip(wide, Color(1, 0.1, 0.1), false)
	_line.position = Vector3(0, 0.05, length * 0.5)
	_line.scale.z = length
	_aim.add_child(_line)
	_fill = Warn.strip(wide, Color(1, 0.1, 0.1), true)
	_aim.add_child(_fill)
	add_child(_aim)
	update_telegraph()


func bar_height() -> float:
	return 1.8


func wants_attack() -> bool:
	return attack == Attack.NONE and cooldown <= 0.0 and stun <= 0.0 and stagger <= 0.0 \
		and Shapes.flat_distance(position, game.hero.position) <= Balance.DRONE["range"]


func behave(delta: float) -> void:
	var lisha := game.hero
	match attack:
		Attack.NONE:
			var keep: float = Balance.DRONE["taunt_keep"] if taunt > 0.0 else Balance.DRONE["keep"]
			var distance := Shapes.flat_distance(position, lisha.position)
			var to := Shapes.flat_dir(position, lisha.position, attack_dir)
			body.rotation.y = Shapes.yaw(to)
			if distance > keep + 0.3:
				walk(path(to), delta)
			elif distance < keep - 0.3 and taunt <= 0.0:
				walk(-to, delta)
		Attack.WINDUP:
			attack_time += delta
			if attack_time < Balance.DRONE["windup"] - Balance.AIM_LOCK * rush():
				attack_dir = Shapes.flat_dir(position, lisha.position, attack_dir)
				body.rotation.y = Shapes.yaw(attack_dir)
			if attack_time >= Balance.DRONE["windup"] - Balance.EPS:
				game.fire(self, attack_dir)
				attack = Attack.RECOVER
				attack_time = 0.0
		Attack.RECOVER:
			attack_time += delta
			if attack_time >= Balance.DRONE["recovery"] - Balance.EPS:
				attack = Attack.NONE
				cooldown = Balance.DRONE["interval"]


func react(_hit: Combat.Hit) -> void:
	stagger = Balance.STAGGER
	cancel_attack(Balance.DRONE["interval"])


func update_telegraph() -> void:
	_aim.visible = not dead and attack == Attack.WINDUP
	_aim.rotation.y = Shapes.yaw(attack_dir)
	Warn.lock(_line, attack == Attack.WINDUP and attack_time >= float(Balance.DRONE["windup"]) - Balance.AIM_LOCK * rush())
	# 띠가 끝까지 차오르면 쏜다
	var reach: float = float(Balance.DRONE["range"]) * clampf(attack_time / float(Balance.DRONE["windup"]), 0.02, 1.0)
	_fill.scale.z = reach
	_fill.position = Vector3(0, 0.07, reach * 0.5)
