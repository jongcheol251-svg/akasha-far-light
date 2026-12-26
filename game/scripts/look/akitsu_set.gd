class_name AkitsuSet
extends StageSet
## 아키츠 콜로니의 2.5D 배경: 자줏빛 어둠 속의 제련소. 철골 다리, 용광로, 톱니바퀴, 붉은 문과 붉은 풀, 아래로 흐르는 쇳물.

const DEPTH := -7.0
const HOT := Color(1.0, 0.45, 0.14)
const LANTERN := Color(1.0, 0.5, 0.34)
const LANTERN_EVERY := 9.0
const MELT := [Color(0.85, 0.2, 0.04), Color(1.0, 0.72, 0.26)]

var _gears: Array[Dictionary] = []
var _loads: Array[Dictionary] = []
var _clock: float = 0.0


func night() -> Environment:
	var e := dusk(Color(0.08, 0.03, 0.1), Color(0.56, 0.48, 0.62), Color(0.28, 0.1, 0.18))
	e.fog_density = 0.005
	e.adjustment_saturation = 1.0
	return e


func moon() -> Array:
	return [Vector3(-54, 30, 0), Color(0.92, 0.84, 1.0), 0.75]


func gate(open: bool) -> Material:
	return light(Color(0.95, 0.62, 0.26), 0.7) if open else frame()


func frame() -> StandardMaterial3D:
	return iron()


## 석등이나, 금줄을 두른 붉은 기둥
func pillar(parent: Node3D, radius: float, rng: RandomNumberGenerator) -> void:
	var stone := bright(iron(), Color(1.75, 1.65, 1.7))
	if rng.randi() % 2 == 0:
		_drum(parent, radius, 0.2, 0.0, stone, 6)
		_drum(parent, radius * 0.78, 0.14, 0.2, stone, 6)
		_drum(parent, radius * 0.42, 0.5, 0.34, stone, 6)
		_drum(parent, radius * 0.8, 0.12, 0.84, stone, 6)
		_drum(parent, radius * 0.5, 0.4, 0.96, light(LANTERN, 1.6), 6)
		for i in 6:
			var turn := TAU * i / 6.0
			_box(Vector3(0.09, 0.4, 0.09), Vector3(sin(turn) * radius * 0.54, 1.16, cos(turn) * radius * 0.54), flat(Color(0.16, 0.11, 0.16)), turn, parent)
		_drum(parent, radius * 1.02, 0.26, 1.36, stone, 6, radius * 0.4)
		_drum(parent, radius * 0.2, 0.2, 1.62, stone, 6, radius * 0.06)
	else:
		var red := flat(Color(0.78, 0.17, 0.15))
		_drum(parent, radius, 0.26, 0.0, stone, 8, radius * 0.9)
		_drum(parent, radius * 0.72, 1.3, 0.26, red, 10)
		for high: float in [0.32, 1.36]:
			_drum(parent, radius * 0.79, 0.14, high, flat(Color(0.12, 0.09, 0.13)), 10)
		_drum(parent, radius * 0.5, 0.06, 1.56, light(Color(1.0, 0.78, 0.4), 0.9), 10)
		# 금줄과 흰 종이
		_drum(parent, radius * 0.86, 0.15, 0.98, flat(Color(0.9, 0.8, 0.54)), 10)
		for i in 6:
			var turn := TAU * i / 6.0 + rng.randf() * 0.2
			var at := Vector3(sin(turn), 0, cos(turn)) * radius * 0.87
			_box(Vector3(0.15, 0.17, 0.03), at + Vector3(0, 0.88, 0), flat(Color(0.97, 0.95, 0.92)), turn, parent)
			_box(Vector3(0.15, 0.17, 0.03), at + Vector3(cos(turn) * 0.06, 0.73, -sin(turn) * 0.06), flat(Color(0.97, 0.95, 0.92)), turn, parent)


