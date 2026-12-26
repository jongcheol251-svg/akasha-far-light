class_name Robot
extends Enemy
## 감염 정비 로봇: 앞 90° 내려치기

var _outline: MeshInstance3D
var _fill: MeshInstance3D
var _struck: Array[Hero] = []


func build() -> void:
	kind = "robot"
	body.add_child(paint(Shapes.box(Vector3(0.85, 1.0, 0.85), Color(0.55, 0.57, 0.6), Vector3(0, 0.5, 0))))
	body.add_child(paint(Shapes.box(Vector3(0.5, 0.15, 0.2), Color(1.0, 0.4, 0.2), Vector3(0, 0.8, 0.45))))
	var reach: float = Balance.ROBOT["range"] + Balance.LISHA_RADIUS
	_outline = Warn.area(reach, Balance.ROBOT["angle"], Color(1, 0.1, 0.1), false)
	_fill = Warn.area(reach, Balance.ROBOT["angle"], Color(1, 0.1, 0.1), true)
	add_child(_outline)
	add_child(_fill)
	update_telegraph()


func wants_attack() -> bool:
	return attack == Attack.NONE and cooldown <= 0.0 and stun <= 0.0 and stagger <= 0.0 \
		and Shapes.flat_distance(position, game.hero.position) <= Balance.ROBOT["start"] + Balance.EPS


func behave(delta: float) -> void:
	var lisha := game.hero
	match attack:
		Attack.NONE:
			var distance := Shapes.flat_distance(position, lisha.position)
			var to := Shapes.flat_dir(position, lisha.position, attack_dir)
			body.rotation.y = Shapes.yaw(to)
			if game.turns.melee_full():
				# 차례가 없으면 거리 3에서 맴돈다
				var keep: float = Balance.ROBOT["wait_distance"]
				var side := to.rotated(Vector3.UP, PI * 0.5)
				var dir := side * 0.5
				if distance > keep + 0.2:
					dir = path(to)
				elif distance < keep - 0.2:
					dir = -to
				walk(dir, delta)
			elif distance > Balance.ROBOT["start"] - 0.1:
				walk(path(to), delta)
		Attack.WINDUP:
			attack_time += delta
			if attack_time < Balance.ROBOT["windup"] - Balance.AIM_LOCK * rush():
				attack_dir = Shapes.flat_dir(position, lisha.position, attack_dir)
				body.rotation.y = Shapes.yaw(attack_dir)
			if attack_time >= Balance.ROBOT["windup"] - Balance.EPS:
				attack = Attack.ACTIVE
				attack_time = 0.0
				_struck.clear()
				if Voxel.ready():
					game.feedback.slash(position, attack_dir, 1, Balance.ROBOT["range"] + Balance.LISHA_RADIUS, Balance.ROBOT["angle"], Color(1.0, 0.25, 0.12))
				game.each(_strike)
		Attack.ACTIVE:
			attack_time += delta
			if attack_time >= Balance.ROBOT["active"] - Balance.EPS:
				attack = Attack.RECOVER
				attack_time = 0.0
			else:
				game.each(_strike)
		Attack.RECOVER:
			attack_time += delta
			if attack_time >= Balance.ROBOT["recovery"] - Balance.EPS:
				attack = Attack.NONE
				cooldown = Balance.ROBOT["interval"]


func _strike() -> void:
	var lisha := game.hero
	if _struck.has(lisha):
		return
	var distance := Shapes.flat_distance(position, lisha.position)
	if distance > Balance.ROBOT["range"] + lisha.radius:
		return
	if attack_dir.angle_to(Shapes.flat_dir(position, lisha.position, attack_dir)) > deg_to_rad(Balance.ROBOT["angle"] * 0.5):
		return
	var tags_list: Array[String] = ["melee"]
	if game.combat.apply(lisha, Balance.ROBOT["damage"], "hurt", position, self, tags_list) != "ignored":
		_struck.append(lisha)


func lands_in() -> float:
	var lisha := game.hero
	if attack != Attack.WINDUP or Shapes.flat_distance(position, lisha.position) > Balance.ROBOT["range"] + lisha.radius \
			or attack_dir.angle_to(Shapes.flat_dir(position, lisha.position, attack_dir)) > deg_to_rad(Balance.ROBOT["angle"] * 0.5):
		return INF
	return Balance.ROBOT["windup"] - attack_time


func react(hit: Combat.Hit) -> void:
	if hit.kind != "slash":
		stagger = Balance.STAGGER
		cancel_attack(Balance.ROBOT["interval"])


func update_telegraph() -> void:
	var shown := not dead and is_attacking()
	_outline.visible = shown
	_fill.visible = shown
	if shown:
		Warn.lock(_outline, attack == Attack.WINDUP and attack_time >= float(Balance.ROBOT["windup"]) - Balance.AIM_LOCK * rush())
		var progress := 1.0
		if attack == Attack.WINDUP:
			progress = clampf(attack_time / Balance.ROBOT["windup"], 0.05, 1.0)
		_outline.rotation.y = Shapes.yaw(attack_dir)
		_fill.rotation.y = Shapes.yaw(attack_dir)
		_fill.scale = Vector3(progress, 1, progress)
