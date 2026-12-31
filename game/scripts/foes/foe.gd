class_name Foe
extends Enemy
## 데이터로 만드는 적의 공통 틀. 공격은 attacks/ 폴더의 파일(type 이름)이 맡는다.

var data: Dictionary = {}
var attacks: Array[FoeAttack] = []
var current: FoeAttack = null
## 이번 공격의 마무리가 이만큼 더 길어진다
var dazed: float = 0.0


## 사람 대신 겨눌 자리. 없으면 INF
var aim_point: Vector3 = Vector3.INF


func setup(owner_game: Game, new_data: Dictionary) -> void:
	data = new_data
	super.setup(owner_game, new_data)


func build() -> void:
	tags.assign(data.get("tags", []))
	ranged = data.get("ranged", false)
	immovable = data.get("immovable", false)
	var color: Color = data.get("color", Color.GRAY)
	var tall: float = data.get("height", maxf(radius * 2.0, 0.9))
	if data.get("shape", "") == "none":
		_build_attacks()
		return
	match data.get("shape", "capsule"):
		"box":
			body.add_child(paint(Shapes.box(Vector3(radius * 1.7, tall, radius * 1.7), color, Vector3(0, tall * 0.5, 0))))
		"sphere":
			body.add_child(paint(Shapes.sphere(radius, color, Vector3(0, tall * 0.5 + 0.3, 0))))
		"cylinder":
			body.add_child(paint(Shapes.cylinder(radius, tall, color, Vector3(0, tall * 0.5, 0))))
		_:
			tall = maxf(tall, radius * 2.0 + 0.3)
			body.add_child(paint(Shapes.capsule(radius, tall, color, Vector3(0, tall * 0.5, 0))))
	# 앞을 알 수 있게
	body.add_child(Shapes.box(Vector3(radius * 0.5, 0.15, radius * 0.5), Color(1, 0.95, 0.8), Vector3(0, tall * 0.7, radius)))
	_build_parts()
	if data.get("halo", false):
		var ring := Shapes.sector(radius + 0.4, 360.0, Color(1.0, 0.85, 0.3, 0.8), radius + 0.25)
		ring.position.y = 0.04
		add_child(ring)
	_build_attacks()


func _build_attacks() -> void:
	for spec: Dictionary in data.get("attacks", []):
		attacks.append(FoeAttack.make(self, spec))


## 실루엣을 만드는 덧도형. s: box(size), cylinder(size.x 반지름, y 높이, z 윗반지름), sphere(size.x), ring(size.x)
func _build_parts() -> void:
	var holder := Node3D.new()
	holder.scale = Vector3.ONE * float(data.get("scale", 1.0))
	body.add_child(holder)
	for part: Dictionary in data.get("parts", []):
		var size: Vector3 = part["size"]
		var node: MeshInstance3D
		match part["s"]:
			"box":
				node = Shapes.box(size, part["c"])
			"cylinder":
				node = Shapes.cylinder(size.x, size.y, part["c"])
				if size.z > 0.0:
					(node.mesh as CylinderMesh).top_radius = size.z
			"sphere":
				node = Shapes.sphere(size.x, part["c"])
			_:
				node = Shapes.sector(size.x, 360.0, part["c"], size.x * 0.8)
		node.position = part["at"]
		node.rotation_degrees = part.get("rot", Vector3.ZERO)
		holder.add_child(paint(node))


func bar_height() -> float:
	var sheet := DotActor.sheet_of(self)
	if sheet != "":
		# 그림은 카메라를 보고 서 있으므로 45도로 내려다본 만큼 높이를 늘려 잰다
		return float(DotSheets.ALL[sheet]["top"]) * 1.414 + 0.3
	return data.get("height", maxf(radius * 2.0, 0.9)) + 0.6


func usable() -> Array[FoeAttack]:
	return attacks.filter(func(a: FoeAttack) -> bool: return a.usable())


func wants_attack() -> bool:
	return attack == Attack.NONE and cooldown <= 0.0 and stun <= 0.0 and stagger <= 0.0 and not usable().is_empty()


func begin_attack() -> void:
	var pool := usable()
	if not pool.is_empty():
		if self is Boss:
			# 보스는 아직 보여 주지 않은 공격부터 쓴다
			var fresh := pool.filter(func(a: FoeAttack) -> bool: return not a.has_meta("used"))
			if not fresh.is_empty():
				pool = fresh
		var picked: FoeAttack = pool[game.fight_rng.randi_range(0, pool.size() - 1)]
		picked.set_meta("used", true)
		start_attack(picked)


func start_attack(which: FoeAttack) -> void:
	super.begin_attack()
	current = which
	current._joined = 0
	current.begin()
	if current.purple():
		game.sfx.play("warn")


## 준비하던 것을 거둔다. 파도처럼 방에 따로 세운 예고는 적이 쓰러져도 저절로 사라지지 않는다
func _exit_tree() -> void:
	if current != null:
		current.stop()


func cancel_attack(interval: float) -> void:
	if attack != Attack.NONE and current != null:
		current.stop()
		current.ready_in = maxf(interval, current.spec.get("interval", 1.5))
	super.cancel_attack(interval)


func tick(delta: float) -> void:
	for item in attacks:
		item.ready_in = maxf(item.ready_in - delta * game.crowd("tempo"), 0.0)
	super.tick(delta)


