class_name OuterSet
extends StageSet
## 외우주의 2.5D 배경: 허공에 떠 있는 돌 제단. 부서진 유적과 고리, 느리게 도는 바위, 아래의 먼 빛.
## 갈라진 틈은 안쪽 벽과 빛나는 테두리로 보여 주고, 싸움이 끝나면 빛의 다리를 놓는다(그때는 떨어지지 않는다).

const DEPTH := -34.0
const RUNE := Color(0.62, 0.5, 1.0)
const STAR := Color(0.72, 0.84, 1.0)
const LAMP_EVERY := 9.0

var _drift: Array[Dictionary] = []
var _bridges: Array[MeshInstance3D] = []
var _clock: float = 0.0


func night() -> Environment:
	var e := dusk(Color(0.006, 0.008, 0.028), Color(0.55, 0.58, 0.74), Color(0.05, 0.05, 0.16))
	e.fog_density = 0.003
	e.fog_height = -30.0
	return e


func moon() -> Array:
	return [Vector3(-52, -32, 0), Color(0.82, 0.88, 1.0), 0.85]


func gate(open: bool) -> Material:
	return light(Color(0.62, 0.7, 1.0), 0.9) if open else frame()


func frame() -> StandardMaterial3D:
	return blocks()


## 룬이 새겨진 부서진 비석이나, 받침 위에 떠 있는 별 결정
func pillar(parent: Node3D, radius: float, rng: RandomNumberGenerator) -> void:
	var stone := bright(blocks(), Color(1.75, 1.75, 1.95))
	_drum(parent, radius, 0.16, 0.0, stone, 8)
	_drum(parent, radius * 0.9, 0.05, 0.16, light(RUNE, 1.2), 8)
	if rng.randi() % 2 == 0:
		# 떠 있는 결정
		_drum(parent, radius * 0.7, 0.18, 0.18, stone, 8, radius * 0.5)
		var big := _drum(parent, radius * 0.1, 0.5, 0.5, light(STAR, 0.55), 6, radius * 0.52)
		big.rotation.y = 0.3
		_drum(parent, radius * 0.52, 0.75, 1.0, light(STAR.lerp(RUNE, 0.35), 0.7), 6, radius * 0.04).rotation.y = 0.3
		for i in 5:
			var turn := TAU * i / 5.0 + 0.3
			var shard := _drum(parent, radius * 0.13, 0.42, 0.55 + 0.17 * (i % 3), light(RUNE.lightened(0.2), 0.9), 5, 0.02)
			shard.position += Vector3(sin(turn), 0, cos(turn)) * radius * 0.78
			shard.rotation = Vector3(0.3 * cos(turn), 0, -0.3 * sin(turn))
	else:
		# 쪼개져 떠 있는 비석
		var turn := rng.randf_range(-0.4, 0.4)
		_box(Vector3(radius * 1.15, 0.6, radius * 0.8), Vector3(0, 0.5, 0), stone, turn, parent)
		_box(Vector3(radius * 1.1, 0.42, radius * 0.76), Vector3(0.07, 1.1, 0.02), stone, turn + 0.14, parent).rotation.z = 0.08
		_box(Vector3(radius * 0.8, 0.32, radius * 0.6), Vector3(-0.08, 1.58, 0), stone, turn - 0.2, parent).rotation.z = -0.16
		var front := Vector3(sin(turn), 0, cos(turn)) * radius * 0.42
		for i in 3:
			_box(Vector3(radius * [0.5, 0.2, 0.36][i], 0.07, 0.04), front + Vector3(0, 0.36 + 0.14 * i, 0), light(RUNE, 1.8), turn, parent)
		_box(Vector3(radius * 0.3, 0.22, 0.04), front + Vector3(0.07, 1.12, 0), light(RUNE, 1.8), turn + 0.14, parent)


static func blocks() -> StandardMaterial3D:
	if not _mats.has("altar"):
		_mats["altar"] = _tiles(Color(0.42, 0.44, 0.55), Color(0.1, 0.1, 0.19), 2, 23, true)
	return _mats["altar"]


