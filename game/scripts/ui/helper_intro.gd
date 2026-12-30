class_name HelperIntro
extends Screen
## 탐사를 시작할 때 이번 탐사를 도울 여섯 사람을 한 명씩 불러 세우는 장면.
## 큰 글자가 먼저 박히고, 비스듬한 판 여섯 장이 위와 아래에서 번갈아 꽂힌 뒤, 빛이 한 번 훑고 지나가면 위아래로 갈라져 나간다.
## 여기에 나온 사람의 유물만 이번 탐사에 나온다(RunState.helpers). 엔터를 꾹 누르면 넘어가고, 화면이 없는 시험에서는 뜨지 않는다

const TOTAL := 4.0
const FIRST := 0.42
const GAP := 0.17
const DROP := 0.2
const OUT := 0.42
const SLANT := 64.0
const TOP := 150.0
const LOW := 56.0

## 시험용: 화면이 없어도 띄운다
static var forced: bool = false

var lines: Array = []
var who: String = ""
## 탐사선에서 미리 고정해 둔 사람의 계열
var pinned: String = ""
var clock: float = 0.0
var hold: HoldSkip
var _landed: int = 0
var _shone: bool = false
var _faces: Array[Texture2D] = []


static func wanted() -> bool:
	return forced or FightBanner.wanted()


static func meet(state: RunState) -> HelperIntro:
	var out := HelperIntro.new()
	out.lines = state.helpers.duplicate()
	out.who = state.hero
	out.pinned = state.pinned
	return out


func build() -> void:
	_panel.get_parent().visible = false
	_shade.color = Color(0, 0, 0, 0)
	modulate.a = 1.0
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	for line: String in lines:
		var one: String = Relics.LINES[line]["who"]
		_faces.append(Portraits.face(one, Portraits.OWN.get(one, "neutral")))
	hold = add_hold(skip)
	_play("versus_in")


func _play(title: String) -> void:
	if app.game != null:
		app.game.sfx.play(title)


func skip() -> void:
	if clock > 0.2:
		clock = maxf(clock, TOTAL - OUT)


func _process(delta: float) -> void:
	# 그림을 불러오느라 걸린 시간은 세지 않는다
	clock += minf(delta, 0.05)
	while _landed < lines.size() and clock >= FIRST + GAP * _landed + DROP:
		_play("tick_" + String(Relics.LINES[lines[_landed]]["who"]))
		_landed += 1
		if _landed == lines.size():
			_play("versus")
	if clock >= _shine_at() and not _shone:
		_shone = true
		_play("resonate")
	if clock >= TOTAL:
		close()
		return
	queue_redraw()


func _input(event: InputEvent) -> void:
	hold.hear(event)


func _unhandled_input(_event: InputEvent) -> void:
	pass


# --- 그리기 ---

func _shine_at() -> float:
	return FIRST + GAP * lines.size() + 0.35


func _leave() -> float:
	return pow(clampf((clock - (TOTAL - OUT)) / OUT, 0.0, 1.0), 2.0)


## 판이 제자리에서 떨어진 거리. 지나쳤다가 돌아오며 박힌다
func _off(index: int, tall: float) -> float:
	var t := clampf((clock - FIRST - GAP * index) / DROP, 0.0, 1.0)
	var back := clampf((clock - FIRST - GAP * index - DROP) / 0.16, 0.0, 1.0)
	return -(1.0 - t * t) * tall * 1.2 + sin(back * PI) * 13.0 - _leave() * tall * 1.3


func _draw() -> void:
	var leave := _leave()
	var come := clampf(clock / 0.2, 0.0, 1.0)
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.012, 0.018, 0.06, 0.95 * come * (1.0 - leave)))
	_streaks(come * (1.0 - leave))
	var last := FIRST + GAP * (lines.size() - 1) + DROP
	if clock >= last and clock < last + 0.25:
		var left := 1.0 - (clock - last) / 0.25
		draw_set_transform(Vector2(sin(clock * 91.0), cos(clock * 77.0)) * 9.0 * left * Feedback.shake_scale)
	var tall := size.y - TOP - LOW
	var wide := (size.x - 60.0 - SLANT) / maxi(lines.size(), 1)
	for i in lines.size():
		if clock >= FIRST + GAP * i:
			_panel_of(i, Rect2(30.0 + wide * i, TOP, wide - 9.0, tall))
	_title(leave)
	draw_set_transform(Vector2.ZERO)


