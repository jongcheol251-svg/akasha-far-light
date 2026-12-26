class_name OhsoneSet
extends StageSet
## 오숀의 2.5D 배경: 빛나는 바다 위의 무너진 신전. 돌판 바닥, 얕은 물길, 화로, 기둥, 폭포, 빛줄기.
## 돌은 걸을 수 있는 섬, 밝은 얕은 물은 건널 수 있는 물길, 어두운 물은 갈 수 없는 바다다.

const SEA := -0.45
const FIRE := Color(1.0, 0.56, 0.2)
const GLOW := Color(0.35, 0.95, 0.9)
const BRAZIER_EVERY := 9.0
const MAX_RIPPLES := 20

var _flames: Array[Dictionary] = []
var _ripples: Array[MeshInstance3D] = []
var _clock: float = 0.0


func night() -> Environment:
	var e := dusk(Color(0.02, 0.1, 0.14), Color(0.4, 0.62, 0.68), Color(0.1, 0.34, 0.4))
	e.fog_density = 0.006
	e.fog_height = -20.0
	return e


func moon() -> Array:
	return [Vector3(-50, 38, 0), Color(0.78, 0.96, 1.0), 0.75]


func gate(open: bool) -> Material:
	return light(Color(0.95, 0.62, 0.26), 0.7) if open else frame()


func frame() -> StandardMaterial3D:
	return blocks()


## 부러진 신전 기둥이나, 산호가 뒤덮은 바위
func pillar(parent: Node3D, radius: float, rng: RandomNumberGenerator) -> void:
	var stone := bright(blocks(), Color(1.75, 1.72, 1.6))
	if rng.randi() % 5 < 3:
		_box(Vector3(radius * 1.72, 0.2, radius * 1.72), Vector3(0, 0.1, 0), stone, 0.35, parent)
		_drum(parent, radius * 0.86, 0.14, 0.2, stone, 12)
		_form(Forms.stump(), Vector3(0, 0.34, 0), Vector3(radius * 0.72, 1.3, radius * 0.72), stone, 0.4, parent)
		_box(Vector3(radius * 0.7, 0.34, radius * 0.5), Vector3(radius * 0.62, 0.36, radius * 0.55), stone, 0.8, parent).rotation.x = 0.4
		for i in 5:
			var turn := rng.randf() * TAU
			_form(Forms.leaves(i % 3, 24, 0.55), Vector3(sin(turn) * radius * 0.78, 0.25 + rng.randf() * 0.25, cos(turn) * radius * 0.78), Vector3.ONE * 0.17, ivy(i), turn, parent)
	else:
		_form(Forms.crag(rng.randi() % 4), Vector3(0, 0.62, 0), Vector3(radius * 1.8, 0.7, radius * 1.8), bright(rock(), Color(1.9, 1.9, 1.8)), 0.5, parent)
		for i in 7:
			var turn := i * 2.39996
			_coral(Vector3(sin(turn), 0, cos(turn)) * radius * sqrt((i + 0.3) / 7.0) * 0.7 + Vector3(0, 0.6 - 0.02 * i, 0), rng.randf_range(0.5, 0.85), i, parent)


## 물길과 같은 빛깔
func water() -> Color:
	return Color(0.12, 0.66, 0.7, 0.72)


## 신전의 돌덩이
static func blocks() -> StandardMaterial3D:
	if not _mats.has("blocks"):
		_mats["blocks"] = _tiles(Color(0.45, 0.48, 0.46), Color(0.12, 0.17, 0.17), 2, 5, true)
	return _mats["blocks"]


static func rock() -> StandardMaterial3D:
	if not _mats.has("rock"):
		_mats["rock"] = _grain(Color(0.27, 0.36, 0.38), Color(0.1, 0.17, 0.19), 31, 1, 4.0)
	return _mats["rock"]


## 바위 위의 이끼와 바닷풀
static func moss() -> StandardMaterial3D:
	if not _mats.has("sea_moss"):
		_mats["sea_moss"] = _soil(Color(0.1, 0.27, 0.2), Color(0.14, 0.36, 0.24), Color(0.22, 0.44, 0.26), 19)
	return _mats["sea_moss"]


