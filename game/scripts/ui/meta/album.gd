extends Screen
## 유물 도감. 왼쪽은 책갈피(사람마다 한 장), 가운데는 유물 판, 오른쪽은 고른 것의 설명과 그 유물을 준 사람의 말.
## 공명은 모든 모험가를 별자리로 이은 고리에서 본다. 만난 적과 항로 이야기도 여기서 본다.
## 도감은 '모든 유물이 무엇이고 어떻게 얻는가'를 답한다. 지금 든 유물은 ModsScreen이 답한다

const PEOPLE: Array[String] = ["lisha", "louis", "rubelia", "sirius", "baekha", "boden", "robin", "bryn", "florain", "cheshire", "iskazena"]
const KINDS: Array = [["all", "모두"], ["slot", "기술에 붙는 것"], ["hold", "몸에 지니는 것"], ["legend", "전설"], ["duo", "융합"]]
const BOARD := Vector2(560, 500)

var page: String = ""
var kind: String = "all"
## 살펴보는 등급. 유물을 옮겨 가도 그대로 둔다
var grade: int = 0
var picked: String = ""
var tabs: Dictionary = {}
var cells: Array[RelicCell] = []
var board: VBoxContainer
var sheet: RelicSheet
var talk: Talk
var grades: HBoxContainer
var ring: LinkRing = null
var _scroll: ScrollContainer
var _page_side: ScrollContainer
var _pages: Array[String] = []

var save: Save:
	get:
		return app.save


func build() -> void:
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 22)
	box.add_child(top)
	add_label("유물 도감", 28, Chart.TITLE, top)
	var stats: Dictionary = save.data["stats"]
	var note := add_label("찾은 유물 %d / %d    켠 공명 %d / %d    각성 %d / %d    탐사 %d번    빛의 근원 도달 %d번" % [_found(Relics.ALL.keys()), Relics.ALL.size(),
		_lit("resonance"), Links.RESONANCE.size(), _lit("awaken"), Links.AWAKEN.size(), stats["runs"], stats["wins"]], 15, Chart.DIM, top)
	note.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 14)
	box.add_child(body)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 2)
	body.add_child(list)
	_pages = ["all"]
	_pages.append_array(PEOPLE)
	_pages.append_array(["far", "links", "foes"])
	for name_of: String in _pages:
		var tab := Tab.new(name_of, _tab_text(name_of), _tab_count(name_of))
		tab.pressed.connect(turn.bind(name_of))
		list.add_child(tab)
		tabs[name_of] = tab
	var middle := VBoxContainer.new()
	middle.add_theme_constant_override("separation", 8)
	body.add_child(middle)
	_scroll = ScrollContainer.new()
	_scroll.custom_minimum_size = BOARD
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.follow_focus = true
	middle.add_child(_scroll)
	board = VBoxContainer.new()
	board.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	board.add_theme_constant_override("separation", 6)
	_scroll.add_child(board)
	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 6)
	body.add_child(right)
	talk = Talk.new()
	right.add_child(talk)
	grades = HBoxContainer.new()
	grades.add_theme_constant_override("separation", 4)
	right.add_child(grades)
	for i in 4:
		var pick_grade := Grade.new(i)
		pick_grade.pressed.connect(_set_grade.bind(i))
		grades.add_child(pick_grade)
		GradeTip.watch(pick_grade, {}, i).name = "Tip"
	_page_side = ScrollContainer.new()
	_page_side.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_page_side.custom_minimum_size.x = RelicSheet.WIDTH + 14
	_page_side.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_child(_page_side)
	sheet = RelicSheet.new()
	_page_side.add_child(sheet)
	var line := HBoxContainer.new()
	line.alignment = BoxContainer.ALIGNMENT_CENTER
	line.add_theme_constant_override("separation", 14)
	box.add_child(line)
	for button: Button in [add_button("항로 이야기 보기", app.open_station.bind("voyage", {}), line), add_button("닫기", close, line)]:
		button.custom_minimum_size.x = 320
	turn("all")


