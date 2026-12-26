class_name StarfallSet
extends StageSet
## 스타폴 시티의 2.5D 배경: 금속과 기계로 된 밤의 옥상, 난간, 네온 간판, 주황 등, 아래로 흐린 도시.
## 방의 모양은 그대로 쓰고 겉모습만 바꾼다. 싸우는 바닥 위에는 아무것도 놓지 않는다.

const PINK := Color(1.0, 0.2, 0.5)
const TEAL := Color(0.15, 0.85, 1.0)
const AMBER := Color(1.0, 0.6, 0.22)
const LAMP_EVERY := 8.0
const SIDE := 14.0

var _signs: Array[Dictionary] = []
var _cars: Array[Dictionary] = []
var _blades: Array[Node3D] = []
var _clock: float = 0.0


## 옥상의 설비: 냉각 탑이나 변압기. 빛나는 띠가 감겨 있다
func pillar(parent: Node3D, radius: float, rng: RandomNumberGenerator) -> void:
	var steel := bright(painted(Color(0.36, 0.38, 0.46), 9), Color(1.5, 1.5, 1.6))
	var dark := flat(Color(0.13, 0.14, 0.2))
	_drum(parent, radius, 0.16, 0.0, dark, 8)
	if rng.randi() % 2 == 0:
		# 냉각 탑: 날개가 도는 듯한 윗면과 세로 홈
		_drum(parent, radius * 0.88, 1.12, 0.16, steel, 8)
		for i in 8:
			var turn := TAU * (i + 0.5) / 8.0
			_box(Vector3(radius * 0.34, 0.62, 0.07), Vector3(sin(turn) * radius * 0.84, 0.72, cos(turn) * radius * 0.84), dark, turn, parent)
		_drum(parent, radius * 0.93, 0.09, 1.1, light(TEAL, 1.5), 8)
		_drum(parent, radius * 0.7, 0.05, 1.27, dark, 8)
		for i in 3:
			_box(Vector3(radius * 1.25, 0.05, 0.12), Vector3(0, 1.34, 0), steel, TAU * i / 6.0 + 0.2, parent)
	else:
		# 변압기: 굵은 관과 경고등
		_drum(parent, radius * 0.72, 1.18, 0.16, steel, 8)
		for i in 4:
			var turn := TAU * i / 4.0 + 0.4
			var at := Vector3(sin(turn), 0, cos(turn)) * radius * 0.74
			var pipe := Node3D.new()
			pipe.position = at
			parent.add_child(pipe)
			_drum(pipe, radius * 0.2, 1.0, 0.16, dark, 6)
			_box(Vector3(0.09, 0.09, 0.09), Vector3(0, 1.21, 0), light(AMBER, 1.8), turn, pipe)
		for high: float in [0.45, 0.85]:
			_drum(parent, radius * 0.77, 0.07, high, light(PINK, 1.4), 8)
		_box(Vector3(radius * 0.7, 0.16, radius * 0.7), Vector3(0, 1.4, 0), steel, 0.4, parent)
		_box(Vector3(0.05, 0.5, 0.05), Vector3(radius * 0.2, 1.7, 0), dark, 0.0, parent)
		_box(Vector3(0.12, 0.12, 0.12), Vector3(radius * 0.2, 1.98, 0), light(PINK, 2.2), 0.0, parent)