static func reed(number: int) -> ShaderMaterial:
	return Forms.foliage([Color(0.13, 0.42, 0.32), Color(0.22, 0.5, 0.3), Color(0.1, 0.34, 0.36)][number % 3], false, 0.05)


static func ivy(number: int) -> ShaderMaterial:
	return Forms.foliage([Color(0.1, 0.32, 0.24), Color(0.16, 0.42, 0.26), Color(0.25, 0.5, 0.28)][number % 3])


## 산호 한 무더기
func _coral(at: Vector3, size: float, number: int, parent: Node3D = null) -> void:
	var tone: Color = [Color(1.0, 0.45, 0.5), Color(1.0, 0.66, 0.35), GLOW][number % 3]
	_form(Forms.fronds(number % 4, 9, 0.2, 0.25), at, Vector3(size * 0.7, size, size * 0.7), Forms.foliage(tone, false, 0.03, 0.55), number, parent)


func build() -> void:
	super()
	var deck := MeshInstance3D.new()
	deck.mesh = _floor.mesh()
	deck.material_override = StoneFloor.material()
	add_child(deck)
	_water()
	var spare := BRAZIER_EVERY * 0.5
	for loop: PackedVector2Array in [_floor.outer] + _floor.holes:
		for i in loop.size():
			spare = _edge(loop[i], loop[(i + 1) % loop.size()], spare, loop == _floor.outer)
	_ruins()
	_cliffs()
	_islets()
	_shafts()
	_motes()
	Clutter.fill(self, "ohsone")


func _process(delta: float) -> void:
	_clock += delta
	for flame in _flames:
		var beat := sin(_clock * 9.0 + float(flame["shift"])) * 0.5 + sin(_clock * 14.3 + float(flame["shift"]) * 2.0) * 0.5
		(flame["fire"] as Node3D).scale = Vector3(1.0 - beat * 0.08, 1.0 + beat * 0.16, 1.0 - beat * 0.08)
		(flame["light"] as OmniLight3D).light_energy = 2.3 + beat * 0.25
	_wade()


# --- 물 ---

func _water() -> void:
	var walls := PackedVector4Array()
	for loop: PackedVector2Array in [_floor.outer] + _floor.holes:
		for i in loop.size():
			var b := loop[(i + 1) % loop.size()]
			walls.append(Vector4(loop[i].x, loop[i].y, b.x, b.y))
	var sea := MeshInstance3D.new()
	sea.mesh = PlaneMesh.new()
	(sea.mesh as PlaneMesh).size = Vector2(190, 150)
	sea.position = Vector3(0, SEA, -15)
	sea.material_override = _liquid(walls, false)
	sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sea)
	for loop in _floor.shallows:
		var shores := PackedVector4Array()
		for i in loop.size():
			var a := loop[i]
			var b := loop[(i + 1) % loop.size()]
			# 바다와 맞닿은 변에는 물가의 거품이 없다
			if not [a, b, (a + b) * 0.5].all(func(p: Vector2) -> bool: return RoomFloor._nearest(p, [_floor.outer] + _floor.holes).distance_to(p) < 0.05):
				shores.append(Vector4(a.x, a.y, b.x, b.y))
		var node := MeshInstance3D.new()
		node.mesh = Terrain._sheet(loop)
		node.position.y = 0.012
		node.material_override = _liquid(shores, true)
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)


## 물길에 선 사람 발밑의 잔물결
func _wade() -> void:
	var used := 0
	var people: Array = [game.hero] + game.enemies
	for actor: Actor in people:
		if used >= MAX_RIPPLES or actor.position.y > 0.3 or not is_instance_valid(actor) or (actor is Enemy and (actor as Enemy).dead) or not _floor.is_wet(actor.position):
			continue
		if used >= _ripples.size():
			var ring := MeshInstance3D.new()
			ring.mesh = Shapes.sector_mesh(1.0, 360.0, 0.9)
			ring.material_override = Look.flat(Color(0.75, 0.95, 0.95, 0.45))
			Look.calm(ring)
			add_child(ring)
			_ripples.append(ring)
		var beat := fmod(_clock * 0.9 + used * 0.37, 1.0)
		_ripples[used].visible = true
		_ripples[used].position = Vector3(actor.position.x, 0.03, actor.position.z)
		_ripples[used].scale = Vector3.ONE * (actor.radius + 0.15 + beat * 0.55)
		Look.tint(_ripples[used], Color(0.75, 0.95, 0.95, 0.5 * (1.0 - beat)))
		used += 1
	for i in range(used, _ripples.size()):
		_ripples[i].visible = false