func focus_first() -> void:
	(tabs[page] as Button).grab_focus()


func _found(ids: Array) -> int:
	return ids.filter(has).size()


func has(id: String) -> bool:
	return save.data["album"]["relics"].has(id)


func _lit(source: String) -> int:
	return save.data["album"]["links"].keys().filter(func(key: String) -> bool: return key.begins_with(source + ":")).size()


## 그 사람의 유물. 융합은 두 사람 모두의 장에 있다
static func ids_of(line: String) -> Array:
	return Relics.ALL.keys().filter(func(id: String) -> bool: return Relics.ALL[id]["line"] == line or Relics.ALL[id].get("line2", "") == line)


func _tab_text(name_of: String) -> String:
	return {"all": "전체 유물", "far": "먼 빛", "links": "공명과 각성", "foes": "만난 적"}.get(name_of, Texts.NAMES.get(name_of, ""))


func _tab_count(name_of: String) -> String:
	match name_of:
		"all":
			return "%d" % _found(Relics.ALL.keys())
		"links":
			return "%d" % (_lit("resonance") + _lit("awaken"))
		"foes":
			return "%d" % save.data["album"]["foes"].size()
	var ids := ids_of(_line(name_of))
	return "%d/%d" % [_found(ids), ids.size()]


func _line(name_of: String) -> String:
	return name_of if name_of == "far" else Companions.line_of(name_of)


# --- 가운데: 장을 넘긴다 ---

func turn(to: String) -> void:
	page = to
	for name_of: String in tabs:
		(tabs[name_of] as Tab).open = name_of == to
		(tabs[name_of] as Tab).queue_redraw()
	for child in board.get_children():
		board.remove_child(child)
		child.queue_free()
	cells.clear()
	ring = null
	picked = ""
	_scroll.scroll_vertical = 0
	grades.visible = false
	sheet.clear()
	match to:
		"all":
			_fill_all()
		"links":
			_fill_links()
		"foes":
			_fill_foes()
		_:
			_fill_person(to)


func _fill_all() -> void:
	talk.nobody("고르면 그 유물을 건넨 사람이 한마디 합니다. 어두운 칸은 아직 찾지 못한 유물입니다.", "모은 유물 %d종" % _found(Relics.ALL.keys()))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	board.add_child(row)
	for item: Array in KINDS:
		var pick_kind := Button.new()
		pick_kind.text = item[1]
		pick_kind.add_theme_font_size_override("font_size", 14)
		pick_kind.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		for state: String in ["normal", "hover", "pressed", "focus"]:
			var style := ChartBox.line(Color(Chart.GOLD, 0.3 if item[0] == kind else 0.04), Color(Chart.GOLD, 0.95 if state == "focus" else (0.7 if item[0] == kind else 0.25)))
			style.set_content_margin_all(4)
			pick_kind.add_theme_stylebox_override(state, style)
		pick_kind.pressed.connect(_set_kind.bind(item[0]))
		row.add_child(pick_kind)
	for line: String in Relics.LINES:
		var ids: Array = Relics.ALL.keys().filter(func(id: String) -> bool: return Relics.ALL[id]["line"] == line and not Relics.ALL[id].has("line2") and _is_kind(id))
		_section(Relics.LINES[line]["name"], ids, false, Relics.LINES[line]["color"])
	_section("융합 유물", Relics.ALL.keys().filter(func(id: String) -> bool: return Relics.ALL[id].has("line2") and _is_kind(id)), false, Offers.DUO_COLOR)


func _is_kind(id: String) -> bool:
	var data: Dictionary = Relics.ALL[id]
	match kind:
		"slot":
			return data.get("slot", "") != ""
		"hold":
			return data.get("slot", "") == "" and data.get("tier", 1) < 3
		"legend":
			return data.get("tier", 1) >= 3 and not data.has("line2")
		"duo":
			return data.has("line2")
	return true


