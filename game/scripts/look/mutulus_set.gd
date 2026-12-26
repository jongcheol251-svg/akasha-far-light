class_name MutulusSet
extends StageSet
## 무툴루스의 2.5D 배경: 거대한 나무가 하늘을 가린 숲. 이끼 낀 흙바닥, 굵은 뿌리, 옛 엘프 왕국의 폐허, 빛나는 버섯, 개울, 나뭇잎 사이의 빛줄기.
## 밝은 흙은 걸을 수 있는 자리, 그 밖의 덤불과 나무는 갈 수 없는 자리다

const UNDER := -1.1
const GLOW := Color(0.55, 1.0, 0.55)
const SHROOM := Color(0.45, 0.95, 0.85)
const LANTERN_EVERY := 10.0


func night() -> Environment:
	var e := dusk(Color(0.03, 0.07, 0.05), Color(0.52, 0.64, 0.5), Color(0.14, 0.26, 0.16))
	e.fog_density = 0.006
	e.fog_height = -12.0
	return e


## 나뭇잎을 지나온 늦은 햇빛
func moon() -> Array:
	return [Vector3(-54, 36, 0), Color(1.0, 0.95, 0.76), 0.8]


func gate(open: bool) -> Material:
	return light(Color(0.95, 0.72, 0.3), 0.7) if open else frame()


func frame() -> StandardMaterial3D:
	return blocks()


## 거대한 그루터기나, 이끼가 덮은 옛 왕국의 석상 받침
func pillar(parent: Node3D, radius: float, rng: RandomNumberGenerator) -> void:
	var skin := bright(bark(), Color(1.9, 1.8, 1.6))
	var moss := flat(Color(0.36, 0.56, 0.24))
	if rng.randi() % 5 < 3:
		_drum(parent, radius, 0.3, 0.0, skin, 9, radius * 0.86)
		_drum(parent, radius * 0.86, 0.92, 0.28, skin, 9, radius * 0.8)
		# 나이테
		for i in 4:
			_drum(parent, radius * (0.74 - 0.18 * i), 0.03, 1.2 + 0.012 * i, flat(Color(0.8, 0.66, 0.42) if i % 2 == 0 else Color(0.58, 0.43, 0.26)), 9)
		# 뿌리
		for i in 6:
			var turn := TAU * i / 6.0 + rng.randf() * 0.5
			var root := _box(Vector3(radius * 0.3, 0.26, radius * 0.75), Vector3(sin(turn) * radius * 0.88, 0.12, cos(turn) * radius * 0.88), skin, turn, parent)
			root.rotation.x = 0.28
		# 옆에 돋은 빛나는 버섯
		for i in 4:
			var turn := rng.randf_range(-1.3, 1.3) + (PI if i == 3 else 0.0)
			var at := Vector3(sin(turn), 0, cos(turn)) * radius * 0.86 + Vector3(0, 0.45 + 0.2 * i, 0)
			_box(Vector3(0.34, 0.08, 0.26), at, light(SHROOM, 0.9), turn, parent)
			_box(Vector3(0.22, 0.06, 0.18), at + Vector3(0, 0.07, 0), light(SHROOM.lightened(0.4), 1.0), turn, parent)
		for i in 5:
			var turn := rng.randf() * TAU
			_box(Vector3(0.36, 0.07, 0.3), Vector3(sin(turn) * radius * 0.6, 1.24, cos(turn) * radius * 0.6), moss, turn, parent)
	else:
		var stone := bright(blocks(), Color(1.8, 1.8, 1.6))
		_drum(parent, radius, 0.22, 0.0, stone, 8)
		_box(Vector3(radius * 1.2, 0.95, radius * 1.2), Vector3(0, 0.68, 0), stone, 0.3, parent)
		_box(Vector3(radius * 1.42, 0.16, radius * 1.42), Vector3(0, 1.2, 0), stone, 0.3, parent)
		_box(Vector3(radius * 0.5, 0.5, 0.05), Vector3(sin(0.3) * radius * 0.61, 0.72, cos(0.3) * radius * 0.61), light(GLOW, 0.8), 0.3, parent)
		# 감아 오르는 덩굴
		for i in 14:
			var turn := i * 0.62
			_box(Vector3(0.24, 0.13, 0.15), Vector3(sin(turn) * radius * 0.82, 0.2 + i * 0.08, cos(turn) * radius * 0.82), leaf(i), turn, parent)
		for i in 7:
			_box(Vector3(0.36, 0.13, 0.36), Vector3(rng.randf_range(-0.5, 0.5) * radius, 1.33, rng.randf_range(-0.5, 0.5) * radius), moss if i % 2 == 0 else leaf(2), rng.randf() * TAU, parent)