# --- 가장자리 ---

## 마른 변에는 낮은 돌턱, 물길의 끝에는 바다로 넘치는 물과 말뚝
func _edge(a: Vector2, b: Vector2, spare: float, fires: bool) -> float:
	var length := a.distance_to(b)
	var along := (b - a) / length
	var out := Vector2(along.y, -along.x)
	var middle := (a + b) * 0.5
	if _floor.contains(Vector3(middle.x + out.x * 0.3, 0, middle.y + out.y * 0.3)):
		out = -out
	var steps := maxi(ceili(length / 0.5), 1)
	var from := 0.0
	var wet := _wet_at(a + along * (length / steps * 0.5) - out * 0.15)
	for i in range(1, steps + 1):
		var next := not wet if i == steps else _wet_at(a + along * (length / steps * (i + 0.5)) - out * 0.15)
		if next == wet:
			continue
		var to := length * i / steps
		var node := Node3D.new()
		var at := a + along * (from + to) * 0.5
		node.position = Vector3(at.x, 0, at.y)
		node.rotation.y = -along.angle()
		add_child(node)
		# 노드의 앞뒤 가운데 바깥쪽
		var away := signf(node.basis.z.x * out.x + node.basis.z.z * out.y)
		if wet:
			_weir(node, to - from, away)
		else:
			_kerb(node, to - from, away)
		from = to
		wet = next
	if not fires:
		return spare
	while spare < length:
		var p := a + along * spare
		if not _wet_at(p - out * 0.3) and not _floor.doors.any(func(d: Vector2) -> bool: return d.distance_to(p) < 2.6):
			_brazier(p + out * 0.62, out)
			spare += BRAZIER_EVERY
		else:
			spare += 1.5
	return spare - length


func _wet_at(p: Vector2) -> bool:
	return _floor.is_wet(Vector3(p.x, 0, p.y))


func _kerb(node: Node3D, length: float, away: float) -> void:
	_box(Vector3(length + 0.4, 3.0, 0.6), Vector3(0, -1.52, 0.29 * away), blocks(), 0.0, node)
	# 군데군데 무너진 돌턱
	var x := -length * 0.5 - 0.1
	while x < length * 0.5:
		var wide := minf(_rng.randf_range(1.0, 2.2), length * 0.5 + 0.1 - x)
		var tall := _rng.randf_range(0.26, 0.4) if _rng.randf() < 0.88 else 0.12
		if wide > 0.2:
			_box(Vector3(wide - 0.05, tall, 0.42), Vector3(x + wide * 0.5, tall * 0.5, 0.24 * away), blocks(), 0.0, node)
		x += wide


func _weir(node: Node3D, length: float, away: float) -> void:
	_box(Vector3(length, 3.0, 0.3), Vector3(0, -1.54, 0.13 * away), rock(), 0.0, node)
	_fall(Vector2(length, 0.6), Vector3(0, -0.27, 0.3 * away), 0.0, 0.5, node)
	# 여기까지만 갈 수 있다는 표시
	var posts := maxi(roundi(length / 1.8), 1)
	for i in posts + 1:
		_box(Vector3(0.2, 0.62, 0.2), Vector3((float(i) / posts - 0.5) * (length - 0.3), 0.2, 0.16 * away), blocks(), _rng.randf_range(-0.3, 0.3), node)
	_box(Vector3(length - 0.3, 0.05, 0.05), Vector3(0, 0.4, 0.16 * away), flat(Color(0.42, 0.34, 0.24)), 0.0, node)


