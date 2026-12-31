class_name Leviathan
extends Boss
## 방 밖의 바다에 몸을 둔 거대한 해룡. 머리만 바닥 가장자리로 내밀어 공격하고, 몇 번 공격하면 잠수해 다른 쪽에서 솟는다.
## 내리찍은 뒤에는 바닥에 엎드려 있으므로 이때가 가장 때리기 좋다

const SINK := 0.5
const AWAY := 0.7
const RIPPLE := 0.9
const RISE := 0.45
const UNDER := SINK + AWAY + RIPPLE + RISE
const SEGMENTS := 11
const SIDES: Array[Vector3] = [Vector3.FORWARD, Vector3.BACK, Vector3.LEFT, Vector3.RIGHT]
const SCALE := Color(0.13, 0.46, 0.55)
## 때려도 소용없는 목과 몸통은 어둡게 가라앉힌다
const DULL := Color(0.07, 0.2, 0.27)
const HOT := Color(1.0, 0.86, 0.3)
const BELLY := Color(0.8, 0.84, 0.62)
const FIN := Color(0.98, 0.5, 0.32)

## 머리를 내민 자리와, 바다를 향하는 방향(동서남북 가운데 하나)
var anchor: Vector3 = Vector3.ZERO
var out: Vector3 = Vector3.FORWARD
## 물속에 남은 시간
var under: float = 0.0
## 잠수하기까지 남은 공격 수
var left: int = 2
var _moved: bool = false
var _lost: float = 0.0
var _links: Array[Node3D] = []
var _coils: Array[Node3D] = []
var _jaw: Node3D
var _ripple: MeshInstance3D
## 머리 밑의 금빛 고리: 여기가 때릴 수 있는 곳이다
var _aim: MeshInstance3D
var _clock: float = 0.0
var _placed: bool = false


func build() -> void:
	super.build()
	for child in body.get_children():
		body.remove_child(child)
		child.queue_free()
	_painted.clear()
	_model()
	_ripple = Shapes.sector(radius + 1.0, 360.0, Color(0.75, 0.95, 1.0, 0.7), radius + 0.5)
	_ripple.visible = false
	add_child(_ripple)
	_aim = Shapes.sector(radius + 0.3, 360.0, Color(HOT, 0.95), radius + 0.1)
	_aim.position.y = 0.07
	add_child(_aim)


# --- 자리 ---

## 동서남북 가운데 한 곳에서 솟는다. 몸이 늘 바다 쪽으로 곧게 뻗으므로 땅을 뚫고 나오지 않는다.
## 방금 있던 쪽은 빼고, 모험가와 가까운 쪽을 더 자주 고른다
func _pick() -> void:
	var from := game.hero.position
	var best: Array = []
	for dir: Vector3 in SIDES:
		var at := side_point(dir)
		var taken := game.enemies.any(func(e: Enemy) -> bool: return e != self and e is Leviathan and not e.dead and (e as Leviathan)._placed and Shapes.flat_distance((e as Leviathan).anchor, at) < 3.0)
		var score := (90.0 if taken else 0.0) + absf(Shapes.flat_distance(at, from) - 6.5) + (30.0 if _placed and Shapes.flat_distance(at, anchor) < 1.0 else 0.0) + game.fight_rng.randf() * 7.0
		best.append([score, at, dir])
	best.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	_settle(best[0][1])
	out = best[0][2]
	_crush()


## 방의 한가운데에서 그쪽으로 나아가다 바다에 닿는 곳
func side_point(dir: Vector3) -> Vector3:
	var at := Arena.clamp_walls(Vector3.ZERO, radius)
	for step in 80:
		var next := at + dir * 0.5
		if Shapes.flat_distance(Arena.clamp_walls(next, radius), next) > 0.2:
			break
		at = next
	at = Arena.clamp_walls(at + dir * 0.5, radius)
	return Vector3(at.x, 0, at.z)


func _settle(at: Vector3) -> void:
	_placed = true
	anchor = at
	out = Shapes.flat_dir(game.hero.position, at, Vector3.FORWARD)
	position = at


## 솟는 자리에 닿은 기둥은 부서진다
func _crush() -> void:
	for i in range(Arena.pillars.size() - 1, -1, -1):
		if Shapes.flat_distance(anchor, Vector3(Arena.pillars[i].x, 0, Arena.pillars[i].z)) < Arena.pillars[i].y + radius + 0.1:
			for n in Terrain.PILLAR_HITS:
				game.terrain.hit_pillar(i)


func dive() -> void:
	cancel_attack(0.0)
	under = UNDER
	_moved = false
	left = 2 + next_phase % 2
	game.sfx.play("dive")


func start_attack(which: FoeAttack) -> void:
	if not _placed:
		_settle(position)
	if not which.spec.get("chained", false):
		left -= 1
	super.start_attack(which)


func tick(delta: float) -> void:
	if not _placed:
		_pick()
		# 화면 한 장이 끝날 때로 미루면(call_deferred) 밀린 틱을 한꺼번에 계산하는 컴퓨터에서만 꼬리가 늦게 나와 판이 어긋난다
		_call_tails()
	super.tick(delta)
	targetable = shifting <= Balance.EPS and wards.is_empty() and (under <= 0.0 or under > UNDER - SINK * 0.5)