static func iron() -> StandardMaterial3D:
	if not _mats.has("iron"):
		_mats["iron"] = _tiles(Color(0.37, 0.33, 0.38), Color(0.11, 0.08, 0.12), 2, 13, false)
	return _mats["iron"]


static func dark() -> StandardMaterial3D:
	if not _mats.has("dark_iron"):
		_mats["dark_iron"] = _tiles(Color(0.2, 0.15, 0.23), Color(0.08, 0.05, 0.1), 1, 3, false)
	return _mats["dark_iron"]


func _melt(power: float) -> ShaderMaterial:
	var key := "melt%.2f" % power
	if not _mats.has(key):
		var m := ShaderMaterial.new()
		m.shader = preload("res://scripts/look/melt.gdshader")
		m.set_shader_parameter("noise", noise())
		m.set_shader_parameter("power", power)
		_mats[key] = m
	return _mats[key]


func build() -> void:
	super()
	var deck := MeshInstance3D.new()
	deck.mesh = _floor.mesh()
	deck.material_override = IronFloor.material()
	add_child(deck)
	var pool := MeshInstance3D.new()
	pool.mesh = PlaneMesh.new()
	(pool.mesh as PlaneMesh).size = Vector2(190, 150)
	pool.position = Vector3(0, DEPTH, -15)
	pool.material_override = _melt(0.24)
	pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(pool)
	for hole in _floor.holes:
		_vat(hole)
	var spare := LANTERN_EVERY * 0.5
	for loop: PackedVector2Array in [_floor.outer] + _floor.holes:
		for i in loop.size():
			spare = _edge(loop[i], loop[(i + 1) % loop.size()], spare, loop == _floor.outer)
	_backdrop()
	_belts()
	_far()
	Clutter.fill(self, "akitsu")
	_sparks(HOT, 2.4, 70, Vector3(0, DEPTH + 1.0, -4.0), Vector3(_floor.half.x + 12.0, 0.2, _floor.half.y + 10.0), 2.2)


func _process(delta: float) -> void:
	_clock += delta
	for gear in _gears:
		(gear["node"] as Node3D).rotation.z += delta * float(gear["speed"])
	for load in _loads:
		load["at"] = wrapf(float(load["at"]) + delta * 1.4, -1.0, 1.0 + float(load["length"]))
		(load["node"] as Node3D).position.z = float(load["from"]) + float(load["at"])
		(load["node"] as Node3D).visible = load["at"] > 0.0 and load["at"] < load["length"]


# --- 가운데의 용광로 ---

## 방 가운데의 뚫린 곳은 쇳물이 끓는 가마다
func _vat(hole: PackedVector2Array) -> void:
	var node := MeshInstance3D.new()
	node.mesh = Terrain._sheet(hole)
	node.position.y = -1.1
	node.material_override = _melt(0.7)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	var middle := Vector2.ZERO
	for p in hole:
		middle += p / hole.size()
	_lamp(Vector3(middle.x, 1.2, middle.y), HOT, 2.6, 9.0)
	_sparks(HOT, 2.6, 16, Vector3(middle.x, -0.8, middle.y), Vector3(2.5, 0.1, 2.0), 1.6)
	_mist(Vector3(middle.x, 0.3, middle.y), 5.0, Color(1.0, 0.45, 0.25, 0.045))


# --- 가장자리 ---

