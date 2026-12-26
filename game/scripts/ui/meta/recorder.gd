extends MetaScreen
## 항해 기록기: 줄마다 A와 B 두 갈래 길이 마주 보고, 가운데의 항로가 켠 쪽으로 이어진다. 카드를 누르면 그쪽이 켜진다

const CARD := Vector2(486, 104)
const MIDDLE := 108.0
const TONES := {"A": Color(1.0, 0.76, 0.38), "B": Color(0.5, 0.78, 1.0)}
## 카드의 그림
const ART := {"blind_spot": "line_edge", "first_contact": "mark_power", "field_aid": "mark_heart", "salvage_heal": "line_bond",
	"recall_hold": "lisha_recall", "room_hold": "line_part", "extra_step": "common_dash", "evade_rush": "line_swift", "tag_strike": "mark_foe", "tag_drain": "mark_curse",
	"quick_hands": "mark_speed", "bond_cycle": "mark_burst", "travel_fund": "mark_coin", "interest": "line_debt", "thick_suit": "mark_guard", "composure": "line_tide",
	"overlap": "line_venom", "wide_ties": "mark_call", "lucky_find": "line_far", "gold_sense": "line_storm", "deep_find": "line_mirage", "legacy": "line_frost", "reroute": "louis_attack", "second_look": "louis_e"}

## 방금 켠 줄. 항로의 별이 그쪽으로 미끄러진다
var _moved: int = 0


func title_text() -> String:
	return "항해 기록기"


func money_ids() -> Array:
	return ["shard", "card"]


func note_text() -> String:
	if MetaRules.side_b_open(save):
		return "줄마다 두 길 가운데 하나만 켜집니다. 카드를 누르면 그쪽으로 항로가 바뀌고, 올려 둔 단계는 양쪽 모두 그대로 남습니다."
	return "기록 조각을 모두 %d개 모으면 오른쪽 길도 열립니다. (지금까지 %d개)" % [RecorderData.SIDE_B_SHARDS, int(save.data["totals"].get("shard", 0))]


func fill() -> void:
	var back := MetaRules.recorder_spent(save)
	var last: Route = null
	var rows: Dictionary = {}
	for id: String in RecorderData.ALL:
		var data: Dictionary = RecorderData.ALL[id]
		rows.get_or_add(data["row"], {})[data["side"]] = id
	for number: int in rows:
		for i in RecorderData.ROW_GROUPS.size():
			if RecorderData.ROW_GROUPS[i][0] == number and not save.data["recorder_rows"].has(i):
				_gate(i)
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 0)
		list.add_child(line)
		_side_of(line, rows[number]["A"])
		last = Route.new(number, "A" if Loadout.is_on(save, rows[number]["A"]) else "B", MetaRules.row_open(save, number), number == _moved, last)
		line.add_child(last)
		_side_of(line, rows[number]["B"])
	_moved = 0
	row("모두 초기화", "지금까지 쓴 기록 조각 %d개를 모두 돌려받습니다." % back, [["카드 %d" % RecorderData.RESET_CARDS, back > 0 and save.data["money"]["card"] >= RecorderData.RESET_CARDS,
		func() -> void:
			MetaRules.reset_recorder(save)
			changed()]])


## 아직 잠긴 줄 묶음 앞의 관문
func _gate(i: int) -> void:
	var group: Array = RecorderData.ROW_GROUPS[i]
	var can: bool = save.data["money"]["card"] >= group[2] and (i == 0 or save.data["recorder_rows"].has(i - 1))
	var button := add_button("%d~%d번 줄 열기: 인증 카드 %d" % [group[0], group[1], group[2]], func() -> void:
		MetaRules.open_rows(save, i)
		changed(), list)
	button.disabled = not can
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	button.add_theme_font_size_override("font_size", 17)


