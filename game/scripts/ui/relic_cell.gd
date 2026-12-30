class_name RelicCell
extends Button
## 유물 하나의 칸. 도감과 유물 현황이 함께 쓴다. 테두리의 색은 등급, 왼쪽 위의 별은 켜진 공명, 오른쪽 위의 수는 레벨이다

const WIDE := Vector2(92, 98)
const SMALL := Vector2(54, 54)

var id: String
var data: Dictionary
var art: String
## 그림 아래에 이름을 적는가
var named: bool = true
## 등급의 색. 등급을 모르면(도감) 유물의 갈래를 나타낸다
var tone: Color = Chart.GOLD
var level: int = 1
## 아직 찾지 못한 유물
var unseen: bool = false
## 훈련장에서 골라 담은 유물
var taken: bool = false
## 지금 고른 것과 맞물리는 유물, 고른 것과 상관없는 유물
var near: bool = false
var faded: bool = false
## 이 유물이 들어간 켜진 공명과 각성의 색
var lights: Array = []
## 기술에 붙는 칸의 단추 이름
var key: String = ""
## 빈 칸이면 칸의 이름
var empty: String = ""


static func make(key: String, hero: String, with_name: bool = true) -> RelicCell:
	var out := RelicCell.new()
	out.id = key
	out.named = with_name
	if key != "":
		out.data = Relics.ALL[key]
		out.art = Offers.icon(hero, out.data)
		out.tone = kind_color(out.data)
		out.tooltip_text = out.data["name"]
	return out


static func hollow(slot: String, hero: String) -> RelicCell:
	var out := make("", hero)
	out.empty = slot
	out.art = Offers.icon(hero, {"slot": slot})
	out.tone = Color(Chart.DIM, 0.5)
	return out


## 갈래의 색: 융합, 전설, 그 밖에는 유물을 준 사람의 색
static func kind_color(of: Dictionary) -> Color:
	if of.has("line2"):
		return Offers.DUO_COLOR
	return Offers.LEGEND_COLOR if of.get("tier", 1) >= 3 else (Relics.LINES[of["line"]]["color"] as Color)


func _ready() -> void:
	custom_minimum_size = WIDE if named else SMALL
	var clear := StyleBoxEmpty.new()
	for state: String in ["normal", "hover", "pressed", "disabled", "focus"]:
		add_theme_stylebox_override(state, clear)
	mouse_entered.connect(queue_redraw)
	mouse_exited.connect(queue_redraw)


func look(is_near: bool, is_faded: bool) -> void:
	if near != is_near or faded != is_faded:
		near = is_near
		faded = is_faded
		queue_redraw()


func _draw() -> void:
	var r := 27.0 if named else 23.0
	var center := Vector2(size.x * 0.5, 33.0 if named else size.y * 0.5)
	var on := has_focus()
	if on or near or is_hovered():
		var glow := Chart.GOLD if on else (Color(1.0, 0.95, 0.7) if near else tone)
		for i in 4:
			draw_circle(center, r + 3.0 + i * 2.2, Color(glow, 0.16 if on or near else 0.08))
	if empty != "":
		draw_circle(center, r, Color(Chart.NIGHT, 0.8))
		draw_texture_rect(Chart.art_of(art), Rect2(center - Vector2.ONE * 21, Vector2.ONE * 42), false, Color(0.5, 0.55, 0.8, 0.3))
		draw_arc(center, r, 0.0, TAU, 40, tone, 1.2, true)
	else:
		var shade := Color(0.2, 0.22, 0.36) if unseen else (Color(0.72, 0.73, 0.82) if faded and not on else Color.WHITE)
		Chart.medal(self, center, r * 1.9, data["line"], art, shade)
		if data.has("line2"):
			# 융합 유물은 두 번째 사람의 표시를 왼쪽 아래에 더한다
			var badge := Rect2(center + Vector2(-r * 1.325, -r * 0.575), Vector2.ONE * r * 1.9)
			draw_texture_rect(Chart.art_of("res://assets/icons/line_%s.png" % data["line2"]), badge, false, shade)
		draw_arc(center, r, 0.0, TAU, 48, Color(tone, 0.4) if unseen or (faded and not on) else tone, 2.4, true)
	if on:
		draw_arc(center, r + 4.0, 0.0, TAU, 48, Chart.GOLD, 1.6, true)
		for i in 4:
			Chart.star(self, center + Vector2.from_angle(TAU * i / 4.0) * (r + 4.0), 5.0)
	if unseen:
		draw_string(Chart.serif(), center + Vector2(-20, 8), "?", HORIZONTAL_ALIGNMENT_CENTER, 40, 24, Color(1, 1, 1, 0.5))
	for i in lights.size():
		var at := center + Vector2(-r * 0.78 - i * 9.0, -r * 0.78)
		Chart.star(self, at, 9.0, Color(Chart.NIGHT, 0.9))
		Chart.star(self, at, 7.5, (lights[i] as Color).lightened(0.25))
	if level > 1:
		var at := center + Vector2(r * 0.8, -r * 0.74)
		draw_circle(at, 9.5, Color(Chart.NIGHT, 0.95))
		draw_arc(at, 9.5, 0.0, TAU, 24, tone, 1.2, true)
		draw_string(Chart.strong(), at + Vector2(-10, 5), str(level), HORIZONTAL_ALIGNMENT_CENTER, 20, 13, Color.WHITE)
	if taken:
		var at := center + Vector2(r * 0.8, r * 0.74)
		draw_circle(at, 10.5, Color(Chart.NIGHT, 0.95))
		draw_circle(at, 9.0, Color(0.35, 0.8, 0.5))
		draw_polyline(PackedVector2Array([at + Vector2(-4.5, 0), at + Vector2(-1.2, 3.8), at + Vector2(5.0, -3.8)]), Color.WHITE, 2.4, true)
	if key != "":
		var wide := Chart.strong().get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x + 8.0
		draw_rect(Rect2(center.x - r - 8.0, center.y + r - 17.0, wide, 15), Color(Chart.NIGHT, 0.94))
		draw_string(Chart.strong(), Vector2(center.x - r - 4.0, center.y + r - 5.5), key, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Chart.TITLE)
	if named:
		var words: String = data["name"] if empty == "" else Words.turned(Relics.SLOTS[empty])
		var ink := Color.WHITE if on else (Chart.DIM if unseen or faded or empty != "" else Chart.SOFT)
		draw_multiline_string(Chart.strong(), Vector2(0, 74), words, HORIZONTAL_ALIGNMENT_CENTER, size.x, 12, 2, ink)
