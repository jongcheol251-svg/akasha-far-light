class_name OuterSet
extends StageSet
## 외우주의 2.5D 배경: 허공에 떠 있는 돌 제단. 부서진 유적과 고리, 느리게 도는 바위, 아래의 먼 빛.
## 갈라진 틈은 안쪽 벽과 빛나는 테두리로 보여 주고, 싸움이 끝나면 빛의 다리를 놓는다(그때는 떨어지지 않는다).

const DEPTH := -34.0
const RUNE := Color(0.62, 0.5, 1.0)
const STAR := Color(0.72, 0.84, 1.0)
## 신전 바닥에 새긴 선
const GLYPH := Color(0.4, 0.32, 0.72)
const LAMP_EVERY := 9.0

var _drift: Array[Dictionary] = []
var _bridges: Array[MeshInstance3D] = []
var _clock: float = 0.0
## 무너질 모서리와 떠도는 조각(그다음 번호)마다 그 위의 것을 모은 노드와, 무너진 뒤에 드러날 가장자리
## 둥근 바닥 바깥 조각들이 _loose의 몇 번째부터인가, 그 끊어진 가장자리
var _rim_from: int = 0
var _ring_scar: Node3D = null
var _flakes: Array[Node3D] = []
var _cliffs: Array[Node3D] = []
var _loose: Array[PackedVector2Array] = []


func region() -> String:
	return "outer"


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


static func blocks() -> StandardMaterial3D:
	if not _mats.has("altar"):
		_mats["altar"] = _tiles(Color(0.42, 0.44, 0.55), Color(0.1, 0.1, 0.19), 2, 23, true)
	return _mats["altar"]


static func rock() -> StandardMaterial3D:
	if not _mats.has("void_rock"):
		_mats["void_rock"] = _grain(Color(0.33, 0.33, 0.48), Color(0.12, 0.12, 0.22), 37, 1, 4.0)
	return _mats["void_rock"]


func build() -> void:
	super()
	_loose = _floor.crumbles.duplicate()
	for drift in _floor.drifts:
		_loose.append(drift["area"])
	_rim_from = _loose.size()
	_loose.append_array(_floor.rims())
	for i in _loose.size():
		_flakes.append(Node3D.new())
		add_child(_flakes[i])
	var deck := MeshInstance3D.new()
	deck.mesh = _deck()
	deck.material_override = AltarFloor.material()
	add_child(deck)
	_sky()
	_skirt()
	_rifts()
	_seams()
	var spare := LAMP_EVERY * 0.5
	for loop: PackedVector2Array in [_floor.outer] + _floor.holes:
		for i in loop.size():
			spare = _edge(loop[i], loop[(i + 1) % loop.size()], spare)
	if _floor.temple:
		_temple()
	else:
		_backdrop()
	if _floor.island > 0.0:
		_circle(_floor.island - 0.45, 0.13, GLYPH, 0.5)
		_circle(_floor.island - 0.8, 0.05, GLYPH, 0.4)
	_rocks()
	_flush()
	if not _floor.temple:
		Clutter.fill(self, "outer")
	_split()
	for item in _drift:
		carry(item["node"])
	_sparks(STAR, 1.6, 60, Vector3(0, -5.0, -3.0), Vector3(_floor.half.x + 9.0, 5.0, _floor.half.y + 8.0), 0.35)


func _process(delta: float) -> void:
	_clock += delta
	if _floor.temple:
		# 문 다섯이 한눈에 들어오게 물러난다
		game.camera_rig.ask(1.3, Vector3.ZERO)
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


# --- 무너지는 모서리 ---

## 무너질 곳은 따로 떼어 만들고, 나머지 바닥만 돌려준다
func _deck() -> ArrayMesh:
	if _loose.is_empty():
		return _floor.mesh(true)
	if _floor.island > 0.0:
		return _broken_deck()
	var was := _floor.rifts
	var after: Array[PackedVector2Array] = []
	# 떠도는 조각은 틈과 닿지 않으므로 원래의 틈이 그대로 남는다
	if not _floor.drifts.is_empty():
		after.append_array(was)
	for i in _loose.size():
		var piece := _loose[i]
		after.append(_floor.fallen(piece))
		var k := _floor.rift_in(piece)
		for part in Geometry2D.intersect_polygons(piece, _floor.outer):
			for chunk in Geometry2D.clip_polygons(part, was[k]) if k >= 0 else [part]:
				_flakes[i].add_child(Shapes.instance(Terrain._sheet(chunk), AltarFloor.material()))
	_floor.rifts = after
	var out := _floor.mesh(true)
	_floor.rifts = was
	return out


