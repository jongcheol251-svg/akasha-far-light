class_name TerrainMaker
extends RefCounted
## 구역의 기둥과 지형을 무작위 자리에 배치한다. 서로 겹치지 않고 시작 자리와 보상 자리를 비운다.
## rule(Regions의 terrain): pillars [최소, 최대], sets 가운데 하나를 고름, boss는 보스방에서 하나를 고름
## 막힌 자리(blocked)는 Vector3(x, 반지름, z)로 적는다

const TRAPS := {
	"vents": {"radius": 1.2, "damage": 10.0, "color": Color(1.0, 0.45, 0.1), "plume": Color(1.0, 0.5, 0.1, 0.75), "tags": ["unblockable", "trap", "fire"]},
	"geyser": {"radius": 1.6, "damage": 8.0, "color": Color(0.3, 0.7, 1.0), "plume": Color(0.5, 0.8, 1.0, 0.7), "tags": ["unblockable", "trap"], "wet": true},
}
## 외우주에 뒤섞여 나오는 다른 지역의 장치와 그곳의 빛깔
const ECHOES: Array[String] = ["giant", "flood", "bombing", "wrath", "eruption", "belts", "blooms", "roots"]
const ECHO_TONE := Color(0.72, 0.56, 1.0)
const CYCLE := 3.0
const STEP := 0.3
## 화염구의 모양: 한 줄, 고리, 흩어짐, 떠돎(터질 때마다 자리를 옮김)
const VENTS: Array[String] = ["line", "ring", "scatter", "roam", "roam"]
## 웅덩이가 자리를 옮길 확률과 간격(초)
const SHIFT_CHANCE := 0.5
const SHIFT := [8.0, 11.0]
const START_CLEAR := 2.4
const NOWHERE := Vector3.INF


## 이 넓이까지는 지형을 한 벌, 넘으면 두 벌 놓는다
const DOUBLE_AREA := 600.0


static func fill(out: Dictionary, rule: Dictionary, boss: bool, rng: RandomNumberGenerator) -> void:
	var floor: RoomFloor = out.get("floor")
	var center: Vector3 = floor.center if floor != null else Vector3.ZERO
	# 보스방은 넓어도 한 벌만 놓는다. 보스의 공격이 이미 바닥을 채운다
	var times := 2 if floor != null and floor.area > DOUBLE_AREA and not boss else 1
	var half: Vector2 = out["half"]
	var cut: float = out["cut"]
	var start: Vector3 = out["start"]
	out["terrain_seed"] = rng.randi()
	# 시작 자리와 가운데(보상이 놓이는 곳)
	var blocked: Array[Vector3] = [Vector3(start.x, START_CLEAR, start.z)]
	var for_pillars: Array[Vector3] = [blocked[0], Vector3(center.x, 1.4, center.z)]
	for i in 2 if boss else rng.randi_range(rule["pillars"][0], rule["pillars"][1]) * times:
		var size := rng.randf_range(0.7, 1.3)
		# 문과 귀퉁이의 물건을 가리지 않게 벽에서 떨어뜨린다
		var at := spot(for_pillars, half - Vector2(2.4, 2.2), 0.0, size, rng, 2.0, floor, 2.4, true)
		if at != NOWHERE:
			out["pillars"].append(Vector3(at.x, size, at.z))
			blocked.append(Vector3(at.x, size, at.z))
			for_pillars.append(blocked[-1])
	var sets: Array = rule["boss" if boss else "sets"]
	var picked: Array = sets[rng.randi_range(0, sets.size() - 1)]
	var channels := floor != null and not floor.shallows.is_empty()
	var list: Array = picked if times == 1 else picked + picked
	var echoed: Array[String] = []
	for i in list.size():
		var what: String = list[i]
		# 물길이 있는 방에는 웅덩이를 한 벌만 더한다
		if channels and what == "water" and i >= picked.size():
			continue
		# 갈라진 방에는 움직이는 틈도 한 벌만 더한다
		if floor != null and not floor.rifts.is_empty() and what == "gaps" and i >= picked.size():
			continue
		var echo := what == "echo"
		if echo:
			# 한 방에서 같은 것이 되풀이되지 않는다
			var left := ECHOES.filter(func(e: String) -> bool: return not e in echoed)
			what = left[rng.randi_range(0, left.size() - 1)]
			echoed.append(what)
		var before: int = out.get("gimmicks", []).size()
		match what:
			"water", "lava":
				_pool(out, what, blocked, rng)
			"gaps":
				for k in 2:
					_gap(out, blocked, rng)
			"vents":
				_vents(out, blocked, rng)
			"flood":
				# 바다는 하나뿐이다
				if i < picked.size():
					var sides: Array[Vector3] = [Vector3.RIGHT, Vector3.LEFT, Vector3.BACK, Vector3.FORWARD]
					var side := sides[rng.randi_range(0, 3)]
					out.get_or_add("gimmicks", []).append({"type": "flood", "side": side, "reach": minf(half.x, half.y) * rng.randf_range(0.95, 1.15), "first": rng.randf_range(2.0, 4.0)})
			"giant", "bombing", "wrath", "eruption":
				# 방 전체를 쓰는 것은 넓은 방에도 하나만
				if i < picked.size():
					out.get_or_add("gimmicks", []).append({"type": what, "first": rng.randf_range(3.0, 6.0)})
			"belts":
				for k in 2:
					_belt(out, blocked, rng)
			"blooms":
				for k in 2 if i < picked.size() else 1:
					var at := spot(blocked, half, cut, 1.5, rng, 0.8, floor, 0.3, true)
					if at != NOWHERE:
						out.get_or_add("gimmicks", []).append({"type": "bloom", "at": at, "first": 1.5 + k})
						blocked.append(Vector3(at.x, 1.5, at.z))
			"roots":
				var at := spot(blocked, half, cut, 1.4, rng, 0.6, floor)
				if at != NOWHERE:
					out.get_or_add("gimmicks", []).append({"type": "root", "at": at, "first": 2.5 + 3.0 * i})
			"wells":
				var at := spot(blocked, half, cut, 1.8, rng, 0.6, floor)
				if at != NOWHERE:
					out.get_or_add("gimmicks", []).append({"type": "well", "at": at, "first": 3.0 + 2.5 * i})
			"geyser":
				for k in 2:
					_trap(out, what, spot(blocked, half, cut, 1.6, rng, 0.3, floor), CYCLE + k * CYCLE * 0.5, true)
		if echo:
			for item: Dictionary in out.get("gimmicks", []).slice(before):
				item["tone"] = ECHO_TONE