func _brazier(p: Vector2, out: Vector2) -> void:
	_box(Vector3(0.6, 3.4, 0.6), Vector3(p.x, -1.1, p.y), blocks())
	_box(Vector3(0.8, 0.14, 0.8), Vector3(p.x, 0.62, p.y), blocks())
	var bowl := Forms.lathe("bowl", PackedVector2Array([Vector2(0, 0), Vector2(0.24, 0), Vector2(0.18, 0.06), Vector2(0.2, 0.1), Vector2(0.38, 0.2), Vector2(0.46, 0.33), Vector2(0.4, 0.33), Vector2(0.3, 0.22), Vector2(0, 0.2)]), 18)
	add_child(Shapes.instance(bowl, flat(Color(0.3, 0.22, 0.17)), Vector3(p.x, 0.69, p.y)))
	var fire := Node3D.new()
	fire.position = Vector3(p.x, 0.98, p.y)
	add_child(fire)
	for item: Array in [[0.3, 0.62, FIRE, 2.6], [0.17, 0.4, Color(1.0, 0.86, 0.45), 3.6]]:
		var cone := CylinderMesh.new()
		cone.bottom_radius = item[0]
		cone.top_radius = 0.02
		cone.height = item[1]
		cone.radial_segments = 10
		var node := Shapes.instance(cone, light(item[2], item[3]), Vector3(0, item[1] * 0.5, 0.06 if item[0] < 0.2 else 0.0))
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		fire.add_child(node)
	_flames.append({"fire": fire, "light": _lamp(Vector3(p.x - out.x * 0.5, 1.7, p.y - out.y * 0.5), Color(1.0, 0.62, 0.32), 2.3, 6.5), "shift": _rng.randf() * 10.0})


# --- 뒤쪽의 신전과 절벽 ---

func _column(at: Vector3, tall: float, whole: bool, wide: float = 0.5) -> void:
	_box(Vector3(wide * 2.7, 0.22, wide * 2.7), at + Vector3(0, 0.11, 0), blocks())
	_form(Forms.cushion(), at + Vector3(0, 0.2, 0), Vector3(wide * 0.92, 0.26, wide * 0.92), blocks())
	_form(Forms.column() if whole else Forms.stump(), at + Vector3(0, 0.42, 0), Vector3(wide, tall, wide), blocks(), tall * 5.0)
	if whole:
		_form(Forms.cushion(), at + Vector3(0, 0.66 + tall, 0), Vector3(wide * 0.86, -0.26, wide * 0.86), blocks())
		_box(Vector3(wide * 2.5, 0.2, wide * 2.5), at + Vector3(0, 0.74 + tall, 0), blocks())
	elif tall > 1.0:
		_form(Forms.leaves(int(tall * 10) % 3, 46, 0.42), at + Vector3(wide * 0.5, 0.42 + tall * 0.5, wide * 0.6), Vector3(0.36, 0.44, 0.24), ivy(1), tall)


func _ruins() -> void:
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
			if _clear_behind(x, a.y - 1.0, wide):
				if made % 3 == 1:
					_cascade(Vector3(x, SEA, a.y - 4.6), wide - 0.4)
				else:
					_temple(Vector3(x, SEA, a.y - 4.2), wide - 0.8, made)
				made += 1


