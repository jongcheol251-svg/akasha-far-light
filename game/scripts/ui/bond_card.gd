class_name BondCard
extends VBoxContainer
## 유물을 고르는 창의 왼쪽 위: 그 사람의 유물을 몇 개 모았는지, 무엇이 언제 열리는지, 지금 가진 것은 무엇인지 보여 준다

const WIDTH := 272.0
const ICON := 34.0


## state의 모험가가 line의 유물을 모은 만큼
static func make(state: RunState, line: String) -> BondCard:
	var out := BondCard.new()
	var tone: Color = Relics.LINES[line]["color"]
	var have: Array = state.mods.of_source("relic").filter(func(e: Dictionary) -> bool: return Links.count_of([e["id"]], line) > 0)
	var ids: Array = state.mods.of_source("relic").map(func(e: Dictionary) -> String: return e["id"])
	var count := Links.count_of(ids, line)
	out.custom_minimum_size.x = WIDTH
	out.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	out.mouse_filter = Control.MOUSE_FILTER_IGNORE
	out.add_theme_constant_override("separation", 7)
	if Links.AWAKEN.has(line):
		var steps := Links.ladder(line)
		out._line("모은 유물 %d / %d" % [count, steps[-1][0]], 16, tone.lightened(0.35))
		out.add_child(Track.new(count, steps, tone))
		var next := Links.next_of(ids, line)
		if next.is_empty():
			out._line("모두 열렸습니다." if count >= int(steps[-1][0]) else "각성은 두 사람까지만 할 수 있습니다.", 14, Chart.SOFT)
		else:
			var data := Links.find(next[1], next[2])
			var title: String = data["name"] if next[1] == "step" else "%s '%s'" % [Links.kind_of(next[1]), data["name"]]
			out._line("앞으로 %d개: %s" % [int(next[0]) - count, title], 14, Chart.SOFT)
	if not have.is_empty():
		var row := HFlowContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_theme_constant_override("h_separation", 5)
		row.add_theme_constant_override("v_separation", 4)
		for entry: Dictionary in have.slice(0, 7):
			row.add_child(Chart.Medal.new(entry["data"]["line"], Offers.icon(state.hero, entry["data"]), ICON))
		out.add_child(row)
	return out


func _line(text: String, size_value: int, color: Color) -> void:
	var label := Label.new()
	label.text = Words.josa(text)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.x = WIDTH
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", size_value)
	label.add_theme_color_override("font_color", color)
	add_child(label)


## 유물 하나가 점 하나. 무언가 열리는 자리는 큰 별이다
class Track extends Control:
	var _count: int
	var _steps: Array
	var _tone: Color

	func _init(count: int, steps: Array, tone: Color) -> void:
		_count = count
		_steps = steps
		_tone = tone
		custom_minimum_size = Vector2(WIDTH, 24)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var most: int = _steps[-1][0]
		var gap := (size.x - 24.0) / maxf(most - 1, 1)
		var at := func(i: int) -> Vector2: return Vector2(12.0 + gap * i, size.y * 0.5)
		draw_line(at.call(0), at.call(most - 1), Color(Chart.GOLD, 0.3), 1.5, true)
		if _count > 1:
			draw_line(at.call(0), at.call(mini(_count, most) - 1), Color(_tone, 0.9), 2.5, true)
		for i in most:
			var on := i < _count
			if _steps.any(func(s: Array) -> bool: return s[0] == i + 1):
				Chart.star(self, at.call(i), 11.0, _tone.lightened(0.3) if on else Color(Chart.GOLD, 0.55))
			else:
				draw_circle(at.call(i), 3.6, _tone if on else Color(Chart.GOLD, 0.4))
