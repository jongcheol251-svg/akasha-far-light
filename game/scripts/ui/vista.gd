class_name Vista
extends Control
## 이야기 장면의 뒤에 펼쳐지는 풍경. 겹겹의 그림자가 저마다 다른 빠르기로 흘러 깊이가 생긴다. 그림 파일 없이 코드로 그린다.
## kind: starfall, ohsone, mutulus, akitsu, outer(다섯 지역), ship(탐사선의 창가), light(빛의 근원 앞), dawn(돌아온 아침)
## 어느 풍경에나 '먼 빛'이 떠 있고, 뒤의 지역일수록 커진다

const SKY := {
	"starfall": [Color(0.015, 0.03, 0.1), Color(0.05, 0.12, 0.26), Color(0.17, 0.3, 0.46)],
	"ohsone": [Color(0.01, 0.03, 0.09), Color(0.02, 0.13, 0.24), Color(0.12, 0.42, 0.5)],
	"mutulus": [Color(0.01, 0.05, 0.05), Color(0.04, 0.17, 0.13), Color(0.36, 0.52, 0.26)],
	"akitsu": [Color(0.06, 0.03, 0.14), Color(0.3, 0.11, 0.27), Color(0.86, 0.42, 0.3)],
	"outer": [Color(0.01, 0.01, 0.05), Color(0.06, 0.04, 0.2), Color(0.2, 0.12, 0.42)],
	"ship": [Color(0.01, 0.015, 0.06), Color(0.03, 0.05, 0.16), Color(0.08, 0.12, 0.3)],
	"light": [Color(0.12, 0.08, 0.28), Color(0.42, 0.3, 0.55), Color(1.0, 0.82, 0.62)],
	"dawn": [Color(0.16, 0.28, 0.55), Color(0.62, 0.58, 0.78), Color(1.0, 0.82, 0.62)],
}
## 먼 빛의 [자리(가로, 세로 비율), 크기]
const STAR := {"starfall": [0.79, 0.24, 0.6], "ohsone": [0.78, 0.29, 0.85], "mutulus": [0.76, 0.26, 1.0], "akitsu": [0.79, 0.24, 1.3], "outer": [0.76, 0.32, 2.2],
	"ship": [0.78, 0.32, 1.1], "light": [0.76, 0.36, 4.2], "dawn": [0.66, 0.2, 0.45]}
const FAR := Color(1.0, 0.95, 0.82)

var kind: String = "starfall"
var who: String = ""
var clock: float = 0.0
## 0에서 1로 커지며 풍경 안으로 조금씩 다가간다
var near: float = 0.0
## 인물이 걸어 들어오기 시작한 때
var _figure: Figure


func _init(new_kind: String = "starfall", new_who: String = "") -> void:
	kind = new_kind
	who = new_who
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	_figure = Figure.new()
	_figure.vista = self
	add_child(_figure)


## 풍경만 바꾼다. 인물은 그 자리에 서 있다
func change(new_kind: String) -> void:
	kind = new_kind
	queue_redraw()


func _process(delta: float) -> void:
	clock += minf(delta, 0.05)
	near = move_toward(near, 1.0, delta / 60.0)
	queue_redraw()
	_figure.queue_redraw()


# --- 도구 ---

## depth: 0은 하늘 끝, 1은 바로 앞. 앞일수록 빨리 흐른다
func _x(at: float, depth: float) -> float:
	return (at - 0.5) * size.x * (1.0 + near * 0.16 * depth) + size.x * 0.5 - clock * 9.0 * depth


func _y(at: float, depth: float) -> float:
	return (at - 0.45) * size.y * (1.0 + near * 0.1 * depth) + size.y * 0.45


static func _r(n: int) -> float:
	return float(absi(hash(n * 7919 + 13)) % 10000) / 10000.0


