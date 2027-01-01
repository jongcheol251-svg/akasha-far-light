class_name RoomFloor
extends RefCounted
## 직사각형이 아닌 방의 바닥. 바깥 테두리 하나와 뚫린 곳들로 이루어지고, 오목해도 된다.
## 가장자리는 낮은 난간과 허공이라 몸은 넘지 못하지만 탄, 방패, 충격파, 광선은 넘어간다.
## 테두리의 점은 Vector2(x, z)로 적고, 방의 가운데가 (0, 0)이다. 기획은 studio/design/rooms-and-map.md

## 넓은 방에서 적이 걷는 길을 다시 찾기까지의 걸음 수
const REROUTE := 12
const GRID := 1.5
const RIMS := 12

var outer: PackedVector2Array
var holes: Array[PackedVector2Array] = []
## 걸어서 건널 수 있는 얕은 물. 바닥의 일부다
var shallows: Array[PackedVector2Array] = []
## 갈라진 틈. 몸은 넘어갈 수 있지만(떨어진다) 적이 걷는 길과 물건 자리는 피한다
var rifts: Array[PackedVector2Array] = []
## 싸우다가 차례로 무너지는 곳. 오른쪽 위부터 시계 방향이고, 무너지면 rifts가 된다
var crumbles: Array[PackedVector2Array] = []
## 떨어져 나갔다가 다시 붙는 조각들: {piece: 바닥에서 도려낸 모양, area: 테두리 밖까지 넉넉한 모양, go: 다 벌어졌을 때 옮겨 간 거리}
var drifts: Array[Dictionary] = []
## 마지막에 홀로 남는 둥근 바닥의 반지름(가운데는 0, 0). 0이면 없다. 틈과 무너지는 모서리는 모두 이 바깥에 있어야 한다
var island: float = 0.0
## 지금 옮겨 가 있는 거리들과, 붙어 있을 때의 [테두리, 틈들, 줄인 테두리들]
var _off: Array[Vector2] = []
var _home: Array = []
## 떨어져 나간 조각의 번호들(길 찾기). 비트 하나가 조각 하나
var _away: int = 0
## 감싸는 직사각형의 절반
var half: Vector2 = Vector2.ZERO
var area: float = 0.0
## 문 자리(왼쪽부터), 보상 자리, 시작 자리
var doors: Array[Vector2] = []
var center: Vector3 = Vector3.ZERO
var start: Vector3 = Vector3.ZERO
## 외우주의 중앙 신전인가
var temple: bool = false
## 몸의 반지름 → 가장자리에서 그만큼 줄인 테두리
var _insets: Dictionary = {}
var _navs: Dictionary = {}
var _grid: Array[Vector3] = []


static func make(shape: Dictionary, mirror: bool = false) -> RoomFloor:
	var out := RoomFloor.new()
	out.outer = _loop(shape["outer"], mirror)
	for hole: Array in shape.get("holes", []):
		out.holes.append(_loop(hole, mirror))
	for shallow: Array in shape.get("shallows", []):
		out.shallows.append(_loop(shallow, mirror))
	for rift: Array in shape.get("rifts", []):
		out.rifts.append(_loop(rift, mirror))
	for piece: Array in shape.get("crumbles", []):
		out.crumbles.append(_loop(piece, mirror))
	out.crumbles.sort_custom(func(a: PackedVector2Array, b: PackedVector2Array) -> bool: return _clock(a) < _clock(b))
	for drift: Dictionary in shape.get("drifts", []):
		var loop := _loop(drift["piece"], mirror)
		var go: Vector2 = drift["go"]
		var parts := Geometry2D.intersect_polygons(loop, out.outer)
		out.drifts.append({"area": loop, "piece": parts[0], "go": Vector2(-go.x if mirror else go.x, go.y)})
		out._off.append(Vector2.ZERO)
	for p in out.outer:
		out.half = Vector2(maxf(out.half.x, absf(p.x)), maxf(out.half.y, absf(p.y)))
	out.temple = shape.get("temple", false)
	out.island = shape.get("island", 0.0)
	out.area = _size(out.outer)
	for hole in out.holes:
		out.area -= _size(hole)
	var side := Vector2(-1.0 if mirror else 1.0, 1.0)
	for door: Vector2 in shape["doors"]:
		out.doors.append(door * side)
	if mirror:
		out.doors.reverse()
	out.center = _up(shape["center"] * side)
	out.start = _up(shape["start"] * side)
	return out