## 물에 잠긴 신전의 한 토막: 단 위의 기둥 줄. 몇 개는 부러졌다
func _temple(at: Vector3, wide: float, number: int) -> void:
	_box(Vector3(wide, 0.5, 3.2), at + Vector3(0, 0.05, 0), blocks())
	_box(Vector3(wide - 0.5, 0.26, 2.7), at + Vector3(0, 0.42, 0), blocks())
	_box(Vector3(wide - 1.0, 0.24, 2.2), at + Vector3(0, 0.66, 0), blocks())
	var count := maxi(int(wide / 2.4), 2)
	var gap := (wide - 2.0) / (count - 1)
	var tops: Array[bool] = []
	var run := 0
	for i in count:
		var whole := hash([number, i, 7]) % 100 < 62
		tops.append(whole)
		var x := (float(i) / (count - 1) - 0.5) * (wide - 2.0)
		_column(at + Vector3(x, 0.7, 0), 2.5 if whole else 0.5 + (hash([number, i]) % 100) / 100.0 * 1.3, whole, 0.42)
		run = run + 1 if whole else 0
		if run >= 2:
			# 들보와 그 위의 처마돌
			_box(Vector3(gap + 0.8, 0.34, 0.9), at + Vector3(x - gap * 0.5, 4.2, 0), blocks())
			_box(Vector3(gap + 1.0, 0.14, 1.12), at + Vector3(x - gap * 0.5, 4.45, 0), blocks())
			for k in 4:
				_box(Vector3(0.16, 0.2, 0.06), at + Vector3(x - gap * (0.2 + 0.2 * k), 4.2, 0.46), bright(blocks(), Color(1.3, 1.3, 1.25)))
			# 늘어진 담쟁이
			for k in 3:
				_form(Forms.leaves((i + k) % 3, 46, 0.42), at + Vector3(x - gap * (0.15 + 0.32 * k), 4.42 - 0.22 * (k % 2), 0.42), Vector3(0.5, 0.36, 0.3), ivy(i + k), k)
	# 떨어진 돌과 기둥 토막
	for i in 4:
		var spot := at + Vector3(_rng.randf_range(-0.5, 0.5) * wide, 0.3, 1.6 + _rng.randf() * 0.5)
		if i == 0:
			_form(Forms.column(), spot, Vector3(0.36, 1.1, 0.36), blocks()).rotation = Vector3(PI * 0.5, _rng.randf() * 3.0, 0)
		else:
			_form(Forms.blob(i, 0.24, 10), spot, Vector3.ONE * _rng.randf_range(0.24, 0.46), blocks(), _rng.randf() * 3.0)


## 바위 턱 두 단을 타고 떨어지는 폭포
func _cascade(at: Vector3, wide: float) -> void:
	for step: Array in [[0.0, 1.9, 0.78], [-2.2, 3.6, 0.52]]:
		var z: float = step[0]
		var top: float = step[1]
		var flow: float = wide * step[2]
		_box(Vector3(wide, top + 3.0, 2.6), at + Vector3(0, top * 0.5 - 1.5, z - 1.4), rock())
		for side: float in [-1.0, 1.0]:
			var stone := (wide - flow) * 0.5 + 0.5
			var spot := at + Vector3(side * (wide - stone + 0.7) * 0.5, top + 0.55, z - 1.2)
			_form(Forms.crag(_rng.randi() % 4), spot, Vector3(stone + 0.7, top + 3.6, 3.6), rock(), _rng.randf_range(-0.12, 0.12))
			_form(Forms.blob(_rng.randi() % 3, 0.2), spot, Vector3(stone * 0.42, 0.16, 1.2), moss())
			_form(Forms.fronds(_rng.randi() % 3, 9, 0.2, 0.9), spot + Vector3(side * 0.2, 0.05, 0.9), Vector3.ONE * 0.7, reed(1))
		_box(Vector3(flow, 0.06, 2.6), at + Vector3(0, top + 0.03, z - 1.4), light(Color(0.12, 0.42, 0.45), 0.3))
		_fall(Vector2(flow, top + 0.1), at + Vector3(0, top * 0.5, z - 0.06), 0.0, 1.0)
	_mist(at + Vector3(0, 0.4, 0.7), wide * 0.8)
	_lamp(at + Vector3(0, 1.5, 2.0), GLOW, 1.5, 6.5)