func _sky() -> void:
	var c: Array = SKY[kind]
	var mid := size.y * 0.42
	for part: Array in [[0.0, mid, c[0], c[1]], [mid, size.y, c[1], c[2]]]:
		draw_polygon(PackedVector2Array([Vector2(0, part[0]), Vector2(size.x, part[0]), Vector2(size.x, part[1]), Vector2(0, part[1])]), PackedColorArray([part[2], part[2], part[3], part[3]]))


func _stars(count: int, alpha: float, low: float = 0.7) -> void:
	for i in count:
		var at := Vector2(fposmod(_x(_r(i), 0.05), size.x), _r(i + 900) * size.y * low)
		var blink := 0.55 + 0.45 * sin(clock * (0.6 + _r(i + 77) * 1.8) + i)
		draw_circle(at, 0.7 + _r(i + 333) * 1.5, Color(0.86, 0.92, 1.0, alpha * blink * (1.0 - at.y / (size.y * low)) ), true, -1.0, true)


## 둘레로 갈수록 옅어지는 빛
func _glow(at: Vector2, r: float, color: Color) -> void:
	draw_texture_rect(_soft(), Rect2(at - Vector2.ONE * r, Vector2.ONE * r * 2.0), false, color)


static var _halo: GradientTexture2D

static func _soft() -> GradientTexture2D:
	if _halo == null:
		var fade := Gradient.new()
		fade.offsets = PackedFloat32Array([0.0, 0.12, 0.3, 0.6, 1.0])
		fade.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.62), Color(1, 1, 1, 0.26), Color(1, 1, 1, 0.07), Color(1, 1, 1, 0)])
		_halo = GradientTexture2D.new()
		_halo.gradient = fade
		_halo.fill = GradientTexture2D.FILL_RADIAL
		_halo.fill_from = Vector2(0.5, 0.5)
		_halo.fill_to = Vector2(1.0, 0.5)
		_halo.width = 256
		_halo.height = 256
	return _halo


func _far_light() -> void:
	var star: Array = STAR[kind]
	var at := Vector2(star[0] * size.x, _y(star[1], 0.05))
	var big: float = star[2] * (1.0 + near * 0.25)
	var beat := 1.0 + 0.05 * sin(clock * 1.3)
	_glow(at, 330.0 * big * beat, Color(FAR, 0.62))
	_glow(at, 90.0 * big * beat, Color(1, 1, 0.96, 1.0))
	for i in 4:
		var way := Vector2.RIGHT.rotated(PI * 0.5 * i)
		var long := (250.0 if i % 2 == 0 else 150.0) * big * beat
		draw_colored_polygon(PackedVector2Array([at + way * long, at + way.orthogonal() * 2.6 * big, at - way.orthogonal() * 2.6 * big]), Color(FAR, 0.5))
	draw_circle(at, 7.0 * big, Color(1, 1, 1), true, -1.0, true)


## 아래가 채워진 그림자 띠. edge(i, 가로 비율)는 위쪽 선의 높이(비율)
func _band(depth: float, color: Color, edge: Callable, steps: int = 90, low: Color = Color(0, 0, 0, 0)) -> void:
	var points := PackedVector2Array()
	var colors := PackedColorArray()
	for i in steps + 1:
		var u := float(i) / steps
		points.append(Vector2(u * size.x, _y(edge.call(u + clock * 9.0 * depth / size.x), depth)))
		colors.append(color)
	points.append(Vector2(size.x, size.y + 4.0))
	points.append(Vector2(0, size.y + 4.0))
	colors.append(color if low.a == 0.0 else low)
	colors.append(color if low.a == 0.0 else low)
	draw_polygon(points, colors)


func _motes(count: int, color: Color, rise: float, sway: float, r: float) -> void:
	for i in count:
		var pace := 0.5 + _r(i + 41)
		var y := fposmod(_r(i + 5) - clock * rise * pace, 1.0)
		var x := fposmod(_r(i) + sin(clock * 0.5 * pace + i) * sway - clock * 0.004 * pace, 1.0)
		draw_circle(Vector2(x, y) * size, r * (0.5 + _r(i + 19)), Color(color, color.a * sin(y * PI) * (0.6 + 0.4 * sin(clock * 2.0 * pace + i))), true, -1.0, true)