func _set_kind(to: String) -> void:
	kind = to
	turn("all")
	for button: Button in board.get_child(0).get_children():
		if button.text == KINDS.filter(func(item: Array) -> bool: return item[0] == to)[0][1]:
			button.grab_focus()


func _fill_person(who: String) -> void:
	var line := _line(who)
	var ids := ids_of(line)
	if who == "far":
		talk.nobody(Relics.LINES[line]["about"] + ".", Relics.LINES[line]["name"])
		_section("저주", ids.filter(func(id: String) -> bool: return Relics.ALL[id].get("pickable", true)), true, Relics.LINES[line]["color"])
		_section("저주가 끝나면 남는 축복", ids.filter(func(id: String) -> bool: return not Relics.ALL[id].get("pickable", true)), true, Relics.LINES[line]["color"])
		return
	var best: Dictionary = save.data["peaks"].get(who, {})
	var words := "%s." % Relics.LINES[line]["about"]
	if float(best.get("hit", 0.0)) > 0.0:
		words += "\n이 사람으로 낸 최고 기록: 한 방 %d, 5초 %d, 연속 %d번" % [roundi(best["hit"]), roundi(best["rush"]), int(best["chain"])]
	talk.say([[who, "happy" if _found(ids) * 2 >= ids.size() else "neutral", words]], false)
	var tone: Color = Relics.LINES[line]["color"]
	_section("기술에 붙는 유물", ids.filter(func(id: String) -> bool: return Relics.ALL[id].get("slot", "") != ""), true, tone)
	_section("몸에 지니는 유물", ids.filter(func(id: String) -> bool: return Relics.ALL[id].get("slot", "") == "" and Relics.ALL[id].get("tier", 1) < 3), true, tone)
	_section("전설과 융합", ids.filter(func(id: String) -> bool: return Relics.ALL[id].get("tier", 1) >= 3), true, tone)
	_heading("조력과 공명", tone)
	_chips([["awaken", line]] + Links.RESONANCE.keys().filter(func(id: String) -> bool: return line in [Links.RESONANCE[id]["line"], Links.RESONANCE[id]["line2"]]).map(func(id: String) -> Array: return ["resonance", id]))


func _heading(text: String, tone: Color) -> void:
	var label := add_label(text, 16, tone.lightened(0.35), board)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	label.add_theme_font_override("font", Chart.serif())


func _section(title: String, ids: Array, wide: bool, tone: Color) -> void:
	if ids.is_empty():
		return
	_heading("%s  %d / %d" % [title, _found(ids), ids.size()], tone)
	var grid := HFlowContainer.new()
	grid.add_theme_constant_override("h_separation", 0 if wide else 1)
	grid.add_theme_constant_override("v_separation", 0)
	board.add_child(grid)
	for id: String in ids:
		var cell := RelicCell.make(id, save.data["hero"], wide)
		cell.unseen = not has(id)
		cell.focus_entered.connect(pick.bind(id))
		grid.add_child(cell)
		cells.append(cell)


func _fill_links() -> void:
	talk.nobody("정해진 두 모험가의 유물을 함께 가지면 공명이 발동합니다. 한 모험가의 유물을 모을수록 조력 단계가 오르고, 그러다 각성합니다. 끝까지 모으면 초월합니다.", "공명과 각성")
	ring = LinkRing.new(save)
	board.add_child(ring)
	_heading("각성  %d / %d" % [_lit("awaken"), Links.AWAKEN.size()], Chart.GOLD)
	_chips(Links.AWAKEN.keys().map(func(id: String) -> Array: return ["awaken", id]))
	_heading("공명  %d / %d" % [_lit("resonance"), Links.RESONANCE.size()], Chart.GOLD)
	_chips(Links.RESONANCE.keys().map(func(id: String) -> Array: return ["resonance", id]))