## 비어 있는 자리. 못 찾으면 NOWHERE. margin은 가장자리에서 띄우는 거리(floor가 있는 방)
static func spot(blocked: Array[Vector3], half: Vector2, cut: float, radius: float, rng: RandomNumberGenerator, gap: float = 0.6, floor: RoomFloor = null, margin: float = 0.3, dry: bool = false) -> Vector3:
	for i in 40 if floor == null else 100:
		var x := half.x - radius - 0.3
		var z := half.y - radius - 0.3
		var at := Vector3(rng.randf_range(-x, x), 0, rng.randf_range(-z, z))
		if absf(at.x) + absf(at.z) <= half.x + half.y - cut - radius * 1.42 and is_free(blocked, at, radius + gap) and (floor == null or floor.contains(at, radius + margin)) and not (dry and floor != null and floor.is_wet(at, radius)):
			return at
	return NOWHERE


static func is_free(blocked: Array[Vector3], at: Vector3, reach: float) -> bool:
	return blocked.all(func(b: Vector3) -> bool: return Vector2(at.x - b.x, at.z - b.z).length() >= b.y + reach)


## 두 원을 겹쳐 둥글지 않은 웅덩이를 만든다. at은 두 원을 감싸는 원의 가운데
static func pool_parts(at: Vector3, size: float, turn: float) -> Array[Vector3]:
	var dir := Vector3(cos(turn), 0, sin(turn))
	return [at - dir * size * 0.275, at + dir * size * 0.525]


static func _pool(out: Dictionary, what: String, blocked: Array[Vector3], rng: RandomNumberGenerator) -> void:
	var size := rng.randf_range(1.5, 2.4) if what == "water" else rng.randf_range(1.0, 1.6)
	var turn := rng.randf_range(0.0, TAU)
	var shift: float = rng.randf_range(SHIFT[0], SHIFT[1]) if rng.randf() < SHIFT_CHANCE else 0.0
	var at := spot(blocked, out["half"], out["cut"], size * 1.275, rng, 0.6, out.get("floor"), 0.3, true)
	if at == NOWHERE:
		return
	var parts := pool_parts(at, size, turn)
	var pool: int = out["patches"].size()
	for i in 2:
		out["patches"].append({"type": what, "at": parts[i], "radius": size * (1.0 if i == 0 else 0.75), "pool": pool, "size": size, "shift": shift})
	# 자리를 옮기는 웅덩이는 처음 자리를 비워 둘 필요가 없지만, 시작할 때 겹치지 않게 막아 둔다
	blocked.append(Vector3(at.x, size * 1.275, at.z))


## 가로나 세로로 오가는 틈. 지나는 길 전체가 기둥과 시작 자리를 피한다
static func _gap(out: Dictionary, blocked: Array[Vector3], rng: RandomNumberGenerator) -> void:
	var half: Vector2 = out["half"]
	for i in 40:
		var along_x := rng.randf() < 0.5
		var size := Vector2(1.5, 1.0) if along_x else Vector2(1.0, 1.5)
		var travel := rng.randf_range(1.6, 2.6)
		var lane := size + (Vector2(travel, 0) if along_x else Vector2(0, travel))
		var room := half - lane - Vector2(1.2, 1.2)
		var at := Vector3(rng.randf_range(-room.x, room.x), 0, rng.randf_range(-room.y, room.y))
		if absf(at.x) + lane.x + absf(at.z) + lane.y > half.x + half.y - float(out["cut"]) - 1.0:
			continue
		var clear := func(b: Vector3) -> bool:
			return Vector2(maxf(absf(b.x - at.x) - lane.x, 0.0), maxf(absf(b.z - at.z) - lane.y, 0.0)).length() >= b.y + 0.9
		var floor: RoomFloor = out.get("floor")
		if not blocked.all(clear) or (floor != null and not floor.contains(at, lane.length())):
			continue
		out["patches"].append({"type": "gap", "at": at, "size": size, "axis": Vector3.RIGHT if along_x else Vector3.BACK,
			"travel": travel, "period": rng.randf_range(6.0, 8.0), "offset": rng.randf_range(0.0, TAU)})
		blocked.append(Vector3(at.x, lane.length(), at.z))
		return