func build() -> void:
	super()
	var deck := MeshInstance3D.new()
	deck.mesh = _floor.mesh()
	deck.material_override = MetalFloor.material()
	add_child(deck)
	_fans()
	# 거리를 가늠하는 전선 홈: 어두운 띠 가운데로 가는 빛이 지난다. 위험 표시보다 어둡다
	for along_x: bool in [true, false]:
		var reach := _floor.half.y if along_x else _floor.half.x
		for i in range(-int(reach / 6.0), int(reach / 6.0) + 1):
			for part: PackedVector2Array in _floor.spans(i * 6.0, along_x):
				var a := part[0]
				var b := part[-1]
				var at := Vector3((a.x + b.x) * 0.5, 0.0, (a.y + b.y) * 0.5)
				for layer: Array in [[0.3, 0.012, flat(Color(0.1, 0.11, 0.16))], [0.05, 0.018, light(Color(0.12, 0.3, 0.38), 0.5)]]:
					var size := Vector3(absf(b.x - a.x), layer[1], layer[0]) if along_x else Vector3(layer[0], layer[1], absf(b.y - a.y))
					_box(size, at, layer[2])
	var spare := LAMP_EVERY * 0.5
	for loop: PackedVector2Array in [_floor.outer] + _floor.holes:
		for i in loop.size():
			spare = _edge(loop[i], loop[(i + 1) % loop.size()], spare, loop == _floor.outer)
	_backdrop()
	_city()
	Clutter.fill(self, "starfall")
	for i in 7:
		var car := _car([PINK, TEAL, AMBER][i % 3])
		_cars.append({"node": car, "speed": _rng.randf_range(5.0, 9.0) * (1 if i % 2 == 0 else -1), "z": -_floor.half.y - 9.0 - i * 3.0, "y": _rng.randf_range(-7.0, 1.5), "at": _rng.randf_range(-40, 40)})


func _process(delta: float) -> void:
	_clock += delta
	for sign in _signs:
		# 간판은 가끔 짧게 깜빡인다
		var beat := fmod(_clock + float(sign["shift"]), 7.0)
		var power := 0.25 if beat < 0.07 or (beat > 0.16 and beat < 0.2) else 1.0
		(sign["light"] as OmniLight3D).light_energy = 3.2 * power
	for blade in _blades:
		blade.rotation.y += delta * 1.6
	for car in _cars:
		car["at"] = wrapf(float(car["at"]) + float(car["speed"]) * delta, -45.0, 45.0)
		(car["node"] as Node3D).position = Vector3(car["at"], car["y"], car["z"])
		(car["node"] as Node3D).rotation.y = 0.0 if car["speed"] > 0.0 else PI


## 하늘을 나는 차: 매끈한 몸통과 유리, 앞뒤의 등
func _car(tone: Color) -> Node3D:
	var car := Node3D.new()
	add_child(car)
	_form(Forms.blob(0, 0.0, 14), Vector3.ZERO, Vector3(0.95, 0.2, 0.36), flat(Color(0.2, 0.2, 0.3)), 0.0, car)
	_form(Forms.blob(0, 0.0, 12), Vector3(-0.05, 0.14, 0), Vector3(0.45, 0.16, 0.26), light(Color(0.5, 0.75, 0.9), 0.6), 0.0, car)
	_box(Vector3(1.3, 0.05, 0.62), Vector3(0, -0.1, 0), light(tone, 2.4), 0.0, car)
	for side: float in [-1.0, 1.0]:
		_box(Vector3(0.12, 0.08, 0.12), Vector3(0.86, 0.0, side * 0.16), light(Color(1.0, 0.95, 0.8), 3.0), 0.0, car)
		_box(Vector3(0.3, 0.05, 0.08), Vector3(-0.98, 0.02, side * 0.18), light(Color(1.0, 0.2, 0.25), 2.6), 0.0, car)
	return car


# --- 가장자리 ---

