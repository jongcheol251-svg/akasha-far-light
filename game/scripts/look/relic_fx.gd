class_name RelicFx
extends RefCounted
## 유물 효과의 겉모습. 유물을 준 사람마다 다르다. 규칙은 건드리지 않는다.
## 루이 번개 / 루벨리아 파도 / 리샤 방패 / 브린 검은 가시덤불과 꽃잎 / 시리우스 금화와 주먹 / 백하 검 / 플로레인 튀는 양념과 김 / 로빈 세 빛깔의 정령(불, 바람, 물) / 보든 바람 / 체셔 카드 / 이스카제나 영혼 / 먼 빛 별

const INK := Color(0.1, 0.07, 0.13)
## 플로레인의 솥에서 오르는 김
const STEAM := Color(1.0, 0.93, 0.85)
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
			fb.voxel("thorns", [minf(wide, 6.0)], INK, at, turn, 0.75)
			fb.voxel("petals", [wide], color.lightened(0.25), at, turn, 1.0 if big else 0.8)
		"debt":
			fb.voxel("coins", [wide, span], GOLD, at, turn, 0.7)
			fb.voxel("fists", [minf(wide, 3.0)], FIST, at + facing * (radius * 0.4 if angle < 360.0 else 0.0), turn, 0.5)
		"edge":
			fb.voxel("blades", [wide, span], color, at, turn, 0.5)
		"venom":
			fb.voxel("splash", [wide], color, at, turn, 0.8 if big else 0.55)
			fb.voxel("puff", [minf(wide * 0.7, 3.0)], STEAM, at + Vector3(0, 0.3, 0), turn, 0.7)
		"cards":
			fb.voxel("cards", [wide, span], color, at, turn, 0.8 if big else 0.6)
		"soul":
			fb.voxel("ghosts", [wide, span], color, at, turn, 0.95 if big else 0.7)
		"frost":
			_spirits(fb, at, wide, turn, big)
		"swift":
			fb.voxel("swirl", [wide, 1.4], color, at, turn, 0.45)
		_:
			fb.voxel("stars", [wide], color, at, turn, 0.8)
	if radius >= 2.0:
		fb.flare(at, color, radius, 3.4 if big else 2.0)


## 세 정령이 함께 지나간 자리: 실프의 바람이 돌고, 운디네의 물이 튀고, 샐러맨더의 불티가 터진다
static func _spirits(fb: Feedback, at: Vector3, wide: float, turn: float, big: bool) -> void:
	fb.voxel("swirl", [wide, 1.2], StatusLook.SPIRITS[1], at, turn, 0.6)
	fb.voxel("splash", [snappedf(wide * 0.75, 0.2)], StatusLook.SPIRITS[2], at, turn, 0.8 if big else 0.55)
	fb.voxel("burst_ring", [snappedf(maxf(wide * 0.6, 0.6), 0.2)], StatusLook.SPIRITS[0], at + Vector3(0, 0.7, 0), 0.0, 0.4)


## 각성한 힘이 터질 때 덧붙는 모습. 사람마다 다르다(effects가 각성과 초월에서 나올 때 Mods가 부르고, 막 각성한 순간에도 나온다)
static func woken(fb: Feedback, line: String, at: Vector3, radius: float) -> void:
	if not Voxel.ready():
		return
	var color := tone(line)
	var wide := snappedf(clampf(radius, 1.6, 3.4), 0.4)
	match line:
		"storm":
			for i in 3:
				fb.fall(at + Vector3.BACK.rotated(Vector3.UP, TAU * i / 3.0 + fb.spin()) * wide * 0.3, color)
			fb.voxel("crackle", [wide], color, at, fb.spin(), 0.42)
			fb.voxel("burst_ring", [wide * 0.5], color, at + Vector3(0, 0.8, 0), 0.0, 0.3)
		"tide":
			fb.voxel("geyser", [wide, 2.8], color.lightened(0.15), at, fb.spin(), 0.8)
			fb.voxel("billow", [wide, 360.0, 0.8], color, at, 0.0, 0.7)
		"bond":
			fb.voxel("hexes", [snappedf(wide * 0.75, 0.2)], color, at, fb.spin(), 0.6)
			fb.voxel("hoop", [wide], color.lightened(0.4), at, 0.0, 0.5)
		"mirage":
			fb.voxel("rose", [wide * 0.9], color, at, fb.spin(), 0.9)
			fb.voxel("thorns", [snappedf(wide * 0.8, 0.4)], INK, at, fb.spin(), 0.8)
		"debt":
			fb.voxel("seal", [wide * 0.8], GOLD, at, 0.0, 0.7)
			fb.voxel("coins", [wide, 360.0], GOLD, at, fb.spin(), 0.9)
		"edge":
			SwordFall.rain(fb, at, wide * 0.55, 6, EDGE)
			fb.voxel("storm", [snappedf(wide * 0.7, 0.2)], EDGE, at, fb.spin(), 0.5)
		"venom":
			fb.voxel("flame", [wide * 0.75], Color(1.0, 0.42, 0.1), at, fb.spin(), 0.75)
			fb.voxel("splash", [wide * 0.8], color, at, 0.0, 0.6)
		"frost":
			for i in 3:
				fb.voxel("helix", [snappedf(wide * 0.6, 0.2), 2.8, snappedf(TAU * i / 3.0, 0.01)], StatusLook.SPIRITS[i], at, 0.0, 0.8)
			fb.voxel("burst_ring", [wide * 0.6], Color(0.9, 1.0, 1.0), at + Vector3(0, 0.7, 0), 0.0, 0.4)
		"cards":
			fb.voxel("flurry", [wide * 0.8], color, at, fb.spin(), 0.85)
			fb.voxel("petals", [wide], Color(0.96, 0.97, 1.0), at, fb.spin(), 0.7)
		"soul":
			fb.voxel("passion", [snappedf(wide * 0.55, 0.2)], color, at, 0.0, 0.75)
			fb.voxel("ghosts", [wide, 360.0], color, at, fb.spin(), 0.9)
		"swift":
			fb.voxel("cyclone", [wide], color, at, fb.spin(), 0.55)
			fb.voxel("burst_ring", [wide * 0.5], Color.WHITE, at + Vector3(0, 0.9, 0), 0.0, 0.22)
	fb.flare(at, color, wide * 1.2, 3.2)


