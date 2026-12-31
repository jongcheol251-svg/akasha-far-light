class_name Arena
extends RefCounted
## 지금 방의 크기와 모양. 훈련실은 Balance.ROOM_HALF 그대로다.

static var half: Vector2 = Balance.ROOM_HALF
## 네 모서리를 비스듬히 잘라 낸 길이
static var cut: float = 0.0
## 기둥: x와 z는 위치, y는 반지름
static var pillars: Array[Vector3] = []
## 직사각형이 아닌 방의 바닥. 없으면 half와 cut의 방
static var floor: RoomFloor = null


static func reset() -> void:
	half = Balance.ROOM_HALF
	cut = 0.0
	floor = null
	pillars.clear()


static func use(layout: Dictionary) -> void:
	half = layout.get("half", Balance.ROOM_HALF)
	cut = layout.get("cut", 0.0)
	floor = layout.get("floor")
	pillars.clear()
	for pillar: Vector3 in layout.get("pillars", []):
		pillars.append(pillar)


## 벽 안으로만 되돌린다(기둥은 무시)
static func clamp_walls(p: Vector3, inset: float) -> Vector3:
	if floor != null:
		return floor.clamp_point(p, inset)
	var out := Vector3(clampf(p.x, -half.x + inset, half.x - inset), p.y, clampf(p.z, -half.y + inset, half.y - inset))
	if cut > 0.0:
		var excess := absf(out.x) + absf(out.z) - (half.x + half.y - cut - inset * sqrt(2.0))
		if excess > 0.0:
			out.x -= signf(out.x) * excess * 0.5
			out.z -= signf(out.z) * excess * 0.5
	return out


static func clamp_point(p: Vector3, inset: float) -> Vector3:
	var out := clamp_walls(p, inset)
	for pillar in pillars:
		var limit := pillar.y + inset
		var center := Vector3(pillar.x, out.y, pillar.z)
		if Shapes.flat_distance(out, center) < limit:
			out = clamp_walls(center + Shapes.flat_dir(center, out, Vector3.BACK) * limit, inset)
	return out


## 허공을 넘는 것(방패, 뛰어든 몸)의 자리. 난간은 넘고, 방을 감싸는 직사각형 밖으로는 나가지 않는다
static func clamp_air(p: Vector3, inset: float, over_pillars: bool = false) -> Vector3:
	if floor == null:
		return clamp_walls(p, inset) if over_pillars else clamp_point(p, inset)
	var out := Vector3(clampf(p.x, -half.x + inset, half.x - inset), p.y, clampf(p.z, -half.y + inset, half.y - inset))
	if over_pillars:
		return out
	for pillar in pillars:
		var center := Vector3(pillar.x, out.y, pillar.z)
		if Shapes.flat_distance(out, center) < pillar.y + inset:
			out = center + Shapes.flat_dir(center, out, Vector3.BACK) * (pillar.y + inset)
	return out


## 탄이 방을 벗어났거나 기둥에 닿았는가
static func outside(p: Vector3) -> bool:
	# 난간 너머로는 조금 더 날아간다
	var over := 3.0 if floor != null else 0.0
	if absf(p.x) > half.x + over or absf(p.z) > half.y + over:
		return true
	if cut > 0.0 and absf(p.x) + absf(p.z) > half.x + half.y - cut:
		return true
	for pillar in pillars:
		if Vector2(p.x - pillar.x, p.z - pillar.z).length() < pillar.y:
			return true
	return false


## from과 to 사이를 가리는 기둥 번호. 없으면 -1
static func cover(from: Vector3, to: Vector3) -> int:
	for i in pillars.size():
		var center := Vector3(pillars[i].x, 0, pillars[i].z)
		var a := Vector3(from.x, 0, from.z)
		var b := Vector3(to.x, 0, to.z)
		if a.distance_to(b) <= a.distance_to(center) or a.distance_to(center) <= pillars[i].y:
			continue
		if Geometry3D.get_closest_point_to_segment(center, a, b).distance_to(center) < pillars[i].y + 0.15:
			return i
	return -1


## 바닥을 따라 나가는 광선이 첫 기둥까지 가는 길이
## 방의 벽까지의 거리. 기둥은 보지 않는다
static func wall_length(from: Vector3, dir: Vector3, most: float = 30.0) -> float:
	const STEP := 0.4
	var out := 0.0
	while out < most:
		var at := Vector3(from.x, 0, from.z) + dir * (out + STEP)
		if Shapes.flat_distance(clamp_walls(at, 0.0), at) > 0.05:
			break
		out += STEP
	return out


static func ray_length(from: Vector3, dir: Vector3, length: float) -> float:
	for pillar in pillars:
		var to := Vector3(pillar.x - from.x, 0, pillar.z - from.z)
		var ahead := to.dot(dir)
		var aside := (to - dir * ahead).length()
		if ahead > pillar.y and aside < pillar.y:
			length = minf(length, ahead - sqrt(pillar.y * pillar.y - aside * aside))
	return maxf(length, 0.0)


## 이 자리에 닿아 있는 기둥 번호. 없으면 -1
static func touching(p: Vector3, reach: float) -> int:
	for i in pillars.size():
		if Shapes.flat_distance(p, Vector3(pillars[i].x, 0, pillars[i].z)) < pillars[i].y + reach:
			return i
	return -1


static func spawn_points() -> Array[Vector3]:
	if half == Balance.ROOM_HALF and cut == 0.0 and pillars.is_empty():
		return Balance.SPAWN_POINTS
	var points: Array[Vector3] = []
	for point in Balance.SPAWN_POINTS:
		points.append(clamp_point(Vector3(point.x * half.x / Balance.ROOM_HALF.x, 0, point.z * half.y / Balance.ROOM_HALF.y), 1.0))
	return points
