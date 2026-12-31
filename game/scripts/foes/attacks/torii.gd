extends FoeAttack
## 도리이 행렬: 모험가를 지나는 길의 양 끝에 도리이가 차례로 서고, 조금 뒤 여우 떼가 그 길을 꿰뚫고 달려간다. 세운 차례대로 지나간다.
## count(길의 수), beat(다음 도리이까지), lead(서고 나서 지나가기까지), width(반폭)

const REACH := 22
const RED := Color(0.86, 0.2, 0.13)

## [시작, 끝, 방향]
var _roads: Array[Array] = []
var _run: int = 0
var _gates: Array[Node3D] = []
var _turn: float = 0.0


func build() -> void:
	for i in int(spec["count"]):
		add_filling(float(spec["width"]) * 2.0)


func begin() -> void:
	_free()
	_roads.clear()
	_run = 0
	_turn = foe.game.fight_rng.randf() * PI


func windup() -> float:
	return float(spec["lead"]) * foe.pace


func active() -> float:
	return super.active() + _beat() * (int(spec["count"]) - 1)


func _beat() -> float:
	return float(spec["beat"]) * foe.pace


func _clock() -> float:
	return foe.attack_time if foe.attack == Enemy.Attack.WINDUP else windup() + foe.attack_time


func cue(_on: bool) -> void:
	pass


func place_marks(_progress: float) -> void:
	var now := _clock()
	while _roads.size() < int(spec["count"]) and now >= _beat() * _roads.size() - Balance.EPS:
		_open()
	for i in int(spec["count"]):
		var on := i >= _run and i < _roads.size()
		for k in 2:
			marks[i * 2 + k].visible = on
		if not on:
			continue
		var road := _roads[i]
		var progress := clampf((now - _beat() * i) / windup(), 0.0, 1.0)
		var long: float = (road[1] - road[0]).length()
		for k in 2:
			place_strip(marks[i * 2 + k], road[2], long * (1.0 if k == 0 else maxf(progress, 0.01)))
			marks[i * 2 + k].position += road[0] - Vector3(foe.position.x, 0, foe.position.z) + Vector3(0, 0.02 * k, 0)
			marks[i * 2 + k].material_overlay = glow() if progress >= 1.0 - PURPLE_CUE * foe.pace / windup() else null


## 사람마다 돌아가며 그가 선 곳을 지나게 연다. 각도는 앞의 길과 넉넉히 벌어진다
func _open() -> void:
	var game := foe.game
	var at := [game.hero.position]
	if game.seats.size() > 1:
		at.clear()
		game.each(func() -> void: at.append(game.hero.position))
	var middle: Vector3 = at[_roads.size() % at.size()]
	middle.y = 0.0
	_turn += PI * (0.36 + 0.2 * game.fight_rng.randf())
	var dir := Vector3(sin(_turn), 0, cos(_turn))
	var from := -Arena.wall_length(middle, -dir, REACH)
	var to := Arena.wall_length(middle, dir, REACH)
	_roads.append([middle + dir * from, middle + dir * to, dir])
	game.sfx.play("ring")
	if Look.can_draw():
		for end: Vector3 in _roads[-1].slice(0, 2):
			_gates.append(_gate(end, dir))


func fire() -> void:
	_pass()


func during(_delta: float) -> void:
	if _run >= int(spec["count"]):
		return
	place_marks(0.0)
	if foe.attack_time >= _beat() * _run - Balance.EPS:
		_pass()


func _pass() -> void:
	var game := foe.game
	var road := _roads[_run]
	game.each(func() -> void:
		if _aside(road, game.hero.position) <= float(spec["width"]) + game.hero.radius:
			hurt(road[0]))
	for k in 2:
		marks[_run * 2 + k].visible = false
	if Voxel.ready():
		_sweep(road)
	game.feedback.shake(0.2, 0.16)
	game.sfx.play("blaze")
	_run += 1