func _edge(a: Vector2, b: Vector2, spare: float, outside: bool) -> float:
	var length := a.distance_to(b)
	var along := (b - a) / length
	var side := _side(a, b)
	var node: Node3D = side[0]
	var away: float = side[1]
	var out: Vector2 = side[2]
	# 두꺼운 들보와 난간
	_box(Vector3(length + 0.5, 0.3, 0.44), Vector3(0, 0.06, 0.2 * away), iron(), 0.0, node)
	_box(Vector3(length + 0.4, 0.1, 0.12), Vector3(0, 0.72, 0.2 * away), iron(), 0.0, node)
	var posts := maxi(int(length / 2.4), 1)
	for i in posts + 1:
		_box(Vector3(0.18, 0.74, 0.18), Vector3((float(i) / posts - 0.5) * length, 0.36, 0.2 * away), iron(), 0.0, node)
	if not outside:
		_box(Vector3(length + 0.2, 1.4, 0.2), Vector3(0, -0.7, 0.1 * away), dark(), 0.0, node)
		return spare
	# 아래의 철골: 가로대와 엇갈린 버팀쇠
	_box(Vector3(length + 0.4, 0.7, 0.3), Vector3(0, -0.45, 0.16 * away), dark(), 0.0, node)
	_box(Vector3(length + 0.3, 0.3, 0.26), Vector3(0, -3.4, 0.16 * away), dark(), 0.0, node)
	var bays := maxi(int(length / 4.0), 1)
	for i in bays + 1:
		_box(Vector3(0.42, 7.0, 0.42), Vector3((float(i) / bays - 0.5) * length, -3.6, 0.16 * away), dark(), 0.0, node)
	for i in bays:
		var wide := length / bays
		for lean: float in [-1.0, 1.0]:
			var brace := _box(Vector3(Vector2(wide, 2.6).length(), 0.16, 0.14), Vector3((i + 0.5) * wide - length * 0.5, -2.0, 0.16 * away), dark(), 0.0, node)
			brace.rotation.z = atan2(2.6, wide) * lean
	while spare < length:
		var p := a + along * spare
		if _floor.doors.any(func(d: Vector2) -> bool: return d.distance_to(p) < 2.4):
			spare += 1.5
			continue
		_lantern(p + out * 0.5, out)
		spare += LANTERN_EVERY
	return spare - length


## 붉은 종이등
func _lantern(p: Vector2, out: Vector2) -> void:
	_box(Vector3(0.16, 2.0, 0.16), Vector3(p.x, 0.7, p.y), dark())
	_box(Vector3(0.7, 0.1, 0.12), Vector3(p.x, 1.66, p.y), dark(), atan2(out.x, out.y) + PI * 0.5)
	# 살이 비치는 둥근 종이등
	var line := PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.13, 0.0)])
	for i in 9:
		var t := (i + 0.5) / 9.0
		line.append(Vector2(0.12 + 0.13 * sin(t * PI) + (0.012 if i % 2 == 0 else -0.012), t * 0.52))
	line.append_array([Vector2(0.13, 0.52), Vector2(0.0, 0.52)])
	add_child(Shapes.instance(Forms.lathe("paper_lamp", line, 16), light(LANTERN, 2.6), Vector3(p.x, 1.04, p.y)))
	for high: float in [1.03, 1.57]:
		var rim := Node3D.new()
		rim.position = Vector3(p.x, high - 0.03, p.y)
		add_child(rim)
		_drum(rim, 0.15, 0.06, 0.0, dark(), 16)
	_box(Vector3(0.05, 0.22, 0.05), Vector3(p.x, 0.9, p.y), flat(Color(0.8, 0.2, 0.18)))
	_lamp(Vector3(p.x - out.x * 0.5, 1.7, p.y - out.y * 0.5), Color(1.0, 0.62, 0.45), 1.9, 6.0)


# --- 뒤쪽의 제련소 ---

func _backdrop() -> void:
	var made := 0
	for i in _floor.outer.size():
		var a := _floor.outer[i]
		var b := _floor.outer[(i + 1) % _floor.outer.size()]
		if absf(a.y - b.y) > 0.5 or absf(a.x - b.x) < 5.0 or _floor.contains(Vector3((a.x + b.x) * 0.5, 0, a.y - 0.3)):
			continue
		var count := maxi(roundi(absf(a.x - b.x) / 9.0), 1)
		for k in count:
			var wide := absf(a.x - b.x) / count
			var x := minf(a.x, b.x) + wide * (k + 0.5)
			if not _clear_behind(x, a.y - 1.0, wide, 12.0):
				continue
			match (made + _floor.outer.size()) % 3:
				0:
					_furnace(Vector3(x, 0, a.y - 4.8), wide - 0.8)
				1:
					_works(Vector3(x, 0, a.y - 4.4), wide - 0.6)
				_:
					_shrine(Vector3(x, 0, a.y - 4.6), wide - 0.8)
			made += 1


