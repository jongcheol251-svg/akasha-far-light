class_name RollingWall
extends ShockRing
## 한쪽 벽 끝에서 일어나 맞은편까지 곧게 밀려가는 것. 물의 벽(water), 통나무(log), 달리는 떼(stag, crab). 막을 수 없고, 빈틈이나 기둥 뒤로 비키거나 대쉬로 통과한다.
## setup 전에 dir(축과 나란한 방향), kind, gaps(빈틈마다 [옆 자리, 반폭]), speed, damage를 정한다. reach는 방 가운데에서 잰 앞머리의 자리

const COLUMNS := 64
const LOG := 0.62
## 달리는 떼의 수와 색 [몸, 뿔이나 집게]
const HERD := 18
const HERDS := {"stag": [Color(0.42, 0.66, 0.6), Color(0.85, 1.0, 0.92)], "crab": [Color(0.86, 0.32, 0.24), Color(1.0, 0.72, 0.5)]}
## 떼의 도트 그림과 크기
const SHEETS := {"stag": ["stag_ghost", 1.25], "crab": ["crab_young", 1.15]}

var dir: Vector3 = Vector3.FORWARD
var kind: String = "water"
var gaps: Array[Vector2] = []
var _side: Vector3 = Vector3.RIGHT
var _wide: float = 10.0
var _body: Posts
var _trim: Posts
## 물의 벽은 화면이 있을 때 파도의 모습으로 그린다
var _wave: Wave
## 달리는 떼는 화면이 있을 때 도트 그림으로 그린다
var _herd: Herd
## 예고하는 동안 벽 끝에서 차오르는 정도(0~1). 출발하면 1
var risen: float = 1.0


func setup(owner_game: Game, _center: Vector3) -> void:
	game = owner_game
	position = Vector3.ZERO
	_side = Vector3(-dir.z, 0, dir.x)
	var deep := Arena.half.x if absf(dir.x) > 0.5 else Arena.half.y
	_wide = Arena.half.y if absf(dir.x) > 0.5 else Arena.half.x
	start = -deep
	limit = deep + 1.0
	reach = start
	var strip := BoxMesh.new()
	strip.size = Vector3(_wide * 2.0, 0.04, width)
	_mesh = Shapes.instance(strip, Shapes.material(Color(0.7, 0.2, 1.0, 0.55), true))
	_mesh.rotation.y = Shapes.yaw(dir)
	add_child(_mesh)
	if kind == "log":
		var wood := CylinderMesh.new()
		wood.top_radius = LOG
		wood.bottom_radius = LOG
		wood.height = 1.0
		wood.radial_segments = 9
		wood.rings = 0
		var core := wood.duplicate() as CylinderMesh
		core.top_radius = LOG * 0.72
		core.bottom_radius = LOG * 0.72
		_body = Posts.make(wood, 16)
		_trim = Posts.make(core, 16)
	elif HERDS.has(kind) and Look.can_draw():
		_herd = Herd.make(SHEETS[kind][0], HERD)
		add_child(_herd)
		_draw_wall()
		return
	elif HERDS.has(kind):
		_body = Posts.make(BoxMesh.new(), HERD * 4, 1.0)
		_trim = Posts.make(BoxMesh.new(), HERD * 4, 1.0)
	elif Look.can_draw():
		_wave = Wave.make(_wide)
		add_child(_wave)
		_draw_wall()
		return
	else:
		_body = Posts.make(BoxMesh.new(), COLUMNS * 2, 1.0)
		_trim = Posts.make(BoxMesh.new(), COLUMNS * 2, 1.0)
	for i in _body.multimesh.instance_count:
		if HERDS.has(kind):
			_body.paint(i, HERDS[kind][0].darkened(0.12 * (i % 3)))
			_trim.paint(i, HERDS[kind][1])
			continue
		_body.paint(i, (Color(0.4, 0.26, 0.15) if i % 2 else Color(0.33, 0.22, 0.13)) if kind == "log" else (Color(0.3, 0.24, 0.85) if i < COLUMNS else Color(0.2, 0.42, 0.86)))
		_trim.paint(i, Color(0.82, 0.66, 0.42) if kind == "log" else (Color(0.93, 0.96, 1.0) if i < COLUMNS else Color(0.55, 0.62, 1.0)))
	add_child(_body)
	add_child(_trim)
	_draw_wall()