func _draw() -> void:
	_sky()
	call("_" + kind)


# --- 풍경마다 ---

func _starfall() -> void:
	_stars(120, 0.7, 0.55)
	_far_light()
	for layer in 3:
		var depth := 0.2 + layer * 0.3
		var body: Color = [Color(0.09, 0.17, 0.3), Color(0.045, 0.09, 0.19), Color(0.015, 0.03, 0.08)][layer]
		var count := [26, 19, 13][layer] as int
		for i in count:
			var n := layer * 100 + i
			var wide := size.x * (1.35 / count) * (0.65 + _r(n) * 0.6)
			var x := fposmod(_x(float(i) / count * 1.35, depth) + 220.0, size.x * 1.35) - 220.0
			var top := _y([0.38, 0.46, 0.56][layer] + _r(n + 7) * [0.2, 0.22, 0.24][layer], depth)
			# 부서진 건물은 꼭대기가 비스듬하다
			var broken := _r(n + 3) < 0.35
			var cut := wide * 0.45 if broken else 0.0
			draw_colored_polygon(PackedVector2Array([Vector2(x, top + cut), Vector2(x + wide * 0.55, top + cut * 0.15), Vector2(x + wide, top + (cut * 0.6 if broken else 0.0)), Vector2(x + wide, size.y), Vector2(x, size.y)]), body)
			if _r(n + 31) < 0.3 and not broken:
				draw_line(Vector2(x + wide * 0.5, top), Vector2(x + wide * 0.5, top - 46.0), body, 3.0)
				draw_circle(Vector2(x + wide * 0.5, top - 46.0), 3.0, Color(1.0, 0.3, 0.3, 0.4 + 0.6 * absf(sin(clock * 1.6 + n))))
			for row in 11:
				for col in 4:
					var cell := n * 50 + row * 4 + col
					if _r(cell) < 0.17:
						var lit := Color(1.0, 0.86, 0.55) if _r(cell + 5) < 0.7 else Color(0.5, 0.85, 1.0)
						var flick := 0.35 if _r(cell + 9) < 0.12 and sin(clock * 9.0 + cell) > 0.2 else 1.0
						draw_rect(Rect2(x + wide * (0.14 + col * 0.2), top + cut + 22.0 + row * 25.0, wide * 0.09, 9.0), Color(lit, (0.28 + layer * 0.2) * flick))
	# 기울어진 광고판
	var sign_at := Vector2(_x(0.31, 0.62), _y(0.5, 0.62))
	var on := 0.55 + 0.45 * float(sin(clock * 7.0) + sin(clock * 3.1) > -0.7)
	draw_set_transform(sign_at, -0.07)
	draw_rect(Rect2(-92, -50, 184, 100), Color(0.02, 0.04, 0.1))
	draw_rect(Rect2(-84, -42, 168, 84), Color(0.25, 0.75, 1.0, 0.24 * on))
	Chart.star(self, Vector2(0, 0), 26.0, Color(0.7, 0.95, 1.0, 0.8 * on))
	draw_set_transform(Vector2.ZERO)
	for i in 130:
		var fall := fposmod(_r(i + 60) + clock * (1.1 + _r(i) * 0.7), 1.0)
		var at := Vector2(fposmod(_r(i) * 1.2 - fall * 0.08, 1.2) * size.x, fall * size.y)
		draw_line(at, at + Vector2(-3.0, 24.0), Color(0.7, 0.85, 1.0, 0.16), 1.2)
	_ledge(Color(0.008, 0.014, 0.04), 0.004)