func _cliffs() -> void:
	var z := -_floor.half.y - 11.5
	var x := -46.0
	var number := 0
	while x < 46.0:
		var wide := _rng.randf_range(5.0, 8.0)
		var top := _rng.randf_range(2.5, 6.5)
		var deep := _rng.randf_range(0.0, 3.0)
		var middle := x + wide * 0.5
		if number % 3 == 1:
			# 폭포: 두 바위 사이로 떨어진다
			_box(Vector3(wide, top + 6.0, 6.0), Vector3(middle, top * 0.5 - 3.2, z - 5.0), rock())
			_fall(Vector2(wide - 0.6, top + 0.6), Vector3(middle, SEA + (top + 0.6) * 0.5 - 0.1, z - 1.9), 0.0, 1.0)
			_box(Vector3(wide - 0.4, 0.14, 5.0), Vector3(middle, top - 0.18, z - 4.4), light(Color(0.2, 0.6, 0.62), 0.35))
			_mist(Vector3(middle, SEA + 0.5, z - 1.0), wide)
			_lamp(Vector3(middle, 1.4, z + 0.6), GLOW, 2.2, 8.0)
		else:
			var peak := Vector3(middle, top, z - 3.5 - deep)
			_form(Forms.crag(number % 5), peak, Vector3(wide + 2.2, top + 6.0, 8.0), rock(), _rng.randf_range(-0.12, 0.12))
			var ledge := Vector3(middle + _rng.randf_range(-1, 1), top * 0.6, z - deep + 0.4)
			_form(Forms.crag((number + 2) % 5), ledge, Vector3(wide * 0.75, top * 0.6 + 6.0, 4.4), rock(), _rng.randf_range(-0.3, 0.3))
			for spot: Vector3 in [peak, ledge]:
				_form(Forms.blob(number % 3, 0.2), spot, Vector3(wide * (0.42 if spot == peak else 0.28), 0.24, 2.6 if spot == peak else 1.5), moss())
				for k in 3:
					var part := _rng.randf_range(0.6, 1.1)
					_form(Forms.leaves(k, 46, 0.42), spot + Vector3(_rng.randf_range(-0.3, 0.3) * wide, part * 0.3, _rng.randf_range(0.2, 1.4)), Vector3(part, part * 0.75, part), ivy(number + k), k)
		x += wide
		number += 1


## 둘레의 바위섬과 기울어진 기둥. 앞쪽은 낮게 두어 싸움을 가리지 않는다
func _islets() -> void:
	var made: Array[Vector3] = []
	for i in 90:
		if made.size() >= 14:
			return
		var at := Vector3(_rng.randf_range(-1.0, 1.0) * (_floor.half.x + 14.0), SEA, _rng.randf_range(-_floor.half.y - 7.0, _floor.half.y + 9.0))
		var size := _rng.randf_range(1.2, 2.8)
		var gap := RoomFloor._nearest(Vector2(at.x, at.z), [_floor.outer]).distance_to(Vector2(at.x, at.z))
		if _floor.contains(at) or gap < size + 2.0 or made.any(func(m: Vector3) -> bool: return m.distance_to(at) < 5.0) or (at.z < -_floor.half.y and absf(at.x) < _floor.half.x):
			continue
		made.append(at)
		var front := at.z > _floor.half.y - 2.0
		var top := 0.25 if front else _rng.randf_range(0.3, 1.1)
		_form(Forms.crag(i % 5), at + Vector3(0, top, 0), Vector3(size * 1.25, 3.0, size * 1.05), rock(), _rng.randf() * 3.0)
		_form(Forms.crag((i + 3) % 5), at + Vector3(size * 0.55, top * 0.45, size * 0.3), Vector3(size * 0.8, 3.0, size * 0.9), rock(), _rng.randf() * 3.0)
		_form(Forms.blob(i % 3, 0.2), at + Vector3(0, top, 0), Vector3(size * 0.44, 0.1, size * 0.36), moss(), i)
		_form(Forms.fronds(i % 4, 9, 0.18, 0.9), at + Vector3(size * 0.2, top, size * 0.2), Vector3.ONE * _rng.randf_range(0.5, 0.8), reed(i), i)
		if i % 3 == 0:
			_coral(at + Vector3(size * 0.6, top * 0.45, size * 0.45), 0.55, i)
		if not front and i % 2 == 0:
			_column(at + Vector3(0, top - 0.1, 0), _rng.randf_range(0.8, 2.2), false, 0.38)


# --- 빛 ---

## 물에서 떠오르는 빛알갱이
func _motes() -> void:
	_sparks(GLOW, 1.6, 46, Vector3(0, SEA, -_floor.half.y - 5.0), Vector3(_floor.half.x + 8.0, 0.1, 4.0), 0.6)