func tick(delta: float) -> void:
	reach = minf(reach + speed * delta, limit)
	_draw_wall()
	game.each(_strike)
	_warn_near()
	if _wave != null:
		_wave.cue(_mesh.material_overlay != null)
	elif _herd != null:
		_herd.cue(_mesh.material_overlay != null)
	else:
		_body.material_overlay = _mesh.material_overlay
	done = reach >= limit - Balance.EPS


## 예고: 벽 끝에서 차오른다
func swell(progress: float) -> void:
	risen = progress
	_draw_wall()


func _open(aside: float, radius: float) -> bool:
	return gaps.any(func(gap: Vector2) -> bool: return absf(aside - gap.x) <= gap.y - radius * 0.5)


func _draw_wall() -> void:
	var middle := dir * (reach - width * 0.5)
	_mesh.position = middle + Vector3(0, 0.06, 0)
	if kind == "log":
		_draw_logs(middle)
		return
	if HERDS.has(kind):
		_draw_herd(middle)
		return
	if _wave != null:
		var covers: Array[Vector3] = []
		for pillar in Arena.pillars:
			var at := Vector3(pillar.x, 0, pillar.z)
			covers.append(Vector3(-at.dot(_side), pillar.y + 0.15, at.dot(dir)))
		for gap in gaps:
			covers.append(Vector3(-gap.x, gap.y, -999.0))
		_wave.put(middle, dir, risen, reach, covers)
		return
	var step := _wide * 2.0 / COLUMNS
	var turn := Shapes.yaw(dir)
	for i in COLUMNS:
		var aside := (i + 0.5) * step - _wide
		var spot := middle + _side * aside
		if _cover(spot + dir * 0.4) >= 0 or _open(aside, 0.0):
			for posts: Posts in [_body, _trim]:
				posts.hide_one(i)
				posts.hide_one(COLUMNS + i)
			continue
		var tall := (1.75 + 0.3 * sin(i * 0.55 + reach * 1.6) + 0.18 * sin(i * 1.9 - reach * 2.3)) * risen
		# 물마루가 앞으로 말리고, 뒤로는 낮은 물이 끌려온다
		_body.put(i, spot + Vector3(0, tall * 0.5, 0), Vector3(step, maxf(tall, 0.02), width * 0.8), turn)
		_body.put(COLUMNS + i, spot - dir * width * 0.95 + Vector3(0, tall * 0.26, 0), Vector3(step, maxf(tall * 0.52, 0.02), width * 1.1), turn)
		_trim.put(i, spot + dir * width * 0.42 + Vector3(0, tall * 0.94, 0), Vector3(step * 0.96, 0.32 * risen + 0.02, width * 0.75), turn)
		var foam := 0.5 + 0.5 * sin(i * 2.4 + reach * 5.0)
		_trim.put(COLUMNS + i, spot + dir * width * (0.55 + 0.25 * foam) + Vector3(0, 0.12, 0), Vector3(step * 0.8, 0.2 * risen + 0.02, 0.25 + 0.3 * foam), turn)