func _ohsone() -> void:
	_stars(160, 0.8, 0.55)
	_far_light()
	var line := _y(0.55, 0.1)
	# 먼 섬
	for i in 5:
		var x := fposmod(_x(0.1 + i * 0.27, 0.12) + 200.0, size.x + 500.0) - 200.0
		var tall := 34.0 + _r(i) * 70.0
		draw_colored_polygon(PackedVector2Array([Vector2(x - 130, line), Vector2(x - 46, line - tall * 0.6), Vector2(x, line - tall), Vector2(x + 34, line - tall * 0.5), Vector2(x + 150, line)]), Color(0.03, 0.14, 0.22))
	draw_polygon(PackedVector2Array([Vector2(0, line), Vector2(size.x, line), size, Vector2(0, size.y)]), PackedColorArray([Color(0.09, 0.36, 0.44), Color(0.09, 0.36, 0.44), Color(0.005, 0.04, 0.09), Color(0.005, 0.04, 0.09)]))
	# 물에 비친 먼 빛
	var middle: float = STAR["ohsone"][0] * size.x
	for i in 74:
		var part := float(i) / 74
		var y := lerpf(line + 3.0, size.y, part * part)
		var wide := (26.0 + part * 210.0) * (0.35 + _r(i) * 0.9)
		var x := middle + sin(clock * (1.0 + _r(i + 4)) + i * 1.7) * (8.0 + part * 60.0)
		draw_line(Vector2(x - wide * 0.5, y), Vector2(x + wide * 0.5, y), Color(FAR, 0.34 * (1.0 - part * 0.75)), 1.4 + part * 3.0)
	for layer in 4:
		var depth := 0.35 + layer * 0.2
		_band(depth, Color(0.05, 0.24, 0.32, 0.55).lerp(Color(0.004, 0.03, 0.07, 0.95), layer / 3.0), func(u: float) -> float:
			return 0.6 + layer * 0.05 + sin(u * (11.0 - layer * 1.6) + clock * (0.7 + layer * 0.16)) * 0.007 * (layer + 1) + sin(u * 27.0 - clock) * 0.003, 110)
	_motes(34, Color(0.5, 1.0, 0.95, 0.55), 0.012, 0.03, 2.6)
	_ledge(Color(0.003, 0.016, 0.035), 0.01)