## 뒤로 흐르는 별빛
func _streaks(alpha: float) -> void:
	for i in 54:
		var y := fposmod(i * 97.3, size.y)
		var speed := 260.0 + fposmod(i * 41.0, 700.0)
		var long := 40.0 + fposmod(i * 23.0, 170.0)
		var x := fposmod(i * 211.7 - clock * speed, size.x + long) - long
		draw_line(Vector2(x, y), Vector2(x + long, y), Color(Chart.GOLD, (0.05 + 0.13 * fposmod(i * 0.37, 1.0)) * alpha), 1.0 + fposmod(i * 0.61, 1.6))


func _panel_of(index: int, area: Rect2) -> void:
	var one: String = Relics.LINES[lines[index]]["who"]
	var tone: Color = Portraits.color(one)
	# 홀수째는 아래에서 올라온다
	var way := 1.0 if index % 2 == 0 else -1.0
	var y := _off(index, area.size.y + TOP) * way
	var a := area.position + Vector2(SLANT, y)
	var b := a + Vector2(area.size.x, 0)
	var d := area.position + Vector2(0, area.size.y + y)
	var c := d + Vector2(area.size.x, 0)
	var shape := PackedVector2Array([a, b, c, d])
	draw_colored_polygon(PackedVector2Array([a + Vector2(9, 9), b + Vector2(9, 9), c + Vector2(9, 9), d + Vector2(9, 9)]), Color(0, 0, 0, 0.45))
	draw_polygon(shape, PackedColorArray([tone.darkened(0.35), tone.darkened(0.5), tone.darkened(0.86), tone.darkened(0.8)]))
	# 뒤의 큰 별
	Chart.star(self, a.lerp(c, 0.36), area.size.x * 0.5, Color(tone.lightened(0.3), 0.16))
	var settle := clampf((clock - FIRST - GAP * index) / 1.6, 0.0, 1.0)
	if _faces[index] != null:
		var side := area.size.y * 1.1
		var middle := (a.x + d.x + area.size.x) * 0.5 + lerpf(18.0, 0.0, 1.0 - pow(1.0 - settle, 3.0)) * way
		var uv := PackedVector2Array()
		for point in shape:
			uv.append(Vector2(Portraits.middle(one) + (point.x - middle) / side, (point.y - a.y) / side))
		draw_polygon(shape, PackedColorArray([Color.WHITE]), uv, _faces[index])
	# 이름이 놓이는 어두운 아랫단
	var cut := 0.7
	draw_polygon(PackedVector2Array([a.lerp(d, cut), b.lerp(c, cut), c, d]), PackedColorArray([Color(0.02, 0.025, 0.08, 0.0), Color(0.02, 0.025, 0.08, 0.0), Color(0.02, 0.025, 0.08, 0.97), Color(0.02, 0.025, 0.08, 0.97)]))
	var landed := clock - FIRST - GAP * index - DROP
	if landed > 0.0:
		_words(index, one, tone, Vector2((d.x + c.x) * 0.5, c.y), area.size.x, clampf(landed / 0.18, 0.0, 1.0))
	if landed > 0.0 and lines[index] == pinned:
		# 고정한 사람은 머리 위에 금빛 띠를 두른다
		var low := a.lerp(d, 0.085)
		var show := clampf(landed / 0.18, 0.0, 1.0)
		draw_colored_polygon(PackedVector2Array([a, b, b.lerp(c, 0.085), low]), Color(0.05, 0.04, 0.12, 0.88 * show))
		draw_line(low, b.lerp(c, 0.085), Color(Chart.GOLD, show), 2.0, true)
		_center(Chart.strong(), "★ 고정한 조력자", Vector2((a.x + b.x + low.x + low.x + area.size.x) * 0.25, a.y + area.size.y * 0.06), 16, Color(1.0, 0.88, 0.5, show))
	# 모두 모이면 빛이 왼쪽에서 오른쪽으로 훑는다
	var shine := (clock - _shine_at()) / 0.55 * (lines.size() + 1.5) - 0.75
	var near := 1.0 - absf(shine - index - 0.5)
	if near > 0.0:
		draw_colored_polygon(shape, Color(1.0, 0.98, 0.9, 0.42 * near))
	if landed >= 0.0 and landed < 0.2 and Actor.flash_enabled:
		draw_colored_polygon(shape, Color(1, 1, 1, 0.85 * (1.0 - landed / 0.2)))
	var edge := shape.duplicate()
	edge.append(a)
	draw_polyline(edge, tone.lightened(0.4), 3.0, true)