## 갓돌, 난간, 아래로 이어지는 건물 벽. 일정한 간격마다 난간 밖에 등을 단다
func _edge(a: Vector2, b: Vector2, spare: float, lamps: bool) -> float:
	var length := a.distance_to(b)
	var along := (b - a) / length
	var out := Vector2(along.y, -along.x)
	var middle := (a + b) * 0.5
	if _floor.contains(Vector3(middle.x + out.x * 0.3, 0, middle.y + out.y * 0.3)):
		out = -out
	var node := Node3D.new()
	node.position = Vector3(middle.x + out.x * 0.16, 0, middle.y + out.y * 0.16)
	node.rotation.y = -along.angle()
	add_child(node)
	_box(Vector3(length + 0.62, 0.26, 0.36), Vector3(0, 0.05, 0), tiles("metal"), 0.0, node)
	_box(Vector3(length + 0.5, 0.07, 0.1), Vector3(0, 0.66, 0), tiles("metal"), 0.0, node)
	_box(Vector3(length + 0.5, 0.05, 0.05), Vector3(0, 0.42, 0), tiles("metal"), 0.0, node)
	var posts := maxi(int(length / 2.0), 1)
	for i in posts + 1:
		_box(Vector3(0.12, 0.66, 0.12), Vector3((float(i) / posts - 0.5) * length, 0.33, 0), tiles("metal"), 0.0, node)
	_box(Vector3(length + 0.3, SIDE, 0.3), Vector3(0, -SIDE * 0.5 - 0.08, 0), windows(0), 0.0, node)
	_box(Vector3(length + 0.5, 0.5, 0.42), Vector3(0, -0.9, 0), tiles("metal"), 0.0, node)
	if not lamps:
		return spare
	while spare < length:
		var p := a + along * spare + out * 0.5
		_box(Vector3(0.3, 1.2, 0.3), Vector3(p.x, 0.3, p.y), tiles("metal"))
		_box(Vector3(0.26, 0.26, 0.26), Vector3(p.x, 1.03, p.y), light(AMBER, 4.0))
		_lamp(Vector3(p.x - out.x * 0.4, 1.5, p.y - out.y * 0.4), Color(1.0, 0.62, 0.3), 1.9, 6.0)
		spare += LAMP_EVERY
	return spare - length


# --- 바닥의 기계 ---

## 바닥과 같은 높이의 네모난 환풍기. 밟고 지나갈 수 있고, 둥근 위험 표시와 헷갈리지 않게 틀이 네모나고 어둡다
func _fans() -> void:
	var made: Array[Vector3] = []
	for i in 60:
		if made.size() >= 5:
			return
		var at := Vector3(roundf(_rng.randf_range(-_floor.half.x, _floor.half.x) / 6.0) * 6.0 + 3.0, 0, roundf(_rng.randf_range(-_floor.half.y, _floor.half.y) / 6.0) * 6.0 + 3.0)
		var free := made.all(func(m: Vector3) -> bool: return m.distance_to(at) > 8.0)
		for corner: Vector3 in [Vector3(-1.6, 0, -1.6), Vector3(1.6, 0, -1.6), Vector3(-1.6, 0, 1.6), Vector3(1.6, 0, 1.6)]:
			free = free and _floor.contains(at + corner)
		if not free:
			continue
		made.append(at)
		_box(Vector3(2.2, 0.01, 2.2), at, tiles("metal"))
		_box(Vector3(1.9, 0.012, 1.9), at + Vector3(0, 0.001, 0), flat(Color(0.045, 0.05, 0.08)))
		var blade := Node3D.new()
		blade.position = at + Vector3(0, 0.008, 0)
		add_child(blade)
		for k in 3:
			_box(Vector3(1.7, 0.004, 0.3), Vector3.ZERO, flat(Color(0.17, 0.19, 0.25)), k * PI / 3.0, blade)
		_blades.append(blade)
		for k in 6:
			_box(Vector3(1.9, 0.006, 0.07), at + Vector3(0, 0.016, -0.8 + k * 0.32), flat(Color(0.24, 0.26, 0.33)))


# --- 뒤쪽의 이웃 건물과 간판 ---