## 둥근 바닥이 남는 방: 모서리와 바깥 조각을 모두 떼고 둥근 바닥만 돌려준다
func _broken_deck() -> ArrayMesh:
	for i in _loose.size():
		for part in Geometry2D.intersect_polygons(_loose[i], _floor.outer):
			var chunks: Array = [part]
			# 모서리가 먼저다. 바깥 조각은 모서리를 뺀 나머지
			for cut: PackedVector2Array in _floor.rifts + (_floor.crumbles if i >= _rim_from else []):
				var next: Array = []
				for chunk: PackedVector2Array in chunks:
					next.append_array(Geometry2D.clip_polygons(chunk, cut))
				chunks = next
			for chunk: PackedVector2Array in chunks:
				if RoomFloor._size(chunk) > 0.02 and not Geometry2D.is_polygon_clockwise(chunk):
					_flakes[i].add_child(Shapes.instance(Terrain._sheet(chunk), AltarFloor.material()))
	return Terrain._sheet(_floor.ring_loop(_floor.island))


func _shard_at(at: Vector3) -> int:
	if at.y < -5.0:
		return -1
	for i in _loose.size():
		if RoomFloor.holds(Vector2(at.x, at.z), _loose[i]):
			return i
	return -1


## 모아 그리는 것도 모서리마다 나눈다
func _flush(parent: Node3D = null, woods: bool = false) -> void:
	if parent == null and not _flakes.is_empty():
		var rest := {}
		for i in _flakes.size():
			for key: Array in _piles:
				var mine: Array[Transform3D] = []
				var others: Array[Transform3D] = []
				for place: Transform3D in _piles[key]:
					if _shard_at(place.origin) == i:
						mine.append(place)
					else:
						others.append(place)
				_piles[key] = others
				if not mine.is_empty():
					_flakes[i].add_child(_crowd(mine, key[0], key[1], key[2]))
		for key: Array in _piles:
			if not (_piles[key] as Array).is_empty():
				rest[key] = _piles[key]
		_piles = rest
	super(parent, woods)


## 낱개로 놓은 것을 모서리에 옮겨 달고, 무너진 뒤의 가장자리를 숨겨 만든다
func _split() -> void:
	if _flakes.is_empty():
		return
	for node in get_children():
		if node is Node3D and not node in _flakes and _shard_at((node as Node3D).position) >= 0:
			var at := _shard_at((node as Node3D).position)
			remove_child(node)
			_flakes[at].add_child(node)
	for i in _floor.drifts.size():
		carry(_flakes[_floor.crumbles.size() + i])
	if _floor.island > 0.0:
		_cut_ring()
	var was := _floor.rifts
	for piece in _floor.crumbles:
		var scar := Node3D.new()
		scar.visible = false
		add_child(scar)
		_cliffs.append(scar)
		var from := get_child_count()
		_floor.rifts = [_floor.fallen(piece)] as Array[PackedVector2Array]
		for line: PackedVector2Array in _rift_lines(_floor.rifts[0]):
			for i in line.size() - 1:
				var a := line[i]
				var b := line[i + 1]
				if a.distance_to(b) < 0.05:
					continue
				_box(Vector3(a.distance_to(b) + 0.08, 0.1, 0.12), Vector3((a.x + b.x) * 0.5, 0.0, (a.y + b.y) * 0.5), light(RUNE, 1.5), -(b - a).angle())
				# 끊어진 자리의 바위
				var count := maxi(roundi(a.distance_to(b) / 1.3), 1)
				for k in count:
					var p := a.lerp(b, (k + 0.5) / count)
					var into := -Vector2(p.x, p.y).normalized() * 0.55
					_box(Vector3(1.5, 1.6 + 0.8 * (k % 3), 1.1), Vector3(p.x + into.x, -0.95 - 0.4 * (k % 3), p.y + into.y), rock(), -(b - a).angle())
		for node in get_children().slice(from):
			remove_child(node)
			scar.add_child(node)
	_floor.rifts = was