func _chips(items: Array) -> void:
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 4)
	board.add_child(grid)
	for item: Array in items:
		var chip := LinkChip.new(item[0], item[1], Album.lit(save, "%s:%s" % item) > 0)
		chip.focus_entered.connect(pick_link.bind(item[0], item[1]))
		grid.add_child(chip)


func _fill_foes() -> void:
	talk.nobody("쓰러뜨린 적은 싸우는 법이 함께 적힙니다.", "만난 적")
	for table: Array in [["보스", Album.BOSSES], ["적", Album.FOES]]:
		_heading("%s  %d / %d" % [table[0], table[1].keys().filter(func(id: String) -> bool: return Album.met(save, id) > 0).size(), table[1].size()], Chart.GOLD)
		var grid := GridContainer.new()
		grid.columns = 3
		grid.add_theme_constant_override("h_separation", 6)
		grid.add_theme_constant_override("v_separation", 4)
		board.add_child(grid)
		for id: String in table[1]:
			var button := Button.new()
			button.text = Foes.find(id)["name"] if Album.met(save, id) > 0 else "???"
			button.add_theme_font_size_override("font_size", 14)
			button.clip_text = true
			button.custom_minimum_size = Vector2(178, 32)
			for state: String in ["normal", "hover", "pressed"]:
				var style := ChartBox.line(Color(Chart.NIGHT, 0.7), Color(Chart.GOLD, 0.25))
				style.set_content_margin_all(5)
				button.add_theme_stylebox_override(state, style)
			button.focus_entered.connect(_pick_foe.bind(id, table[1][id]))
			grid.add_child(button)


func _pick_foe(id: String, words: String) -> void:
	sheet.clear()
	var count := Album.met(save, id)
	sheet.say(Foes.find(id)["name"] if count > 0 else "아직 쓰러뜨리지 못한 상대", 22, Chart.TITLE)
	if count > 0:
		sheet.say("%d번 쓰러뜨림" % count, 14, Chart.DIM)
		sheet.say(words, 17)


# --- 오른쪽: 고른 것 ---

func pick(id: String) -> void:
	picked = id
	talk.say(CodexLines.of_relic(id) if has(id) else [[Relics.LINES[Relics.ALL[id]["line"]].get("who", "")] + CodexLines.UNSEEN.get(Relics.LINES[Relics.ALL[id]["line"]].get("who", ""), [])])
	_show_relic()


func _set_grade(to: int) -> void:
	grade = to
	if picked == "":
		return
	var words := CodexLines.of_grade(Relics.LINES[Relics.ALL[picked]["line"]].get("who", ""), to)
	if not words.is_empty():
		talk.say([words])
	_show_relic()