## 아궁이가 빛나는 용광로. 옆으로 쇳물이 흘러내린다
func _furnace(at: Vector3, wide: float) -> void:
	_box(Vector3(wide, 9.0, 4.0), at + Vector3(0, -2.4, -1.0), dark())
	_box(Vector3(wide + 0.3, 0.3, 4.3), at + Vector3(0, 2.15, -1.0), iron())
	# 기와지붕을 뚫고 나온 굴뚝
	_form(Forms.roof(0.26), at + Vector3(0, 2.24, -1.1), Vector3(wide + 1.5, 1.5, 5.6), tile())
	_box(Vector3(wide * 0.5, 0.2, 0.3), at + Vector3(0, 3.66, -1.1), dark())
	for k in 3:
		_chimney(at + Vector3((k - 1) * wide * 0.28, 2.0, -2.0), 0.62, 4.0 - k * 0.7)
	var mouth := minf(wide * 0.42, 3.4)
	_box(Vector3(mouth + 0.6, 2.0, 0.3), at + Vector3(-wide * 0.16, 0.6, 1.05), iron())
	_box(Vector3(mouth, 1.5, 0.2), at + Vector3(-wide * 0.16, 0.6, 1.15), light(Color(1.0, 0.42, 0.12), 1.6))
	for k in 4:
		_box(Vector3(0.14, 1.6, 0.16), at + Vector3(-wide * 0.16 + (k - 1.5) * mouth * 0.27, 0.6, 1.24), dark())
	# 쇳물 홈통
	_box(Vector3(1.5, 0.4, 1.4), at + Vector3(wide * 0.3, 1.2, 1.4), iron())
	_box(Vector3(1.0, 0.1, 1.5), at + Vector3(wide * 0.3, 1.42, 1.4), light(MELT[1], 1.6))
	_fall(Vector2(1.0, 8.6), at + Vector3(wide * 0.3, -2.9, 2.16), 0.0, 0.6, null, MELT)
	_lamp(at + Vector3(0, 1.0, 3.2), HOT, 3.0, 8.0)


## 짙은 기와
static func tile() -> StandardMaterial3D:
	if not _mats.has("roof_tile"):
		_mats["roof_tile"] = _tiles(Color(0.3, 0.2, 0.3), Color(0.12, 0.07, 0.13), 8, 6, false)
	return _mats["roof_tile"]


## 테를 두른 굴뚝. 입구가 달아올라 있다
func _chimney(at: Vector3, wide: float, tall: float) -> void:
	_form(Forms.lathe("chimney", PackedVector2Array([Vector2(1.25, 0), Vector2(1.22, 0.06), Vector2(1.04, 0.08), Vector2(0.96, 0.4), Vector2(1.06, 0.42), Vector2(1.06, 0.47), Vector2(0.95, 0.49), Vector2(0.86, 0.86), Vector2(1.08, 0.9), Vector2(1.08, 1.0), Vector2(0.84, 1.0), Vector2(0.8, 0.9)]), 22), at, Vector3(wide, tall, wide), iron())
	var mouth := Node3D.new()
	mouth.position = at
	add_child(mouth)
	_drum(mouth, wide * 0.84, 0.05, tall * 0.93, light(HOT, 1.8), 20)


