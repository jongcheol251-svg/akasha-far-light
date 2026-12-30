class_name LinkChip
extends Button
## 공명 하나, 또는 한 사람의 조력 단계를 고르는 단추. 도감과 유물 현황이 함께 쓴다

var tone: Color
var tone2: Color
var words: String
var lit: bool
var big: bool
## 조력 단계: [[유물의 수, 켜짐], …]. 비어 있으면 그리지 않는다
var pips: Array = []
var art: String

func _init(source: String, id: String, is_lit: bool) -> void:
	var data := Links.find(source, id)
	lit = is_lit
	big = source != "resonance"
	tone = Relics.LINES[data["line"]]["color"]
	tone2 = Relics.LINES[data.get("line2", data["line"])]["color"]
	words = data["name"] if lit or big else "%s ✦ %s" % [Relics.short(data["line"]), Relics.short(data["line2"])]
	art = Links.art(source, id)
	tooltip_text = words
	custom_minimum_size = Vector2(268, 32)
	var clear := StyleBoxEmpty.new()
	for state: String in ["normal", "hover", "pressed", "focus"]:
		add_theme_stylebox_override(state, clear)

## 한 사람의 조력 단계. ids는 가진 유물, on은 켜진 단계의 이름들([출처, 이름])
static func of_line(line: String, ids: Array) -> LinkChip:
	var on := Links.active(ids)
	var chip := LinkChip.new("awaken", line, on.any(func(item: Array) -> bool: return item[0] != "resonance" and String(item[1]).get_slice("_", 0) == line))
	var next := Links.next_of(ids, line)
	var count := Links.count_of(ids, line)
	chip.words = "%s  %s" % [Relics.short(line), "%d / %d" % [count, next[0]] if not next.is_empty() else str(count)]
	chip.tooltip_text = "%s의 조력" % Relics.short(line)
	for step: Array in Links.ladder(line):
		chip.pips.append([step[0], [step[1], step[2]] in on, step[1]])
	return chip


func _draw() -> void:
	var glow := 0.3 if has_focus() else (0.2 if lit else 0.07)
	draw_polygon([Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y)], [Color(tone, glow), Color(tone2, glow), Color(tone2, glow), Color(tone, glow)])
	draw_rect(Rect2(Vector2.ZERO, size).grow(-1), Color(Chart.GOLD, 0.95) if has_focus() else Color(tone.lerp(tone2, 0.5), 0.6 if lit else 0.22), false, 1.5 if has_focus() else 1.0)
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
	# 단계마다 별 하나. 각성은 크게, 초월은 금빛으로
	for i in pips.size():
		var at := Vector2(size.x - 20 - (pips.size() - 1 - i) * 26, mid - 4)
		var on: bool = pips[i][1]
		var ink := Chart.GOLD if pips[i][2] == "zenith" else tone.lightened(0.3)
		Chart.star(self, at, 7.5 if pips[i][2] != "step" else 5.0, ink if on else Color(ink, 0.28))
		draw_string(Chart.strong(), at + Vector2(-10, 17), str(pips[i][0]), HORIZONTAL_ALIGNMENT_CENTER, 20, 10, Color.WHITE if on else Chart.DIM)
