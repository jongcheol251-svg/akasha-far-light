class_name AlertCard
extends RefCounted
## 화면에 뜨는 알림의 한 가지 모양: 어두운 판, 왼쪽의 색 띠와 표시, 큰 제목과 작은 설명. 위험, 안전지대, 명령, 소식이 모두 이것을 쓴다.
## 기준은 studio/design/ui-design.md '알림'

const TITLE := 30
const NOTE := 18
const PAD := 18.0
const WIDEST := 700.0
const SIGN := 40.0
const PLATE := Color(0.03, 0.035, 0.09, 0.88)
## 표시마다의 기본 색
const TONES := {"danger": Color(1.0, 0.38, 0.32), "safe": Color(0.4, 1.0, 0.85), "order": Color(1.0, 0.8, 0.3), "news": Color(0.98, 0.86, 0.55)}


## 긴 제목은 글자를 줄이고 긴 설명은 줄을 바꾼다. {size, title(글자 크기), lines(설명의 줄)}
static func layout(title: String, note: String) -> Dictionary:
	var font := Chart.strong()
	var wide := font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, TITLE).x
	var letters := TITLE
	if wide > WIDEST:
		letters = maxi(int(TITLE * WIDEST / wide), 20)
		wide = font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, letters).x
	var lines: Array[String] = []
	var line := ""
	for word in note.split(" ", false):
		var longer := word if line == "" else line + " " + word
		if line != "" and font.get_string_size(longer, HORIZONTAL_ALIGNMENT_LEFT, -1, NOTE).x > WIDEST:
			lines.append(line)
			longer = word
		line = longer
	if line != "":
		lines.append(line)
	for text in lines:
		wide = maxf(wide, font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, NOTE).x)
	return {"size": Vector2(wide + SIGN + PAD * 3.0, 54.0 if lines.is_empty() else 54.0 + 24.0 * lines.size()), "title": letters, "lines": lines}


## top: 판의 위쪽 가운데. bar가 0보다 크면 아래에 남은 시간의 띠를 그린다. 그린 높이를 돌려준다
static func draw(on: CanvasItem, top: Vector2, title: String, note: String, tone: Color, sign_: String, scale: float = 1.0, ink: float = 1.0, bar: float = -1.0) -> float:
	var plan := layout(title, note)
	var size: Vector2 = plan["size"]
	on.draw_set_transform(top, 0.0, Vector2.ONE * scale)
	var box := Rect2(-size.x * 0.5, 0, size.x, size.y)
	# 모서리를 깎은 판
	var cut := 10.0
	var shape := PackedVector2Array([box.position + Vector2(cut, 0), Vector2(box.end.x, box.position.y), Vector2(box.end.x, box.end.y - cut), Vector2(box.end.x - cut, box.end.y), Vector2(box.position.x, box.end.y), box.position + Vector2(0, cut)])
	on.draw_colored_polygon(shape, Color(PLATE, PLATE.a * ink))
	on.draw_colored_polygon(PackedVector2Array([box.position + Vector2(cut, 0), box.position + Vector2(cut + 4, 0), Vector2(box.position.x + 7, box.end.y), Vector2(box.position.x, box.end.y), box.position + Vector2(0, cut)]), Color(tone, 0.95 * ink))
	shape.append(shape[0])
	on.draw_polyline(shape, Color(tone, 0.65 * ink), 1.6, true)
	_sign(on, sign_, Vector2(box.position.x + PAD + SIGN * 0.5 + 2, size.y * 0.5), tone, ink)
	var left := box.position.x + PAD * 1.8 + SIGN
	var font := Chart.strong()
	var line := 38.0 if note == "" else 36.0
	var letters: int = plan["title"]
	on.draw_string_outline(font, Vector2(left, line), title, HORIZONTAL_ALIGNMENT_LEFT, -1, letters, 6, Color(0.01, 0.01, 0.04, ink))
	on.draw_string(font, Vector2(left, line), title, HORIZONTAL_ALIGNMENT_LEFT, -1, letters, Color(tone.lightened(0.5), ink))
	for text: String in plan["lines"]:
		line += 25.0
		on.draw_string_outline(font, Vector2(left, line), text, HORIZONTAL_ALIGNMENT_LEFT, -1, NOTE, 5, Color(0.01, 0.01, 0.04, ink))
		on.draw_string(font, Vector2(left, line), text, HORIZONTAL_ALIGNMENT_LEFT, -1, NOTE, Color(0.97, 0.96, 0.93, ink))
	if bar >= 0.0:
		on.draw_rect(Rect2(box.position.x, box.end.y + 3, size.x, 6), Color(0.01, 0.01, 0.04, 0.8 * ink))
		on.draw_rect(Rect2(box.position.x, box.end.y + 3, size.x * clampf(bar, 0.0, 1.0), 6), Color(tone, ink))
	on.draw_set_transform(Vector2.ZERO)
	return (size.y + (9.0 if bar >= 0.0 else 0.0)) * scale


static func _sign(on: CanvasItem, sign_: String, at: Vector2, tone: Color, ink: float) -> void:
	var color := Color(tone, ink)
	var r := SIGN * 0.5
	match sign_:
		"safe":
			# 둥근 지붕 아래의 사람
			on.draw_arc(at + Vector2(0, r * 0.55), r * 0.95, PI, TAU, 20, color, 3.5, true)
			on.draw_line(at + Vector2(-r, r * 0.6), at + Vector2(r, r * 0.6), color, 3.5)
			on.draw_circle(at + Vector2(0, -r * 0.02), r * 0.2, color)
			on.draw_colored_polygon(PackedVector2Array([at + Vector2(-r * 0.3, r * 0.52), at + Vector2(r * 0.3, r * 0.52), at + Vector2(0, r * 0.12)]), color)
		"order":
			on.draw_arc(at, r * 0.78, 0, TAU, 28, color, 3.0, true)
			Chart.star(on, at, r * 0.8, color)
		"news":
			Chart.star(on, at, r * 0.95, color)
		_:
			on.draw_polyline(PackedVector2Array([at + Vector2(0, -r * 0.85), at + Vector2(r * 0.95, r * 0.75), at + Vector2(-r * 0.95, r * 0.75), at + Vector2(0, -r * 0.85)]), color, 3.5, true)
			on.draw_line(at + Vector2(0, -r * 0.3), at + Vector2(0, r * 0.25), color, 4.0)
			on.draw_circle(at + Vector2(0, r * 0.5), 2.6, color)