func _show_relic() -> void:
	var data: Dictionary = Relics.ALL[picked]
	var mine := has(picked)
	var by_grade := mine and RelicSheet.graded(data)
	grades.visible = by_grade
	for button: Grade in grades.get_children():
		button.visible = button.rarity >= data.get("least", 0)
		button.open = button.rarity == maxi(grade, data.get("least", 0))
		(button.get_node("Tip") as GradeTip).about(data)
		button.queue_redraw()
	sheet.clear()
	_page_side.scroll_vertical = 0
	sheet.say(data["name"], 22, RelicCell.kind_color(data).lightened(0.35))
	sheet.say(RelicSheet.about(data), 13, Chart.DIM)
	if mine:
		sheet.tell(Mods.describe(data, {"rarity": maxi(grade, data.get("least", 0)) if by_grade else 0, "level": 1}), 16)
		if by_grade and grade == 3:
			sheet.say("신화 등급은 같은 칸의 영웅 유물을 바꿀 때만 나옵니다.", 13, Chart.DIM)
	else:
		sheet.say("한 번 고르면 효과가 적힙니다.", 15, Chart.DIM)
	sheet.head("얻는 방법")
	for words in RelicSheet.how(picked, save):
		sheet.say(words, 14, Chart.SOFT)
	var mates := {}
	var found := Links.of_relic(picked)
	if not found.is_empty():
		sheet.head("이 유물이 들어가는 공명")
	for key in found:
		sheet.link("resonance", key, save.data["hero"], [], Album.lit(save, "resonance:" + key) > 0, false)
		for group: Array in Links.RESONANCE[key]["needs"]:
			for one: String in group:
				if Relics.ALL[one]["line"] != data["line"]:
					mates[one] = true
	for group: Array in data.get("needs", []):
		for one: String in group:
			mates[one] = true
	if data["line"] != "far":
		var lines: Array = [data["line"]] + ([data["line2"]] if data.has("line2") else [])
		sheet.head("조력")
		sheet.say("\n".join(lines.map(func(line: String) -> String: return "%s의 유물 %s개마다 단계가 오릅니다." % [Relics.short(line), ", ".join(Links.ladder(line).map(func(step: Array) -> String: return str(step[0])))])), 14, Chart.SOFT)
	if mine:
		sheet.say("지금까지 %d번 골랐습니다." % int(save.data["album"]["relics"][picked]), 13, Chart.DIM)
	for cell in cells:
		cell.look(mates.has(cell.id), not mates.is_empty() and not mates.has(cell.id) and cell.id != picked)


func pick_link(source: String, id: String) -> void:
	picked = ""
	grades.visible = false
	var data := Links.find(source, id)
	var known := source == "awaken" or Album.lit(save, "resonance:" + id) > 0
	if source == "awaken":
		var who: String = Relics.LINES[id]["who"]
		talk.say([[who] + CodexLines.AWAKENED[id]] if Album.lit(save, "awaken:" + id) > 0 else [[who, "neutral", "유물 %d개를 모으면 %s의 힘이 몸을 두릅니다." % [Links.need_of(id), Texts.NAMES[who]]]], Album.lit(save, "awaken:" + id) > 0)
	else:
		talk.pair(Relics.LINES[data["line"]]["who"], Relics.LINES[data["line2"]]["who"], data["tie"])
	sheet.clear()
	_page_side.scroll_vertical = 0
	sheet.link(source, id, save.data["hero"], [], known, false)
	var times := Album.lit(save, "%s:%s" % [source, id])
	sheet.say("지금까지 %d번의 탐사에서 켰습니다." % times if times > 0 else "아직 켜 본 적이 없습니다.", 13, Chart.DIM)
	if ring != null:
		ring.chosen = "%s:%s" % [source, id]
		ring.queue_redraw()
	var mine: Array = []
	if source == "resonance":
		for group: Array in data["needs"]:
			mine.append_array(group)
	else:
		mine = ids_of(id)
	for cell in cells:
		cell.look(cell.id in mine, not cell.id in mine)


# --- 조작 ---

func _input(event: InputEvent) -> void:
	super._input(event)
	if walk(event):
		return
	var step := 0
	if event is InputEventJoypadButton and event.pressed:
		step = {JOY_BUTTON_LEFT_SHOULDER: -1, JOY_BUTTON_RIGHT_SHOULDER: 1}.get(event.button_index, 0)
	elif event.is_action_pressed(&"ui_page_down"):
		step = 1
	elif event.is_action_pressed(&"ui_page_up"):
		step = -1
	if step != 0 and not _pages.is_empty():
		get_viewport().set_input_as_handled()
		turn(_pages[posmod(_pages.find(page) + step, _pages.size())])
		focus_first()


## 이 화면의 숫자키는 단추 대신 책갈피를 고른다
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var number: int = event.physical_keycode - KEY_1
		if number >= 0 and number < 9:
			get_viewport().set_input_as_handled()
			turn(_pages[number + 1])
			focus_first()
			return
	super._unhandled_input(event)


# --- 부품 ---