static func _storm(fb: Feedback, at: Vector3, radius: float, facing: Vector3, angle: float, color: Color, big: bool) -> void:
	if radius < 1.5:
		# 맞은 적 하나에 떨어지는 벼락
		if radius >= 0.5:
			fb.fall(at, color)
		fb.spark(at + Vector3(0, 0.8, 0), color)
		fb.voxel("crackle", [1.2], color, at, fb.spin(), 0.36)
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
			fb.voxel("crackle", [1.6], color, to, fb.spin(), 0.4)
			fb.spark(to + Vector3(0, 0.8, 0), color)
			fb.flare(to, color, 2.4, 3.0)
		"cards":
			card(fb, from, to, color)
		"soul":
			fb.voxel("ghost", [_far(from, to)], color, Vector3(from.x, 0, from.z), Shapes.yaw(Shapes.flat_dir(from, to, Vector3.BACK)), 0.5)
			fb.flare(to, color, 1.6, 1.8)
		"edge":
			sword(fb, from, to)
		_:
			fb.line(from, to, color, "cord")
			fb.spark(to + Vector3(0, 0.8, 0), color)


## 날아갈 거리. 같은 모양을 돌려쓰려고 0.5 단위로 맞춘다
static func _far(from: Vector3, to: Vector3) -> float:
	return snappedf(maxf(Shapes.flat_distance(from, to), 0.6), 0.5)


## 지원을 부르면 등 뒤에 떠올랐다가 차례로 날아가는 것 하나
static func floating(line: String) -> MultiMeshInstance3D:
	match line:
		"cards":
			return Voxel.solid("card", [tone(line)])
		"soul":
			return Voxel.solid("wisp", [tone(line)])
	return Voxel.solid("blade", [EDGE])


## 카드 한 장이 날아가 꽂히고 흩어진다
static func card(fb: Feedback, from: Vector3, to: Vector3, tone_of: Color) -> void:
	if not Voxel.ready():
		fb.line(from, to, Color(tone_of, 0.7))
		return
	fb.voxel("card", [_far(from, to)], tone_of, Vector3(from.x, 0, from.z), Shapes.yaw(Shapes.flat_dir(from, to, Vector3.BACK)), 0.42)
	fb.voxel("petals", [0.8], Color(0.96, 0.97, 1.0), to, fb.spin(), 0.45)
	fb.flare(to, tone_of, 1.4, 1.6)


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
			if line == "venom":
				# 화덕에서 튀는 불티
				fb.voxel("splash", [wide], color, at, fb.spin(), 0.6)
			else:
				fb.voxel("blizzard", [wide], StatusLook.SPIRITS[2].lightened(0.35), at, fb.spin(), 0.75)
				fb.voxel("swirl", [wide, 1.4], StatusLook.SPIRITS[1], at, fb.spin(), 0.6)
			if kind == "orb":
				fb.voxel("splash", [wide], StatusLook.SPIRITS[2], at, fb.spin(), 0.6)
		"storm":
			for i in 3:
				fb.fall(at + facing.rotated(Vector3.UP, TAU * i / 3.0 + fb.spin()) * radius * 0.6, color)
			fb.voxel("puff", [wide], Color(0.45, 0.42, 0.6), at + Vector3(0, 1.8, 0), 0.0, 0.9)
		"mist":
			fb.voxel("shimmer", [wide, 360.0], STEAM, at, fb.spin(), 0.9)
			fb.voxel("puff", [wide], STEAM.lerp(color, 0.25), at, 0.0, 0.8)
