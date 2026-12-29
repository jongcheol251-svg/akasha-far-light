extends Gimmick
## 스타폴의 거대한 지즈 기체: 방 뒤편에 서서 지켜보다가 로켓 주먹을 날린다. first(처음까지)
## 내리꽂기는 사람의 자리를 크게, 훑기는 방을 앞뒤로 가른다. 주먹에는 적도 맞고 기절한다

const QUIET := 6.5
const WARN := 1.6
const STEP := 0.11
const LAST := 1.6
const PERIOD := QUIET + WARN + LAST
const SLAM := 3.0
const LANE := 1.7
const DAMAGE := 15.0
const STUN := 1.2
## 난간 바로 뒤에 가슴까지 솟아 있다: 크기, 물러선 거리, 발밑의 깊이
const SIZE := 0.62
const BACK := 2.1
const FEET := -5.0

var _set: bool = false
var _turn: int = 0
var _body: Node3D
var _head: Node3D
var _eye: MeshInstance3D
var _fist: Node3D
var _flame: CPUParticles3D
## 주먹이 지나는 길: 내리꽂기는 한 점, 훑기는 두 점
var _path: Array[Vector3] = []


func build() -> void:
	clock = QUIET - float(spec.get("first", 4.0))
	if Look.can_draw():
		_make()


func run(delta: float, on: bool) -> void:
	var t := fposmod(clock, PERIOD) - QUIET
	if on and t < 0.0:
		_set = false
	elif on and not _set:
		_set = true
		_turn += 1
		if _turn == 1:
			cry("지즈 거신의 로켓 주먹!", "거신의 기억!", Color(1.0, 0.35, 0.3))
		game.sfx.play("warn")
		_aim()
	if _body != null:
		_pose(delta, t if on else -1.0)


func _aim() -> void:
	var at := target().position
	var spots: Array[Vector3] = []
	if _turn % 2 == 1:
		at = Arena.clamp_walls(Vector3(at.x, 0, at.z), 1.0)
		_path = [at]
		_punch(at, SLAM, WARN)
	else:
		var z := -Arena.half.y + 1.0
		while z < Arena.half.y:
			var spot := Vector3(at.x, 0, z)
			if Shapes.flat_distance(Arena.clamp_walls(spot, 0.2), spot) < 0.05:
				spots.append(spot)
			z += LANE * 1.25
		if spots.is_empty():
			spots.append(Arena.clamp_walls(Vector3(at.x, 0, at.z), 1.0))
		_path = [spots[0], spots[-1]]
		for i in spots.size():
			_punch(spots[i], LANE, WARN + i * STEP)


func _punch(at: Vector3, reach: float, delay: float) -> void:
	game.add_zone(at, {"radius": reach, "damage": DAMAGE, "delay": delay, "warn": WARN, "lisha": true, "foes": true, "stun": STUN, "color": PURPLE, "tags": ["unblockable", "trap"]})


# --- 겉모습 ---

func _make() -> void:
	var red := StageSet.flat(tone(Color(0.86, 0.2, 0.22)))
	var dark := StageSet.flat(tone(Color(0.16, 0.16, 0.24)))
	var steel := StageSet.flat(tone(Color(0.62, 0.66, 0.8)))
	var glow := StageSet.light(tone(Color(1.0, 0.75, 0.25)), 3.0)
	_body = Node3D.new()
	_body.position = _stand() + Vector3(0, FEET, 0)
	_body.scale = Vector3.ONE * SIZE
	add_child(_body)
	# 허리, 가슴, 어깨. 아래는 도시에 잠겨 보이지 않는다
	for item: Array in [[Vector3(3.4, 6.0, 2.6), Vector3(0, 3.0, 0), dark], [Vector3(6.4, 4.4, 3.8), Vector3(0, 8.0, 0), red], [Vector3(4.2, 1.6, 4.3), Vector3(0, 8.6, 0.1), steel],
			[Vector3(2.0, 0.5, 4.4), Vector3(0, 7.3, 0.1), glow], [Vector3(7.4, 0.7, 3.4), Vector3(0, 10.2, 0), dark]]:
		_body.add_child(Shapes.instance(Forms.unit_block(item[0]), item[2], item[1]))
		(_body.get_child(-1) as Node3D).scale = item[0]
	for side: float in [-1.0, 1.0]:
		for item: Array in [[Vector3(3.0, 2.8, 3.4), Vector3(side * 4.9, 9.4, 0), red], [Vector3(3.2, 0.5, 3.6), Vector3(side * 4.9, 10.9, 0), steel], [Vector3(1.5, 3.4, 1.7), Vector3(side * 5.3, 6.6, 0.3), dark],
				[Vector3(1.0, 2.6, 0.8), Vector3(side * 2.4, 11.0, -2.0), steel]]:
			_body.add_child(Shapes.instance(Forms.unit_block(item[0]), item[2], item[1]))
			(_body.get_child(-1) as Node3D).scale = item[0]
	_head = Node3D.new()
	_head.position = Vector3(0, 11.6, 0.5)
	_body.add_child(_head)
	for item: Array in [[Vector3(1.9, 1.7, 1.9), Vector3.ZERO, steel], [Vector3(2.1, 0.5, 2.1), Vector3(0, 0.7, 0), red], [Vector3(0.5, 0.9, 0.5), Vector3(0, 1.3, 0.6), red],
			[Vector3(0.3, 1.7, 0.4), Vector3(1.0, 1.2, 0.2), red], [Vector3(0.3, 1.7, 0.4), Vector3(-1.0, 1.2, 0.2), red], [Vector3(1.0, 0.5, 0.4), Vector3(0, -0.5, 0.9), dark]]:
		_head.add_child(Shapes.instance(Forms.unit_block(item[0]), item[2], item[1]))
		(_head.get_child(-1) as Node3D).scale = item[0]
	_eye = Shapes.instance(BoxMesh.new(), glow, Vector3(0, 0.12, 0.98))
	_eye.scale = Vector3(1.4, 0.26, 0.1)
	_head.add_child(_eye)
	# 주먹: +Z가 앞
	_fist = Node3D.new()
	add_child(_fist)
	for item: Array in [[Vector3(2.4, 2.0, 1.9), Vector3.ZERO, red], [Vector3(2.0, 1.6, 1.8), Vector3(0, 0, -1.6), dark], [Vector3(2.5, 0.4, 0.5), Vector3(0, 0.9, -0.5), steel]]:
		_fist.add_child(Shapes.instance(Forms.unit_block(item[0]), item[2], item[1]))
		(_fist.get_child(-1) as Node3D).scale = item[0]
	for i in 4:
		var finger := Shapes.instance(Forms.unit_block(Vector3(0.54, 1.5, 0.7)), steel, Vector3(-0.87 + i * 0.58, 0.1, 1.1))
		finger.scale = Vector3(0.54, 1.5, 0.7)
		_fist.add_child(finger)
	_flame = Plume.cubes(_fist, 40, 0.5, 0.7, tone(Color(1.0, 0.55, 0.15)), 0.6, 2.2, 0.34)
	_flame.position.z = -2.6
	_flame.emitting = false