## 맞물려 도는 톱니바퀴
func _works(at: Vector3, wide: float) -> void:
	_box(Vector3(wide, 8.0, 2.4), at + Vector3(0, -3.3, -1.6), dark())
	_box(Vector3(wide + 0.2, 0.26, 2.7), at + Vector3(0, 0.8, -1.6), iron())
	_gear(at + Vector3(-wide * 0.2, 1.0, 0), 1.9, 0.5, 0.0)
	_gear(at + Vector3(-wide * 0.2 + 3.1, 0.1, 0.1), 1.25, -0.76, 0.2)
	for k in 2:
		_box(Vector3(0.5, 4.0, 0.5), at + Vector3((k * 2 - 1) * (wide * 0.5 - 0.5), 1.4, -1.0), iron())
	_box(Vector3(wide, 0.4, 0.5), at + Vector3(0, 3.3, -1.0), iron())
	for k in 3:
		_box(Vector3(0.22, 0.22, 0.12), at + Vector3((k - 1) * wide * 0.26, 3.3, -0.72), light(Color(1.0, 0.7, 0.4), 2.0))


func _gear(at: Vector3, reach: float, speed: float, turn: float) -> void:
	var gear := Node3D.new()
	gear.position = at
	gear.rotation.z = turn
	add_child(gear)
	_form(Forms.gear(maxi(int(reach * 7.0), 8), 0.36 / reach), Vector3.ZERO, Vector3.ONE * reach, iron(), 0.0, gear)
	# 안쪽은 파인 것처럼 어둡게, 그 위로 살과 테
	for layer: Array in [[0.7, 0.4, dark()], [0.28, 0.54, iron()], [0.14, 0.6, light(Color(0.85, 0.5, 0.32), 0.5)]]:
		var disc := _form(Forms.drum(1.0, 1.0, 1.0, 28), Vector3.ZERO, Vector3(reach * float(layer[0]), layer[1], reach * float(layer[0])), layer[2], 0.0, gear)
		disc.rotation.x = PI * 0.5
	for i in 6:
		var a := TAU * i / 6.0
		_box(Vector3(reach * 0.52, reach * 0.13, 0.46), Vector3(cos(a), sin(a), 0) * reach * 0.46, iron(), 0.0, gear).rotation.z = a
	for i in 12:
		var a := TAU * (i + 0.5) / 12.0
		_form(Forms.blob(0, 0.0, 8), Vector3(cos(a) * reach * 0.76, sin(a) * reach * 0.76, 0.18), Vector3.ONE * 0.06, dark(), 0.0, gear)
	_gears.append({"node": gear, "speed": speed})


## 붉은 풀이 자란 바위와 붉은 문
func _shrine(at: Vector3, wide: float) -> void:
	_box(Vector3(wide, 8.0, 3.6), at + Vector3(0, -4.3, -0.6), dark())
	_box(Vector3(wide - 0.6, 0.3, 3.2), at + Vector3(0, -0.2, -0.6), flat(Color(0.3, 0.07, 0.12)))
	var red := flat(Color(0.72, 0.16, 0.16))
	var span := minf(wide * 0.5, 3.4)
	for side: float in [-1.0, 1.0]:
		var post := Node3D.new()
		post.position = at + Vector3(side * span * 0.5, -0.2, -0.9)
		post.rotation.z = side * 0.035
		add_child(post)
		_drum(post, 0.2, 3.2, 0.0, red, 16, 0.16)
		_drum(post, 0.29, 0.42, 0.0, dark(), 16, 0.25)
	# 양 끝이 들린 윗대
	_form(_beam(span + 1.5, 0.28), at + Vector3(0, 2.98, -0.9), Vector3(1, 1, 0.42), red)
	_form(_beam(span + 2.0, 0.17), at + Vector3(0, 3.26, -0.9), Vector3(1, 1, 0.62), dark())
	_box(Vector3(span + 0.5, 0.22, 0.28), at + Vector3(0, 2.4, -0.9), red)
	_box(Vector3(0.5, 0.5, 0.12), at + Vector3(0, 2.72, -0.86), flat(Color(0.86, 0.72, 0.4)))
	# 금줄과 흰 종이
	for i in 7:
		var t := i / 6.0 * 2.0 - 1.0
		_form(Forms.blob(0, 0.0, 8), at + Vector3(t * span * 0.45, 2.02 + 0.2 * t * t, -0.8), Vector3(span * 0.09, 0.075, 0.075), flat(Color(0.86, 0.76, 0.5)))
		if i % 2 == 1:
			_box(Vector3(0.14, 0.34, 0.02), at + Vector3(t * span * 0.45, 1.8 + 0.2 * t * t, -0.78), flat(Color(0.97, 0.95, 0.92)))
	for i in 4:
		_form(Forms.blob(i, 0.2, 10), at + Vector3((i - 1.5) * wide * 0.3, 0.0, 0.9 - 0.3 * (i % 2)), Vector3(0.5, 0.3, 0.36), dark(), i)
	_grass(at + Vector3(0, -0.05, -0.4), Vector2(wide - 0.8, 2.6), int(wide * 16.0))
	_lamp(at + Vector3(0, 1.6, 1.0), Color(1.0, 0.42, 0.4), 1.6, 6.0)


