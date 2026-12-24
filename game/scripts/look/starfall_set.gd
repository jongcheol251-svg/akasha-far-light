class_name StarfallSet
extends Node3D
## 스타폴 시티의 2.5D 배경: 금속과 기계로 된 밤의 옥상, 난간, 네온 간판, 주황 등, 아래로 흐린 도시.
## 방의 모양은 그대로 쓰고 겉모습만 바꾼다. 싸우는 바닥 위에는 아무것도 놓지 않는다.

const PINK := Color(1.0, 0.2, 0.5)
const TEAL := Color(0.15, 0.85, 1.0)
const AMBER := Color(1.0, 0.6, 0.22)
const LAMP_EVERY := 8.0
const SIDE := 14.0

static var _mats: Dictionary = {}
var _signs: Array[Dictionary] = []
var _cars: Array[Dictionary] = []
var _blades: Array[Node3D] = []
var _clock: float = 0.0
var _floor: RoomFloor
var _rng := RandomNumberGenerator.new()


## 직사각형 방도 테두리로 바꿔 같은 방법으로 만든다
static func floor_of() -> RoomFloor:
	if Arena.floor != null:
		return Arena.floor
	var h := Arena.half
	var c := Arena.cut
	var points: Array = [Vector2(-h.x, -h.y), Vector2(h.x, -h.y), Vector2(h.x, h.y), Vector2(-h.x, h.y)]
	if c > 0.0:
		points = [Vector2(-h.x + c, -h.y), Vector2(h.x - c, -h.y), Vector2(h.x, -h.y + c), Vector2(h.x, h.y - c),
			Vector2(h.x - c, h.y), Vector2(-h.x + c, h.y), Vector2(-h.x, h.y - c), Vector2(-h.x, -h.y + c)]
	return RoomFloor.make({"outer": points, "doors": [Vector2(-5.5, -h.y), Vector2(0, -h.y), Vector2(5.5, -h.y)], "center": Vector2.ZERO, "start": Vector2.ZERO})


func build() -> void:
	_floor = floor_of()
	_rng.seed = hash([_floor.half, _floor.area])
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
	for i in 5:
		var car := _box(Vector3(1.5, 0.28, 0.5), Vector3.ZERO, light([PINK, TEAL, AMBER][i % 3], 2.5))
		_cars.append({"node": car, "speed": _rng.randf_range(5.0, 9.0) * (1 if i % 2 == 0 else -1), "z": -_floor.half.y - 9.0 - i * 4.0, "y": _rng.randf_range(-7.0, 1.5), "at": _rng.randf_range(-40, 40)})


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


# --- 가장자리 ---

func _box(size: Vector3, at: Vector3, m: Material, turn: float = 0.0, parent: Node3D = null) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = m
	node.position = at
	node.rotation.y = turn
	(parent if parent != null else self).add_child(node)
	return node


func _lamp(at: Vector3, color: Color, energy: float, reach: float) -> OmniLight3D:
	var lamp := OmniLight3D.new()
	lamp.position = at
	lamp.light_color = color
	lamp.light_energy = energy
	lamp.omni_range = reach
	lamp.light_specular = 0.15
	add_child(lamp)
	return lamp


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

func _clear_behind(x: float, z: float, wide: float) -> bool:
	for i in range(-2, 3):
		for back: float in [0.0, 2.0, 4.0, 7.0]:
			if _floor.contains(Vector3(x + i * wide * 0.25, 0, z - back)):
				return false
	return true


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
	_box(Vector3(wide - 0.7, 16.0, deep), Vector3(at.x, top - 8.0, z), tiles("brick"))
	_box(Vector3(wide - 0.4, 0.3, deep + 0.3), Vector3(at.x, top + 0.05, z), tiles("metal"))
	match number % 3:
		0:
			var tank := MeshInstance3D.new()
			var round_mesh := CylinderMesh.new()
			round_mesh.top_radius = 1.1
			round_mesh.bottom_radius = 1.1
			round_mesh.height = 2.0
			tank.mesh = round_mesh
			tank.material_override = tiles("metal")
			tank.position = Vector3(at.x - wide * 0.24, top + 1.5, z - 0.4)
			add_child(tank)
		1:
			for i in 3:
				_box(Vector3(1.2, 0.8, 1.0), Vector3(at.x - wide * 0.3 + i * 1.6, top + 0.55, z - 0.8), tiles("metal"))
		2:
			_box(Vector3(2.4, 1.7, 2.0), Vector3(at.x + wide * 0.2, top + 1.0, z - 0.6), tiles("brick"))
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