static func rock() -> StandardMaterial3D:
	if not _mats.has("void_rock"):
		_mats["void_rock"] = _tiles(Color(0.24, 0.24, 0.35), Color(0.13, 0.13, 0.22), 1, 37, false)
	return _mats["void_rock"]


func build() -> void:
	super()
	var deck := MeshInstance3D.new()
	deck.mesh = _floor.mesh(true)
	deck.material_override = AltarFloor.material()
	add_child(deck)
	_sky()
	_skirt()
	_rifts()
	var spare := LAMP_EVERY * 0.5
	for loop: PackedVector2Array in [_floor.outer] + _floor.holes:
		for i in loop.size():
			spare = _edge(loop[i], loop[(i + 1) % loop.size()], spare)
	_backdrop()
	_rocks()
	Clutter.fill(self, "outer")
	_sparks(STAR, 1.6, 60, Vector3(0, -5.0, -3.0), Vector3(_floor.half.x + 9.0, 5.0, _floor.half.y + 8.0), 0.35)


func _process(delta: float) -> void:
	_clock += delta
	for item in _drift:
		var node: Node3D = item["node"]
		node.position.y = float(item["y"]) + sin(_clock * 0.5 + float(item["shift"])) * 0.35
		node.rotate_object_local(item["axis"], delta * float(item["speed"]))
	var calm := not game.terrain.active()
	for bridge in _bridges:
		bridge.visible = calm


func _sky() -> void:
	var m := ShaderMaterial.new()
	m.shader = preload("res://scripts/look/void.gdshader")
	m.set_shader_parameter("noise", noise())
	var plane := PlaneMesh.new()
	plane.size = Vector2(360, 300)
	var node := Shapes.instance(plane, m, Vector3(0, DEPTH, -30))
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


# --- 섬의 옆면 ---

## 바닥 위를 지나는 부분만 남긴 테두리의 선들. 갈라진 틈에서 끊긴다
func _lines(a: Vector2, b: Vector2) -> Array:
	var out: Array = [PackedVector2Array([a, b])]
	for rift in _floor.rifts:
		var next: Array = []
		for part: PackedVector2Array in out:
			next.append_array(Geometry2D.clip_polyline_with_polygon(part, rift))
		out = next
	return out


## 틈의 가장자리 가운데 바닥에 닿은 선들
func _rift_lines(rift: PackedVector2Array) -> Array:
	var out: Array = Geometry2D.intersect_polyline_with_polygon(RoomFloor._ring(rift), _floor.outer)
	for hole in _floor.holes:
		var next: Array = []
		for part: PackedVector2Array in out:
			next.append_array(Geometry2D.clip_polyline_with_polygon(part, hole))
		out = next
	return out


## 들쭉날쭉하게 깨진 바위가 바닥 아래로 매달린다
func _skirt() -> void:
	var places: Array[Transform3D] = []
	var lines: Array = []
	for loop: PackedVector2Array in [_floor.outer] + _floor.holes:
		for i in loop.size():
			lines.append_array(_lines(loop[i], loop[(i + 1) % loop.size()]))
	for rift in _floor.rifts:
		lines.append_array(_rift_lines(rift))
	for line: PackedVector2Array in lines:
		for i in line.size() - 1:
			var a := line[i]
			var b := line[i + 1]
			var length := a.distance_to(b)
			if length < 0.05:
				continue
			var along := (b - a) / length
			var into := Vector2(along.y, -along.x)
			var middle := (a + b) * 0.5
			if not _floor.contains(Vector3(middle.x + into.x * 0.1, 0, middle.y + into.y * 0.1)):
				into = -into
			var count := maxi(roundi(length / 1.3), 1)
			for layer in 2:
				for k in count:
					var wide := length / count
					var tall := _rng.randf_range(1.0, 2.2) if layer == 0 else _rng.randf_range(1.6, 4.4)
					var back := (0.0 if layer == 0 else 0.5) + _rng.randf_range(0.0, 0.16)
					var p := a + along * wide * (k + 0.5) + into * (0.35 + back)
					var top := -0.02 if layer == 0 else -1.0
					var turn := Basis(Vector3.UP, -along.angle())
					places.append(Transform3D(turn * Basis.from_scale(Vector3(wide * (1.0 if layer == 0 else 0.8), tall, 0.7)), Vector3(p.x, top - tall * 0.5, p.y)))
	_many(places, BoxMesh.new(), rock())