## 왼쪽의 책갈피
class Tab extends Button:
	var key: String
	var words: String
	var count: String
	var open: bool = false

	func _init(name_of: String, text_of: String, count_of: String) -> void:
		key = name_of
		words = text_of
		count = count_of
		custom_minimum_size = Vector2(168, 37)
		tooltip_text = text_of
		var clear := StyleBoxEmpty.new()
		for state: String in ["normal", "hover", "pressed", "focus"]:
			add_theme_stylebox_override(state, clear)

	func _draw() -> void:
		var tone := Portraits.color(key) if Portraits.COLORS.has(key) else Chart.GOLD
		var bright := 0.42 if open else (0.24 if has_focus() or is_hovered() else 0.08)
		draw_polygon([Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y)], [Color(tone, bright), Color(tone, bright * 0.25), Color(tone, bright * 0.25), Color(tone, bright)])
		draw_rect(Rect2(0, 0, 4.0 if open else 2.0, size.y), tone)
		if has_focus():
			draw_rect(Rect2(Vector2.ZERO, size).grow(-1), Color(Chart.GOLD, 0.95), false, 1.5)
		var center := Vector2(26, size.y * 0.5)
		var face := Chart.art_of(Portraits.FOLDER % [key, "neutral"]) if Portraits.COLORS.has(key) else null
		if face != null:
			Chart.round_picture(self, face, center, 15.5, Portraits.crop(key))
			draw_arc(center, 16.0, 0.0, TAU, 32, tone, 1.4, true)
		else:
			Chart.star(self, center, 10.0, tone if key != "far" else Color(0.75, 0.6, 1.0))
		draw_string(Chart.strong(), Vector2(50, 24), words, HORIZONTAL_ALIGNMENT_LEFT, 80, 15, Color.WHITE if open or has_focus() else Chart.SOFT)
		draw_string(Chart.body(), Vector2(size.x - 46, 23), count, HORIZONTAL_ALIGNMENT_RIGHT, 40, 12, Chart.DIM)


## 등급 단추
class Grade extends Button:
	var rarity: int
	var open: bool = false

	func _init(at: int) -> void:
		rarity = at
		custom_minimum_size = Vector2(101, 28)
		var clear := StyleBoxEmpty.new()
		for state: String in ["normal", "hover", "pressed", "focus"]:
			add_theme_stylebox_override(state, clear)

	func _draw() -> void:
		var tone: Color = Offers.RARITY_COLORS[rarity]
		draw_rect(Rect2(Vector2.ZERO, size), Color(tone, 0.32 if open else (0.18 if is_hovered() or has_focus() else 0.07)))
		draw_rect(Rect2(0, size.y - 2, size.x, 2), Color(tone, 1.0 if open else 0.45))
		if has_focus():
			draw_rect(Rect2(Vector2.ZERO, size).grow(-1), Chart.GOLD, false, 1.5)
		draw_string(Chart.strong(), Vector2(0, 19), Offers.RARITY_NAMES[rarity], HORIZONTAL_ALIGNMENT_CENTER, size.x, 14, tone.lightened(0.4) if open else Chart.SOFT)


