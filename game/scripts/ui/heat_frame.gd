class_name HeatFrame
extends RefCounted
## 모험가를 고르는 칸의 테두리: 그 모험가로 빛의 근원에 도달한 가장 높은 위험도에 따라 단계마다 화려해진다.
## 앞 단계의 꾸밈은 다음 단계에도 남는다. 규칙에는 영향이 없다

## [위험도, 이름, 색]
const STEPS: Array[Array] = [
	[0, "은빛 항로", Color(0.82, 0.87, 0.96)],
	[4, "푸른 항로", Color(0.42, 0.78, 1.0)],
	[8, "금빛 항로", Color(1.0, 0.8, 0.38)],
	[12, "별자리 항로", Color(1.0, 0.88, 0.55)],
	[16, "혜성 항로", Color(1.0, 0.56, 0.4)],
	[20, "성운 항로", Color(0.8, 0.52, 1.0)],
	[26, "오로라 항로", Color(0.45, 1.0, 0.82)],
	[32, "먼 빛의 항로", Color(1.0, 0.94, 0.72)],
]


## 보스 러시의 테두리. 기준은 MetaRules.rush_best이고 보통 탐사의 기록과 섞이지 않는다
const RUSH: Array[Array] = [
	[0, "은빛 돌파", Color(0.82, 0.87, 0.96)],
	[2, "푸른 돌파", Color(0.42, 0.78, 1.0)],
	[5, "금빛 돌파", Color(1.0, 0.8, 0.38)],
	[8, "별자리 돌파", Color(1.0, 0.88, 0.55)],
	[11, "혜성 돌파", Color(1.0, 0.56, 0.4)],
	[14, "성운 돌파", Color(0.8, 0.52, 1.0)],
	[19, "오로라 돌파", Color(0.45, 1.0, 0.82)],
	[24, "먼 빛의 돌파", Color(1.0, 0.94, 0.72)],
]


static func steps(rush: bool) -> Array[Array]:
	return RUSH if rush else STEPS


## best는 MetaRules.hero_best(보스 러시는 rush_best). 아직 도달하지 못했으면 -1
static func step(best: int, rush: bool = false) -> int:
	var out := -1
	for i in STEPS.size():
		if best >= int(steps(rush)[i][0]):
			out = i
	return out


static func color(best: int, rush: bool = false) -> Color:
	return STEPS[maxi(step(best, rush), 0)][2]


static func words(best: int, rush: bool = false) -> String:
	if best < 0:
		return ""
	if rush:
		return "%s  ·  %s" % [RUSH[step(best, true)][1], "보스 러시 완주" if best == 0 else "위험도 %d로 완주" % best]
	return "%s  ·  %s" % [STEPS[step(best)][1], "빛의 근원 도달" if best == 0 else "위험도 %d까지 도달" % best]


## 다음 테두리까지. 모두 얻었으면 ""
static func next_words(best: int, rush: bool = false) -> String:
	var now := step(best, rush)
	if now + 1 >= STEPS.size():
		return ""
	return "다음 테두리: %s" % (("보스 러시 완주" if rush else "빛의 근원에 도달") if now < 0 else "위험도 %d" % steps(rush)[now + 1][0])


## shape는 칸의 네 꼭짓점(왼쪽 위부터 시계 방향)
static func draw(on: CanvasItem, shape: PackedVector2Array, best: int, clock: float, lit: bool, rush: bool = false) -> void:
	var now := step(best, rush)
	if now < 0:
		return
	var tone := color(best, rush)
	var ring := shape.duplicate()
	ring.append(shape[0])
	if now >= 5:
		# 번지는 빛
		for i in 4:
			on.draw_polyline(_grown(shape, 2.0 + i * 2.4), Color(tone, (0.26 - i * 0.055) * (0.8 + 0.2 * sin(clock * 2.2))), 3.0, true)
	if now >= 6:
		_aurora(on, ring, clock, now == 7)
	else:
		on.draw_polyline(ring, tone, 2.4 if now >= 2 else 1.8, true)
	if now >= 1:
		on.draw_polyline(_grown(shape, -4.0), Color(tone, 0.55), 1.0, true)
	if now >= 2:
		on.draw_polyline(_grown(shape, 3.2), Color(tone, 0.6), 1.0, true)
	if now >= 3:
		for i in 4:
			_gem(on, (shape[i] + shape[(i + 1) % 4]) * 0.5, 4.0 if now < 5 else 5.0, tone)
	if now >= 5:
		_wings(on, shape, tone, clock)
	if now >= 4:
		# 테두리를 따라 도는 혜성
		for i in 2 if now < 6 else 3:
			for k in 7:
				var at := _along(ring, fposmod(clock * 0.16 + float(i) / (2 if now < 6 else 3) - k * 0.012, 1.0))
				on.draw_circle(at, 2.8 - k * 0.32, Color(Color.WHITE.lerp(tone, k / 7.0), 1.0 - k * 0.13))
	for i in 4:
		if now >= 3 or now == 2 and i % 2 == 0:
			Chart.star(on, shape[i], 6.0 if now < 6 else 7.5, tone)
		else:
			on.draw_circle(shape[i], 2.6, tone)
	if now == 7:
		_crown(on, (shape[0] + shape[1]) * 0.5 + Vector2(0, -7), clock)
	_badge(on, shape, best, tone, lit)