func water() -> Color:
	return Color(0.14, 0.55, 0.5, 0.72)


## 옛 왕국의 이끼 낀 돌
static func blocks() -> StandardMaterial3D:
	if not _mats.has("elf"):
		_mats["elf"] = _tiles(Color(0.42, 0.45, 0.37), Color(0.13, 0.2, 0.11), 2, 17, true)
	return _mats["elf"]


static func bark() -> StandardMaterial3D:
	if not _mats.has("bark"):
		_mats["bark"] = _tiles(Color(0.3, 0.21, 0.14), Color(0.17, 0.11, 0.08), 4, 23, true)
	return _mats["bark"]


## 싸우는 바닥: 이끼와 흙이 얼룩진 오솔길. 위험 표시가 먼저 보이도록 어둡고 색이 적다
static func trail() -> StandardMaterial3D:
	if not _mats.has("trail"):
		_mats["trail"] = _soil(Color(0.2, 0.25, 0.15), Color(0.26, 0.28, 0.18), Color(0.32, 0.29, 0.2), 41)
	return _mats["trail"]


## 싸우는 바닥 밖의 덤불
static func brush() -> StandardMaterial3D:
	if not _mats.has("brush"):
		_mats["brush"] = _soil(Color(0.05, 0.1, 0.06), Color(0.07, 0.14, 0.08), Color(0.1, 0.19, 0.09), 43)
	return _mats["brush"]


static func leaf(number: int) -> StandardMaterial3D:
	return flat([Color(0.13, 0.27, 0.12), Color(0.18, 0.35, 0.14), Color(0.25, 0.42, 0.16), Color(0.1, 0.22, 0.13)][posmod(number, 4)])


func build() -> void:
	super()
	var deck := MeshInstance3D.new()
	deck.mesh = _floor.mesh()
	deck.material_override = trail()
	add_child(deck)
	_box(Vector3(190, 0.4, 150), Vector3(0, UNDER - 0.2, -15), brush())
	_brook()
	var spare := LANTERN_EVERY * 0.5
	for loop: PackedVector2Array in [_floor.outer] + _floor.holes:
		for i in loop.size():
			spare = _edge(loop[i], loop[(i + 1) % loop.size()], spare, loop == _floor.outer)
	for hole in _floor.holes:
		_grove(hole)
	_backs()
	_giants()
	_bushes()
	_flush()
	_shafts(Color(1.0, 0.95, 0.7))
	_sparks(GLOW, 1.8, 52, Vector3(0, 0.2, 0), Vector3(_floor.half.x + 5.0, 0.4, _floor.half.y + 3.0), 0.35)
	Clutter.fill(self, "mutulus")


func _wet_at(p: Vector2) -> bool:
	return _floor.is_wet(Vector3(p.x, 0, p.y))


## 방을 지나는 개울
func _brook() -> void:
	for loop in _floor.shallows:
		var shores := PackedVector4Array()
		for i in loop.size():
			var b := loop[(i + 1) % loop.size()]
			shores.append(Vector4(loop[i].x, loop[i].y, b.x, b.y))
		var node := MeshInstance3D.new()
		node.mesh = Terrain._sheet(loop)
		node.position.y = 0.012
		node.material_override = _liquid(shores, true)
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)


# --- 가장자리 ---