# --- 아래의 도시 ---

func _city() -> void:
	var places: Array[Array] = [[], [], []]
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
			var size := Vector3(_rng.randf_range(3.6, 5.6), 24.0, _rng.randf_range(3.6, 5.6))
			places[_rng.randi_range(0, 2)].append(Transform3D(Basis.from_scale(size), Vector3(at.x, top - 12.0, at.y)))
	for k in 3:
		var multi := MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.mesh = BoxMesh.new()
		multi.instance_count = places[k].size()
		for i in places[k].size():
			multi.set_instance_transform(i, places[k][i])
		var node := MultiMeshInstance3D.new()
		node.multimesh = multi
		node.material_override = windows(k + 1)
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)


# --- 재질: 한 번 만들어 계속 쓴다 ---

static func light(color: Color, power: float) -> StandardMaterial3D:
	var key := "light%s%.1f" % [color, power]
	if not _mats.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = color
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = power
		_mats[key] = m
	return _mats[key]


static func flat(color: Color) -> StandardMaterial3D:
	var key := "flat%s" % color
	if not _mats.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = color
		m.roughness = 0.5
		_mats[key] = m
	return _mats[key]


static func tiles(kind: String) -> StandardMaterial3D:
	if not _mats.has(kind):
		match kind:
			"metal":
				_mats[kind] = _tiles(Color(0.33, 0.32, 0.42), Color(0.13, 0.11, 0.2), 2, 8, false)
			_:
				_mats[kind] = _tiles(Color(0.36, 0.25, 0.34), Color(0.13, 0.08, 0.15), 8, 5)
	return _mats[kind]


static func _tiles(base: Color, seam: Color, cells: int, seed_value: int, staggered: bool = true) -> StandardMaterial3D:
	var size := 128
	var noise := FastNoiseLite.new()
	noise.seed = seed_value
	noise.frequency = 0.06
	var color := Image.create_empty(size, size, false, Image.FORMAT_RGB8)
	var height := Image.create_empty(size, size, false, Image.FORMAT_RGB8)
	@warning_ignore("integer_division")
	var step := size / cells
	for y in size:
		for x in size:
			@warning_ignore("integer_division")
			var row := y / step
			@warning_ignore("integer_division")
			var cx := (x + (step / 2 if staggered and row % 2 == 1 else 0)) % size
			var joint := cx % step == 0 or y % step == 0
			@warning_ignore("integer_division")
			var tone := hash([cx / step, row, seed_value]) % 100 / 100.0
			var wear := noise.get_noise_2d(x, y) * 0.5 + 0.5
			var c := base.lightened(tone * 0.09).darkened(wear * 0.3)
			if joint:
				c = seam
			elif cx % step == 1 or y % step == 1:
				c = c.lightened(0.12)
			color.set_pixel(x, y, c)
			var h := 0.15 if joint else 0.75 + wear * 0.2
			height.set_pixel(x, y, Color(h, h, h))
	height.bump_map_to_normal_map(2.2)
	color.generate_mipmaps()
	height.generate_mipmaps()
	var m := StandardMaterial3D.new()
	m.albedo_texture = ImageTexture.create_from_image(color)
	m.normal_enabled = true
	m.normal_texture = ImageTexture.create_from_image(height)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS_ANISOTROPIC
	m.roughness = 0.6
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE * 0.25
	return m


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