## 한쪽 길: 누르면 켜지는 카드와 단계를 올리는 단추
func _side_of(line: HBoxContainer, id: String) -> void:
	var data: Dictionary = RecorderData.ALL[id]
	var usable := MetaRules.recorder_usable(save, id)
	var level := int(save.data["recorder"].get(id, 0))
	var cost := MetaRules.recorder_cost(save, id)
	var on: bool = Loadout.is_on(save, id)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 0)
	line.add_child(column)
	var card := Card.new(id, level, on and usable, usable, TONES[data["side"]])
	card.why = "" if usable else ("아직 잠긴 줄입니다." if not MetaRules.row_open(save, data["row"]) else "기록 조각을 모두 %d개 모으면 열립니다." % RecorderData.SIDE_B_SHARDS)
	card.now = Keys.say(Words.josa(Mods.describe(data, {"level": maxi(level, 1)})))
	if level > 0 and cost >= 0:
		card.next = "다음 단계: " + ", ".join(_grown(data, level))
	elif level == 0:
		card.next = "아직 올리지 않아 효과가 없습니다."
	card.pressed.connect(func() -> void:
		if usable and not on:
			_moved = data["row"]
			MetaRules.set_side(save, data["row"], data["side"])
			if app.game != null:
				app.game.sfx.play("bell")
			changed())
	card.disabled = not usable
	column.add_child(card)
	buttons.append(card)
	var raise := add_button("최대 단계" if cost < 0 else "%d단계로 올리기: 기록 조각 %d" % [level + 1, cost], func() -> void:
		MetaRules.buy_recorder(save, id)
		changed(), column)
	raise.disabled = not (usable and cost >= 0 and save.data["money"]["shard"] >= cost)
	raise.add_theme_font_size_override("font_size", 15)
	raise.size_flags_horizontal = Control.SIZE_FILL


## 다음 단계에서 달라지는 숫자
static func _grown(data: Dictionary, level: int) -> PackedStringArray:
	var out: PackedStringArray = []
	for key: String in data["show"]:
		var bare := {"desc": "{%s}" % key, "show": {key: data["show"][key]}}
		out.append("%s → %s" % [Mods.describe(bare, {"level": level}), Mods.describe(bare, {"level": level + 1})])
	return out