func _words(index: int, one: String, tone: Color, foot: Vector2, wide: float, alpha: float) -> void:
	var line: Dictionary = Relics.LINES[lines[index]]
	var middle := foot.x + SLANT * 0.13
	_center(Chart.serif(), Texts.NAMES[one], Vector2(middle + SLANT * 0.1, foot.y - 74.0), 27, Color(1, 1, 1, alpha))
	_center(Chart.strong(), line["kind"] + ("  ·  나의 힘" if one == who else ""), Vector2(middle + SLANT * 0.04, foot.y - 50.0), 15, Color(tone.lightened(0.45), alpha))
	draw_multiline_string(Chart.body(), Vector2(middle - (wide - 34.0) * 0.5, foot.y - 29.0), Words.whole(line["about"]), HORIZONTAL_ALIGNMENT_CENTER, wide - 34.0, 13, 2, Color(Chart.SOFT, alpha))


func _center(font: Font, text: String, at: Vector2, tall: int, color: Color) -> void:
	var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, tall).x
	draw_string_outline(font, at - Vector2(wide * 0.5, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, tall, 7, Color(0.02, 0.025, 0.08, 0.85 * color.a))
	draw_string(font, at - Vector2(wide * 0.5, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, tall, color)


## 크게 나타나 제 크기로 박히는 제목
func _title(leave: float) -> void:
	var t := clampf(clock / 0.26, 0.0, 1.0)
	var grow := lerpf(1.7, 1.0, 1.0 - pow(1.0 - t, 3.0))
	var alpha := t * (1.0 - leave)
	var parts: Array = [["이번 모험을 조력할 ", 38, Color.WHITE], ["모험가 %d명!" % lines.size(), 52, Color(1.0, 0.86, 0.46)]]
	var font := Chart.serif()
	var total := 0.0
	for part: Array in parts:
		total += font.get_string_size(part[0], HORIZONTAL_ALIGNMENT_LEFT, -1, part[1]).x
	var center := Vector2(size.x * 0.5, 92.0)
	# 띠
	var half := size.x * 0.5 * clampf(clock / 0.3, 0.0, 1.0)
	draw_polygon(PackedVector2Array([center + Vector2(-half, -62), center + Vector2(half, -62), center + Vector2(half, 24), center + Vector2(-half, 24)]),
		PackedColorArray([Color(Chart.DUSK, 0.0), Color(0.3, 0.2, 0.55, 0.6 * alpha), Color(Chart.DUSK, 0.0), Color(0.12, 0.2, 0.5, 0.75 * alpha)]))
	for y: float in [-62.0, 24.0]:
		draw_line(center + Vector2(-half, y), center + Vector2(half, y), Color(Chart.GOLD, 0.7 * alpha), 2.0)
	draw_set_transform(center, 0.0, Vector2(grow, grow))
	var x := -total * 0.5
	for part: Array in parts:
		draw_string_outline(font, Vector2(x, 0), part[0], HORIZONTAL_ALIGNMENT_LEFT, -1, part[1], 12, Color(0.03, 0.03, 0.12, alpha))
		draw_string(font, Vector2(x, 0), part[0], HORIZONTAL_ALIGNMENT_LEFT, -1, part[1], Color(part[2], alpha))
		x += font.get_string_size(part[0], HORIZONTAL_ALIGNMENT_LEFT, -1, part[1]).x
	draw_set_transform(Vector2.ZERO)
	for side: float in [-1.0, 1.0]:
		Chart.star(self, center + Vector2(side * (total * 0.5 + 40.0), -16.0), 13.0 * alpha)
	if clock > _shine_at():
		_center(Chart.body(), Keys.say("이번 모험에는 이 여섯 사람의 유물이 나옵니다. TAB을 누르고 있으면 다시 볼 수 있습니다" if lines.size() == 6 else "이번 모험에는 이 사람들의 유물이 나옵니다. TAB을 누르고 있으면 다시 볼 수 있습니다"), Vector2(size.x * 0.5, size.y - 22.0), 16, Color(Chart.SOFT, clampf((clock - _shine_at()) / 0.3, 0.0, 1.0) * (1.0 - leave)))