func _backdrop() -> void:
	var colors := [PINK, TEAL, AMBER, TEAL, PINK]
	var made := 0
	for i in _floor.outer.size():
		var a := _floor.outer[i]
		var b := _floor.outer[(i + 1) % _floor.outer.size()]
		if absf(a.y - b.y) > 0.5 or absf(a.x - b.x) < 5.0 or _floor.contains(Vector3((a.x + b.x) * 0.5, 0, a.y - 0.3)):
			continue
		var count := maxi(roundi(absf(a.x - b.x) / 8.5), 1)
		for k in count:
			var wide := absf(a.x - b.x) / count
			var x := minf(a.x, b.x) + wide * (k + 0.5)
			if _clear_behind(x, a.y - 1.0, wide):
				_neighbour(Vector3(x, 0, a.y), wide, colors[made % colors.size()], made)
				made += 1


func _neighbour(at: Vector3, wide: float, color: Color, number: int) -> void:
	var top: float = [0.9, 2.1, 0.3, 1.5][number % 4]
	var deep := 5.0
	var z := at.z - 2.6 - deep * 0.5
	_box(Vector3(wide - 0.7, 16.0, deep), Vector3(at.x, top - 8.0, z), MetalWall.material())
	_box(Vector3(wide - 0.4, 0.3, deep + 0.3), Vector3(at.x, top + 0.05, z), tiles("metal"))
	# 지붕 턱과 빛나는 띠, 벽을 타고 내리는 관
	for side: float in [-1.0, 1.0]:
		_box(Vector3(0.22, 0.34, deep + 0.2), Vector3(at.x + side * (wide * 0.5 - 0.32), top + 0.3, z), tiles("metal"))
	_box(Vector3(wide - 0.5, 0.34, 0.22), Vector3(at.x, top + 0.3, z + deep * 0.5), tiles("metal"))
	_box(Vector3(wide - 1.0, 0.06, 0.06), Vector3(at.x, top - 0.32, z + deep * 0.5 + 0.06), light(color.darkened(0.2), 1.3))
	for k in 3:
		var pipe := Node3D.new()
		pipe.position = Vector3(at.x + wide * 0.36 + k * 0.24, 0, z + deep * 0.5 + 0.1)
		add_child(pipe)
		_drum(pipe, 0.085, 5.0, top - 5.0 - k * 0.12, flat(Color(0.26, 0.24, 0.34)), 8)
		_drum(pipe, 0.13, 0.12, top - 1.1 - k * 0.4, tiles("metal"), 8)
	match number % 3:
		0:
			_tank(Vector3(at.x - wide * 0.24, top + 0.2, z - 0.4))
			_cooler(Vector3(at.x + wide * 0.2, top + 0.2, z - 0.9), 0.0)
		1:
			for i in 3:
				_cooler(Vector3(at.x - wide * 0.3 + i * 1.6, top + 0.2, z - 0.8), 0.0)
			_mast(Vector3(at.x + wide * 0.36, top, z - 1.6), 3.4)
		2:
			_box(Vector3(2.4, 1.7, 2.0), Vector3(at.x + wide * 0.2, top + 1.0, z - 0.6), MetalWall.material())
			_box(Vector3(2.7, 0.16, 2.3), Vector3(at.x + wide * 0.2, top + 1.92, z - 0.6), tiles("metal"))
			_box(Vector3(0.8, 1.2, 0.08), Vector3(at.x + wide * 0.2, top + 0.85, z + 0.42), light(Color(1.0, 0.75, 0.42), 0.9))
			_mast(Vector3(at.x + wide * 0.2 + 0.7, top + 2.0, z - 1.0), 2.4)
			_cooler(Vector3(at.x - wide * 0.24, top + 0.2, z - 0.9), 0.0)
	# 간판은 문의 이름을 가리지 않게 건물 벽의 옆쪽에 단다
	var face := z + deep * 0.5 + 0.12
	var tall := number % 2 == 0
	var size := Vector3(0.7, 2.5, 0.16) if tall else Vector3(2.8, 0.75, 0.16)
	var spot := Vector3(at.x + wide * (0.3 if tall else -0.12), top + (0.9 if tall else 0.75), face)
	_box(size + Vector3(0.2, 0.2, -0.04), spot - Vector3(0, 0, 0.05), tiles("metal"))
	_box(size, spot, light(color, 2.1))
	for i in 3:
		var step := (i - 1) * 0.76
		_box(Vector3(0.34, 0.34, 0.05), spot + (Vector3(0, step, 0.1) if tall else Vector3(step * 1.1, 0, 0.1)), light(Color(1, 1, 1), 2.4))
	_signs.append({"light": _lamp(spot + Vector3(0, 0.1, 2.1), color, 3.2, 8.5), "shift": number * 2.3})