func _many(places: Array[Transform3D], mesh: Mesh, m: Material) -> void:
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = mesh
	multi.instance_count = places.size()
	for i in places.size():
		multi.set_instance_transform(i, places[i])
	var node := MultiMeshInstance3D.new()
	node.multimesh = multi
	node.material_override = m
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


## 틈의 빛나는 테두리와, 싸움이 끝난 뒤의 빛의 다리
func _rifts() -> void:
	for rift in _floor.rifts:
		for line: PackedVector2Array in _rift_lines(rift):
			for i in line.size() - 1:
				var a := line[i]
				var b := line[i + 1]
				if a.distance_to(b) > 0.05:
					_box(Vector3(a.distance_to(b) + 0.08, 0.1, 0.12), Vector3((a.x + b.x) * 0.5, 0.0, (a.y + b.y) * 0.5), light(RUNE, 1.5), -(b - a).angle())
		var middle := Vector2.ZERO
		for p in rift:
			middle += p / rift.size()
		_lamp(Vector3(middle.x, -0.8, middle.y), RUNE, 1.6, 6.0)
		for part in Geometry2D.intersect_polygons(rift, _floor.outer):
			var pieces: Array = [part]
			for hole in _floor.holes:
				var next: Array = []
				for piece: PackedVector2Array in pieces:
					next.append_array(Geometry2D.clip_polygons(piece, hole))
				pieces = next
			for piece: PackedVector2Array in pieces:
				var node := Shapes.instance(Terrain._sheet(piece), _veil(), Vector3(0, -0.03, 0))
				node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				node.visible = false
				add_child(node)
				_bridges.append(node)


static func _veil() -> StandardMaterial3D:
	if not _mats.has("veil"):
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color = Color(0.6, 0.62, 1.0, 0.5)
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		_mats["veil"] = m
	return _mats["veil"]


# --- 가장자리 ---

## 낮은 돌턱과 별빛 등. 난간은 없다
func _edge(a: Vector2, b: Vector2, spare: float) -> float:
	var length := a.distance_to(b)
	var along := (b - a) / length
	for line: PackedVector2Array in _lines(a, b):
		var from := line[0]
		var to := line[line.size() - 1]
		var wide := from.distance_to(to)
		if wide < 0.1:
			continue
		var side := _side(from, to)
		_box(Vector3(wide + 0.1, 0.24, 0.4), Vector3(0, 0.05, 0.06 * side[1]), blocks(), 0.0, side[0])
		_box(Vector3(wide, 0.04, 0.08), Vector3(0, 0.18, 0.06 * side[1]), light(STAR, 0.7), 0.0, side[0])
	var out := Vector2(along.y, -along.x)
	var middle := (a + b) * 0.5
	if _floor.contains(Vector3(middle.x + out.x * 0.3, 0, middle.y + out.y * 0.3), 0.0, true):
		out = -out
	while spare < length:
		var p := a + along * spare
		if _floor.doors.any(func(d: Vector2) -> bool: return d.distance_to(p) < 2.4) or _floor.rifts.any(func(r: PackedVector2Array) -> bool: return RoomFloor.depth(r, RoomFloor._up(p)) > -1.0):
			spare += 1.5
			continue
		_crystal(p + out * 0.75)
		spare += LAMP_EVERY
	return spare - length


