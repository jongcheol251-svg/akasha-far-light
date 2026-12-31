class_name WeaponDots
extends RefCounted
## 모험가마다의 무기 도트. 장비 정비대에 올려놓는다. 그림 파일 없이 짧은 도형 목록으로 한 점씩 찍고 검은 테두리를 두른다.
## 도형: ["bar", 처음, 끝, 처음 굵기, 끝 굵기, 색] ["disc", 가운데, 반지름, 색] ["ring", 가운데, 반지름, 굵기, 처음 각도, 끝 각도, 색]

const SIZE := Vector2i(68, 34)
const EDGE := Color(0.07, 0.05, 0.11)
const STEEL := Color(0.86, 0.9, 0.97)
const SHADE := Color(0.55, 0.62, 0.76)
const GOLD := Color(0.98, 0.78, 0.34)
const WOOD := Color(0.5, 0.32, 0.2)

const SHAPES := {
	"lisha": [["bar", Vector2(22, 17), Vector2(34, 17), 3.0, 3.0, WOOD], ["bar", Vector2(36, 15.6), Vector2(62, 16.4), 4.0, 1.0, STEEL], ["bar", Vector2(36, 18.6), Vector2(61, 17.4), 3.0, 1.0, SHADE], ["bar", Vector2(35, 11), Vector2(35, 23), 3.0, 3.0, GOLD],
		["disc", Vector2(16, 17), 13.0, GOLD], ["disc", Vector2(16, 17), 11.0, Color(0.75, 0.18, 0.2)], ["disc", Vector2(16, 17), 8.6, Color(0.95, 0.62, 0.3)], ["disc", Vector2(16, 17), 6.4, Color(0.45, 0.8, 0.62)], ["disc", Vector2(16, 17), 4.2, Color(0.97, 0.94, 0.86)], ["disc", Vector2(16, 17), 1.6, GOLD]],
	"boden": [["bar", Vector2(4, 13), Vector2(16, 13), 5.0, 4.0, Color(0.34, 0.27, 0.22)], ["bar", Vector2(4, 11), Vector2(4, 19), 3.0, 3.0, Color(0.28, 0.22, 0.19)], ["bar", Vector2(16, 13.5), Vector2(46, 13.5), 9.0, 9.0, Color(0.32, 0.36, 0.45)], ["bar", Vector2(16, 10.5), Vector2(46, 10.5), 2.0, 2.0, Color(0.56, 0.62, 0.72)],
		["bar", Vector2(46, 13.5), Vector2(63, 13.5), 4.0, 4.0, Color(0.45, 0.5, 0.6)], ["bar", Vector2(20, 18), Vector2(17, 27), 5.0, 5.0, Color(0.42, 0.3, 0.22)], ["bar", Vector2(34, 18), Vector2(36, 31), 6.0, 5.0, Color(0.26, 0.29, 0.38)], ["bar", Vector2(27, 7), Vector2(33, 7), 3.0, 3.0, Color(0.26, 0.29, 0.38)], ["disc", Vector2(42, 14), 1.8, Color(1.0, 0.3, 0.25)]],
	"sirius": [["bar", Vector2(4, 13), Vector2(15, 13), 13.0, 11.0, Color(0.3, 0.32, 0.42)], ["bar", Vector2(5, 9), Vector2(14, 9), 2.0, 2.0, GOLD], ["disc", Vector2(23, 13), 9.0, GOLD], ["disc", Vector2(21, 10), 5.0, Color(1.0, 0.9, 0.55)], ["bar", Vector2(29, 7), Vector2(29, 19), 4.0, 4.0, Color(0.86, 0.6, 0.22)],
		["bar", Vector2(35, 21), Vector2(45, 21), 13.0, 11.0, Color(0.3, 0.32, 0.42)], ["bar", Vector2(36, 17), Vector2(44, 17), 2.0, 2.0, GOLD], ["disc", Vector2(53, 21), 9.0, GOLD], ["disc", Vector2(51, 18), 5.0, Color(1.0, 0.9, 0.55)], ["bar", Vector2(59, 15), Vector2(59, 27), 4.0, 4.0, Color(0.86, 0.6, 0.22)]],
	"bryn": [["bar", Vector2(4, 28), Vector2(54, 9), 3.4, 3.4, Color(0.36, 0.2, 0.46)], ["bar", Vector2(4, 27), Vector2(54, 8), 1.0, 1.0, Color(0.66, 0.42, 0.8)], ["ring", Vector2(40, 26), 21.0, 6.0, -1.45, -0.05, Color(0.8, 0.8, 0.95)], ["ring", Vector2(40, 26), 18.4, 1.6, -1.35, -0.1, Color(0.55, 0.5, 0.75)], ["disc", Vector2(50, 10), 3.4, Color(0.75, 0.3, 0.9)], ["disc", Vector2(22, 18), 2.0, Color(0.4, 0.75, 0.35)], ["disc", Vector2(31, 21), 2.0, Color(0.4, 0.75, 0.35)]],
	"baekha": [["bar", Vector2(3, 17), Vector2(16, 17), 3.6, 3.6, Color(0.16, 0.2, 0.42)], ["bar", Vector2(5, 17), Vector2(14, 17), 1.0, 1.0, Color(0.55, 0.75, 1.0)], ["bar", Vector2(18, 11.5), Vector2(18, 22.5), 3.0, 3.0, GOLD], ["bar", Vector2(20, 15.8), Vector2(64, 16.6), 3.4, 1.0, Color(0.93, 0.97, 1.0)], ["bar", Vector2(20, 18.4), Vector2(63, 17.4), 2.6, 1.0, Color(0.45, 0.68, 0.95)],
		["bar", Vector2(30, 7), Vector2(56, 7), 2.4, 1.0, Color(0.62, 0.85, 1.0)], ["bar", Vector2(29, 4), Vector2(29, 10), 1.6, 1.6, GOLD], ["bar", Vector2(30, 27), Vector2(56, 27), 2.4, 1.0, Color(0.62, 0.85, 1.0)], ["bar", Vector2(29, 24), Vector2(29, 30), 1.6, 1.6, GOLD]],
	"rubelia": [["bar", Vector2(6, 11), Vector2(17, 11), 3.0, 3.0, Color(0.55, 0.12, 0.22)], ["bar", Vector2(18, 6.5), Vector2(18, 15.5), 2.6, 2.6, GOLD], ["bar", Vector2(20, 10), Vector2(61, 11), 4.0, 1.0, Color(0.72, 0.94, 1.0)], ["bar", Vector2(20, 12.6), Vector2(60, 11.6), 2.6, 1.0, Color(0.3, 0.62, 0.85)], ["disc", Vector2(18, 11), 2.0, Color(0.35, 0.8, 1.0)],
		["bar", Vector2(6, 24), Vector2(17, 24), 3.0, 3.0, Color(0.55, 0.12, 0.22)], ["bar", Vector2(18, 19.5), Vector2(18, 28.5), 2.6, 2.6, GOLD], ["bar", Vector2(20, 23), Vector2(61, 24), 4.0, 1.0, Color(1.0, 0.88, 0.68)], ["bar", Vector2(20, 25.6), Vector2(60, 24.6), 2.6, 1.0, Color(0.72, 0.48, 0.3)], ["disc", Vector2(18, 24), 2.0, Color(1.0, 0.65, 0.3)]],
	"louis": [["bar", Vector2(3, 17), Vector2(17, 17), 4.0, 4.0, Color(0.32, 0.24, 0.2)], ["disc", Vector2(21, 17), 8.0, Color(0.76, 0.55, 0.28)], ["disc", Vector2(21, 17), 4.6, Color(0.4, 0.28, 0.2)], ["disc", Vector2(21, 17), 2.6, Color(0.4, 0.95, 1.0)], ["bar", Vector2(29, 17), Vector2(61, 17), 15.0, 11.0, SHADE], ["bar", Vector2(29, 12.5), Vector2(61, 13.5), 4.0, 3.0, STEEL], ["bar", Vector2(61, 17), Vector2(65, 17), 9.0, 1.0, STEEL],
		["bar", Vector2(31, 18), Vector2(40, 16), 2.4, 2.4, Color(0.35, 0.95, 1.0)], ["bar", Vector2(40, 16), Vector2(47, 19), 2.4, 2.4, Color(0.35, 0.95, 1.0)], ["bar", Vector2(47, 19), Vector2(58, 17), 2.4, 1.4, Color(0.35, 0.95, 1.0)]],
	"robin": [["ring", Vector2(34, -2), 30.0, 4.0, 0.45, 2.69, Color(0.55, 0.34, 0.2)], ["ring", Vector2(34, -2), 28.6, 1.0, 0.5, 2.64, Color(0.82, 0.58, 0.34)], ["bar", Vector2(7, 11), Vector2(61, 11), 1.0, 1.0, Color(0.92, 0.92, 0.86)], ["bar", Vector2(29, 28), Vector2(39, 28), 5.0, 5.0, Color(0.3, 0.55, 0.3)], ["bar", Vector2(12, 18), Vector2(52, 18), 2.0, 2.0, Color(0.84, 0.72, 0.5)], ["bar", Vector2(52, 18), Vector2(60, 18), 6.0, 1.0, Color(1.0, 0.55, 0.2)], ["bar", Vector2(9, 18), Vector2(15, 18), 6.0, 3.0, Color(0.6, 0.86, 0.7)]],
	"florain": [["ring", Vector2(34, -2), 30.0, 4.4, 0.45, 2.69, Color(0.36, 0.5, 0.22)], ["ring", Vector2(34, -2), 28.4, 1.0, 0.5, 2.64, Color(0.66, 0.8, 0.36)], ["bar", Vector2(7, 11), Vector2(61, 11), 1.0, 1.0, Color(0.95, 0.9, 0.7)], ["bar", Vector2(29, 28), Vector2(39, 28), 5.0, 5.0, Color(0.72, 0.42, 0.2)], ["disc", Vector2(14, 21), 3.0, Color(0.5, 0.8, 0.32)], ["disc", Vector2(54, 21), 3.0, Color(0.5, 0.8, 0.32)], ["disc", Vector2(18, 25), 2.0, Color(1.0, 0.65, 0.3)], ["disc", Vector2(50, 25), 2.0, Color(1.0, 0.65, 0.3)], ["bar", Vector2(12, 18), Vector2(52, 18), 2.0, 2.0, Color(0.84, 0.72, 0.5)], ["bar", Vector2(52, 18), Vector2(59, 18), 5.0, 1.0, STEEL]],
	"cheshire": [["bar", Vector2(4, 20), Vector2(52, 20), 3.0, 3.6, Color(0.2, 0.2, 0.32)], ["bar", Vector2(5, 19), Vector2(50, 19), 1.0, 1.0, Color(0.5, 0.52, 0.72)], ["bar", Vector2(2, 20), Vector2(6, 20), 3.0, 4.0, STEEL], ["bar", Vector2(49, 20), Vector2(53, 20), 6.0, 7.0, STEEL], ["disc", Vector2(58, 20), 6.6, Color(0.2, 0.4, 0.95)], ["disc", Vector2(56, 18), 3.0, Color(0.6, 0.82, 1.0)],
		["bar", Vector2(20, 9), Vector2(20, 9.1), 10.0, 10.0, Color(0.97, 0.97, 1.0)], ["disc", Vector2(20, 9), 2.4, Color(0.92, 0.2, 0.32)], ["bar", Vector2(34, 8), Vector2(34, 8.1), 10.0, 10.0, Color(0.97, 0.97, 1.0)], ["disc", Vector2(34, 8), 2.4, Color(0.16, 0.18, 0.35)]],
	"iskazena": [["bar", Vector2(4, 21), Vector2(56, 17), 4.0, 4.0, WOOD], ["bar", Vector2(4, 20), Vector2(56, 16), 1.0, 1.0, Color(0.76, 0.52, 0.34)], ["bar", Vector2(10, 21), Vector2(18, 20), 5.0, 5.0, Color(0.85, 0.36, 0.52)], ["bar", Vector2(51, 13), Vector2(48, 31), 6.0, 17.0, SHADE], ["bar", Vector2(49, 26), Vector2(48, 31), 14.0, 19.0, STEEL], ["bar", Vector2(51, 13), Vector2(52, 7), 6.0, 3.0, SHADE], ["disc", Vector2(51, 17), 2.4, Color(1.0, 0.45, 0.62)]],
}