func behave(delta: float) -> void:
	match attack:
		Attack.NONE:
			roam(delta)
		Attack.WINDUP:
			attack_time += delta
			current.lock(attack_time >= current.windup() - current.aim_lock())
			if attack_time < current.windup() - current.aim_lock():
				attack_dir = Shapes.flat_dir(position, game.hero.position if aim_point == Vector3.INF else aim_point, attack_dir)
				if statuses.has("hangover"):
					attack_dir = attack_dir.rotated(Vector3.UP, Status.sway(self))
				current.aim()
			body.rotation.y = Shapes.yaw(attack_dir)
			if attack_time >= current.windup() - Balance.EPS:
				attack = Attack.ACTIVE
				attack_time = 0.0
				current.fire()
				if Voxel.ready() and attack == Attack.ACTIVE:
					current.flare()
		Attack.ACTIVE:
			attack_time += delta
			current.during(delta)
			if attack == Attack.ACTIVE:
				current.join_in()
			# during에서 기절하거나 끊겼을 수 있다
			if attack == Attack.ACTIVE and attack_time >= current.active() - Balance.EPS:
				attack = Attack.RECOVER
				attack_time = -dazed
				dazed = 0.0
				current.stop()
		Attack.RECOVER:
			attack_time += delta
			if attack_time >= current.spec.get("recovery", 0.5) - Balance.EPS:
				current.ready_in = current.spec.get("interval", 1.5)
				# 화면 밖에서는 이어지는 공격도 시작하지 않는다
				if current.spec.has("then") and game.sees(position):
					start_attack(attacks[current.spec["then"]])
				else:
					attack = Attack.NONE
					cooldown = data.get("rest", 0.4)


## 공격하지 않을 때의 움직임. keep 거리를 지키고 가까우면 옆으로 돈다
func roam(delta: float) -> void:
	var lisha := game.hero
	var distance := Shapes.flat_distance(position, lisha.position)
	var to := Shapes.flat_dir(position, lisha.position, attack_dir)
	if data.has("turn"):
		var most := deg_to_rad(data["turn"]) * delta
		body.rotation.y += clampf(angle_difference(body.rotation.y, Shapes.yaw(to)), -most, most)
	else:
		body.rotation.y = Shapes.yaw(to)
	if speed <= 0.0:
		return
	var keep: float = data.get("keep", 1.5)
	var side := to.rotated(Vector3.UP, PI * 0.5)
	if distance > keep + 0.2:
		walk(path(to), delta)
	elif distance < keep - 0.6 and keep > 2.0:
		walk(-to, delta)
	else:
		walk(side * (1.0 if data.get("strafe", false) else 0.4), delta)


## 기둥에 정면으로 막히면 옆으로 돌아간다
func walk(dir: Vector3, delta: float) -> void:
	for pillar in Arena.pillars:
		var to := Vector3(pillar.x - position.x, 0, pillar.z - position.z)
		if to.length() - pillar.y - radius < 0.3 and dir.normalized().dot(to.normalized()) > 0.3:
			var around := Vector3(-to.z, 0, to.x).normalized()
			if around.dot(dir) < 0.0:
				around = -around
			dir = around * dir.length()
			break
	super.walk(dir, delta)


## front: 앞쪽 120°에서 받는 피해의 배율(1보다 작으면 정면이 단단하다). 효과, 고리, 폭발은 막지 못한다
func receive(hit: Combat.Hit) -> void:
	var opened: bool = data.get("open_recovery", false) and (attack == Attack.RECOVER or stun > 0.0)
	if data.has("front") and not opened and not hit.tags.has("effect") and hit.kind != "shock":
		if heading().angle_to(Shapes.flat_dir(position, hit.source, heading())) <= deg_to_rad(60.0):
			hit.amount *= data["front"]
	limit_hit(hit)
	super.receive(hit)


## 정면이 막은 뒤의 피해를 더 줄이거나 한도를 둔다
func limit_hit(_hit: Combat.Hit) -> void:
	pass


func react(hit: Combat.Hit) -> void:
	if data.get("steady", false) or data.get("mid_boss", false):
		return
	if hit.kind != "slash" or data.get("light", false):
		stagger = Balance.STAGGER
		cancel_attack(0.5)


## p에 선 사람이 옮겨 설 자리(자동 플레이가 읽는다)
func refuge(p: Vector3) -> Vector3:
	return current.refuge(p) if current != null and attack in [Attack.WINDUP, Attack.ACTIVE] else Vector3.INF


func lands_in() -> float:
	return INF if current == null or current.purple() else current.lands_in()


func update_telegraph() -> void:
	if current == null:
		return
	if attack == Attack.WINDUP:
		current.show_mark(clampf(attack_time / current.windup(), 0.05, 1.0))
		if current.purple():
			current.cue(current.windup() - attack_time <= current.cue_lead() * pace)
	elif attack != Attack.ACTIVE:
		current.stop()


## 곁에 다른 적을 부른다. aside를 주면 보는 방향의 좌우로 그만큼 떨어뜨린다
func call_in(kinds: Dictionary, aside: float = 0.0) -> Array[Enemy]:
	var out: Array[Enemy] = []
	Reinforce.call_out(game)
	for title: String in kinds:
		for i in int(kinds[title]):
			var side := Vector3(sin(TAU * out.size() / 5.0), 0, cos(TAU * out.size() / 5.0)) * (radius + 2.0)
			if aside > 0.0:
				side = attack_dir.rotated(Vector3.UP, PI * (0.42 if out.size() % 2 == 0 else -0.42)) * aside
			var foe := game.spawn_enemy(title, Shapes.clamp_room(position + side, 0.8))
			foe.caller = self
			foe.cooldown = 1.0
			SpawnMark.arrive(game, foe.position, false)
			out.append(foe)
	return out