## 둥근 바닥의 끊어진 가장자리. 바깥이 무너지면 드러난다
func _cut_ring() -> void:
	_ring_scar = Node3D.new()
	_ring_scar.visible = false
	add_child(_ring_scar)
	var from := get_child_count()
	var loop := _floor.ring_loop(_floor.island)
	for i in loop.size():
		var a := loop[i]
		var b := loop[(i + 1) % loop.size()]
		var middle := (a + b) * 0.5
		var turn := -(b - a).angle()
		_box(Vector3(a.distance_to(b) + 0.08, 0.1, 0.14), Vector3(middle.x, 0.0, middle.y), light(RUNE, 1.7), turn)
		for layer in 2:
			var into := -middle.normalized() * (0.45 + 0.6 * layer)
			var tall := _rng.randf_range(1.2, 2.4) if layer == 0 else _rng.randf_range(2.4, 5.6)
			_heap(Forms.crag((i + layer) % 5, 0.45), Transform3D(Basis(Vector3.UP, turn) * Basis.from_scale(Vector3(a.distance_to(b) * 1.9, tall, 1.3)), Vector3(middle.x + into.x, -0.04 if layer == 0 else -1.0, middle.y + into.y)), rock(), false)
	for node in get_children().slice(from):
		remove_child(node)
		_ring_scar.add_child(node)
	super._flush(_ring_scar)


## 떠도는 조각의 이음매: 평소에는 어두운 금과 옅은 빛으로 보이고, 벌어지면 양쪽에 깨진 바위가 드러난다
func _seams() -> void:
	for i in _floor.drifts.size():
		for line: PackedVector2Array in _floor.seams(i):
			for k in line.size() - 1:
				var a := line[k]
				var b := line[k + 1]
				var length := a.distance_to(b)
				if length < 0.1:
					continue
				var along := (b - a) / length
				var out := along.orthogonal()
				var middle := (a + b) * 0.5
				if not RoomFloor.holds(middle + out * 0.1, _floor.drifts[i]["area"]):
					out = -out
				for side: float in [-1.0, 1.0]:
					# 조각의 것은 조각과 함께 움직인다
					var at := middle + out * side * 0.07
					_box(Vector3(length, 0.05, 0.14), Vector3(at.x, 0.0, at.y), flat(Color(0.05, 0.05, 0.11)), -along.angle())
					var lit := middle + out * side * 0.17
					_box(Vector3(length, 0.05, 0.05), Vector3(lit.x, 0.0, lit.y), light(STAR, 0.7), -along.angle())
					var count := maxi(roundi(length / 1.3), 1)
					for layer in 2:
						for n in count:
							var wide := length / count
							var tall := _rng.randf_range(1.0, 2.2) if layer == 0 else _rng.randf_range(1.8, 4.2)
							var p := a + along * wide * (n + 0.5) + out * side * (0.62 + 0.5 * layer)
							_heap(Forms.crag((n + layer) % 5, 0.45), Transform3D(Basis(Vector3.UP, -along.angle()) * Basis.from_scale(Vector3(wide * 1.8, tall, 1.2)), Vector3(p.x, -0.04 if layer == 0 else -1.0, p.y)), rock(), false)
	_flush()


func set_adrift(offsets: Array[Vector2]) -> void:
	for i in offsets.size():
		var at := _flakes[_floor.crumbles.size() + i]
		at.position = Vector3(offsets[i].x, -0.12 * minf(offsets[i].length(), 1.0), offsets[i].y)


## 그 모서리가 흔들리다가 아래로 떨어진다
func drop(piece: PackedVector2Array) -> void:
	var i := _floor.crumbles.find(piece)
	if i < 0 or i >= _flakes.size():
		return
	_cliffs[i].visible = true
	var shard := _flakes[i]
	var middle := Vector3.ZERO
	for p in piece:
		middle += Vector3(p.x, 0, p.y) / piece.size()
	for k in 5:
		Plume.scatter(game, Vector3(piece[k * 2].x, 0.2, piece[k * 2].y).lerp(middle, 0.35), 16, 1.2, Color(0.5, 0.48, 0.66), 4.0, 0.26)
	var out := middle.normalized()
	carry(shard)
	var move := shard.create_tween().set_parallel(true)
	move.tween_property(shard, "position", out * 3.0 + Vector3(0, -32.0, 0), 2.2).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	move.tween_property(shard, "rotation", Vector3(out.z, 0, -out.x) * 0.22, 2.2).set_ease(Tween.EASE_IN)
	move.chain().tween_callback(shard.hide)