## 흙턱을 따라 구불거리는 뿌리와 낮은 돌, 사이사이에 빛나는 버섯 등
func _edge(a: Vector2, b: Vector2, spare: float, lamps: bool) -> float:
	var length := a.distance_to(b)
	var side := _side(a, b)
	var node: Node3D = side[0]
	var away: float = side[1]
	var out: Vector2 = side[2]
	var along := (b - a) / length
	_box(Vector3(length + 0.3, 1.6, 0.7), Vector3(0, -0.81, 0.34 * away), bark(), 0.0, node)
	var walk := 0.0
	var number := 0
	while walk < length:
		var wide := minf(_rng.randf_range(0.8, 1.9), length - walk)
		var p := a + along * (walk + wide * 0.5) + out * 0.28
		walk += wide
		number += 1
		if wide < 0.25:
			continue
		var turn := -along.angle() + _rng.randf_range(-0.14, 0.14)
		if _wet_at(p - out * 0.5):
			# 개울이 빠져나가는 자리의 징검돌
			_pile(Vector3(wide * 0.6, 0.3, 0.4), Vector3(p.x, 0.05, p.y), blocks(), turn)
		elif number % 4 == 0:
			_pile(Vector3(wide * 0.9, _rng.randf_range(0.3, 0.46), 0.44), Vector3(p.x, 0.17, p.y), blocks(), turn)
		else:
			var thick := _rng.randf_range(0.26, 0.42)
			_pile(Vector3(wide * 1.12, thick, thick), Vector3(p.x, thick * 0.4, p.y), bark(), turn, _rng.randf_range(-0.3, 0.3))
			if number % 3 == 0:
				_pile(Vector3(wide * 0.6, 0.08, 0.34), Vector3(p.x, thick * 0.9, p.y), leaf(number), turn)
	if not lamps:
		return spare
	while spare < length:
		var p := a + along * spare
		if not _wet_at(p) and not _floor.doors.any(func(d: Vector2) -> bool: return d.distance_to(p) < 2.6):
			_shroom(p + out * 0.75, out)
			spare += LANTERN_EVERY
		else:
			spare += 1.5
	return spare - length


## 사람만 한 빛나는 버섯
func _shroom(p: Vector2, out: Vector2) -> void:
	var tall := 0.75 if out.y > 0.3 else _rng.randf_range(1.0, 1.5)
	_pile(Vector3(0.22, tall + 1.0, 0.22), Vector3(p.x, tall * 0.5 - 0.5, p.y), flat(Color(0.72, 0.74, 0.6)), 0.3, 0.06)
	_pile(Vector3(0.95, 0.2, 0.95), Vector3(p.x, tall, p.y), light(SHROOM.darkened(0.45), 0.5), 0.4)
	_pile(Vector3(0.6, 0.2, 0.6), Vector3(p.x, tall + 0.17, p.y), light(SHROOM.darkened(0.12), 0.7), 0.9)
	for i in 4:
		var way := i * PI * 0.5 + 0.5
		_pile(Vector3(0.16, 0.05, 0.16), Vector3(p.x + sin(way) * 0.33, tall + 0.11, p.y + cos(way) * 0.33), light(Color(0.95, 1.0, 0.85), 1.2), way)
	_lamp(Vector3(p.x - out.x * 0.7, tall + 0.6, p.y - out.y * 0.7), SHROOM, 1.7, 6.0)


# --- 나무와 폐허 ---

## 상자를 겹친 나무 한 그루. wide: 줄기의 굵기, tall: 줄기의 높이
func _tree(at: Vector3, wide: float, tall: float, number: int) -> void:
	_pile(Vector3(wide, tall, wide), at + Vector3(0, tall * 0.5, 0), bark(), number * 0.7)
	for i in 4:
		# 땅으로 퍼지는 뿌리
		var way := number * 0.7 + i * PI * 0.5
		_pile(Vector3(wide * 0.5, wide * 0.45, wide * 1.3), at + Vector3(sin(way), 0.12, cos(way)) * wide * 0.8, bark(), way, 0.3)
	_crown(at + Vector3(0, tall + wide * 0.8, 0), wide * 1.9 + 0.9, number)