func behave(delta: float) -> void:
	_clock += delta
	_look()
	if under > 0.0:
		_swim(delta)
	elif attack == Attack.NONE and Shapes.flat_distance(position, anchor) > 0.2:
		position = position.move_toward(anchor, 16.0 * delta)
	else:
		_lost = 0.0 if game.sees(position) else _lost + delta
		if attack == Attack.NONE and shifting <= 0.0 and (left <= 0 and cooldown <= 0.0 or _lost > 1.2):
			_lost = 0.0
			dive()
		else:
			super.behave(delta)
	_aim.visible = exposed()
	_aim.scale = Vector3.ONE * (1.0 + 0.05 * sin(_clock * 5.0))
	if Look.can_draw():
		_pose()


## 바다에 있는 몸까지 보이게 물러나고, 머리 쪽으로 조금 기운다
func _look() -> void:
	var gap := anchor - game.me.hero.position
	gap.y = 0.0
	game.camera_rig.ask(1.28, (gap * 0.35).limit_length(4.6 if out.z > 0.5 else 3.2))


## 화면의 표시에 적는 말
func label() -> String:
	return "머리"


## 꼬리를 자료의 수(tails)만큼 채운다
func _call_tails() -> void:
	if dead or not is_inside_tree():
		return
	var have := game.enemies.filter(func(e: Enemy) -> bool: return e.kind == "leviathan_tail" and not e.dead).size()
	for i in range(have, int(data.get("tails", 0))):
		var tail := game.spawn_enemy("leviathan_tail", position)
		tail.caller = self
		tail.cooldown = 1.6 + 1.2 * i


func enrage() -> void:
	super()
	_call_tails()


## 머리가 바닥 위에 나와 있어 때릴 수 있는가
func exposed() -> bool:
	return targetable and not dead and under <= 0.0


## 화면에 '머리' 표시를 붙일 곳
func head_spot() -> Vector3:
	return position + body.position + Vector3(0, 0.25, 0)


func _swim(delta: float) -> void:
	under = maxf(under - delta, 0.0)
	if not _moved and under <= UNDER - SINK:
		_moved = true
		_pick()
	_ripple.visible = under <= RISE + RIPPLE and under > RISE * 0.5
	_ripple.scale = Vector3.ONE * (1.0 + 0.12 * sin(_clock * 12.0))
	if under <= 0.0:
		cooldown = maxf(cooldown, 0.35)
		game.feedback.puff(position, 2.0, Color(0.7, 0.92, 1.0))
		game.sfx.play("shock")


# --- 모습 ---

func _part(mesh: Mesh, color: Color, at: Vector3, to: Node3D, glow: float = 0.0) -> MeshInstance3D:
	var node := Shapes.instance(mesh, Shapes.material(color), at)
	if glow > 0.0:
		var mat: StandardMaterial3D = node.material_override
		mat.emission_enabled = true
		mat.emission = color
		mat.emission_energy_multiplier = glow
	to.add_child(paint(node))
	return node


static func _cube(size: Vector3) -> BoxMesh:
	var mesh := BoxMesh.new()
	mesh.size = size
	return mesh


static func _drum(low: float, high: float, tall: float) -> CylinderMesh:
	var mesh := CylinderMesh.new()
	mesh.bottom_radius = low
	mesh.top_radius = high
	mesh.height = tall
	mesh.radial_segments = 8
	mesh.rings = 1
	return mesh