## 길 하나. 켠 쪽은 빛나고 끈 쪽은 가라앉는다. 가운데를 바라보는 쪽이 화살촉처럼 뾰족하다
class Card extends Button:
	var id: String
	var data: Dictionary
	var level: int
	var on: bool
	var usable: bool
	var tone: Color
	var now: String = ""
	var next: String = ""
	var why: String = ""
	var _lift: float = 0.0

	func _init(what: String, have: int, lit: bool, can: bool, color: Color) -> void:
		id = what
		data = RecorderData.ALL[what]
		level = have
		on = lit
		usable = can
		tone = color
		custom_minimum_size = CARD
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if can and not lit else Control.CURSOR_ARROW
		for state: String in ["normal", "hover", "pressed", "disabled", "focus"]:
			add_theme_stylebox_override(state, StyleBoxEmpty.new())

	func _process(delta: float) -> void:
		var goal := 1.0 if (is_hovered() or has_focus()) and usable else 0.0
		if not is_equal_approx(_lift, goal):
			_lift = move_toward(_lift, goal, delta * 7.0)
			queue_redraw()

	func _draw() -> void:
		var left: bool = data["side"] == "A"
		var tip := 18.0
		var w := size.x - tip
		var h := size.y
		var shape := PackedVector2Array([Vector2(0, 0), Vector2(w, 0), Vector2(size.x, h * 0.5), Vector2(w, h), Vector2(0, h)])
		if not left:
			for i in shape.size():
				shape[i].x = size.x - shape[i].x
		var bright := 1.0 if on else (0.3 + 0.35 * _lift if usable else 0.12)
		var far := Color(Chart.NIGHT, 0.85)
		var near := Color(Chart.NIGHT.lerp(tone, 0.34 if on else 0.05 + 0.1 * _lift), 0.95)
		draw_polygon(shape, [far, near, near, near, far])
		var line := shape.duplicate()
		line.append(shape[0])
		if on:
			for i in 3:
				draw_polyline(line, Color(tone, 0.16 - 0.04 * i), 5.0 + i * 4.0, true)
		draw_polyline(line, Color(tone, bright), 2.0 if on or _lift > 0.0 else 1.2, true)
		if has_focus():
			var inner := PackedVector2Array()
			for point in line:
				inner.append(point.move_toward(size * 0.5, 8.0))
			draw_polyline(inner, Color(1, 1, 1, 0.75), 1.2, true)
		# 그림
		var x := 46.0 if left else size.x - 46.0
		var fade := 1.0 if on else (0.62 + 0.3 * _lift if usable else 0.28)
		var center := Vector2(x, h * 0.44)
		draw_circle(center, 31.0, Color(0.02, 0.03, 0.1, 0.9))
		draw_arc(center, 31.0, 0.0, TAU, 48, Color(tone, fade * 0.8), 1.4, true)
		draw_texture_rect(Chart.art_of("res://assets/icons/glyph/%s.png" % ART[id]), Rect2(center - Vector2.ONE * 32.0, Vector2.ONE * 64.0), false, Color(1, 1, 1, fade))
		# 글
		var from := 92.0 if left else tip + 14.0
		var wide := size.x - tip - 106.0
		var title := Color(Color.WHITE if on else Chart.SOFT, maxf(fade, 0.45))
		draw_string(Chart.serif(), Vector2(from, 27), data["name"], HORIZONTAL_ALIGNMENT_LEFT, wide, 20, title)
		var state := "켜짐" if on else ("눌러서 켜기" if usable else "잠김")
		var room := Chart.strong().get_string_size(state, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
		if on:
			draw_rect(Rect2(from + wide - room - 16, 10, room + 16, 21), tone)
			draw_string(Chart.strong(), Vector2(from + wide - room - 8, 25), state, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.05, 0.05, 0.12))
		else:
			draw_string(Chart.strong(), Vector2(from + wide - room - 8, 25), state, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(tone, 0.45 + 0.55 * _lift) if usable else Chart.DIM)
		draw_multiline_string(Chart.body(), Vector2(from, 50), Words.whole(now), HORIZONTAL_ALIGNMENT_LEFT, wide, 15, 2, Color(Chart.TEXT if on else Chart.DIM, maxf(fade, 0.55)))
		draw_string(Chart.body(), Vector2(from, 88), why if why != "" else next, HORIZONTAL_ALIGNMENT_LEFT, wide, 13, Color(tone, 0.9 if usable else 0.5))
		# 단계: 열 칸까지는 점으로, 더 많으면 막대로
		var top: int = data["costs"].size()
		var count := "%d/%d" % [level, top]
		var number := Chart.strong().get_string_size(count, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
		draw_string(Chart.strong(), Vector2(x - number * 0.5, h - 9), count, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(tone, maxf(fade, 0.5)))
		var bar := Rect2(from, h - 7, wide, 3)
		draw_rect(bar, Color(1, 1, 1, 0.1))
		draw_rect(Rect2(bar.position, Vector2(wide * level / float(top), 3)), Color(tone, maxf(fade, 0.4)))


## 가운데의 항로 한 칸: 켠 쪽으로 기운 별. 앞줄의 별과 이어진다
class Route extends Control:
	var before: Route = null
	var number: int
	var side: String
	var open: bool
	## 방금 바꾼 줄이면 반대쪽에서 미끄러져 온다
	var moved: bool
	var _age: float = 0.0

	func _init(row_number: int, lit: String, usable: bool, slide: bool, last: Route) -> void:
		number = row_number
		side = lit
		open = usable
		moved = slide
		before = last
		custom_minimum_size = Vector2(MIDDLE, 0)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(delta: float) -> void:
		_age += delta
		queue_redraw()

	func spot() -> Vector2:
		var way := -1.0 if side == "A" else 1.0
		if moved:
			way = lerpf(-way, way, ease(clampf(_age * 3.2, 0.0, 1.0), 0.3))
		return Vector2(MIDDLE * (0.5 + way * 0.24), CARD.y * 0.5)

	func _draw() -> void:
		var tone: Color = TONES[side] if open else Chart.DIM
		var at := spot()
		if before != null:
			var from := before.spot() + before.global_position - global_position
			var way := (at - from).normalized() * 17.0
			draw_line(from + way, at - way, Color(Chart.GOLD, 0.75 if open else 0.22), 2.0 if open else 1.0, true)
			if open:
				# 켠 길을 따라 흐르는 빛
				draw_circle((from + way).lerp(at - way, fposmod(Time.get_ticks_msec() * 0.00045 + number * 0.37, 1.0)), 2.8, Color(1.0, 0.95, 0.8, 0.95))
		if open:
			draw_line(at, Vector2(0.0 if side == "A" else MIDDLE, at.y), Color(tone, 0.9), 3.0, true)
		draw_circle(at, 16.0, Chart.NIGHT)
		draw_arc(at, 16.0, 0.0, TAU, 32, Color(tone, 0.95 if open else 0.4), 1.8, true)
		if moved and _age < 0.6:
			draw_arc(at, 16.0 + _age * 60.0, 0.0, TAU, 40, Color(tone, 1.0 - _age / 0.6), 3.0, true)
		var half := Chart.strong().get_string_size(str(number), HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x * 0.5
		draw_string(Chart.strong(), at + Vector2(-half, 6), str(number), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color.WHITE if open else Chart.DIM)