## 유물을 건넨 사람의 얼굴과 말
class Talk extends VBoxContainer:
	const TALL := 168.0

	func _init() -> void:
		custom_minimum_size = Vector2(RelicSheet.WIDTH + 14, TALL)
		add_theme_constant_override("separation", 0)

	func _clear() -> void:
		for child in get_children():
			remove_child(child)
			child.queue_free()

	## lines: [[누구, 표정, 말], …]. quoted가 아니면 말이 아니라 풀이다
	func say(lines: Array, quoted: bool = true) -> void:
		_clear()
		lines = lines.filter(func(item: Array) -> bool: return item.size() == 3 and item[0] != "")
		var tall := TALL / maxi(lines.size(), 1)
		for item: Array in lines:
			_row([[item[0], item[1]]], Texts.NAMES[item[0]], item[2], tall, quoted)

	func pair(one: String, two: String, words: String) -> void:
		_clear()
		_row([[one, "neutral"], [two, "neutral"]], "%s ✦ %s" % [Texts.NAMES[one], Texts.NAMES[two]], words, TALL, false, 116.0)

	func nobody(words: String, title: String) -> void:
		_clear()
		_row([], title, words, TALL, false)

	func _row(faces: Array, title: String, words: String, tall: float, quoted: bool, side: float = 0.0) -> void:
		var row := Backdrop.new(Portraits.color(faces[0][0]) if not faces.is_empty() else Chart.GOLD)
		row.custom_minimum_size.y = tall
		row.add_theme_constant_override("separation", 10 if side == 0.0 else 0)
		add_child(row)
		for item: Array in faces:
			var face := TextureRect.new()
			face.texture = Portraits.face(item[0], item[1])
			face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
			face.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			face.custom_minimum_size = Vector2.ONE * (side if side > 0.0 else tall)
			face.size_flags_vertical = Control.SIZE_SHRINK_END
			face.material = ShaderMaterial.new()
			(face.material as ShaderMaterial).shader = load("res://scripts/ui/face_fade.gdshader")
			row.add_child(face)
		if faces.is_empty():
			row.add_child(Control.new())
		var texts := VBoxContainer.new()
		texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		texts.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_child(texts)
		var small := tall < TALL
		for part: Array in [[title, 14 if small else 16, row.tone.lightened(0.4)], ["“%s”" % words if quoted else words, 14 if small else 16, RelicSheet.INK]]:
			var label := Label.new()
			label.text = Words.whole(Words.josa(part[0]))
			label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			label.add_theme_font_size_override("font_size", part[1])
			label.add_theme_color_override("font_color", part[2])
			texts.add_child(label)
		(texts.get_child(0) as Label).add_theme_font_override("font", Chart.serif())


## 얼굴 뒤의 빛과 별자리
class Backdrop extends HBoxContainer:
	var tone: Color

	func _init(color: Color) -> void:
		tone = color

	func _draw() -> void:
		draw_polygon([Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y)], [Color(tone, 0.26), Color(tone, 0.05), Color(tone, 0.02), Color(tone, 0.16)])
		draw_line(Vector2(0, size.y - 1), Vector2(size.x, size.y - 1), Color(tone, 0.5), 1.0)
		var points := Chart.constellation(tone.to_html(), Rect2(size.x * 0.42, 8, size.x * 0.55, size.y - 20))
		draw_polyline(points, Color(tone, 0.16), 1.0, true)
		for at in points:
			Chart.star(self, at, 5.0, Color(tone, 0.28))