## 다리 위의 둥근 물탱크
func _tank(at: Vector3) -> void:
	for i in 4:
		var way := PI * 0.25 + i * PI * 0.5
		_box(Vector3(0.12, 0.9, 0.12), at + Vector3(sin(way) * 0.8, 0.45, cos(way) * 0.8), flat(Color(0.2, 0.19, 0.28)))
	_form(Forms.lathe("tank", PackedVector2Array([Vector2(0, 0), Vector2(1.1, 0), Vector2(1.14, 0.1), Vector2(1.08, 0.16), Vector2(1.08, 0.8), Vector2(1.14, 0.86), Vector2(1.08, 0.92), Vector2(1.08, 1.6), Vector2(1.16, 1.66), Vector2(1.12, 1.76), Vector2(0.3, 2.2), Vector2(0.16, 2.24), Vector2(0.16, 2.36), Vector2(0, 2.36)]), 24), at + Vector3(0, 0.8, 0), Vector3.ONE, tiles("metal"))


## 날개가 보이는 냉각기
func _cooler(at: Vector3, turn: float) -> void:
	_box(Vector3(1.24, 0.72, 1.0), at + Vector3(0, 0.42, 0), tiles("metal"), turn)
	var top := Node3D.new()
	top.position = at + Vector3(0, 0.78, 0)
	add_child(top)
	_drum(top, 0.42, 0.1, 0.0, flat(Color(0.1, 0.1, 0.16)), 20)
	for k in 3:
		_box(Vector3(0.72, 0.03, 0.13), Vector3(0, 0.12, 0), flat(Color(0.42, 0.42, 0.54)), k * PI / 3.0, top)
	for k in 4:
		_box(Vector3(1.0, 0.05, 0.04), at + Vector3(0, 0.22 + k * 0.13, 0.52), flat(Color(0.12, 0.11, 0.18)), turn)


## 격자 안테나와 붉은 경고등
func _mast(at: Vector3, tall: float) -> void:
	_box(Vector3(0.1, tall, 0.1), at + Vector3(0, tall * 0.5, 0), flat(Color(0.3, 0.28, 0.4)))
	for k in 3:
		_box(Vector3(0.9 - k * 0.22, 0.05, 0.05), at + Vector3(0, tall * (0.5 + k * 0.17), 0), flat(Color(0.3, 0.28, 0.4)), 0.4 * k)
	_form(Forms.blob(0, 0.0, 10), at + Vector3(0, tall, 0), Vector3.ONE * 0.1, light(Color(1.0, 0.25, 0.25), 3.0))


# --- 아래의 도시 ---

func _city() -> void:
	for i in range(-8, 9):
		for j in range(-7, 5):
			var at := Vector2(i * 6.5 + _rng.randf_range(-1, 1), j * 6.5 - 4.0 + _rng.randf_range(-1, 1))
			var beside := absf(at.x) > _floor.half.x + 6.0
			var behind := at.y < -_floor.half.y - 14.0
			# 방의 아래와 앞은 깊게, 뒤와 옆은 조금 높게
			var top := _rng.randf_range(-17.0, -10.0)
			if behind:
				top = _rng.randf_range(-8.0, 0.0) + minf((-at.y - _floor.half.y - 14.0) * 0.25, 6.0)
			elif beside and at.y < _floor.half.y - 6.0:
				top = _rng.randf_range(-9.0, -3.0)
			_tower(Vector3(at.x, top, at.y), Vector2(_rng.randf_range(3.6, 5.6), _rng.randf_range(3.6, 5.6)), _rng.randi())
	_flush()