static var _made: Dictionary = {}


static func of(hero: String) -> Texture2D:
	if not _made.has(hero):
		_made[hero] = ImageTexture.create_from_image(paint(SHAPES.get(hero, SHAPES["lisha"])))
	return _made[hero]


static func paint(shapes: Array) -> Image:
	var out := Image.create_empty(SIZE.x, SIZE.y, false, Image.FORMAT_RGBA8)
	for shape: Array in shapes:
		for y in range(1, SIZE.y - 1):
			for x in range(1, SIZE.x - 1):
				if _inside(shape, Vector2(x, y)):
					out.set_pixel(x, y, shape[-1])
	# 색이 있는 점의 옆 빈칸은 테두리
	var full := out.duplicate() as Image
	for y in SIZE.y:
		for x in SIZE.x:
			if full.get_pixel(x, y).a > 0.0:
				continue
			for near: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				var at := Vector2i(x, y) + near
				if Rect2i(Vector2i.ZERO, SIZE).has_point(at) and full.get_pixelv(at).a > 0.0:
					out.set_pixel(x, y, EDGE)
	return out


static func _inside(shape: Array, at: Vector2) -> bool:
	match shape[0]:
		"disc":
			return at.distance_to(shape[1]) <= shape[2]
		"ring":
			var way: Vector2 = at - shape[1]
			var turn := way.angle()
			return absf(way.length() - shape[2]) <= shape[3] * 0.5 and turn >= shape[4] and turn <= shape[5]
	var a: Vector2 = shape[1]
	var along: Vector2 = shape[2] - a
	var part := clampf((at - a).dot(along) / maxf(along.length_squared(), 0.0001), -0.04, 1.04)
	var near := a + along * clampf(part, 0.0, 1.0)
	if along.length() < 1.0:
		# 네모
		return absf(at.x - a.x) <= shape[3] * 0.4 and absf(at.y - a.y) <= shape[4] * 0.6
	return at.distance_to(near) <= lerpf(shape[3], shape[4], clampf(part, 0.0, 1.0)) * 0.5