## 둥근 바닥 바깥이 모두 떨어진다. 아직 남은 모서리도 함께. 화면 뒤쪽부터 빙 돌아 잇달아 무너진다
func shatter() -> void:
	_ring_scar.visible = true
	for scar in _cliffs:
		scar.visible = false
	for bridge in _bridges:
		bridge.queue_free()
	_bridges.clear()
	for i in _flakes.size():
		var shard := _flakes[i]
		if not shard.visible or shard.position.y < -0.5:
			continue
		var middle := Vector3.ZERO
		for p in _loose[i]:
			middle += Vector3(p.x, 0, p.y) / _loose[i].size()
		var out := middle.normalized()
		var wait := 0.05 + 0.75 * absf(angle_difference(atan2(out.x, -out.z), 0.0)) / PI
		carry(shard)
		var fall := shard.create_tween()
		fall.tween_property(shard, "position", Vector3(0, -0.35, 0), wait).set_trans(Tween.TRANS_BOUNCE)
		fall.tween_callback(func() -> void:
			for k in 3:
				Plume.scatter(game, middle * (0.75 + 0.2 * k) + Vector3(0, 0.2, 0), 14, 1.2, Color(0.55, 0.52, 0.72), 4.5, 0.28))
		fall.tween_property(shard, "position", out * 4.0 + Vector3(0, -36.0, 0), 2.1).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		fall.parallel().tween_property(shard, "rotation", Vector3(out.z, 0, -out.x) * 0.3, 2.1).set_ease(Tween.EASE_IN)
		fall.tween_callback(shard.hide)


# --- 섬의 옆면 ---

## 바닥 위를 지나는 부분만 남긴 테두리의 선들. 갈라진 틈에서 끊긴다
func _lines(a: Vector2, b: Vector2) -> Array:
	var out: Array = [PackedVector2Array([a, b])]
	for rift in _floor.rifts:
		var next: Array = []
		for part: PackedVector2Array in out:
			next.append_array(Geometry2D.clip_polyline_with_polygon(part, rift))
		out = next
	# 떠도는 조각의 경계에서도 끊어 따로 만든다
	for drift in _floor.drifts:
		var next: Array = []
		for part: PackedVector2Array in out:
			next.append_array(Geometry2D.clip_polyline_with_polygon(part, drift["area"]))
			next.append_array(Geometry2D.intersect_polyline_with_polygon(part, drift["area"]))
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
					_heap(Forms.crag((k + layer) % 5, 0.45), Transform3D(turn * Basis.from_scale(Vector3(wide * (1.9 if layer == 0 else 1.6), tall * [1.25, 0.7, 1.0][k % 3], 1.25)), Vector3(p.x, top, p.y)), rock(), false)
	_flush()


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
		if wide < 1.0:
			_box(Vector3(wide + 0.1, 0.24, 0.4), Vector3(0, 0.05, 0.06 * side[1]), blocks(), 0.0, side[0])
			_box(Vector3(wide, 0.04, 0.08), Vector3(0, 0.18, 0.06 * side[1]), light(STAR, 0.7), 0.0, side[0])
		else:
			_rail(side[0], wide, side[1], 0.2, "edge_star_b", "edge_star_a", 4)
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
	carry(node)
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
			var size := minf(wide / 10.5, 0.9)
			match (made + _floor.outer.size()) % 3:
				0:
					_part("back_columns_a", at + Vector3(0, -0.6, 0), Vector3.ONE * wide / 14.5, 0.1)
				1:
					_part("back_isle_b", at + Vector3(0, -0.6, -0.8), Vector3.ONE * size, -0.2)
					_ring(at)
				_:
					_part("back_isle_a", at + Vector3(0, -0.6, -0.8), Vector3.ONE * size, 0.3)
			_lamp(at + Vector3(0, 2.2, 2.4), STAR, 2.4, 7.5)
			made += 1


## 섬 위에서 천천히 도는 부서진 고리
func _ring(at: Vector3) -> void:
	var node := Node3D.new()
	node.position = at + Vector3(0, 3.0, -1.4)
	add_child(node)
	node.add_child(MapParts.node("outer", "back_orbit_a", Vector3(0, -5.6 * 0.42, 0), 0.42))
	_drift.append({"node": node, "y": node.position.y, "shift": 2.0, "axis": Vector3.BACK, "speed": 0.12})


# --- 중앙의 둥근 신전 ---

