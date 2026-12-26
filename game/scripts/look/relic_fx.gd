class_name RelicFx
extends RefCounted
## 유물 효과의 겉모습. 유물을 준 사람마다 다르다. 규칙은 건드리지 않는다.
## 루이 번개 / 루벨리아 파도 / 리샤 방패 / 플로레인 아지랑이와 꽃잎 / 시리우스 금화와 주먹 / 백하 검 / 브린 검은 가시와 독주 / 로빈 얼음 / 보든 바람 / 먼 빛 별

const INK := Color(0.1, 0.07, 0.13)
## 시리우스의 주먹 갑옷. 적의 예고(빨강, 보라)와 헷갈리지 않게 금빛으로 그린다
const FIST := Color(1.0, 0.72, 0.26)
const GOLD := Color(1.0, 0.8, 0.28)
const EDGE := Color(0.55, 0.95, 0.75)


static func tone(line: String) -> Color:
	if line == "debt":
		return FIST
	return Relics.LINES[line]["color"] if Relics.LINES.has(line) else Color(1.0, 0.9, 0.4)


## 한 번에 넓이를 때리는 효과. big은 지원 요청
static func area(fb: Feedback, line: String, at: Vector3, radius: float, facing: Vector3 = Vector3.BACK, angle: float = 360.0, big: bool = false) -> void:
	var color := tone(line)
	if not Voxel.ready():
		fb.area(at, radius, Color(color, 0.6), facing, angle)
		return
	var turn := Shapes.yaw(facing)
	var wide := snappedf(radius, 0.2)
	var span := snappedf(angle, 10.0)
	match line:
		"storm":
			_storm(fb, at, radius, facing, angle, color, big)
		"tide":
			fb.voxel("billow", [wide, span, 2.0 if big else clampf(snappedf(radius * 0.4, 0.2), 0.6, 1.2)], color, at, turn, 1.0 if big else 0.62)
			if big:
				fb.voxel("splash", [2.6], color, at, 0.0, 0.7)
		"bond":
			fb.voxel("bulwark", [wide, span], color, at, turn, 0.7 if big else 0.5)
		"mirage":
			fb.voxel("shimmer", [wide, span], color, at, turn, 1.0 if big else 0.7)
			fb.voxel("petals", [wide], Color(1.0, 0.82, 0.86), at, turn, 0.8)
		"debt":
			fb.voxel("coins", [wide, span], GOLD, at, turn, 0.7)
			fb.voxel("fists", [minf(wide, 3.0)], FIST, at + facing * (radius * 0.4 if angle < 360.0 else 0.0), turn, 0.5)
		"edge":
			fb.voxel("blades", [wide, span], color, at, turn, 0.5)
		"venom":
			fb.voxel("thorns", [minf(wide, 6.0)], INK, at, turn, 0.75)
			fb.voxel("splash", [wide], color, at, turn, 0.8 if big else 0.55)
		"frost":
			fb.voxel("crystal", [wide, span], color, at, turn, 0.75)
		"swift":
			fb.voxel("swirl", [wide, 1.4], color, at, turn, 0.45)
		_:
			fb.voxel("stars", [wide], color, at, turn, 0.8)
	if radius >= 2.0:
		fb.flare(at, color, radius, 3.4 if big else 2.0)


static func _storm(fb: Feedback, at: Vector3, radius: float, facing: Vector3, angle: float, color: Color, big: bool) -> void:
	if radius < 1.5:
		# 맞은 적 하나에 떨어지는 벼락
		if radius >= 0.5:
			fb.fall(at, color)
		fb.spark(at + Vector3(0, 0.8, 0), color)
		fb.voxel("burst_ring", [1.0], color, at + Vector3(0, 0.8, 0), 0.0, 0.3)
		return
	var count := clampi(roundi((6.0 + radius * 0.6) * angle / 360.0), 3, 12)
	for i in count:
		var way := facing.rotated(Vector3.UP, deg_to_rad(angle) * ((i + 0.5) / count - 0.5))
		fb.line(at, at + way * radius, color)
		if big:
			fb.fall(at + way * radius * (0.45 if i % 2 else 0.85), color)
	fb.voxel("blast", [snappedf(radius, 0.2), snappedf(angle, 10.0)], color, at, Shapes.yaw(facing), 0.4)


## 한 적에게 날아가는 것
static func dart(fb: Feedback, line: String, from: Vector3, to: Vector3) -> void:
	var color := tone(line)
	if not Voxel.ready():
		fb.line(from, to, Color(color, 0.6))
		return
	match line:
		"storm":
			fb.fall(to, color)
			fb.voxel("blast", [1.2, 360.0], color, to, 0.0, 0.36)
			fb.spark(to + Vector3(0, 0.8, 0), color)
			fb.flare(to, color, 2.4, 3.0)
		"edge":
			sword(fb, from, to)
		_:
			fb.line(from, to, color, "cord")
			fb.spark(to + Vector3(0, 0.8, 0), color)


## 검 한 자루가 날아가 베고 사라진다
static func sword(fb: Feedback, from: Vector3, to: Vector3, high: float = 0.9) -> void:
	if not Voxel.ready():
		fb.line(from, to, Color(EDGE, 0.7))
		return
	var length := Shapes.flat_distance(from, to)
	fb.voxel("sword", [snappedf(maxf(length, 0.6), 0.5)], EDGE, Vector3(from.x, high, from.z), Shapes.yaw(Shapes.flat_dir(from, to, Vector3.BACK)), 0.42)
	fb.flare(to, EDGE, 1.6, 1.8)


## 장판이 한 박자 때릴 때의 모습
static func pulse(fb: Feedback, line: String, kind: String, at: Vector3, radius: float, facing: Vector3) -> void:
	if not Voxel.ready():
		return
	var color := tone(line)
	var wide := snappedf(radius, 0.2)
	match kind:
		"rift":
			if line == "tide":
				fb.voxel("swirl", [wide, 1.2], color, at, 0.0, 0.6)
				fb.voxel("billow", [wide, 360.0, 0.6], color, at, 0.0, 0.6)
			else:
				fb.voxel("fists", [wide], FIST, at, fb.spin(), 0.5)
				fb.voxel("coins", [wide, 360.0], GOLD, at, fb.spin(), 0.6)
		"frost", "orb":
			fb.voxel("blizzard", [wide], Color(0.82, 0.95, 1.0), at, fb.spin(), 0.75)
			if kind == "orb":
				fb.voxel("crystal", [wide, 360.0], color, at, fb.spin(), 0.6)
		"storm":
			for i in 3:
				fb.fall(at + facing.rotated(Vector3.UP, TAU * i / 3.0 + fb.spin()) * radius * 0.6, color)
			fb.voxel("puff", [wide], Color(0.45, 0.42, 0.6), at + Vector3(0, 1.8, 0), 0.0, 0.9)
		"mist":
			fb.voxel("shimmer", [wide, 360.0], color, at, fb.spin(), 0.9)
			fb.voxel("puff", [wide], color, at, 0.0, 0.8)