func _mutulus() -> void:
	_stars(50, 0.4, 0.3)
	_far_light()
	# 나뭇잎 사이로 드는 빛줄기
	var from := Vector2(STAR["mutulus"][0] * size.x, -80.0)
	for i in 7:
		var lean := -0.62 + i * 0.2 + sin(clock * 0.16 + i) * 0.03
		var way := Vector2.DOWN.rotated(lean)
		var alpha := 0.075 * (0.6 + 0.4 * sin(clock * 0.5 + i * 2.0))
		draw_polygon(PackedVector2Array([from, from + way.rotated(-0.045) * size.y * 1.6, from + way.rotated(0.045) * size.y * 1.6]), PackedColorArray([Color(1.0, 0.95, 0.65, alpha * 2.0), Color(1.0, 0.95, 0.65, 0.0), Color(1.0, 0.95, 0.65, 0.0)]))
	for layer in 3:
		var depth := 0.18 + layer * 0.32
		var bark: Color = [Color(0.09, 0.24, 0.18), Color(0.035, 0.12, 0.09), Color(0.008, 0.04, 0.032)][layer]
		var count := [9, 6, 4][layer] as int
		for i in count:
			var n := layer * 60 + i
			var wide: float = size.x * [0.035, 0.06, 0.1][layer] * (0.7 + _r(n) * 0.7)
			var x := fposmod(_x((i + _r(n + 2) * 0.6) / count * 1.4, depth) + 320.0, size.x * 1.4) - 320.0
			# 먼 빛을 가리는 큰 나무는 옆으로 비킨다
			var star_x: float = STAR["mutulus"][0] * size.x
			if layer > 0 and absf(x - star_x) < wide * 1.1 + 40.0:
				x = star_x + (wide * 1.1 + 40.0) * (1.0 if x > star_x else -1.0)
			var foot := _y(0.72 + layer * 0.09, depth)
			var bend := (_r(n + 8) - 0.5) * 90.0
			draw_colored_polygon(PackedVector2Array([Vector2(x - wide * 0.5 + bend, -10), Vector2(x + wide * 0.5 + bend, -10), Vector2(x + wide * 0.55, foot * 0.6), Vector2(x + wide * 0.8, foot), Vector2(x + wide * 1.9, size.y), Vector2(x - wide * 1.9, size.y), Vector2(x - wide * 0.8, foot), Vector2(x - wide * 0.5, foot * 0.55)]), bark)
			for side: float in [-1.0, 1.0]:
				var knot := Vector2(x + bend * 0.5, size.y * (0.16 + _r(n + 12) * 0.2))
				draw_line(knot, knot + Vector2(side * wide * 2.4, -90.0 - wide), bark, wide * 0.24)
		# 머리 위의 잎 무더기
		for i in 34:
			var n := layer * 300 + i + 5000
			var at := Vector2(fposmod(_x(_r(n) * 1.3, depth) + 200.0, size.x * 1.3) - 200.0, (_r(n + 1) * 0.13 - 0.03 + (2 - layer) * 0.03) * size.y)
			draw_circle(at + Vector2(sin(clock * 0.6 + n) * 4.0, 0), 46.0 + _r(n + 2) * 58.0, bark, true, -1.0, true)
		_band(depth, bark, func(u: float) -> float: return 0.68 + layer * 0.03 + sin(u * 9.0 + layer * 2.0) * 0.014 + sin(u * 23.0) * 0.006)
	_motes(60, Color(0.85, 1.0, 0.55, 0.75), 0.018, 0.05, 3.0)
	_ledge(Color(0.004, 0.02, 0.016), 0.014)


func _akitsu() -> void:
	_stars(90, 0.6, 0.4)
	_far_light()
	for layer in 3:
		_band(0.1 + layer * 0.12, [Color(0.42, 0.17, 0.3), Color(0.25, 0.09, 0.21), Color(0.13, 0.05, 0.14)][layer], func(u: float) -> float:
			var step := u * (7.0 + layer * 2.0) + layer * 3.0
			var tooth := absf(fposmod(step, 1.0) - 0.5) * 2.0
			return 0.5 + layer * 0.08 + tooth * (0.07 + 0.09 * _r(int(floorf(step)) + layer * 40)), 150)
	# 사슬에 묶여 떠 있는 바위
	for i in 8:
		var depth := 0.3 + _r(i + 3) * 0.45
		var at := Vector2(fposmod(_x(_r(i) * 1.3, depth) + 200.0, size.x + 400.0) - 200.0, _y(0.2 + _r(i + 20) * 0.32, depth) + sin(clock * 0.7 + i * 2.0) * 9.0)
		var r := 26.0 + depth * 70.0 * (0.5 + _r(i + 9))
		var tone := Color(0.3, 0.12, 0.25).lerp(Color(0.08, 0.03, 0.1), depth)
		for link in 24:
			var part := float(link) / 24
			var hang := at + Vector2(sin(part * PI) * 26.0 + part * 60.0, r * 0.5 + part * (size.y * 0.8 - at.y))
			draw_arc(hang, 5.0, 0, TAU, 8, Color(tone, 0.9), 2.0)
		draw_colored_polygon(PackedVector2Array([at + Vector2(-r, -r * 0.2), at + Vector2(-r * 0.4, -r * 0.42), at + Vector2(r * 0.5, -r * 0.38), at + Vector2(r, -r * 0.1), at + Vector2(r * 0.45, r * 0.5), at + Vector2(0, r * 0.95), at + Vector2(-r * 0.5, r * 0.45)]), tone)
		draw_line(at + Vector2(-r * 0.4, -r * 0.42), at + Vector2(r * 0.5, -r * 0.38), Color(1.0, 0.66, 0.5, 0.55), 2.5, true)
	_band(0.62, Color(0.05, 0.018, 0.06), func(u: float) -> float: return 0.69 + sin(u * 6.0) * 0.02 + sin(u * 31.0) * 0.004)
	_motes(70, Color(1.0, 0.55, 0.25, 0.85), 0.06, 0.02, 2.2)
	_ledge(Color(0.025, 0.008, 0.03), 0.008)