## 잎 덩이: 작은 상자를 둥글게 쌓는다. 위로 갈수록 밝다
func _crown(at: Vector3, reach: float, number: int) -> void:
	for level: Array in [[-0.32, 0.86, 7], [0.0, 1.0, 9], [0.36, 0.74, 6], [0.66, 0.32, 3]]:
		var count: int = level[2]
		for i in count:
			var way := number * 0.9 + float(level[0]) * 3.0 + i * TAU / count
			var size := reach * _rng.randf_range(0.42, 0.62)
			var off := Vector3(sin(way), 0, cos(way)) * reach * float(level[1]) * 0.72
			_pile(Vector3(size, size * 0.72, size), at + off + Vector3(0, float(level[0]) * reach + _rng.randf_range(-0.1, 0.1) * reach, 0), leaf(3 if level[0] < -0.1 else ((i + number) % 2 if level[0] < 0.3 else 1 + i % 2)), way + _rng.randf_range(-0.5, 0.5))
	_pile(Vector3(reach * 1.1, reach * 0.9, reach * 1.1), at, leaf(3), number)


## 덤불 하나: 크고 작은 상자 넷
func _bush(at: Vector3, size: float, number: int) -> void:
	for i in 4:
		var way := number * 1.3 + i * 1.8
		var part: float = size * [0.8, 0.62, 0.55, 0.42][i]
		_pile(Vector3(part, part * 0.8, part), at + Vector3(sin(way) * size * 0.34, part * 0.3 + (size * 0.34 if i == 3 else 0.0), cos(way) * size * 0.34), leaf(number + i), way)


## 방 한가운데의 빈자리(구멍)를 메우는 덤불과 폐허. 사람을 가리지 않게 낮다
func _grove(hole: PackedVector2Array) -> void:
	var low := Vector2(INF, INF)
	var high := -low
	for p in hole:
		low = low.min(p)
		high = high.max(p)
	for i in 60:
		var p := Vector2(_rng.randf_range(low.x, high.x), _rng.randf_range(low.y, high.y))
		if not Geometry2D.is_point_in_polygon(p, hole) or RoomFloor._nearest(p, [hole]).distance_to(p) < 0.9:
			continue
		var size := _rng.randf_range(0.7, 1.4)
		match i % 5:
			0:
				_pile(Vector3(0.8, _rng.randf_range(0.8, 1.5), 0.8), Vector3(p.x, -0.1, p.y), blocks(), _rng.randf())
			1:
				_pile(Vector3(size * 1.6, 0.5, 0.5), Vector3(p.x, -0.2, p.y), bark(), _rng.randf() * TAU, 0.2)
			_:
				_bush(Vector3(p.x, UNDER + 0.4, p.y), size * 1.2, i)


## 뒤쪽 벽: 무너진 회랑과 큰 나무를 번갈아 세운다
func _backs() -> void:
	var made := 0
	for i in _floor.outer.size():
		var a := _floor.outer[i]
		var b := _floor.outer[(i + 1) % _floor.outer.size()]
		if absf(a.y - b.y) > 0.5 or absf(a.x - b.x) < 5.0 or _floor.contains(Vector3((a.x + b.x) * 0.5, 0, a.y - 0.3)):
			continue
		var count := maxi(roundi(absf(a.x - b.x) / 8.0), 1)
		for k in count:
			var wide := absf(a.x - b.x) / count
			var x := minf(a.x, b.x) + wide * (k + 0.5)
			if not _clear_behind(x, a.y - 1.0, wide):
				continue
			if made % 2 == 0:
				_arcade(Vector3(x, UNDER, a.y - 3.6), wide - 0.8, made)
			else:
				_tree(Vector3(x, UNDER, a.y - 4.4), 1.5, 5.4, made + 3)
			made += 1