## 바닥에 새긴 고리와 별, 가운데의 단, 뒤쪽을 두른 기둥과 들보, 앞쪽의 낮은 등
func _temple() -> void:
	var wide := Rooms.TEMPLE_WIDE
	_circle(wide - 1.7, 0.16, GLYPH, 0.35)
	_circle(wide - 2.2, 0.06, GLYPH, 0.5)
	_circle(3.9, 0.12, Color(0.72, 0.58, 0.32), 0.3)
	# 문과 문을 하나씩 건너 이으면 별이 된다
	for i in 5:
		var a := _floor.doors[i] * 0.86
		var b := _floor.doors[(i + 2) % 5] * 0.86
		_inlay(a, b, 0.13, GLYPH, 0.4)
		_inlay(_floor.doors[i].normalized() * 4.0, _floor.doors[i] * 0.84, 0.34, Color(0.3, 0.33, 0.5), 0.12)
	for step in 2:
		var disc := CylinderMesh.new()
		disc.top_radius = 3.5 - step * 0.35
		disc.bottom_radius = 3.6 - step * 0.35
		disc.height = 0.05
		disc.radial_segments = 40
		add_child(Shapes.instance(disc, blocks(), Vector3(0, 0.015 + 0.03 * step, 0)))
	var out := wide + 1.0
	for i in 20:
		var turn := TAU * (i + 0.5) / 20.0
		var way := Vector3(sin(turn), 0, -cos(turn))
		var at := way * out
		if way.z < 0.25:
			# 뒤와 옆: 높은 기둥과 그 위를 잇는 들보
			_column(at)
			var next := TAU * (i + 1.5) / 20.0
			var other := Vector3(sin(next), 0, -cos(next))
			if other.z < 0.25:
				var middle := (at + other * out) * 0.5
				_box(Vector3(at.distance_to(other * out) + 0.5, 0.5, 0.9), middle + Vector3(0, 5.0, 0), blocks(), Shapes.yaw(middle.normalized()))
				_box(Vector3(at.distance_to(other * out) + 0.2, 0.07, 0.96), middle + Vector3(0, 4.82, 0), light(STAR, 0.8), Shapes.yaw(middle.normalized()))
		else:
			_part("low_globe_a" if i % 2 == 0 else "low_crystal_a", at * 0.985, Vector3.ONE * 0.95, turn)
	for side: float in [-1.0, 1.0]:
		_part("back_isle_a" if side < 0.0 else "back_isle_b", Vector3(side * 13.5, -1.2, -20.0), Vector3.ONE * 0.95, 0.3 * side)
		_lamp(Vector3(side * 8.0, 3.0, -9.5), STAR, 2.6, 9.0)
	_ring(Vector3(0, 3.6, -17.0))
	_lamp(Vector3(0, 3.4, 0.5), Color(1.0, 0.86, 0.6), 2.2, 8.0)


func _column(at: Vector3) -> void:
	var shaft := CylinderMesh.new()
	shaft.top_radius = 0.42
	shaft.bottom_radius = 0.5
	shaft.height = 4.4
	shaft.radial_segments = 10
	add_child(Shapes.instance(shaft, blocks(), at + Vector3(0, 2.4, 0)))
	for item: Array in [[0.15, 1.35, 0.5], [4.62, 1.25, 0.34]]:
		_box(Vector3(item[1], item[2], item[1]), at + Vector3(0, item[0], 0), blocks(), Shapes.yaw(at.normalized()))
	_box(Vector3(0.62, 0.1, 0.62), at + Vector3(0, 1.3, 0), light(RUNE, 1.1), Shapes.yaw(at.normalized()))
	# 기둥 아래의 바위
	var base := Shapes.instance(Forms.crag(int(absf(at.x)) % 5, 0.4), rock(), at + Vector3(0, -0.1, 0))
	base.scale = Vector3(1.5, 2.4, 1.5)
	add_child(base)


func _inlay(a: Vector2, b: Vector2, wide: float, tint: Color, power: float) -> void:
	_box(Vector3(a.distance_to(b), 0.012, wide), Vector3((a.x + b.x) * 0.5, 0.012, (a.y + b.y) * 0.5), light(tint, power), -(b - a).angle())


func _circle(radius: float, wide: float, tint: Color, power: float) -> void:
	for i in 40:
		var turn := TAU * i / 40.0
		_inlay(Vector2.from_angle(turn) * radius, Vector2.from_angle(turn + TAU / 40.0) * radius, wide, tint, power)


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
		var node := Shapes.instance(Forms.blob(i % 7, 0.3, 14) if i % 3 != 0 else Forms.crag(i % 5, 0.3), rock(), at)
		node.scale = Vector3(size * _rng.randf_range(0.8, 1.7), size, size * _rng.randf_range(0.8, 1.4)) * (0.55 if i % 3 != 0 else 1.1)
		node.rotation = Vector3(_rng.randf(), _rng.randf(), _rng.randf()) * TAU
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
		_drift.append({"node": node, "y": at.y, "shift": _rng.randf() * TAU, "axis": Vector3(_rng.randf() - 0.5, 1, _rng.randf() - 0.5).normalized(), "speed": _rng.randf_range(0.05, 0.2)})