func _outer() -> void:
	for i in 26:
		var at := Vector2(_r(i) * size.x, (0.12 + _r(i + 40) * 0.6) * size.y) + Vector2(sin(clock * 0.05 + i), cos(clock * 0.04 + i)) * 26.0
		_glow(at, 150.0 + _r(i + 80) * 190.0, Color([Color(0.4, 0.2, 0.9), Color(0.15, 0.35, 0.9), Color(0.9, 0.35, 0.7)][i % 3], 0.2))
	_stars(300, 1.0, 1.0)
	_far_light()
	var heart := Vector2(STAR["outer"][0] * size.x, _y(STAR["outer"][1], 0.05))
	# 빛으로 빨려 드는 실과, 떠도는 신전의 조각
	for i in 60:
		var way := _r(i) * TAU
		var part := fposmod(_r(i + 7) - clock * 0.05 * (0.5 + _r(i + 2)), 1.0)
		var at := heart + Vector2.RIGHT.rotated(way + part * 0.9) * (90.0 + part * size.x * 0.62) * Vector2(1.0, 0.62)
		var next := heart + Vector2.RIGHT.rotated(way + (part + 0.03) * 0.9) * (90.0 + (part + 0.03) * size.x * 0.62) * Vector2(1.0, 0.62)
		draw_line(at, next, Color(0.95, 0.88, 1.0, 0.5 * (1.0 - part)), 1.6, true)
	for i in 9:
		var depth := 0.3 + _r(i + 60) * 0.5
		var at := Vector2(fposmod(_x(_r(i + 61) * 1.3, depth) + 150.0, size.x + 300.0) - 150.0, _y(0.24 + _r(i + 62) * 0.45, depth) + sin(clock * 0.4 + i) * 12.0)
		draw_set_transform(at, sin(clock * 0.1 + i) * 0.3 + (_r(i) - 0.5), Vector2.ONE * (0.6 + depth))
		var tone := Color(0.14, 0.1, 0.32).lerp(Color(0.04, 0.03, 0.12), depth)
		draw_rect(Rect2(-13, -76, 26, 152), tone)
		draw_rect(Rect2(-21, -90, 42, 15), tone)
		draw_line(Vector2(-13, -76), Vector2(-13, 76), Color(0.8, 0.75, 1.0, 0.35), 2.0)
		draw_set_transform(Vector2.ZERO)
	_ledge(Color(0.01, 0.008, 0.035), 0.006)