## 머리는 body에, 목의 마디와 멀리 보이는 몸은 따로 둔다
func _model() -> void:
	_part(_cube(Vector3(1.7, 0.95, 2.1)), SCALE.lightened(0.16), Vector3(0, 0.15, 0.2), body)
	_part(_cube(Vector3(1.25, 0.6, 1.1)), SCALE.lightened(0.3), Vector3(0, 0.05, 1.5), body)
	_part(_cube(Vector3(1.3, 0.3, 0.5)), SCALE.darkened(0.2), Vector3(0, 0.72, 0.5), body)
	# 이마의 빛나는 비늘: 급소
	_part(_cube(Vector3(0.5, 0.34, 0.62)), HOT, Vector3(0, 0.78, 0.92), body, 2.6)
	_jaw = Node3D.new()
	_jaw.position = Vector3(0, -0.35, -0.3)
	body.add_child(_jaw)
	_part(_cube(Vector3(1.25, 0.28, 2.3)), BELLY, Vector3(0, -0.1, 1.1), _jaw)
	for side: float in [-1.0, 1.0]:
		_part(_cube(Vector3(0.16, 0.3, 0.42)), Color(1.0, 0.85, 0.2), Vector3(0.84 * side, 0.36, 0.72), body, 2.2)
		_part(_cube(Vector3(0.14, 0.46, 0.16)), Color(1.0, 1.0, 0.92), Vector3(0.45 * side, -0.42, 1.85), body)
		_part(_cube(Vector3(0.12, 0.34, 0.14)), Color(1.0, 1.0, 0.92), Vector3(0.45 * side, 0.18, 2.0), _jaw)
		_part(_cube(Vector3(0.22, 0.26, 1.5)), Color(0.95, 0.88, 0.62), Vector3(0.62 * side, 0.85, -1.0), body).rotation_degrees = Vector3(24, 14 * side, 0)
		var frill := _part(_cube(Vector3(1.5, 1.3, 0.12)), FIN, Vector3(1.25 * side, 0.25, -0.75), body)
		frill.rotation_degrees = Vector3(-10, 26 * side, 14 * side)
	for i in SEGMENTS:
		var link := Node3D.new()
		link.top_level = true
		add_child(link)
		var wide := lerpf(1.35, 0.78, float(i) / SEGMENTS)
		_part(_drum(wide, wide * 0.94, 1.25), DULL.lightened(0.05) if i % 2 == 0 else DULL, Vector3.ZERO, link)
		_part(_cube(Vector3(wide * 1.15, 1.1, 0.3)), BELLY.darkened(0.5), Vector3(0, 0, wide * 0.86), link)
		_part(_cube(Vector3(0.14, 0.95, 0.85)), FIN.darkened(0.45), Vector3(0, 0.1, -wide - 0.2), link).rotation_degrees.x = 18.0
		_links.append(link)
	# 바다 위로 드러난 몸통의 고리 둘
	for i in 2:
		var coil := Node3D.new()
		coil.top_level = true
		add_child(coil)
		for k in 7:
			var turn := PI * (k + 0.5) / 7.0
			var ring := _part(_drum(1.15, 1.15, 1.7), DULL.darkened(0.1 * (k % 2)), Vector3(cos(turn) * 3.0, sin(turn) * 2.3 - 1.0, 0), coil)
			ring.rotation.z = turn
			_part(_cube(Vector3(0.8, 0.9, 0.16)), FIN.darkened(0.45), Vector3(cos(turn) * 4.3, sin(turn) * 3.5 - 1.0, 0), coil).rotation.z = turn
		_coils.append(coil)


func _pose() -> void:
	# 물속의 깊이: 0이면 다 나와 있다
	var sunk := 0.0
	if under > UNDER - SINK:
		sunk = 1.0 - (under - UNDER + SINK) / SINK
	elif under > RISE:
		sunk = 1.0
	elif under > 0.0:
		sunk = under / RISE
	var lying := clampf(Shapes.flat_distance(position, anchor) / 3.0, 0.0, 1.0)
	# 화면 아래쪽(남쪽)에서는 목을 낮춰 싸움을 가리지 않는다
	var near := out.z > 0.5
	# 머리는 맞는 자리 바로 위에 낮게 떠 있다. 높으면 때리는 곳과 보이는 곳이 어긋난다
	var high := 1.35 + 0.14 * sin(_clock * 2.0)
	if attack == Attack.WINDUP:
		var part := clampf(attack_time / current.windup(), 0.0, 1.0)
		high += (0.6 if near else 1.3) * part if current.spec["type"] in ["slam", "tide"] else 0.25 * part
	high = lerpf(high, 0.75, lying) - sunk * 6.5
	body.position = Vector3(0, high, 0) + out * sunk * 2.0
	_jaw.rotation_degrees.x = 26.0 if attack != Attack.NONE and attack != Attack.RECOVER else 6.0 + 4.0 * sin(_clock * 1.7)
	var shown := sunk < 0.98
	body.visible = shown
	# 목: 바다 속의 뿌리에서 위로 휘어 머리까지
	var root := anchor + out * 6.5 + Vector3(0, -3.2 - sunk * 5.0, 0)
	var head := position + body.position - (body.global_basis.z * 0.9 if body.is_inside_tree() else Vector3.ZERO)
	var bow := anchor + out * (4.4 if near else 3.6) + Vector3(0, (2.0 if near else 5.8) - lying * (0.6 if near else 2.4) - sunk * 8.0, 0)
	var last := root
	for i in SEGMENTS:
		var t := float(i + 1) / SEGMENTS
		var at := root.lerp(bow, t).lerp(bow.lerp(head, t), t)
		var link := _links[i]
		link.visible = shown
		var along := (at - last).normalized()
		link.global_position = (at + last) * 0.5
		if along.length() > 0.5:
			# 배가 안쪽(모험가 쪽)을 향한다
			var side := along.cross(-out).normalized()
			link.global_basis = Basis(side, along, side.cross(along)).orthonormalized().scaled_local(Vector3(1, maxf(at.distance_to(last) / 1.1, 0.6), 1))
		last = at
	for i in _coils.size():
		var across := Vector3(-out.z, 0, out.x) * (1.0 if i == 0 else -1.0)
		_coils[i].global_position = anchor + out * (8.0 + 2.5 * i) + across * (6.5 + i) + Vector3(0, (-2.2 if near else -1.0) + 0.5 * sin(_clock * 1.3 + i * 2.0) - sunk * 3.0, 0)
		_coils[i].global_rotation.y = Shapes.yaw(out) + 0.35 * (1 if i == 0 else -1)