static func _up(p: Vector2) -> Vector3:
	return Vector3(p.x, 0, p.y)


static func _flat(p: Vector3) -> Vector2:
	return Vector2(p.x, p.z)


## 도는 방향을 하나로 맞춘다
static func _loop(points: Array, mirror: bool) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p: Vector2 in points:
		out.append(Vector2(-p.x if mirror else p.x, p.y))
	if Geometry2D.is_polygon_clockwise(out):
		out.reverse()
	return out


static func _size(loop: PackedVector2Array) -> float:
	var sum := 0.0
	for i in loop.size():
		sum += loop[i].cross(loop[(i + 1) % loop.size()])
	return absf(sum) * 0.5


## 위에서부터 시계 방향으로 잰 각도
static func _clock(loop: PackedVector2Array) -> float:
	var middle := Vector2.ZERO
	for p in loop:
		middle += p / loop.size()
	return fposmod(atan2(middle.x, -middle.y), TAU)


## 무너질 곳에 붙은 틈의 번호. 없으면 -1
func rift_in(piece: PackedVector2Array) -> int:
	for i in rifts.size():
		if not Geometry2D.intersect_polygons(rifts[i], piece).is_empty():
			return i
	return -1


## 무너진 뒤의 틈: 틈과 무너질 곳을 합친 모양
func fallen(piece: PackedVector2Array) -> PackedVector2Array:
	var i := rift_in(piece)
	var best := piece
	for loop in Geometry2D.merge_polygons(rifts[i], piece) if i >= 0 else [piece]:
		if _size(loop) >= _size(best) and not Geometry2D.is_polygon_clockwise(loop):
			best = loop
	return best


## 한 곳이 무너진다. 바뀐 틈의 번호를 돌려준다
func crumble(piece: PackedVector2Array) -> int:
	var i := rift_in(piece)
	var hole := fallen(piece)
	if i < 0:
		rifts.append(hole)
		i = rifts.size() - 1
	else:
		rifts[i] = hole
	_insets.clear()
	_navs.clear()
	_grid.clear()
	return i


# --- 홀로 남는 둥근 바닥 ---

## 둥근 바닥의 테두리
func ring_loop(radius: float) -> PackedVector2Array:
	var points: Array = []
	for i in 48:
		points.append(Vector2.from_angle(TAU * i / 48.0) * radius)
	return _loop(points, false)


## 둥근 바닥 바깥을 부채꼴로 나눈 조각들. 테두리 밖의 등과 난간까지 넉넉히 품는다. 무너지는 모서리와는 겹칠 수 있다
func rims() -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = []
	if island <= 0.0:
		return out
	var wide: PackedVector2Array = Geometry2D.offset_polygon(outer, 2.6, Geometry2D.JOIN_MITER)[0]
	for i in RIMS:
		var from := TAU * (i - 0.5) / RIMS
		var points: Array = []
		for k in 5:
			points.append(Vector2.from_angle(from + TAU / RIMS * k / 4.0) * island)
		for k in [1.0, 0.0]:
			points.append(Vector2.from_angle(from + TAU / RIMS * k) * 60.0)
		out.append_array(Geometry2D.intersect_polygons(_loop(points, false), wide))
	return out


## 둥근 바닥만 남기고 모두 무너진다
func shrink() -> void:
	outer = ring_loop(island)
	holes.clear()
	rifts.clear()
	crumbles.clear()
	area = _size(outer)
	_insets.clear()
	_navs.clear()
	_grid.clear()


# --- 떨어져 나가는 조각 ---