func _ship() -> void:
	var middle := Vector2(size.x * 0.72, size.y * 0.38)
	_stars(260, 1.0, 1.0)
	_far_light()
	# 둥근 창과 그 둘레의 벽
	var r := size.y * 0.47
	var wall := Color(0.035, 0.045, 0.1)
	var ring := PackedVector2Array()
	for i in 49:
		ring.append(middle + Vector2.RIGHT.rotated(TAU * i / 48.0) * r)
	for i in 48:
		var a: Vector2 = ring[i]
		var b: Vector2 = ring[i + 1]
		draw_colored_polygon(PackedVector2Array([a, b, middle + (b - middle) * 5.0, middle + (a - middle) * 5.0]), wall)
	draw_arc(middle, r, 0, TAU, 96, Color(0.16, 0.19, 0.33), 20.0, true)
	draw_arc(middle, r - 11.0, 0, TAU, 96, Color(FAR, 0.4), 2.5, true)
	for i in 8:
		draw_circle(middle + Vector2.RIGHT.rotated(TAU * i / 8.0 + 0.39) * r, 5.0, Color(0.3, 0.34, 0.5), true, -1.0, true)
	for side: float in [-1.0, 1.0]:
		draw_line(middle + Vector2(side * r * 0.36, -r), middle + Vector2(side * r * 0.36, r), Color(0.09, 0.11, 0.22), 9.0)
	draw_line(middle + Vector2(-r, r * 0.3), middle + Vector2(r, r * 0.3), Color(0.09, 0.11, 0.22), 9.0)
	# 벽의 계기와 천장의 등
	for i in 26:
		var at := Vector2((0.02 + _r(i) * 0.2) * size.x, (0.28 + _r(i + 30) * 0.34) * size.y)
		draw_circle(at, 2.6, Color([Color(0.4, 0.9, 1.0), Color(1.0, 0.8, 0.4), Color(0.5, 1.0, 0.7)][i % 3], 0.3 + 0.5 * absf(sin(clock * (0.4 + _r(i + 9)) + i))), true, -1.0, true)
	# 창에서 바닥으로 드는 빛
	draw_polygon(PackedVector2Array([Vector2(middle.x - r * 0.8, size.y * 0.8), Vector2(middle.x + r * 0.8, size.y * 0.8), Vector2(middle.x + r * 0.6, size.y), Vector2(middle.x - r * 1.5, size.y)]), PackedColorArray([Color(FAR, 0.0), Color(FAR, 0.0), Color(FAR, 0.12), Color(FAR, 0.12)]))
	_motes(26, Color(1.0, 0.95, 0.8, 0.35), 0.008, 0.02, 1.8)
	_ledge(Color(0.014, 0.018, 0.045), 0.0)


func _light() -> void:
	_far_light()
	var heart := Vector2(STAR["light"][0] * size.x, _y(STAR["light"][1], 0.05))
	for i in 40:
		var way := TAU * i / 40.0 + clock * 0.02
		var long := size.x * (0.3 + 0.4 * _r(i)) * (0.92 + 0.08 * sin(clock + i))
		draw_polygon(PackedVector2Array([heart, heart + Vector2.RIGHT.rotated(way - 0.02) * long, heart + Vector2.RIGHT.rotated(way + 0.02) * long]), PackedColorArray([Color(1, 0.96, 0.85, 0.3), Color(1, 0.96, 0.85, 0), Color(1, 0.96, 0.85, 0)]))
	for ring in 4:
		var part := fposmod(clock * 0.07 + ring * 0.25, 1.0)
		draw_arc(heart, 80.0 + part * size.x * 0.5, 0, TAU, 96, Color(1, 1, 1, 0.24 * (1.0 - part)), 2.0, true)
	# 사람들의 빛: 저마다 다른 빠르기로 떠오른다
	_motes(150, Color(1.0, 0.97, 0.86, 0.9), 0.022, 0.03, 4.2)
	_band(0.3, Color(0.42, 0.28, 0.5, 0.55), func(u: float) -> float: return 0.73 + sin(u * 7.0) * 0.01)
	_ledge(Color(0.12, 0.07, 0.2), 0.004)


