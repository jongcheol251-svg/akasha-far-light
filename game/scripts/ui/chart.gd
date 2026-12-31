class_name Chart
extends RefCounted
## 화면의 공통 모양 '별자리 항해도'. 색, 글꼴, 별과 별자리 그리기, 테마를 모두 여기서 정한다.
## 기준은 studio/design/ui-design.md. 창은 ChartBox, 말하는 사람의 색은 Portraits.color

const GOLD := Color(0.88, 0.75, 0.49)
const TITLE := Color(1.0, 0.91, 0.74)
const TEXT := Color(0.95, 0.96, 0.99)
const SOFT := Color(0.86, 0.85, 0.94)
const DIM := Color(0.68, 0.67, 0.8)
const NIGHT := Color(0.04, 0.065, 0.19)
const DUSK := Color(0.085, 0.12, 0.3)

static var _themes: Dictionary = {}
static var _body: Font
static var _strong: Font
static var _serif: Font


## 본문
static func body() -> Font:
	if _body == null:
		_body = load("res://assets/fonts/Pretendard-Medium.ttf")
	return _body


## 숫자와 짧은 강조
static func strong() -> Font:
	if _strong == null:
		_strong = load("res://assets/fonts/Pretendard-Bold.ttf")
	return _strong


## 여러 줄의 설명. 버프와 디버프의 이름에 색이 들어간다
static func rich(text: String, letters: int, tone: Color, wide: float = 0.0) -> RichTextLabel:
	var out := RichTextLabel.new()
	out.bbcode_enabled = true
	out.fit_content = true
	out.scroll_active = false
	out.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	out.mouse_filter = Control.MOUSE_FILTER_IGNORE
	out.add_theme_font_override("normal_font", body())
	out.add_theme_font_size_override("normal_font_size", letters)
	out.add_theme_color_override("default_color", tone)
	out.add_theme_constant_override("line_separation", 3)
	out.custom_minimum_size.x = wide
	out.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	out.text = Words.marked(text)
	return out


## 제목과 이름
static func serif() -> Font:
	if _serif == null:
		var font := FontVariation.new()
		font.base_font = load("res://assets/fonts/Hahmlet.ttf")
		font.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 620}
		_serif = font
	return _serif