## 양 끝이 살짝 들린 들보(두께 1)
static func _beam(wide: float, tall: float) -> Mesh:
	var line := PackedVector2Array()
	for i in 13:
		var t := i / 12.0 * 2.0 - 1.0
		line.append(Vector2(t * wide * 0.5, 0.26 * pow(absf(t), 2.6)))
	for i in 13:
		var t := 1.0 - i / 12.0 * 2.0
		line.append(Vector2(t * (wide * 0.5 + 0.08), tall + 0.3 * pow(absf(t), 2.6)))
	return Forms.extrude("beam%.2f_%.2f" % [wide, tall], line, 1.0, 0.0)


func _grass(at: Vector3, size: Vector2, amount: int) -> void:
	for i in int(amount / 3.0):
		var tall := _rng.randf_range(0.5, 0.95)
		_heap(Forms.fronds(i % 4, 8, 0.09, 0.55), _put(at + Vector3((_rng.randf() - 0.5) * size.x, 0, (_rng.randf() - 0.5) * size.y), Vector3(tall * 0.62, tall, tall * 0.62), _rng.randf() * TAU), Forms.foliage([Color(0.72, 0.1, 0.17), Color(0.85, 0.2, 0.18), Color(0.55, 0.06, 0.16)][i % 3], false, 0.06, 0.25), false)
	_flush()


# --- 옆과 아래 ---

## 방의 양옆을 지나는 컨베이어. 달군 쇳덩이가 실려 간다
func _belts() -> void:
	for side: float in [-1.0, 1.0]:
		var x := side * (_floor.half.x + 3.6)
		var length := _floor.half.y * 2.0 + 14.0
		_box(Vector3(2.0, 0.3, length), Vector3(x, -1.5, -3.0), dark())
		for edge: float in [-1.0, 1.0]:
			_box(Vector3(0.18, 0.5, length), Vector3(x + edge * 1.05, -1.35, -3.0), iron())
		for i in int(length / 5.0):
			_box(Vector3(0.5, 6.0, 0.5), Vector3(x, -4.6, -3.0 - length * 0.5 + 2.5 + i * 5.0), dark())
		var count := int(length / 4.5)
		for i in count:
			var hot := i % 3 != 2
			var node := _box(Vector3(0.9, 0.5, 1.2), Vector3(x, -1.08, 0), light(Color(1.0, 0.42, 0.14), 1.1) if hot else iron())
			_loads.append({"node": node, "from": -3.0 - length * 0.5, "length": length, "at": i * length / count})