## 옛 엘프 왕국의 회랑: 뾰족한 아치가 이어진다
func _arcade(at: Vector3, wide: float, number: int) -> void:
	_pile(Vector3(wide, 1.3, 2.2), at + Vector3(0, 0.65, 0), blocks())
	var count := maxi(int(wide / 2.2), 2)
	for i in count:
		var x := (float(i) / (count - 1) - 0.5) * (wide - 1.2)
		var whole := hash([number, i, 5]) % 100 < 70
		var tall := 3.0 if whole else 0.8 + hash([number, i]) % 100 / 100.0
		_pile(Vector3(0.62, tall, 0.62), at + Vector3(x, 1.3 + tall * 0.5, 0), blocks())
		if whole and i > 0:
			var gap := (wide - 1.2) / (count - 1)
			for way: float in [-1.0, 1.0]:
				# 두 돌이 맞댄 뾰족한 아치
				_box(Vector3(gap * 0.62, 0.42, 0.6), at + Vector3(x - gap * 0.5 + way * gap * 0.25, 4.3, 0), blocks()).rotation.z = -way * 0.62
		if i % 2 == number % 2:
			_pile(Vector3(0.5, tall * 0.8, 0.14), at + Vector3(x + 0.1, 1.3 + tall * 0.5, 0.36), leaf(i + number), 0.0)


## 멀리 늘어선 거목. 줄기만 보일 만큼 크다
func _giants() -> void:
	var z := -_floor.half.y - 12.0
	var x := -48.0
	var number := 0
	while x < 48.0:
		var wide := _rng.randf_range(2.6, 4.6)
		var at := Vector3(x, UNDER, z - _rng.randf_range(0.0, 6.0))
		_pile(Vector3(wide, 22.0, wide), at + Vector3(0, 11.0, 0), bark(), _rng.randf())
		_pile(Vector3(wide * 0.5, 3.6, wide * 0.5), at + Vector3(wide * 0.6, 1.0, wide * 0.4), bark(), 0.6, 0.4)
		for i in 3:
			var tone := light(SHROOM.darkened(0.2), 1.1)
			_pile(Vector3(0.9, 0.16, 0.6), at + Vector3(_rng.randf_range(-0.4, 0.4) * wide, 1.6 + i * 1.4, wide * 0.6), tone, 0.2)
		if number % 3 == 1:
			_lamp(at + Vector3(0, 2.6, wide * 0.5 + 1.8), SHROOM, 1.6, 8.0)
		x += wide + _rng.randf_range(2.0, 5.0)
		number += 1
	_mist(Vector3(0, UNDER + 0.9, z + 3.0), _floor.half.x * 2.4, Color(0.72, 0.9, 0.7, 0.1))


## 둘레의 나무와 덤불. 앞쪽은 낮게 두어 싸움을 가리지 않는다
func _bushes() -> void:
	var trees: Array[Vector3] = []
	for i in 260:
		var at := Vector3(_rng.randf_range(-1.0, 1.0) * (_floor.half.x + 13.0), UNDER, _rng.randf_range(-_floor.half.y - 8.0, _floor.half.y + 8.0))
		var flat_at := Vector2(at.x, at.z)
		var gap := RoomFloor._nearest(flat_at, [_floor.outer]).distance_to(flat_at)
		if _floor.contains(at) or gap < 1.6 or Geometry2D.is_point_in_polygon(flat_at, _floor.outer):
			continue
		# 이 자리의 뒤(화면 위쪽)에 방이 있으면 낮은 것만
		var front := range(1, 9).any(func(k: int) -> bool: return _floor.contains(at + Vector3(0, 0, -1.6 * k)))
		if not front and gap > 3.6 and trees.size() < 16 and trees.all(func(t: Vector3) -> bool: return t.distance_to(at) > 4.0) and absf(at.x) > _floor.half.x * 0.6:
			trees.append(at)
			_tree(at, _rng.randf_range(0.7, 1.2), _rng.randf_range(2.6, 4.2), i)
			continue
		var size := _rng.randf_range(0.8, 1.7) * (0.75 if front else 1.0)
		_bush(at, size * 1.25, i)
		if i % 6 == 0:
			_pile(Vector3(0.24, 0.12, 0.24), at + Vector3(size * 0.4, size * 0.72, 0.2), light(Color(0.95, 0.5, 0.7), 0.8), _rng.randf())