## 문에서 가장 먼 뒷벽
func _stand() -> Vector3:
	var best := Vector3(0, 0, -Arena.half.y - BACK)
	if Arena.floor == null:
		return best
	var far := -1.0
	for i in 21:
		var x := (i / 10.0 - 1.0) * (Arena.half.x - 3.5)
		var z := -Arena.half.y
		while z < 0.0 and not Arena.floor.contains(Vector3(x, 0, z + 0.1)):
			z += 0.25
		var gap := 99.0
		for door in Arena.floor.doors:
			gap = minf(gap, door.distance_to(Vector2(x, z)))
		# 뒤쪽으로 튀어나온 벽일수록 좋다
		var score := minf(gap, 8.0) - (z + Arena.half.y) * 0.8
		if far < 0.0 or score > far:
			far = maxf(score, 0.0)
			best = Vector3(x, 0, z - BACK)
	return best


func _shoulder() -> Vector3:
	return _body.position + Vector3(3.6, 5.2, 0.6)


func _pose(delta: float, t: float) -> void:
	# 고개를 돌려 지켜본다
	var look := target().position
	_body.position.y = FEET + 0.15 * sin(clock * 1.3)
	_head.rotation.y = lerp_angle(_head.rotation.y, clampf(atan2(look.x - _body.position.x, look.z - _body.position.z), -1.2, 1.2), minf(delta * 3.0, 1.0))
	_head.rotation.x = 0.35
	var rest := _shoulder()
	_eye.scale.y = 0.26 + (0.2 * absf(sin(t * 14.0)) if t > 0.0 and t < WARN else 0.0)
	_flame.emitting = t > WARN - 0.55 and t < WARN + 0.5
	if t < 0.0 or _path.is_empty():
		_fist.position = _fist.position.lerp(rest, minf(delta * 4.0, 1.0))
		_fist.rotation = Vector3.ZERO
		return
	var ground: Vector3 = _path[0] + Vector3(0, 0.9, 0)
	var last: Vector3 = _path[-1] + Vector3(0, 0.9, 0)
	if t < WARN - 0.5:
		# 뒤로 당겨 힘을 모은다
		_fist.position = _fist.position.lerp(rest + Vector3(0, 2.2, -0.6), minf(delta * 5.0, 1.0))
	elif t < WARN:
		var k := (t - WARN + 0.5) / 0.5
		_fist.position = (rest + Vector3(0, 2.2, -0.6)).lerp(ground, k * k)
	elif t < WARN + 0.8:
		_fist.position = ground.lerp(last, clampf((t - WARN) / maxf(_path.size() - 1, 0.001) / 0.75, 0.0, 1.0)) if _path.size() > 1 else ground
	else:
		_fist.position = _fist.position.lerp(rest, minf(delta * 4.0, 1.0))
	var aim := (ground - rest).normalized()
	if t >= WARN - 0.5 and t < WARN + 0.8:
		_fist.look_at_from_position(_fist.position, _fist.position + (aim if _path.size() == 1 or t < WARN else Vector3.BACK), Vector3.UP, true)