## 멀리 보이는 굴뚝과 철탑
func _far() -> void:
	var number := 0
	for i in range(-8, 9):
		for j in range(-6, 4):
			var at := Vector2(i * 7.0 + _rng.randf_range(-2, 2), j * 8.0 - 6.0 + _rng.randf_range(-2, 2))
			var behind := at.y < -_floor.half.y - 11.0
			if absf(at.x) < _floor.half.x + 7.0 and not behind:
				continue
			var top := _rng.randf_range(-5.5, -3.0)
			if behind:
				top = _rng.randf_range(-3.0, 3.5)
			_hall(Vector3(at.x, top, at.y), Vector2(_rng.randf_range(2.4, 4.4), _rng.randf_range(2.4, 4.0)), number)
			number += 1
	_flush()


## 쇳물 위에 선 공장 건물: 기와를 얹은 누각, 굴뚝, 허리가 잘록한 냉각탑. at은 몸통 윗면의 자리
func _hall(at: Vector3, wide: Vector2, number: int) -> void:
	var window := light(Color(1.0, 0.55, 0.22), 1.1)
	match number % 4:
		0, 1:
			for k in 2 + number % 2:
				var part := 1.0 - 0.26 * k
				var y := at.y + k * 1.75
				var size := Vector3(wide.x * part, 12.0 if k == 0 else 1.6, wide.y * part)
				_heap(Forms.unit_block(size), _put(Vector3(at.x, y - size.y * 0.5, at.z) if k == 0 else Vector3(at.x, y - 0.7, at.z), size), dark(), false)
				_heap(Forms.roof(0.26), _put(Vector3(at.x, y, at.z), Vector3(wide.x * part + 1.3, 0.95, wide.y * part + 1.3)), tile(), false)
				# 불 켜진 창살
				for side in 3:
					var pane := Vector3(0.3 * part + 0.1, 0.42, 0.06)
					_heap(Forms.unit_block(pane), _put(Vector3(at.x + (side - 1) * wide.x * part * 0.28, y - 0.55, at.z + wide.y * part * 0.5 + 0.02), pane), window, false)
		2:
			_heap(Forms.lathe("cooling", PackedVector2Array([Vector2(1.3, 0), Vector2(1.12, 0.25), Vector2(0.86, 0.6), Vector2(0.8, 0.78), Vector2(0.88, 1.0), Vector2(0.8, 1.0), Vector2(0.72, 0.8)]), 26), _put(at - Vector3(0, 9.0, 0), Vector3(wide.x * 0.62, 9.6, wide.x * 0.62)), dark(), false)
			_heap(Forms.drum(1.0, 1.0, 1.0, 24), _put(at + Vector3(0, -0.6, 0), Vector3(wide.x * 0.48, 0.1, wide.x * 0.48)), light(HOT, 1.2), false)
		_:
			var base := Vector3(wide.x, 10.0, wide.y)
			_heap(Forms.unit_block(base), _put(at - Vector3(0, 5.4, 0), base), dark(), false)
			for k in 2:
				var foot := at + Vector3((k - 0.5) * wide.x * 0.5, -0.5, 0)
				_heap(Forms.lathe("chimney", PackedVector2Array([Vector2(1.25, 0), Vector2(1.22, 0.06), Vector2(1.04, 0.08), Vector2(0.96, 0.4), Vector2(1.06, 0.42), Vector2(1.06, 0.47), Vector2(0.95, 0.49), Vector2(0.86, 0.86), Vector2(1.08, 0.9), Vector2(1.08, 1.0), Vector2(0.84, 1.0), Vector2(0.8, 0.9)]), 22), _put(foot, Vector3(0.46, 3.6 - k * 0.9, 0.46)), iron(), false)
				_heap(Forms.drum(1.0, 1.0, 1.0, 20), _put(foot + Vector3(0, (3.6 - k * 0.9) * 0.93, 0), Vector3(0.38, 0.06, 0.38)), light(HOT, 1.8), false)
			var pipe := Vector3(wide.x + 1.0, 0.3, 0.3)
			_heap(Forms.limb(0), _put(at + Vector3(0, -0.9, wide.y * 0.5 + 0.1), Vector3(pipe.x, 0.16, 0.12)), iron(), false)