## 가장자리 밖에 떠 있는 빛 조각
func _crystal(p: Vector2) -> void:
	var node := Node3D.new()
	node.position = Vector3(p.x, 0.9, p.y)
	add_child(node)
	for up: float in [1.0, -1.0]:
		var cone := CylinderMesh.new()
		cone.top_radius = 0.0
		cone.bottom_radius = 0.17
		cone.height = 0.4
		cone.radial_segments = 4
		var half := Shapes.instance(cone, light(STAR, 1.5), Vector3(0, 0.2 * up, 0))
		half.rotation.x = 0.0 if up > 0.0 else PI
		node.add_child(half)
	_drift.append({"node": node, "y": 0.9, "shift": _rng.randf() * TAU, "axis": Vector3.UP, "speed": 0.8})
	_box(Vector3(0.6, 0.5, 0.6), Vector3(p.x, -0.3, p.y), blocks())
	_lamp(Vector3(p.x, 1.3, p.y), Color(0.66, 0.74, 1.0), 1.6, 5.5)


# --- 뒤쪽의 유적 ---

func _backdrop() -> void:
	var made := 0
	for i in _floor.outer.size():
		var a := _floor.outer[i]
		var b := _floor.outer[(i + 1) % _floor.outer.size()]
		if absf(a.y - b.y) > 0.5 or absf(a.x - b.x) < 5.0 or _floor.contains(Vector3((a.x + b.x) * 0.5, 0, a.y - 0.3), 0.0, true):
			continue
		var count := maxi(roundi(absf(a.x - b.x) / 9.0), 1)
		for k in count:
			var wide := absf(a.x - b.x) / count
			var x := minf(a.x, b.x) + wide * (k + 0.5)
			if not _clear_behind(x, a.y - 1.0, wide, 12.0):
				continue
			var at := Vector3(x, 0, a.y - 5.2)
			_island(at, wide * 0.42)
			match (made + _floor.outer.size()) % 3:
				0:
					_colonnade(at, wide - 2.0)
				1:
					_ring(at)
				_:
					_altar(at)
			made += 1


func _island(at: Vector3, reach: float) -> void:
	var body := CylinderMesh.new()
	body.top_radius = 1.0
	body.bottom_radius = 0.16
	body.height = 1.0
	body.radial_segments = 7
	body.rings = 1
	var node := Shapes.instance(body, rock(), at + Vector3(0, -0.6 - reach * 0.7, 0))
	node.scale = Vector3(reach, reach * 1.4, reach * 0.62)
	node.rotation.y = 0.2
	add_child(node)
	_box(Vector3(reach * 1.3, 0.3, reach * 0.7), at + Vector3(0, -0.5, 0), blocks())


## 윗돌이 끊긴 기둥들
func _colonnade(at: Vector3, wide: float) -> void:
	for k in 4:
		var x := (k / 3.0 - 0.5) * wide * 0.8
		var tall: float = [3.4, 3.4, 1.5, 2.6][k]
		var post := CylinderMesh.new()
		post.top_radius = 0.34
		post.bottom_radius = 0.4
		post.height = tall
		post.radial_segments = 8
		add_child(Shapes.instance(post, blocks(), at + Vector3(x, tall * 0.5 - 0.4, 0)))
		_box(Vector3(1.0, 0.24, 1.0), at + Vector3(x, -0.3, 0), blocks())
		if k != 2:
			_box(Vector3(0.95, 0.22, 0.95), at + Vector3(x, tall - 0.35, 0), blocks())
	_box(Vector3(wide * 0.4, 0.5, 0.9), at + Vector3(-wide * 0.27, 3.25, 0), blocks())
	# 떨어져 나와 떠 있는 윗돌
	var loose := _box(Vector3(wide * 0.24, 0.5, 0.8), at + Vector3(wide * 0.12, 3.5, 0.2), blocks(), 0.3)
	loose.rotation.z = -0.3
	_drift.append({"node": loose, "y": loose.position.y, "shift": 1.0, "axis": Vector3.UP, "speed": 0.05})
	_lamp(at + Vector3(0, 1.4, 2.0), STAR, 1.8, 6.5)


