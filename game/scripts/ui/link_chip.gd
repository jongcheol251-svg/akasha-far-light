class_name LinkChip
extends Button
## 공명이나 각성 하나의 단추. 도감과 유물 현황이 함께 쓴다

var tone: Color
var tone2: Color
var words: String
var lit: bool
var big: bool
## 아직 켜지지 않은 각성이 얼마나 찼는가(0~1). 음수면 그리지 않는다
var share: float = -1.0
var art: String

func _init(source: String, id: String, is_lit: bool) -> void:
	var data := Links.find(source, id)
	lit = is_lit
	big = source == "awaken"
	tone = Relics.LINES[data["line"]]["color"]
	tone2 = Relics.LINES[data.get("line2", data["line"])]["color"]
	words = data["name"] if lit or big else "%s ✦ %s" % [Relics.short(data["line"]), Relics.short(data["line2"])]
	art = Links.art(source, id)
	tooltip_text = words
	custom_minimum_size = Vector2(268, 32)
	var clear := StyleBoxEmpty.new()
	for state: String in ["normal", "hover", "pressed", "focus"]:
		add_theme_stylebox_override(state, clear)

func _draw() -> void:
	var glow := 0.3 if has_focus() else (0.2 if lit else 0.07)
	draw_polygon([Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y)], [Color(tone, glow), Color(tone2, glow), Color(tone2, glow), Color(tone, glow)])
	draw_rect(Rect2(Vector2.ZERO, size).grow(-1), Color(Chart.GOLD, 0.95) if has_focus() else Color(tone.lerp(tone2, 0.5), 0.6 if lit else 0.22), false, 1.5 if has_focus() else 1.0)
	if share >= 0.0:
		draw_rect(Rect2(1, size.y - 4, (size.x - 2) * share, 3), Color(tone, 0.85))
	var mid := size.y * 0.5
	var pale := 1.0 if lit else 0.4
	if art != "":
		draw_texture_rect(Chart.art_of(art), Rect2(5, mid - 17, 34, 34), false, Color.WHITE if lit else Color(0.38, 0.4, 0.55, 0.75))
	elif big:
		Chart.star(self, Vector2(20, mid), 10.0, Color(tone, pale))
	else:
		draw_line(Vector2(12, mid), Vector2(29, mid), Color(tone.lerp(tone2, 0.5), pale), 1.5, true)
		Chart.star(self, Vector2(12, mid), 6.5, Color(tone, pale))
		Chart.star(self, Vector2(29, mid), 6.5, Color(tone2, pale))
	draw_string(Chart.strong(), Vector2(44, mid + 5), words, HORIZONTAL_ALIGNMENT_LEFT, size.x - 50, 14, Color.WHITE if lit or has_focus() else Chart.DIM)