## 도시의 건물 하나: 단이 지는 것, 둥근 것, 세로 살을 세운 것. 지붕에는 설비와 빛나는 테가 있다. at은 지붕의 자리
func _tower(at: Vector3, wide: Vector2, luck: int) -> void:
	var glass := windows(luck % 3 + 1)
	var roof := flat(Color(0.15, 0.14, 0.25))
	var metal := flat(Color(0.24, 0.22, 0.36))
	var tone: Color = [PINK, TEAL, AMBER][(luck / 7) % 3]
	var glow := light(tone, 1.7)
	var high := 24.0
	match (luck / 3) % 5:
		0, 1:
			# 단이 지며 좁아진다
			var step := 1.4 + (luck / 31) % 4 * 0.8
			for k in 3:
				var part := Vector3(wide.x * (1.0 - 0.24 * k), high if k == 0 else step, wide.y * (1.0 - 0.24 * k))
				var y := at.y - step * (2 - k) if k > 0 else at.y - step * 2.0
				_tier(Vector3(at.x, y, at.z), part, glass, roof)
			if luck % 2 == 0:
				_ledge(Vector3(at.x, at.y - step * 2.0 + 0.12, at.z), wide, glow)
			_heap(Forms.drum(0.09, 0.03, 1.0, 8), _put(at + Vector3(0, 1.6, 0), Vector3(1, 3.2, 1)), metal, false)
			_heap(Forms.blob(0, 0.0, 10), _put(at + Vector3(0, 3.2, 0), Vector3.ONE * 0.13), light(Color(1.0, 0.25, 0.25), 3.0), false)
		2:
			# 둥근 탑
			var r := minf(wide.x, wide.y) * 0.52
			_heap(Forms.drum(1.0, 1.0, 1.0, 24), _put(at - Vector3(0, high * 0.5, 0), Vector3(r, high, r)), glass, false)
			_heap(Forms.drum(1.0, 0.86, 1.0, 24), _put(at + Vector3(0, 0.2, 0), Vector3(r * 1.06, 0.5, r * 1.06)), roof, false)
			for k in 3:
				_heap(Forms.drum(1.0, 1.0, 1.0, 24), _put(at - Vector3(0, 1.2 + k * 2.6, 0), Vector3(r * 1.04, 0.16, r * 1.04)), glow if k == luck % 3 else metal, false)
			_heap(Forms.blob(0, 0.0, 14), _put(at + Vector3(0, 0.4, 0), Vector3(r * 0.6, r * 0.42, r * 0.6)), light(tone.darkened(0.45), 0.5), false)
		3:
			# 세로 살을 세운 판상 건물
			_tier(at, Vector3(wide.x, high, wide.y * 0.7), glass, roof)
			for k in 5:
				for side: float in [-1.0, 1.0]:
					_heap(Forms.unit_block(Vector3(0.18, high, 0.3)), _put(Vector3(at.x + (k - 2) * wide.x * 0.235, at.y - high * 0.5 + 0.5, at.z + side * wide.y * 0.37), Vector3(0.18, high, 0.3)), metal, false)
			_ledge(at + Vector3(0, 0.1, 0), Vector2(wide.x, wide.y * 0.7), glow)
		_:
			# 옥상에 간판을 세운 건물
			_tier(at, Vector3(wide.x, high, wide.y), glass, roof)
			_heap(Forms.unit_block(Vector3(wide.x * 0.7, 1.3, 0.14)), _put(at + Vector3(0, 1.2, wide.y * 0.3), Vector3(wide.x * 0.7, 1.3, 0.14)), light(tone.darkened(0.15), 1.1), false)
			for side: float in [-1.0, 1.0]:
				_heap(Forms.unit_block(Vector3(0.1, 1.9, 0.1)), _put(at + Vector3(side * wide.x * 0.25, 0.9, wide.y * 0.24), Vector3(0.1, 1.9, 0.1)), metal, false)
	# 지붕의 설비
	if (luck / 3) % 5 >= 3:
		for k in 3:
			var size := Vector3(0.6 + 0.3 * k, 0.4 + 0.2 * (k % 2), 0.6)
			_heap(Forms.unit_block(size), _put(at + Vector3((k - 1) * wide.x * 0.27, size.y * 0.5 + 0.1, -wide.y * 0.16), size), metal, false)