## 느리게 도는 부서진 고리
func _ring(at: Vector3) -> void:
	var node := Node3D.new()
	node.position = at + Vector3(0, 2.2, 0)
	add_child(node)
	for i in 14:
		# 두 조각이 비어 있다
		if i in [3, 4, 9]:
			continue
		var turn := TAU * i / 14.0
		var part := _box(Vector3(1.0, 0.42, 0.5), Vector3(cos(turn), sin(turn), 0) * 2.3, blocks(), 0.0, node)
		part.rotation.z = turn + PI * 0.5
		if i % 2 == 0:
			var rune := _box(Vector3(0.5, 0.1, 0.54), Vector3(cos(turn), sin(turn), 0) * 2.3, light(RUNE, 1.4), 0.0, node)
			rune.rotation.z = turn + PI * 0.5
	_drift.append({"node": node, "y": node.position.y, "shift": 2.0, "axis": Vector3.BACK, "speed": 0.12})
	var core := SphereMesh.new()
	core.radius = 0.42
	core.height = 0.84
	core.radial_segments = 8
	core.rings = 4
	add_child(Shapes.instance(core, light(STAR, 2.0), at + Vector3(0, 2.2, 0)))
	_lamp(at + Vector3(0, 2.2, 1.8), STAR, 2.4, 7.5)


## 계단과 선돌이 있는 제단
func _altar(at: Vector3) -> void:
	for k in 3:
		_box(Vector3(4.6 - k * 1.1, 0.4, 3.0 - k * 0.7), at + Vector3(0, -0.2 + k * 0.4, 0), blocks())
	for side: float in [-1.0, 1.0]:
		var stone := _box(Vector3(0.7, 3.0, 0.5), at + Vector3(side * 2.2, 1.2, -0.4), blocks())
		stone.rotation.z = -side * 0.08
		_box(Vector3(0.14, 1.7, 0.54), at + Vector3(side * 2.2, 1.4, -0.36), light(RUNE, 1.4)).rotation.z = -side * 0.08
	var node := Node3D.new()
	node.position = at + Vector3(0, 2.0, 0)
	add_child(node)
	var gem := SphereMesh.new()
	gem.radius = 0.5
	gem.height = 1.5
	gem.radial_segments = 4
	gem.rings = 1
	node.add_child(Shapes.instance(gem, light(STAR, 1.8), Vector3.ZERO))
	_drift.append({"node": node, "y": node.position.y, "shift": 0.4, "axis": Vector3.UP, "speed": 0.5})
	_lamp(at + Vector3(0, 2.0, 1.8), STAR, 2.2, 7.0)


# --- 떠다니는 바위 ---

func _rocks() -> void:
	for i in 46:
		var at := Vector3(_rng.randf_range(-34, 34), _rng.randf_range(-9.0, -1.5), _rng.randf_range(-34, 24))
		var size := _rng.randf_range(0.4, 1.8)
		if absf(at.x) < _floor.half.x + 2.5 and absf(at.z) < _floor.half.y + 2.5:
			# 바닥 아래의 것은 틈으로만 보인다
			at.y -= 9.0
			size *= 1.5
		if at.z > _floor.half.y:
			at.y -= 3.0
		var body := SphereMesh.new()
		body.radius = 0.5
		body.height = 1.0
		body.radial_segments = 5 + i % 3
		body.rings = 2
		var node := Shapes.instance(body, rock(), at)
		node.scale = Vector3(size * _rng.randf_range(0.8, 1.7), size, size * _rng.randf_range(0.8, 1.4))
		node.rotation = Vector3(_rng.randf(), _rng.randf(), _rng.randf()) * TAU
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
		_drift.append({"node": node, "y": at.y, "shift": _rng.randf() * TAU, "axis": Vector3(_rng.randf() - 0.5, 1, _rng.randf() - 0.5).normalized(), "speed": _rng.randf_range(0.05, 0.2)})