func _dawn() -> void:
	_stars(60, 0.5, 0.3)
	_far_light()
	var sun := Vector2(size.x * 0.4, _y(0.6, 0.1))
	_glow(sun, size.y * 0.95, Color(1.0, 0.8, 0.5, 0.85))
	draw_circle(sun, 46.0, Color(1.0, 0.96, 0.84), true, -1.0, true)
	for i in 9:
		var at := Vector2(fposmod(_r(i) * size.x * 1.3 + clock * (4.0 + _r(i) * 5.0), size.x * 1.3) - 180.0, (0.2 + _r(i + 9) * 0.3) * size.y)
		for puff in 5:
			var wide := 260.0 - absf(puff - 2.0) * 50.0
			draw_texture_rect(_soft(), Rect2(at + Vector2(puff * 70.0 - wide, sin(puff * 1.7 + i) * 9.0 - 26.0), Vector2(wide * 2.0, 52.0)), false, Color(1.0, 0.93, 0.89, 0.3))
	for layer in 4:
		_band(0.12 + layer * 0.16, [Color(0.62, 0.5, 0.68), Color(0.42, 0.38, 0.6), Color(0.24, 0.25, 0.46), Color(0.11, 0.13, 0.29)][layer], func(u: float) -> float:
			return 0.55 + layer * 0.045 + sin(u * (5.0 + layer * 2.3) + layer * 1.9) * 0.024 + sin(u * 17.0 + layer) * 0.005)
	# 날아가는 새
	for i in 7:
		var at := Vector2(fposmod(size.x * 0.2 + clock * 30.0 + i * 34.0, size.x + 200.0) - 100.0, size.y * (0.33 + 0.016 * absf(i - 3.0)))
		var flap := sin(clock * 6.0 + i) * 7.0
		draw_polyline(PackedVector2Array([at + Vector2(-11, -flap), at, at + Vector2(11, -flap)]), Color(0.15, 0.16, 0.32, 0.85), 2.2, true)
	_ledge(Color(0.05, 0.06, 0.16), 0.006)


## 인물이 서는 맨 앞의 땅
func _ledge(color: Color, rough: float) -> void:
	var points := PackedVector2Array()
	for i in 41:
		var u := i / 40.0
		points.append(Vector2(u * size.x, size.y * (0.715 + 0.02 * absf(u - 0.5) + sin(u * 47.0) * rough * 0.3 + (_r(i + 70) - 0.5) * rough)))
	points.append(Vector2(size.x, size.y))
	points.append(Vector2(0, size.y))
	draw_colored_polygon(points, color)


## 풍경을 등지고 선 모험가. 점 그림이라 번지지 않게 따로 그린다
class Figure extends Control:
	const WALK := 1.9
	const TALL := 2.1
	var vista: Vista
	## 그리는 동안 그림이 사라지지 않게 들고 있는다
	var _art: Texture2D

	func _init() -> void:
		set_anchors_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	func _draw() -> void:
		if vista.who == "":
			return
		var sheet := "lisha" if vista.who == "lisha" else "hero_" + vista.who
		if not DotSheets.ALL.has(sheet):
			return
		var info: Dictionary = DotSheets.ALL[sheet]
		var walking := vista.clock < WALK
		var part := clampf(vista.clock / WALK, 0.0, 1.0)
		var rows: Array = info["rows"]["run" if walking else "idle"]
		var frame := int(vista.clock * (9.0 if walking else 3.0)) % int(rows[1])
		var cell := Vector2(info["cell"])
		var foot := Vector2(size.x * lerpf(0.58, 0.8, 1.0 - pow(1.0 - part, 2.0)), size.y * 0.735)
		var big := cell * TALL
		# 그림의 가운데는 발에서 middle만큼 위에 있다
		var at := foot - Vector2(big.x * 0.5, big.y * 0.5 + float(info["middle"]) * float(info["per"]) * TALL)
		var from := Rect2(Vector2(2 if walking else 3, int(rows[0]) + frame) * cell, cell)
		if _art == null:
			_art = load("res://assets/dots/%s.png" % sheet)
		var art := _art
		var glow: Color = Color(1.0, 0.95, 0.85, 0.5)
		# 먼 빛을 등져 가장자리만 밝다
		for side: Vector2 in [Vector2(TALL, 0), Vector2(0, -TALL)]:
			draw_texture_rect_region(art, Rect2(at + side, big), from, Color(glow.r * 3.0, glow.g * 3.0, glow.b * 3.0, 0.4))
		var dim: Color = {"light": Color(0.62, 0.55, 0.7), "dawn": Color(0.7, 0.66, 0.78)}.get(vista.kind, Color(0.5, 0.54, 0.7))
		draw_texture_rect_region(art, Rect2(at, big), from, dim)