## tint는 고른 단추의 색. 대화창에서는 말하는 사람의 색
static func theme(tint: Color = GOLD) -> Theme:
	if _themes.has(tint):
		return _themes[tint]
	var out := Theme.new()
	out.default_font = body()
	out.default_font_size = 20
	out.set_stylebox("panel", "PanelContainer", ChartBox.plate(GOLD, 28))
	out.set_stylebox("normal", "Button", ChartBox.line(Color(NIGHT, 0.72), Color(GOLD, 0.32)))
	out.set_stylebox("hover", "Button", ChartBox.line(Color(tint, 0.22), Color(tint, 0.7)))
	out.set_stylebox("pressed", "Button", ChartBox.line(Color(tint, 0.5), tint))
	out.set_stylebox("disabled", "Button", ChartBox.line(Color(NIGHT, 0.4), Color(GOLD, 0.12)))
	out.set_stylebox("focus", "Button", ChartBox.line(Color(tint.darkened(0.12), 0.62), tint, true))
	var clear := StyleBoxEmpty.new()
	clear.set_content_margin_all(6)
	for state: String in ["normal", "pressed", "hover", "hover_pressed", "disabled"]:
		out.set_stylebox(state, "CheckButton", clear)
	out.set_stylebox("focus", "CheckButton", ChartBox.line(Color(tint, 0.25), Color(tint, 0.8)))
	for type: String in ["Button", "CheckButton"]:
		out.set_color("font_color", type, SOFT)
		for state: String in ["font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
			out.set_color(state, type, Color.WHITE)
		out.set_color("font_disabled_color", type, Color(0.55, 0.55, 0.68))
	for type: String in ["VScrollBar", "HScrollBar"]:
		out.set_stylebox("scroll", type, _bar(Color(1, 1, 1, 0.07)))
		out.set_stylebox("grabber", type, _bar(Color(GOLD, 0.55)))
		out.set_stylebox("grabber_highlight", type, _bar(Color(GOLD, 0.85)))
		out.set_stylebox("grabber_pressed", type, _bar(GOLD))
	out.set_stylebox("slider", "HSlider", _bar(Color(1, 1, 1, 0.16)))
	out.set_stylebox("grabber_area", "HSlider", _bar(Color(tint, 0.8)))
	out.set_stylebox("grabber_area_highlight", "HSlider", _bar(tint))
	var ring := StyleBoxFlat.new()
	ring.draw_center = false
	ring.set_border_width_all(1)
	ring.border_color = Color(tint, 0.7)
	for type: String in ["HSlider", "ScrollContainer"]:
		out.set_stylebox("focus", type, ring)
	_themes[tint] = out
	return out


static func _bar(color: Color) -> StyleBoxFlat:
	var out := StyleBoxFlat.new()
	out.bg_color = color
	out.set_corner_radius_all(4)
	out.set_content_margin_all(4)
	return out


## 네 갈래로 뻗은 별의 꼭짓점
static func star_points(at: Vector2, r: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in 4:
		var way := Vector2.UP.rotated(i * PI * 0.5)
		out.append(at + way * r)
		out.append(at + way.rotated(PI * 0.25) * r * 0.3)
	return out


static func star(on: CanvasItem, at: Vector2, r: float, color: Color = GOLD) -> void:
	if r < 0.1:
		return
	var points := star_points(at, r)
	on.draw_colored_polygon(points, color)
	points.append(points[0])
	on.draw_polyline(points, color, 0.8, true)


## 씨앗이 같으면 모양도 같은 별자리. 다섯 별을 왼쪽부터 잇는다
static func constellation(seed_text: String, area: Rect2, count: int = 5) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in count:
		var side := float(absi(hash([seed_text, i])) % 100) / 100.0
		var high := side * 0.42 + (0.58 if (i + absi(hash(seed_text))) % 2 == 0 else 0.0)
		out.append(area.position + Vector2(area.size.x * (i + 0.5 + (side - 0.5) * 0.35) / count, area.size.y * high))
	return out


## 둥글게 오려 낸 그림. region은 그림 안에서 쓸 네모(픽셀)
static func round_picture(on: CanvasItem, art: Texture2D, center: Vector2, r: float, region: Rect2, color: Color = Color.WHITE) -> void:
	var points := PackedVector2Array()
	var uvs := PackedVector2Array()
	for i in 40:
		var way := Vector2.from_angle(TAU * i / 40.0)
		points.append(center + way * r)
		uvs.append((region.get_center() + way * region.size * 0.5) / art.get_size())
	on.draw_colored_polygon(points, color, uvs, art)


## 그림을 붙잡아 둔다. 불러오기만 하고 두면 그리기 전에 사라져 흰 네모가 된다
static var _arts: Dictionary = {}

static func art_of(path: String) -> Texture2D:
	if not _arts.has(path):
		_arts[path] = load(path)
	return _arts[path]


## 유물 아이콘: 계열 색의 원판, 바꾸는 기술의 그림, 오른쪽 아래의 계열 표시. 기술에 붙지 않는 유물은 계열 표시를 크게 그린다
static func medal(on: CanvasItem, center: Vector2, side: float, line: String, art: String, shade: Color = Color.WHITE) -> void:
	var folder := "res://assets/icons/"
	var area := Rect2(center - Vector2.ONE * side * 0.5, Vector2.ONE * side)
	on.draw_texture_rect(art_of(folder + "disc/%s.png" % line), area, false, shade)
	on.draw_texture_rect(art_of(art if art != "" else folder + "glyph/line_%s.png" % line), area, false, shade)
	if art != "":
		area.position += Vector2.ONE * side * 0.375
		on.draw_texture_rect(art_of(folder + "line_%s.png" % line), area, false, shade)


## 목록에 넣는 작은 유물 아이콘
class Medal extends Control:
	var line: String
	var art: String

	func _init(kind: String, icon: String, side: float = 48.0) -> void:
		line = kind
		art = icon
		custom_minimum_size = Vector2.ONE * side
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		Chart.medal(self, size * 0.5, size.x, line, art)


## 제목 아래의 선-별-선
class Divider extends Control:
	func _init(wide: float = 340.0) -> void:
		custom_minimum_size = Vector2(wide, 16)
		size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var mid := size * 0.5
		draw_line(Vector2(0, mid.y), Vector2(mid.x - 22, mid.y), Color(Chart.GOLD, 0.75), 1.0)
		draw_line(Vector2(mid.x + 22, mid.y), Vector2(size.x, mid.y), Color(Chart.GOLD, 0.75), 1.0)
		Chart.star(self, mid, 8.0)
		for side: float in [-1.0, 1.0]:
			Chart.star(self, mid + Vector2(20 * side, 0), 3.5)


## 유물 카드 위의 별자리와 기술 그림
class Emblem extends Control:
	var key: String
	var tone: Color
	var art: String
	var line: String

	func _init(text: String, color: Color, icon: String, kind: String) -> void:
		key = text
		tone = color
		art = icon
		line = kind
		custom_minimum_size = Vector2(0, 148)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var points := Chart.constellation(key, Rect2(6, 12, size.x - 12, 62))
		draw_polyline(points, Color(tone, 0.55), 1.2, true)
		for i in points.size():
			Chart.star(self, points[i], 9.0 if i == 2 else 6.0, tone)
		Chart.medal(self, Vector2(roundf(size.x * 0.5), 106), 64.0, line, art)


## 전투가 없는 화면의 배경: 밤하늘과 먼 빛, 거기까지 이어진 항로
class NightSky extends Control:
	const LIGHT := Vector2(0.72, 0.34)
	const ROUTE: Array[Vector2] = [Vector2(0.09, 0.9), Vector2(0.26, 0.79), Vector2(0.375, 0.84), Vector2(0.5, 0.65), Vector2(0.595, 0.6)]
	var _glow: GradientTexture2D

	func _init() -> void:
		set_anchors_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		var shades := Gradient.new()
		shades.offsets = PackedFloat32Array([0.0, 0.05, 0.13, 0.4, 1.0])
		shades.colors = PackedColorArray([Color.WHITE, Color(1.0, 0.93, 0.74), Color(1.0, 0.8, 0.48, 0.42), Color(0.45, 0.52, 1.0, 0.14), Color(0.4, 0.5, 1.0, 0.0)])
		_glow = GradientTexture2D.new()
		_glow.gradient = shades
		_glow.fill = GradientTexture2D.FILL_RADIAL
		_glow.fill_from = Vector2(0.5, 0.5)
		_glow.fill_to = Vector2(1.0, 0.5)
		_glow.width = 512
		_glow.height = 512

	func _process(_delta: float) -> void:
		if visible:
			queue_redraw()

	func _draw() -> void:
		var now := Time.get_ticks_msec() * 0.001
		draw_polygon([Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y)], [Color(0.035, 0.05, 0.15), Color(0.06, 0.075, 0.24), Color(0.07, 0.05, 0.17), Color(0.02, 0.03, 0.09)])
		for i in 190:
			var a := absi(hash(i * 7 + 1))
			var spot := Vector2(float(a % 1009) / 1009.0, float(a / 1009 % 997) / 997.0) * size
			var shine := 0.3 + 0.35 * float(a % 7) / 7.0 + 0.2 * sin(now * (0.5 + float(a % 5) * 0.25) + a % 13)
			if a % 23 == 0:
				Chart.star(self, spot, 5.0, Color(0.85, 0.88, 1.0, shine))
			else:
				draw_circle(spot, 0.7 + float(a % 3) * 0.35, Color(0.85, 0.88, 1.0, shine))
		var light := size * LIGHT
		var wide := size.y * (0.93 + 0.012 * sin(now * 0.8))
		draw_texture_rect(_glow, Rect2(light - Vector2.ONE * wide * 0.5, Vector2.ONE * wide), false)
		for ring: Array in [[0.18, 0.55], [0.29, 0.3], [0.445, 0.22], [0.65, 0.14]]:
			draw_arc(light, size.y * ring[0], 0.0, TAU, 128, Color(Chart.GOLD, ring[1]), 1.0, true)
		var points := PackedVector2Array()
		for spot in ROUTE:
			points.append(spot * size)
		points.append(light)
		draw_polyline(points, Color(Chart.GOLD, 0.75), 1.4, true)
		for i in ROUTE.size():
			Chart.star(self, points[i], 9.0)
		Chart.star(self, light, 32.0 + 2.0 * sin(now * 1.3), Color.WHITE)