## 지나가는 모습
func _sweep(road: Array) -> void:
	StrikeLine.strike(foe.game, road[0], road[1], spec["width"], "fox", Color(1.0, 0.6, 0.25), 1.15)
	foe.game.feedback.sweep(road[0], road[1], spec["width"], Color(1.0, 0.85, 0.5))
	foe.game.feedback.puff(road[1], 1.6, Color(1.0, 0.75, 0.4))


func stop() -> void:
	super()
	_free()


func _free() -> void:
	for gate in _gates:
		if is_instance_valid(gate):
			foe.game.feedback.puff(gate.position + Vector3(0, 1.2, 0), 1.0, RED)
			gate.queue_free()
	_gates.clear()


func _gate(at: Vector3, dir: Vector3) -> Node3D:
	var out := Node3D.new()
	var wide: float = float(spec["width"]) + 0.45
	var red := StageSet.flat(RED)
	var dark := StageSet.flat(Color(0.16, 0.1, 0.12))
	for side: float in [-1.0, 1.0]:
		for bit: Array in [[Vector3(0.24, 2.7, 0.24), Vector3(side * wide, 1.35, 0), red], [Vector3(0.34, 0.3, 0.34), Vector3(side * wide, 0.15, 0), dark]]:
			out.add_child(_beam(bit))
	for bit: Array in [[Vector3(wide * 2.0 + 0.5, 0.16, 0.18), Vector3(0, 2.15, 0), red], [Vector3(wide * 2.0 + 1.1, 0.2, 0.3), Vector3(0, 2.72, 0), red], [Vector3(wide * 2.0 + 1.3, 0.14, 0.38), Vector3(0, 2.9, 0), dark],
			[Vector3(0.3, 0.42, 0.06), Vector3(0, 2.44, 0.1), StageSet.flat(Color(1.0, 0.86, 0.45))]]:
		out.add_child(_beam(bit))
	out.position = Vector3(at.x, 0, at.z)
	out.rotation.y = Shapes.yaw(dir)
	foe.game.add_child(out)
	foe.game.feedback.puff(out.position, 1.2, Color(1.0, 0.8, 0.5))
	var rise := out.create_tween()
	out.scale = Vector3(1.0, 0.05, 1.0)
	rise.tween_property(out, "scale", Vector3.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	return out


static func _beam(bit: Array) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = bit[0]
	return Shapes.instance(mesh, bit[2], bit[1])


static func _aside(road: Array, p: Vector3) -> float:
	var dir: Vector3 = road[2]
	return absf((p - road[0]).dot(Vector3(-dir.z, 0, dir.x)))


func _wait(i: int) -> float:
	return _beat() * i + windup() - _clock()


func lands_in() -> float:
	for i in range(_run, _roads.size()):
		if _aside(_roads[i], foe.game.hero.position) <= float(spec["width"]) + foe.game.hero.radius:
			return _wait(i)
	return INF


## 지금 길을 비키고, 되도록 뒤에 올 길에도 걸리지 않는 가장 가까운 자리
func refuge(p: Vector3) -> Vector3:
	var wide: float = float(spec["width"]) + foe.game.hero.radius + 0.15
	var hit := range(_run, _roads.size()).filter(func(i: int) -> bool: return _aside(_roads[i], p) <= wide)
	if hit.is_empty():
		return Vector3.INF
	var best := Vector3.INF
	var least := INF
	for far: float in [0.8, 1.4, 2.0, 2.8]:
		for i in 16:
			var at := p + Vector3(sin(TAU * i / 16.0), 0, cos(TAU * i / 16.0)) * far
			if Shapes.flat_distance(Arena.clamp_point(at, 0.5), at) > 0.1:
				continue
			var cost := far
			for j in range(_run, _roads.size()):
				if _aside(_roads[j], at) <= wide:
					cost += 9.0 if j == hit[0] else 3.0
			if cost < least:
				least = cost
				best = at
	return best