## 떼 지어 달리는 것들. 화면이 없을 때는 상자로 대신한다: 한 마리는 몸, 머리, 다리 둘(body)과 뿔이나 집게 둘, 눈빛 둘(trim)로 되어 있다
func _draw_herd(middle: Vector3) -> void:
	var step := _wide * 2.0 / HERD
	var turn := Shapes.yaw(dir)
	var small := kind == "crab"
	for i in HERD:
		var aside := (i + 0.5) * step - _wide
		var spot := middle + _side * aside - dir * (0.55 * float(posmod(i * 7, 5)) / 4.0)
		var gone := _cover(spot + dir * 0.4) >= 0 or _open(aside, 0.0)
		if _herd != null:
			if gone or risen <= 0.0:
				_herd.hide_one(i)
			else:
				_herd.put(i, spot, turn, reach + i * 0.77, float(SHEETS[kind][1]) * risen)
			continue
		if gone:
			for k in 4:
				_body.hide_one(i * 4 + k)
				_trim.hide_one(i * 4 + k)
			continue
		var hop := absf(sin(reach * 1.7 + i * 1.9)) * (0.12 if small else 0.38) * risen
		var foot := sin(reach * 2.6 + i * 1.9) * 0.3
		var up := Vector3(0, hop, 0)
		var size := (0.62 if small else 1.0) * maxf(risen, 0.02)
		var parts: Array = [[Vector3(1.15, 0.55, 0.8), Vector3(0, 0.45, 0)], [Vector3(0.3, 0.2, 0.25), Vector3(0, 0.8, 0.35)], [Vector3(0.2, 0.4, 0.2), Vector3(-0.65, 0.2, foot)], [Vector3(0.2, 0.4, 0.2), Vector3(0.65, 0.2, -foot)]] if small \
			else [[Vector3(0.55, 0.6, 1.3), Vector3(0, 1.0, 0)], [Vector3(0.34, 0.5, 0.5), Vector3(0, 1.55, 0.75)], [Vector3(0.18, 0.8, 0.18), Vector3(-0.16, 0.4, 0.4 + foot)], [Vector3(0.18, 0.8, 0.18), Vector3(0.16, 0.4, -0.4 - foot)]]
		var trims: Array = [[Vector3(0.42, 0.36, 0.42), Vector3(-0.72, 0.62, 0.55)], [Vector3(0.42, 0.36, 0.42), Vector3(0.72, 0.62, 0.55)], [Vector3(0.1, 0.1, 0.06), Vector3(-0.1, 0.95, 0.5)], [Vector3(0.1, 0.1, 0.06), Vector3(0.1, 0.95, 0.5)]] if small \
			else [[Vector3(0.1, 0.75, 0.1), Vector3(-0.32, 2.1, 0.65)], [Vector3(0.1, 0.75, 0.1), Vector3(0.32, 2.1, 0.65)], [Vector3(0.5, 0.1, 0.1), Vector3(-0.42, 2.25, 0.65)], [Vector3(0.5, 0.1, 0.1), Vector3(0.42, 2.25, 0.65)]]
		for k in 4:
			for pair: Array in [[_body, parts[k]], [_trim, trims[k]]]:
				var off: Vector3 = pair[1][1] * size
				(pair[0] as Posts).put(i * 4 + k, spot + up - _side * off.x + dir * off.z + Vector3(0, off.y, 0), pair[1][0] * size, turn)


## 빈틈 사이를 통나무로 잇는다
func _draw_logs(middle: Vector3) -> void:
	var edges: Array[Vector2] = []
	var from := -_wide
	var sorted := gaps.duplicate()
	sorted.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
	for gap: Vector2 in sorted:
		edges.append(Vector2(from, gap.x - gap.y))
		from = gap.x + gap.y
	edges.append(Vector2(from, _wide))
	var used := 0
	var roll := Basis(_side, (reach / LOG) * (1.0 if _side.cross(Vector3.UP).dot(dir) < 0.0 else -1.0))
	var lay := Basis(dir.cross(_side), 0.0) * Basis(_side.cross(Vector3.UP).normalized(), PI * 0.5)
	for edge in edges:
		var long := edge.y - edge.x
		if long < 0.5:
			continue
		var many := maxi(ceili(long / 3.6), 1)
		for k in many:
			if used >= _body.multimesh.instance_count:
				break
			var each := long / many
			var aside := edge.x + each * (k + 0.5)
			var at := middle + _side * aside + Vector3(0, LOG * risen, 0)
			var basis := roll * lay
			_body.put_basis(used, basis.scaled_local(Vector3(risen, each * 0.94, risen).maxf(0.01)), at)
			_trim.put_basis(used, basis.scaled_local(Vector3(risen, each * 0.97, risen).maxf(0.01)), at)
			used += 1
	_body.clear(used)
	_trim.clear(used)


func ahead(p: Vector3, radius: float) -> float:
	return p.dot(dir) - radius - reach


func refuge(p: Vector3) -> Vector3:
	var aside := p.dot(_side)
	if gaps.is_empty() or passed or ahead(p, 0.0) < -0.5 or _open(aside, 0.4):
		return Vector3.INF
	var best := gaps[0]
	for gap in gaps:
		if absf(gap.x - aside) < absf(best.x - aside):
			best = gap
	return p + _side * (best.x - aside)


func _touches(point: Vector3, radius: float) -> bool:
	if _open(point.dot(_side), radius):
		return false
	var along := point.dot(dir)
	return along - radius <= reach and along + radius >= reach - width


func _cover(p: Vector3) -> int:
	for i in Arena.pillars.size():
		var pillar := Vector3(Arena.pillars[i].x, 0, Arena.pillars[i].z)
		if pillar.dot(dir) < p.dot(dir) and absf((pillar - p).dot(_side)) < Arena.pillars[i].y + 0.15:
			return i
	return -1


func _from(p: Vector3) -> Vector3:
	return p - dir * 2.0