func _tier(top: Vector3, size: Vector3, glass: Material, roof: Material) -> void:
	_heap(Forms.unit_block(size), _put(top - Vector3(0, size.y * 0.5, 0), size), glass, false)
	var lid := Vector3(size.x + 0.16, 0.22, size.z + 0.16)
	_heap(Forms.unit_block(lid), _put(top + Vector3(0, 0.03, 0), lid), roof, false)


## 지붕을 두르는 네온 테
func _ledge(at: Vector3, wide: Vector2, glow: Material) -> void:
	for side: float in [-1.0, 1.0]:
		var one := Vector3(wide.x + 0.24, 0.09, 0.09)
		var two := Vector3(0.09, 0.09, wide.y + 0.24)
		_heap(Forms.unit_block(one), _put(at + Vector3(0, 0, side * (wide.y * 0.5 + 0.1)), one), glow, false)
		_heap(Forms.unit_block(two), _put(at + Vector3(side * (wide.x * 0.5 + 0.1), 0, 0), two), glow, false)


# --- 재질: 한 번 만들어 계속 쓴다 ---

static func tiles(kind: String) -> StandardMaterial3D:
	if not _mats.has(kind):
		match kind:
			"metal":
				_mats[kind] = _tiles(Color(0.33, 0.32, 0.42), Color(0.13, 0.11, 0.2), 2, 8, false)
			_:
				_mats[kind] = _tiles(Color(0.36, 0.25, 0.34), Color(0.13, 0.08, 0.15), 8, 5)
	return _mats[kind]


static func windows(seed_value: int) -> StandardMaterial3D:
	var key := "windows%d" % seed_value
	if _mats.has(key):
		return _mats[key]
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value + 11
	var dark := Image.create_empty(64, 64, false, Image.FORMAT_RGB8)
	var glow := Image.create_empty(64, 64, false, Image.FORMAT_RGB8)
	dark.fill(Color(0.08, 0.085, 0.17))
	for x in range(1, 64, 4):
		for y in range(1, 64, 4):
			var lit := rng.randf() < (0.07 if seed_value == 0 else 0.22)
			var c: Color = [Color(1.0, 0.72, 0.38), Color(0.45, 0.8, 1.0), Color(1.0, 0.45, 0.7)][[0, 0, 1, 2][rng.randi_range(0, 3)]]
			dark.fill_rect(Rect2i(x, y, 2, 2), c if lit else Color(0.12, 0.14, 0.26))
			glow.fill_rect(Rect2i(x, y, 2, 2), c if lit else Color.BLACK)
	dark.generate_mipmaps()
	glow.generate_mipmaps()
	var m := StandardMaterial3D.new()
	m.albedo_texture = ImageTexture.create_from_image(dark)
	m.emission_enabled = true
	m.emission_texture = ImageTexture.create_from_image(glow)
	# 방을 받치는 벽(0)은 눈길을 끌지 않게 어둡게
	m.emission_energy_multiplier = 0.3 if seed_value == 0 else 0.85
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE * 0.1
	_mats[key] = m
	return m


# --- 이 지역의 빛과 문, 기둥 ---

func night() -> Environment:
	return dusk(Color(0.09, 0.08, 0.19), Color(0.46, 0.43, 0.75), Color(0.24, 0.19, 0.44))


func gate(open: bool) -> Material:
	return light(Color(0.95, 0.62, 0.26), 0.7) if open else MetalWall.material()


func frame() -> StandardMaterial3D:
	return tiles("metal")