## 모든 모험가를 별자리로 이은 고리. 켜 본 공명은 밝은 선, 아직인 것은 흐린 선
class LinkRing extends Control:
	const FAR := 112.0
	var save: Save
	var chosen: String = ""

	func _init(from: Save) -> void:
		save = from
		custom_minimum_size = Vector2(540, 290)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _spot(line: String) -> Vector2:
		return _seat(PEOPLE.find(Relics.LINES[line]["who"]))

	## 납작한 고리를 같은 길이로 나눈 자리. 각도로 나누면 양옆에서 이름이 옆 사람의 얼굴에 가린다
	func _seat(index: int) -> Vector2:
		const STEPS := 360
		var way := Vector2(1.75, 1.0) * FAR
		var total := 0.0
		var far := PackedFloat32Array([0.0])
		for i in STEPS:
			total += (Vector2.UP.rotated(TAU * i / STEPS) * way).distance_to(Vector2.UP.rotated(TAU * (i + 1) / STEPS) * way)
			far.append(total)
		var at := far.bsearch(total * index / PEOPLE.size())
		return Vector2(size.x * 0.5, 145) + Vector2.UP.rotated(TAU * at / STEPS) * way

	## 공명 상징을 놓을 곳: 두 사람의 한가운데. 다른 얼굴이나 이름과 겹치면 고리의 안쪽으로 물린다
	func emblem_spot(from: Vector2, to: Vector2) -> Vector2:
		var middle := (from + to) * 0.5
		for k in 13:
			var at := middle.lerp(Vector2(size.x * 0.5, 145), k / 12.0)
			var clear := true
			for i in PEOPLE.size():
				var face := _seat(i)
				if at.distance_to(face) < 53.0 or Rect2(face + Vector2(-32, 26), Vector2(64, 18)).grow(24).has_point(at):
					clear = false
			if clear:
				return at
		return Vector2(size.x * 0.5, 145)

	func _draw() -> void:
		var center := Vector2(size.x * 0.5, 145)
		for i in 60:
			draw_circle(center + Vector2.from_angle(TAU * i / 60.0) * Vector2(1.75, 1.0) * (FAR + 26.0), 0.9, Color(Chart.GOLD, 0.4))
		var last: Array = []
		for id: String in Links.RESONANCE:
			var data: Dictionary = Links.RESONANCE[id]
			var on := chosen == "resonance:" + id
			var lit := Album.lit(save, "resonance:" + id) > 0
			var tone := Links.color(data)
			var ends: Array = [_spot(data["line"]), _spot(data["line2"])]
			if on:
				last = [ends[0], ends[1], tone]
			draw_line(ends[0], ends[1], Color(tone, 0.75 if lit else 0.16), 2.0 if lit else 1.0, true)
		if not last.is_empty():
			draw_line(last[0], last[1], Color(last[2], 0.35), 9.0, true)
			draw_line(last[0], last[1], (last[2] as Color).lightened(0.4), 3.0, true)
			var middle := emblem_spot(last[0], last[1])
			draw_line(((last[0] as Vector2) + last[1]) * 0.5, middle, Color(last[2], 0.6), 2.0, true)
			var emblem := Links.art("resonance", chosen.get_slice(":", 1))
			if emblem == "":
				Chart.star(self, middle, 11.0, Color.WHITE)
			else:
				draw_circle(middle, 25.0, Color(Chart.NIGHT, 0.9))
				draw_texture_rect(Chart.art_of(emblem), Rect2(middle - Vector2.ONE * 25, Vector2.ONE * 50), false, Color.WHITE if Album.lit(save, chosen) > 0 else Color(0.35, 0.37, 0.5))
		for line: String in Links.AWAKEN:
			var who: String = Relics.LINES[line]["who"]
			var at := _spot(line)
			var tone := Portraits.color(who)
			var on := chosen == "awaken:" + line or (chosen.begins_with("resonance:") and line in [Links.RESONANCE[chosen.get_slice(":", 1)]["line"], Links.RESONANCE[chosen.get_slice(":", 1)]["line2"]])
			draw_circle(at, 26.0, Color(Chart.NIGHT, 0.95))
			var face := Chart.art_of(Portraits.FOLDER % [who, "happy" if on else "neutral"])
			if face != null:
				Chart.round_picture(self, face, at, 24.0, Portraits.crop(who), Color.WHITE if on or chosen == "" else Color(0.72, 0.72, 0.8))
			draw_arc(at, 25.0, 0.0, TAU, 48, tone, 3.0 if on else 1.6, true)
			if Album.lit(save, "awaken:" + line) > 0:
				for i in 8:
					Chart.star(self, at + Vector2.from_angle(TAU * i / 8.0) * 31.0, 4.0, tone.lightened(0.3))
			draw_string(Chart.strong(), at + Vector2(-40, 40), Texts.NAMES[who], HORIZONTAL_ALIGNMENT_CENTER, 80, 13, Color.WHITE if on else Chart.SOFT)


func termed() -> Array:
	return [sheet.told, sheet.get_global_rect()] if sheet != null and sheet.is_visible_in_tree() else []