## 가로나 세로로 놓인 운반대. 기둥, 웅덩이, 시작 자리를 피한다
static func _belt(out: Dictionary, blocked: Array[Vector3], rng: RandomNumberGenerator) -> void:
	var half: Vector2 = out["half"]
	var floor: RoomFloor = out.get("floor")
	for i in 60:
		var along_x := rng.randf() < 0.6
		var long := rng.randf_range(3.2, 4.8) * (1.0 if i < 40 else 0.7)
		var size := Vector2(long, 1.1) if along_x else Vector2(1.1, long)
		var room := half - size - Vector2(0.8, 0.8)
		if room.x <= 0.0 or room.y <= 0.0:
			continue
		var at := Vector3(rng.randf_range(-room.x, room.x), 0, rng.randf_range(-room.y, room.y))
		if absf(at.x) + size.x + absf(at.z) + size.y > half.x + half.y - float(out["cut"]) - 0.5:
			continue
		var clear := func(b: Vector3) -> bool:
			return Vector2(maxf(absf(b.x - at.x) - size.x, 0.0), maxf(absf(b.z - at.z) - size.y, 0.0)).length() >= b.y + 0.3
		var fits := true
		if floor != null:
			for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1), Vector2(0, 0), Vector2(0.5, 0), Vector2(-0.5, 0), Vector2(0, 0.5), Vector2(0, -0.5)]:
				var p := at + Vector3(corner.x * size.x, 0, corner.y * size.y)
				fits = fits and floor.contains(p, 0.3) and not floor.is_wet(p, 0.3)
		if not fits or not blocked.all(clear):
			continue
		out.get_or_add("gimmicks", []).append({"type": "belt", "at": at, "size": size, "dir": Vector3.RIGHT if along_x else Vector3.BACK, "flip": rng.randf_range(8.0, 11.0)})
		blocked.append(Vector3(at.x, size.length(), at.z))
		return


static func _vents(out: Dictionary, blocked: Array[Vector3], rng: RandomNumberGenerator) -> void:
	var half: Vector2 = out["half"]
	var radius: float = TRAPS["vents"]["radius"]
	var shape: String = VENTS[rng.randi_range(0, VENTS.size() - 1)]
	var points: Array[Vector3] = []
	var center := Vector3(rng.randf_range(-0.3, 0.3) * half.x, 0, rng.randf_range(-0.3, 0.2) * half.y)
	var turn := rng.randf_range(0.0, PI)
	match shape:
		"line":
			for i in 5:
				points.append(center + Vector3(cos(turn), 0, sin(turn)) * (i - 2) * 2.7)
		"ring":
			for i in 5:
				points.append(center + Vector3(cos(turn + i * TAU / 5.0), 0, sin(turn + i * TAU / 5.0)) * 3.4)
		_:
			var used := blocked.duplicate()
			for i in 4:
				var at := spot(used, half, out["cut"], radius, rng, 0.2, out.get("floor"), 0.3, true)
				if at != NOWHERE:
					points.append(at)
					used.append(Vector3(at.x, radius, at.z))
	var step := STEP if shape in ["line", "ring"] else CYCLE / 4.0
	var floor: RoomFloor = out.get("floor")
	var placed: Array[Vector3] = []
	for i in points.size():
		var at := points[i]
		var inside := absf(at.x) <= half.x - radius and absf(at.z) <= half.y - radius and absf(at.x) + absf(at.z) <= half.x + half.y - float(out["cut"]) - radius * 1.42
		# 넓은 방에는 두 벌을 놓으므로 앞의 것과 겹치지 않게 한다
		if inside and (floor == null or floor.contains(at, radius)) and is_free(blocked, at, 0.2 if floor == null else radius) and not (channels_at(floor, at, radius)):
			_trap(out, "vents", at, CYCLE + i * step, shape == "roam")
			placed.append(Vector3(at.x, radius, at.z))
	if floor != null:
		blocked.append_array(placed)


static func channels_at(floor: RoomFloor, at: Vector3, radius: float) -> bool:
	return floor != null and floor.is_wet(at, radius)


static func _trap(out: Dictionary, what: String, at: Vector3, delay: float, roam: bool) -> void:
	if at != NOWHERE:
		out["traps"].append({"type": what, "at": at, "delay": delay, "roam": roam})


## 함정 하나의 장판 spec
static func trap(item: Dictionary) -> Dictionary:
	var out: Dictionary = TRAPS[item["type"]].duplicate()
	out.merge({"delay": item["delay"], "cycle": CYCLE, "roam": item["roam"], "foes": true, "lisha": true})
	return out