static func moved(loop: PackedVector2Array, by: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in loop:
		out.append(p + by)
	return out


## 조각들을 제자리에서 이만큼 옮긴다. 옮겨 간 만큼 바깥 테두리가 넓어지고, 비운 자리는 틈이 된다. 새로 생긴 틈들을 돌려준다
func shift(to: Array[Vector2]) -> Array[PackedVector2Array]:
	var gaps: Array[PackedVector2Array] = []
	if _home.is_empty():
		_home = [outer, rifts, _insets]
	_off = to.duplicate()
	outer = _home[0]
	rifts = (_home[1] as Array[PackedVector2Array]).duplicate()
	_away = 0
	for i in drifts.size():
		if to[i].is_zero_approx():
			continue
		_away |= 1 << i
		var piece: PackedVector2Array = drifts[i]["piece"]
		var now := moved(piece, to[i])
		var wide := outer
		for loop in Geometry2D.merge_polygons(outer, now):
			if not Geometry2D.is_polygon_clockwise(loop) and _size(loop) >= _size(wide):
				wide = loop
		outer = wide
		for loop in Geometry2D.clip_polygons(piece, now):
			if not Geometry2D.is_polygon_clockwise(loop) and _size(loop) > 0.05:
				gaps.append(loop)
	rifts.append_array(gaps)
	_insets = _home[2] if _away == 0 else {}
	return gaps


## 조각과 나머지 바닥이 맞닿은 선들(붙어 있을 때의 자리)
func seams(i: int) -> Array:
	var lines: Array = Geometry2D.intersect_polyline_with_polygon(_ring(drifts[i]["area"]), _home[0] if not _home.is_empty() else outer)
	for loop: PackedVector2Array in holes + (_home[1] if not _home.is_empty() else rifts):
		var next: Array = []
		for line: PackedVector2Array in lines:
			next.append_array(Geometry2D.clip_polyline_with_polygon(line, loop))
		lines = next
	return lines


## 이 자리를 싣고 있는 조각의 번호. 없으면 -1
func rider(p: Vector3) -> int:
	for i in drifts.size():
		if holds(_flat(p) - _off[i], drifts[i]["piece"]):
			return i
	return -1


## 움직이는 조각에 걸치는 자리인가. 물건과 지형은 여기에 놓지 않는다
func adrift(p: Vector3, reach: float = 0.0) -> bool:
	return drifts.any(func(d: Dictionary) -> bool: return depth(d["piece"], p) > -reach)


# --- 안과 밖 ---

## [바깥 테두리들, 뚫린 곳들, 갈라진 틈들, 틈의 가장자리 가운데 바닥 위인 선들]. 몸의 가운데가 있어도 되는 자리의 테두리
func _inset(inset: float) -> Array:
	var key := roundi(inset * 100.0)
	if not _insets.has(key):
		var bodies: Array[PackedVector2Array] = []
		for loop in Geometry2D.offset_polygon(outer, -key * 0.01, Geometry2D.JOIN_MITER) if key != 0 else [outer]:
			if key == 0 or not Geometry2D.is_polygon_clockwise(loop):
				bodies.append(loop)
		var gaps: Array[PackedVector2Array] = []
		for hole in holes:
			gaps.append_array(Geometry2D.offset_polygon(hole, key * 0.01, Geometry2D.JOIN_MITER) if key != 0 else [hole])
		var cracks: Array[PackedVector2Array] = []
		for rift in rifts:
			cracks.append_array(Geometry2D.offset_polygon(rift, key * 0.01, Geometry2D.JOIN_MITER) if key != 0 else [rift])
		var rims: Array = []
		for crack in cracks:
			var parts: Array = []
			for body in bodies:
				parts.append_array(Geometry2D.intersect_polyline_with_polygon(_ring(crack), body))
			for other: PackedVector2Array in gaps + cracks.filter(func(c: PackedVector2Array) -> bool: return c != crack):
				var next: Array = []
				for part: PackedVector2Array in parts:
					next.append_array(Geometry2D.clip_polyline_with_polygon(part, other))
				parts = next
			rims.append_array(parts)
		_insets[key] = [bodies, gaps, cracks, rims]
	return _insets[key]


## over면 갈라진 틈 위도 안으로 친다
func contains(p: Vector3, inset: float = 0.0, over: bool = false) -> bool:
	var at := _flat(p)
	var loops := _inset(inset)
	for gap: PackedVector2Array in (loops[1] if over else loops[1] + loops[2]):
		if holds(at, gap):
			return false
	for body: PackedVector2Array in loops[0]:
		if holds(at, body):
			return true
	return false


## 얕은 물에 닿는가. reach는 몸이나 물건의 반지름
func is_wet(p: Vector3, reach: float = 0.0) -> bool:
	return shallows.any(func(loop: PackedVector2Array) -> bool: return depth(loop, p) > -reach)


## 점이 테두리 안에 있는가. 엔진의 판정은 꼭짓점을 스치는 선에서 드물게 틀리므로 조금 옮긴 점과 견주어, 다르면 직접 센다
static func holds(at: Vector2, loop: PackedVector2Array) -> bool:
	var one := Geometry2D.is_point_in_polygon(at, loop)
	if Geometry2D.is_point_in_polygon(at + Vector2(0.00037, 0.00023), loop) == one:
		return one
	var inside := false
	var a := loop[-1]
	for b in loop:
		if (a.y > at.y) != (b.y > at.y) and at.x < (b.x - a.x) * (at.y - a.y) / (b.y - a.y) + a.x:
			inside = not inside
		a = b
	return inside


## 테두리 안쪽으로 들어간 거리. 밖이면 음수
static func depth(loop: PackedVector2Array, p: Vector3) -> float:
	var at := _flat(p)
	var gap := _nearest(at, [loop]).distance_to(at)
	return gap if holds(at, loop) else -gap


## 닫힌 테두리를 따라 한 바퀴 도는 선
static func _ring(loop: PackedVector2Array) -> PackedVector2Array:
	var out := loop.duplicate()
	out.append(loop[0])
	return out


static func _nearest(at: Vector2, loops: Array, closed: bool = true) -> Vector2:
	var best := at
	var least := INF
	for loop: PackedVector2Array in loops:
		for i in loop.size() if closed else loop.size() - 1:
			var on := Geometry2D.get_closest_point_to_segment(at, loop[i], loop[(i + 1) % loop.size()])
			if on.distance_squared_to(at) < least:
				least = on.distance_squared_to(at)
				best = on
	return best


## walk면 갈라진 틈에서도 밀어낸다(길 찾기)
func clamp_point(p: Vector3, inset: float, walk: bool = false) -> Vector3:
	var at := _flat(p)
	var loops := _inset(inset)
	var bodies: Array = loops[0]
	if not bodies.any(func(body: PackedVector2Array) -> bool: return holds(at, body)):
		at = _nearest(at, bodies)
	for gap: PackedVector2Array in loops[1]:
		if holds(at, gap):
			at = _nearest(at, [gap])
	if walk and loops[2].any(func(crack: PackedVector2Array) -> bool: return holds(at, crack)):
		at = _nearest(at, loops[3], false)
	return Vector3(at.x, p.y, at.y)


# --- 길 찾기 ---

## 모퉁이(꺾이는 점)들과 그 사이의 거리. 길은 언제나 모퉁이에서 꺾인다
func _nav(inset: float) -> Dictionary:
	var key := roundi(inset * 100.0)
	if _navs.has(key):
		return _navs[key]
	if _away != 0:
		# 길은 언제나 붙어 있을 때의 모양으로 만든다
		var now := _off
		var none: Array[Vector2] = []
		none.resize(drifts.size())
		none.fill(Vector2.ZERO)
		shift(none)
		var made := _nav(inset)
		shift(now)
		return made
	var nodes: Array[Vector2] = []
	var loops := _inset(inset + 0.06)
	for body: PackedVector2Array in loops[0]:
		nodes.append_array(_corners(body, false))
	for gap: PackedVector2Array in loops[1] + loops[2]:
		nodes.append_array(_corners(gap, true))
	var far: Array = []
	if not drifts.is_empty():
		return _drift_nav(key, nodes, inset)
	for a in nodes:
		far.append(nodes.map(func(b: Vector2) -> float: return a.distance_to(b) if _open(a, b, inset) else INF))
	for k in nodes.size():
		for i in nodes.size():
			for j in nodes.size():
				far[i][j] = minf(far[i][j], far[i][k] + far[k][j])
	_navs[key] = {"nodes": nodes, "far": far, "to": Vector2.INF, "left": []}
	return _navs[key]


## 조각이 떨어져 나가는 방의 길: 벌어진 틈의 모퉁이까지 넣고, 모퉁이 사이의 길마다 어느 조각이 떨어져 나가면 끊기는지를 적어 둔다
func _drift_nav(key: int, nodes: Array[Vector2], inset: float) -> Dictionary:
	var strips: Array = []
	for drift in drifts:
		var mine: Array[PackedVector2Array] = []
		for loop in Geometry2D.clip_polygons(drift["piece"], moved(drift["piece"], drift["go"])):
			if Geometry2D.is_polygon_clockwise(loop) or _size(loop) < 0.05:
				continue
			mine.append(loop)
			for grown in Geometry2D.offset_polygon(loop, inset + 0.06, Geometry2D.JOIN_MITER):
				for p in _corners(grown, true):
					if contains(_up(p), inset):
						nodes.append(p)
		strips.append(mine)
	var links: Array = []
	for a in nodes:
		links.append([])
	for i in nodes.size():
		for j in range(i + 1, nodes.size()):
			if not _open(nodes[i], nodes[j], inset):
				continue
			var cut := 0
			var line := PackedVector2Array([nodes[i], nodes[j]])
			for k in strips.size():
				if strips[k].any(func(loop: PackedVector2Array) -> bool: return not Geometry2D.intersect_polyline_with_polygon(line, loop).is_empty()):
					cut |= 1 << k
			var long := nodes[i].distance_to(nodes[j])
			links[i].append([j, long, cut])
			links[j].append([i, long, cut])
	_navs[key] = {"nodes": nodes, "links": links, "to": Vector2.INF, "left": [], "away": 0}
	return _navs[key]


## 목적지에서 거꾸로 번져 가며 모퉁이마다 남은 거리를 잰다
func _spread(nav: Dictionary, direct: Array) -> Array:
	var out := direct.duplicate()
	var done: Array[bool] = []
	done.resize(out.size())
	for turn in out.size():
		var best := -1
		for i in out.size():
			if not done[i] and out[i] < INF and (best < 0 or out[i] < out[best]):
				best = i
		if best < 0:
			break
		done[best] = true
		for link: Array in nav["links"][best]:
			if link[2] & _away == 0:
				out[link[0]] = minf(out[link[0]], out[best] + link[1])
	return out


static func _corners(loop: PackedVector2Array, hole: bool) -> Array[Vector2]:
	var out: Array[Vector2] = []
	var turn := -1.0 if Geometry2D.is_polygon_clockwise(loop) else 1.0
	for i in loop.size():
		var bend := (loop[i] - loop[i - 1]).cross(loop[(i + 1) % loop.size()] - loop[i]) * turn
		# Geometry2D는 y가 위인 좌표로 방향을 센다
		if (bend > 0.001) == hole and absf(bend) > 0.001:
			out.append(loop[i])
	return out


## 반지름 inset의 몸이 a에서 b까지 곧장 걸어갈 수 있는가
func _open(a: Vector2, b: Vector2, inset: float) -> bool:
	if a.distance_squared_to(b) < 0.0001:
		return true
	var line := PackedVector2Array([a, b])
	var loops := _inset(maxf(inset - 0.03, 0.0))
	for gap: PackedVector2Array in loops[1] + loops[2]:
		if not Geometry2D.intersect_polyline_with_polygon(line, gap).is_empty():
			return false
	return loops[0].any(func(body: PackedVector2Array) -> bool: return Geometry2D.clip_polyline_with_polygon(line, body).is_empty())


func is_open(from: Vector3, to: Vector3, inset: float) -> bool:
	return _open(_flat(clamp_point(from, inset)), _flat(clamp_point(to, inset)), inset)


## 모퉁이마다 목적지까지 남은 거리. 목적지가 반 걸음 넘게 옮겨 가면 다시 잰다
func _left(nav: Dictionary, to: Vector2, inset: float) -> Array:
	if (nav["to"] as Vector2).distance_to(to) > 0.5 or nav.get("away", 0) != _away:
		nav["to"] = to
		if nav.has("links"):
			nav["away"] = _away
			nav["left"] = _spread(nav, nav["nodes"].map(func(n: Vector2) -> float: return n.distance_to(to) if _open(n, to, inset) else INF))
			return nav["left"]
		var direct: Array = nav["nodes"].map(func(n: Vector2) -> float: return n.distance_to(to) if _open(n, to, inset) else INF)
		nav["left"] = range(direct.size()).map(func(i: int) -> float:
			var best := INF
			for j in direct.size():
				best = minf(best, nav["far"][i][j] + direct[j])
			return best)
	return nav["left"]


## 다음에 향할 자리와 걸어야 할 거리: {goal, length}
func route(from: Vector3, to: Vector3, inset: float) -> Dictionary:
	var a := _flat(clamp_point(from, inset, true))
	var b := _flat(clamp_point(to, inset, true))
	if _open(a, b, inset):
		return {"goal": to, "length": a.distance_to(b)}
	var nav := _nav(inset)
	var left := _left(nav, b, inset)
	var goal := b
	var least := INF
	var touched := Vector2.INF
	var rest := INF
	for i in left.size():
		var node: Vector2 = nav["nodes"][i]
		var step := a.distance_to(node)
		# 이미 닿은 모퉁이는 지나간 것으로 본다
		if step < 0.12:
			if step + left[i] < rest:
				rest = step + left[i]
				touched = node
			continue
		if step + left[i] >= least or not _open(a, node, inset):
			continue
		least = step + left[i]
		goal = node
	# 닿은 모퉁이의 다음 길이 아직 가려 있으면 그 모퉁이까지 마저 간다
	if rest < least - 0.25:
		return {"goal": _up(touched), "length": rest}
	return {"goal": _up(goal), "length": least if least < INF else a.distance_to(b)}



## from에서 걸어서 to를 쓸 수 있는 곳(reach 안)까지 갈 수 있는가
func reaches(from: Vector3, to: Vector3, reach: float, inset: float) -> bool:
	var stand := clamp_point(to, inset, true)
	if _flat(stand).distance_to(_flat(to)) > reach:
		return false
	var at := clamp_point(from, inset, true)
	for i in 80:
		var goal: Vector3 = route(at, stand, inset)["goal"]
		if not _open(_flat(at), _flat(goal), inset):
			return false
		if _flat(goal).distance_to(_flat(stand)) < 0.05:
			return true
		at = goal
	return false


# --- 자리 고르기 ---

## 고르게 흩어진 바닥의 점들
func grid() -> Array[Vector3]:
	if _grid.is_empty():
		var columns := int(half.x / GRID)
		var rows := int(half.y / GRID)
		for i in range(-columns, columns + 1):
			for j in range(-rows, rows + 1):
				var at := Vector3(i * GRID, 0, j * GRID)
				if contains(at, 1.0) and not adrift(at, 0.6):
					_grid.append(at)
	return _grid


## 적이 나올 자리: 리샤에게서 걸어서 near~far 떨어진 두 무리. 번갈아 하나씩 준다
func spawn_points(lisha: Vector3, near: float, far: float, rng: RandomNumberGenerator) -> Array[Vector3]:
	var pool: Array[Vector3] = []
	for at in grid():
		if Shapes.flat_distance(at, lisha) >= near and Arena.touching(at, 1.0) < 0 and route(at, lisha, 0.5)["length"] <= far:
			pool.append(at)
	if pool.is_empty():
		return pool
	var first := pool[rng.randi_range(0, pool.size() - 1)]
	var second := first
	for at in pool:
		if Shapes.flat_distance(at, first) > Shapes.flat_distance(second, first):
			second = at
	var groups: Array = [[], []]
	for at in pool:
		groups[0 if Shapes.flat_distance(at, first) <= Shapes.flat_distance(at, second) else 1].append(at)
	groups[0].sort_custom(func(a: Vector3, b: Vector3) -> bool: return Shapes.flat_distance(a, first) < Shapes.flat_distance(b, first))
	groups[1].sort_custom(func(a: Vector3, b: Vector3) -> bool: return Shapes.flat_distance(a, second) < Shapes.flat_distance(b, second))
	var out: Array[Vector3] = []
	for i in maxi(groups[0].size(), groups[1].size()):
		for group: Array in groups:
			if i < group.size():
				out.append(group[i])
	return out


## 보상 곁에서 서로 떨어진 자리들. 판매기와 상자 같은 물건을 놓는다
func nooks(count: int, taken: Array[Vector3]) -> Array[Vector3]:
	var used := taken.duplicate()
	var out: Array[Vector3] = []
	for i in count:
		var best := center
		var top := -INF
		for at in grid():
			if Arena.touching(at, 1.2) >= 0 or not contains(at, 1.4):
				continue
			var room := INF
			for other in used:
				room = minf(room, Shapes.flat_distance(at, other))
			# 넉넉히 떨어지면 그다음은 보상에서 가까운 쪽
			var score := minf(room, 4.0) * 10.0 - Shapes.flat_distance(at, center)
			if score > top:
				top = score
				best = at
		out.append(best)
		used.append(best)
	return out


## 문 자리에서 방 안을 보는 방향
func inward(door: Vector2) -> Vector2:
	var best := Vector2.DOWN
	var least := INF
	for loop: PackedVector2Array in [outer] + holes:
		for i in loop.size():
			var a := loop[i]
			var b := loop[(i + 1) % loop.size()]
			var gap := Geometry2D.get_closest_point_to_segment(door, a, b).distance_to(door)
			if gap < least:
				least = gap
				best = (b - a).orthogonal().normalized()
				if not contains(_up((a + b) * 0.5 + best * 0.2)):
					best = -best
	return best


# --- 그리기 ---

## 뚫린 곳이 없는 조각들로 나눈다. cut이면 갈라진 틈도 도려낸다
func _pieces(cut: bool = false) -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = [outer]
	for hole in (holes + rifts if cut else holes):
		var middle := Vector2.ZERO
		for p in hole:
			middle += p / hole.size()
		var next: Array[PackedVector2Array] = []
		for piece in out:
			for side: float in [-1.0, 1.0]:
				var box := PackedVector2Array([Vector2(middle.x, -99), Vector2(middle.x + side * 99, -99), Vector2(middle.x + side * 99, 99), Vector2(middle.x, 99)])
				for part in Geometry2D.intersect_polygons(piece, box):
					next.append_array(Geometry2D.clip_polygons(part, hole))
		out = next
	return out


func mesh(cut: bool = false) -> ArrayMesh:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	for piece in _pieces(cut):
		for i in Geometry2D.triangulate_polygon(piece):
			verts.append(_up(piece[i]))
			normals.append(Vector3.UP)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return out


## 한 줄(x 또는 z가 at)이 바닥 위를 지나는 구간들
func spans(at: float, along_x: bool) -> Array:
	var line := PackedVector2Array([Vector2(-99, at), Vector2(99, at)] if along_x else [Vector2(at, -99), Vector2(at, 99)])
	var out: Array = Geometry2D.intersect_polyline_with_polygon(line, outer)
	for hole in holes:
		var next: Array = []
		for part: PackedVector2Array in out:
			next.append_array(Geometry2D.clip_polyline_with_polygon(part, hole))
		out = next
	return out