## 도달한 위험도를 적은 작은 명패
static func _badge(on: CanvasItem, shape: PackedVector2Array, best: int, tone: Color, lit: bool) -> void:
	var font := Chart.strong()
	var text := "완주" if best == 0 else "위험도 %d" % best
	var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
	var middle := (shape[0] + shape[1]) * 0.5 + Vector2(-1.5, 15)
	var half := wide * 0.5 + 7.0
	var plate := PackedVector2Array([middle + Vector2(-half + 3, -8), middle + Vector2(half + 3, -8), middle + Vector2(half - 1, 8), middle + Vector2(-half - 1, 8)])
	on.draw_colored_polygon(plate, Color(0.03, 0.04, 0.1, 0.9 if lit else 0.78))
	plate.append(plate[0])
	on.draw_polyline(plate, Color(tone, 0.9), 1.0, true)
	on.draw_string(font, middle + Vector2(-wide * 0.5 + 1, 4.5), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, tone.lightened(0.35))


## 기울어진 칸을 바깥(음수면 안쪽)으로 넓힌 닫힌 선
static func _grown(shape: PackedVector2Array, by: float) -> PackedVector2Array:
	var out := PackedVector2Array([shape[0] + Vector2(-by, -by), shape[1] + Vector2(by, -by), shape[2] + Vector2(by, by), shape[3] + Vector2(-by, by)])
	out.append(out[0])
	return out


static func _along(ring: PackedVector2Array, part: float) -> Vector2:
	var full := 0.0
	for i in ring.size() - 1:
		full += ring[i].distance_to(ring[i + 1])
	var left := full * part
	for i in ring.size() - 1:
		var long := ring[i].distance_to(ring[i + 1])
		if left <= long:
			return ring[i].lerp(ring[i + 1], left / long)
		left -= long
	return ring[0]


static func _aurora(on: CanvasItem, ring: PackedVector2Array, clock: float, last: bool) -> void:
	var points := PackedVector2Array()
	var colors := PackedColorArray()
	for i in 49:
		var part := i / 48.0
		points.append(_along(ring, minf(part, 0.9999)))
		var hue := fposmod(part + clock * 0.12, 1.0)
		colors.append(Color.from_hsv(hue, 0.42, 1.0) if last else Color.from_hsv(0.36 + 0.36 * (0.5 + 0.5 * sin(hue * TAU)), 0.6, 1.0))
	on.draw_polyline_colors(points, colors, 3.4, true)


static func _gem(on: CanvasItem, at: Vector2, r: float, tone: Color) -> void:
	on.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -r * 1.4), at + Vector2(r, 0), at + Vector2(0, r * 1.4), at + Vector2(-r, 0)]), tone.darkened(0.35))
	on.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -r * 1.4), at + Vector2(r, 0), at]), tone.lightened(0.3))
	on.draw_colored_polygon(PackedVector2Array([at + Vector2(0, r * 1.4), at + Vector2(-r, 0), at]), tone)


## 위쪽 두 모서리에서 펼쳐지는 빛의 깃
static func _wings(on: CanvasItem, shape: PackedVector2Array, tone: Color, clock: float) -> void:
	for side: float in [-1.0, 1.0]:
		var from := shape[0] if side < 0.0 else shape[1]
		for i in 3:
			var way := Vector2(side * (0.35 + 0.3 * i), -1.0 + 0.24 * i).normalized() * (17.0 - 3.0 * i + 1.2 * sin(clock * 2.0 + i))
			var wide := way.orthogonal().normalized() * 2.4
			on.draw_colored_polygon(PackedVector2Array([from - wide, from + way, from + wide]), Color(tone.lightened(0.15 * i), 0.85))


static func _crown(on: CanvasItem, at: Vector2, clock: float) -> void:
	var gold := Color(1.0, 0.85, 0.42)
	on.draw_colored_polygon(PackedVector2Array([at + Vector2(-13, 0), at + Vector2(-15, -11), at + Vector2(-7, -5), at + Vector2(0, -15), at + Vector2(7, -5), at + Vector2(15, -11), at + Vector2(13, 0)]), gold)
	on.draw_line(at + Vector2(-13, 1), at + Vector2(13, 1), gold.lightened(0.4), 2.0, true)
	for i in 3:
		on.draw_circle(at + [Vector2(-15, -12), Vector2(0, -16), Vector2(15, -12)][i], 2.0 + 0.5 * sin(clock * 3.0 + i * 2.0), Color.WHITE)
