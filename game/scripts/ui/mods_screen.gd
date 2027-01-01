class_name ModsScreen
extends Screen
## 유물 현황(I): 이번 탐사에서 모은 것. 왼쪽은 판(기술 칸, 지닌 유물, 켜진 공명과 각성), 오른쪽은 고른 것의 설명.
## 함께하는 탐사에서는 위쪽에서 사람을 바꿔 가며 볼 수 있고, 그 사람이 유물을 얻으면 바로 바뀐다.
## 유물 현황은 '지금 무엇을 들고 있고 무엇이 켜졌는가'를 답한다. 모든 유물과 얻는 방법은 도감(탐사선)이 답한다

const GROUPS := {"pact": "브린의 계약", "relic": "유물", "upgrade": "개조 부품", "item": "생명 유지 장치", "vending": "자동 판매기에서 산 물건", "own": "이야기에서 얻은 힘", "keepsake": "소지품", "form": "장비 형태",
	"recorder": "항해 기록기", "contract": "위험 항로 계약"}
const BOARD := Vector2(724, 480)
const SORTS: Array = [["who", "사람끼리"], ["rarity", "등급끼리"], ["got", "얻은 차례"]]

## 마지막에 고른 정렬을 이번 실행 동안 기억한다
static var sort: String = "who"

var who: Seat
var board: Threads
var sheet: RelicSheet
var cells: Array[RelicCell] = []
var _scroll: ScrollContainer
var _page_side: ScrollContainer
var _note: Label
var _faces: Array[SeatTab] = []
## 고른 것: ["relic", id], ["resonance", id], ["slot", 칸] …
var _picked: Array = []
var _mark: int = 0
var _clock: float = 0.0


static func tone_of(entry: Dictionary) -> Color:
	var data: Dictionary = entry["data"]
	if data.has("line2") or data.get("tier", 1) >= 3:
		return RelicCell.kind_color(data)
	return Offers.RARITY_COLORS[clampi(entry["rarity"], 0, 3)]


func build() -> void:
	who = app.game.me if app.game.me != null else app.game.seat
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 14)
	box.add_child(head)
	add_label("유물 현황", 28, Chart.TITLE, head)
	_note = add_label("", 15, Chart.DIM, head)
	_note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_note.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	add_button("능력치 (C)", _open_stats, head)
	if app.run == null or not Rush.on(app.run.state):
		add_button("지도 (M)", _open_map, head)
	for button in buttons:
		button.add_theme_font_size_override("font_size", 16)
	var people: Array = app.game.seats.filter(func(one: Seat) -> bool: return not one.away and one.hero != null)
	if people.size() > 1:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		box.add_child(row)
		for one: Seat in people:
			var face := SeatTab.new(one, one == who)
			face.pressed.connect(look_at.bind(one))
			row.add_child(face)
			_faces.append(face)
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 16)
	box.add_child(body)
	_scroll = ScrollContainer.new()
	_scroll.custom_minimum_size = BOARD - Vector2(0, 60 if people.size() > 1 else 0)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.follow_focus = true
	body.add_child(_scroll)
	board = Threads.new()
	board.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	board.add_theme_constant_override("separation", 6)
	_scroll.add_child(board)
	_page_side = ScrollContainer.new()
	_page_side.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_page_side.custom_minimum_size.x = RelicSheet.WIDTH + 14
	body.add_child(_page_side)
	sheet = RelicSheet.new()
	_page_side.add_child(sheet)
	add_button("닫기 (I)", close).custom_minimum_size.x = 320
	buttons[-1].size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	refill()


func focus_first() -> void:
	if not cells.is_empty():
		cells[0].grab_focus()
	else:
		super.focus_first()


## 다른 사람의 유물을 본다
func look_at(one: Seat) -> void:
	who = one
	_picked = []
	for face in _faces:
		face.open = face.who == one
		face.queue_redraw()
	_scroll.scroll_vertical = 0
	refill()


## 지금 보는 사람의 유물이 바뀌었는지 알아보는 표
static func mark_of(one: Seat) -> int:
	var list: Array = []
	for entry in one.mods.entries:
		if GROUPS.has(entry["source"]) or entry["source"] in Links.SOURCES:
			list.append([entry["source"], entry["id"], entry["rarity"], entry["level"], entry["left"]])
	return hash(list)


func _process(delta: float) -> void:
	super._process(delta)
	_clock += delta
	if _clock < 0.2 or not is_instance_valid(app.game):
		return
	_clock = 0.0
	for face in _faces:
		face.queue_redraw()
	if who.hero != null and mark_of(who) != _mark:
		refill()


func _held() -> Array[Dictionary]:
	return who.mods.of_source("relic")


## 판을 다시 그린다. 고른 것과 굴린 자리는 그대로 둔다
func refill() -> void:
	# 설명의 기술 이름은 그 사람의 것이어야 한다
	var mine: String = Words.hero
	Words.hero = who.hero.id
	_mark = mark_of(who)
	var focused := get_viewport().gui_get_focus_owner() if is_inside_tree() else null
	var had := focused != null and board.is_ancestor_of(focused)
	var at := _scroll.scroll_vertical
	for child in board.get_children():
		board.remove_child(child)
		child.queue_free()
	cells.clear()
	board.links.clear()
	var held := _held()
	var ids: Array = held.map(func(e: Dictionary) -> String: return e["id"])
	var lit := who.mods.of_source("awaken") + who.mods.of_source("resonance")
	_note.text = "유물 %d개    켜진 공명 %d    각성 %d / %d" % [held.size(), who.mods.of_source("resonance").size(), who.mods.of_source("awaken").size(), Links.MOST_AWAKE]
	if who != app.game.me and who.name != "":
		_note.text = "%s 님    " % who.name + _note.text
	_heading("기술에 붙는 유물")
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 0)
	board.add_child(row)
	for slot: String in Relics.SLOTS:
		var found := held.filter(func(e: Dictionary) -> bool: return e["data"].get("slot", "") == slot)
		if found.is_empty():
			var cell := RelicCell.hollow(slot, who.hero.id)
			cell.key = Keys.say(Relics.SLOT_KEYS[slot])
			cell.focus_entered.connect(_pick.bind("slot", slot))
			row.add_child(cell)
			cells.append(cell)
		else:
			_cell(row, found[0], lit).key = Keys.say(Relics.SLOT_KEYS[slot])
	var lines := _gathered(ids)
	if not lines.is_empty():
		_heading("모험가의 조력")
		var ranks := GridContainer.new()
		ranks.columns = 2
		ranks.add_theme_constant_override("h_separation", 6)
		ranks.add_theme_constant_override("v_separation", 4)
		board.add_child(ranks)
		for line: String in lines:
			var chip := LinkChip.of_line(line, ids)
			chip.custom_minimum_size.x = 350
			chip.set_meta("pick", ["awaken", line])
			chip.focus_entered.connect(_pick.bind("awaken", line))
			ranks.add_child(chip)
	var tied := who.mods.of_source("resonance")
	if not tied.is_empty():
		_heading("공명")
		var chips := GridContainer.new()
		chips.columns = 2
		chips.add_theme_constant_override("h_separation", 6)
		chips.add_theme_constant_override("v_separation", 4)
		board.add_child(chips)
		for entry in tied:
			_chip(chips, entry["source"], entry["id"], true)
	var rest := held.filter(func(e: Dictionary) -> bool: return e["data"].get("slot", "") == "")
	if not rest.is_empty():
		_sort_row(rest.size())
		var grid := HFlowContainer.new()
		grid.add_theme_constant_override("h_separation", 0)
		grid.add_theme_constant_override("v_separation", 0)
		board.add_child(grid)
		for entry in _sorted(rest):
			_cell(grid, entry, lit)
	for source: String in GROUPS:
		var entries := who.mods.of_source(source)
		if source == "relic" or entries.is_empty():
			continue
		_heading(GROUPS[source])
		var list := GridContainer.new()
		list.columns = 3
		list.add_theme_constant_override("h_separation", 6)
		list.add_theme_constant_override("v_separation", 4)
		board.add_child(list)
		for entry in entries:
			list.add_child(_plain(entry))
	for entry in who.mods.of_source("resonance"):
		var ends: Array = entry["data"]["needs"].map(func(group: Array) -> Array: return cells.filter(func(c: RelicCell) -> bool: return c.id in group))
		if not ends[0].is_empty() and not ends[1].is_empty():
			board.links.append([ends[0][0], ends[1][0], Links.color(entry["data"]), entry["id"]])
	board.queue_redraw()
	hold_scroll(_scroll, at)
	_show()
	if had:
		_refocus()
	Words.hero = mine


## 유물을 하나라도 준 사람들. 많이 모은 사람부터
static func _gathered(ids: Array) -> Array:
	var lines := Links.AWAKEN.keys().filter(func(line: String) -> bool: return Links.count_of(ids, line) > 0)
	lines.sort_custom(func(a: String, b: String) -> bool:
		var one := Links.count_of(ids, a)
		var two := Links.count_of(ids, b)
		return one > two if one != two else a < b)
	return lines


func _heading(text: String) -> void:
	var label := add_label(text, 16, Chart.GOLD, board)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	label.add_theme_font_override("font", Chart.serif())


func _sort_row(count: int) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 5)
	board.add_child(row)
	var label := add_label("몸에 지닌 유물  %d" % count, 16, Chart.GOLD, row)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.add_theme_font_override("font", Chart.serif())
	for item: Array in SORTS:
		var button := Button.new()
		button.text = item[1]
		button.add_theme_font_size_override("font_size", 13)
		for state: String in ["normal", "hover", "pressed", "focus"]:
			var style := ChartBox.line(Color(Chart.GOLD, 0.28 if item[0] == sort else 0.03), Color(Chart.GOLD, 0.95 if state == "focus" else (0.7 if item[0] == sort else 0.2)))
			style.set_content_margin_all(3)
			style.content_margin_left = 10
			style.content_margin_right = 10
			button.add_theme_stylebox_override(state, style)
		button.set_meta("pick", ["sort", item[0]])
		button.pressed.connect(func() -> void:
			sort = item[0]
			refill())
		row.add_child(button)


func _sorted(list: Array) -> Array:
	if sort == "got":
		return list
	var order := Relics.LINES.keys()
	var out := list.duplicate()
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var one: Array = [order.find(a["data"]["line"]), -_weight(a)]
		var two: Array = [order.find(b["data"]["line"]), -_weight(b)]
		if sort == "rarity":
			one.reverse()
			two.reverse()
		return one < two if one != two else String(a["id"]) < String(b["id"]))
	return out


static func _weight(entry: Dictionary) -> int:
	return 4 if entry["data"].get("tier", 1) >= 3 else int(entry["rarity"])


func _cell(row: Container, entry: Dictionary, lit: Array) -> RelicCell:
	var cell := RelicCell.make(entry["id"], who.hero.id)
	cell.tone = tone_of(entry)
	cell.level = entry["level"]
	for one: Dictionary in lit:
		if one["source"] == "resonance" and one["data"]["needs"].any(func(group: Array) -> bool: return entry["id"] in group):
			cell.lights.append(Links.color(one["data"]))
	cell.focus_entered.connect(_pick.bind("relic", entry["id"]))
	row.add_child(cell)
	cells.append(cell)
	return cell


func _chip(row: Container, source: String, id: String, on: bool) -> LinkChip:
	var chip := LinkChip.new(source, id, on)
	chip.custom_minimum_size.x = 350
	chip.set_meta("pick", [source, id])
	chip.focus_entered.connect(_pick.bind(source, id))
	row.add_child(chip)
	return chip


func _plain(entry: Dictionary) -> Button:
	var button := Button.new()
	button.text = entry["data"]["name"]
	button.clip_text = true
	button.custom_minimum_size = Vector2(232, 32)
	button.add_theme_font_size_override("font_size", 14)
	for state: String in ["normal", "hover", "pressed"]:
		var style := ChartBox.line(Color(Chart.NIGHT, 0.7), Color(Chart.GOLD, 0.25))
		style.set_content_margin_all(5)
		button.add_theme_stylebox_override(state, style)
	button.set_meta("pick", [entry["source"], entry["id"]])
	button.focus_entered.connect(_pick.bind(entry["source"], entry["id"]))
	return button


## 다시 그린 뒤에도 보던 것에 초점을 둔다
func _refocus() -> void:
	var stack: Array = [board]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		var is_it: bool = node.has_meta("pick") and node.get_meta("pick") == _picked
		if node is RelicCell:
			is_it = _picked == (["relic", node.id] if node.empty == "" else ["slot", node.empty])
		if is_it:
			(node as Control).grab_focus()
			return
		stack.append_array(node.get_children())
	focus_first()


# --- 오른쪽: 고른 것 ---

func _pick(source: String, id: String) -> void:
	if _picked == [source, id]:
		return
	_picked = [source, id]
	var mine: String = Words.hero
	Words.hero = who.hero.id
	_show()
	Words.hero = mine


func _known(id: String) -> bool:
	return Album.lit(app.save, "resonance:" + id) > 0 or not who.mods.find("resonance", id).is_empty()


func _show() -> void:
	sheet.clear()
	_page_side.scroll_vertical = 0
	var mates := {}
	if _picked.is_empty() or (_picked[0] != "slot" and _picked[0] in GROUPS and who.mods.find(_picked[0], _picked[1]).is_empty()):
		_picked = []
		sheet.say("유물을 고르면 지금의 효과와 맞물린 공명을 볼 수 있습니다.", 15, Chart.DIM)
	else:
		match _picked[0]:
			"relic":
				mates = _show_relic(_picked[1])
			"resonance", "awaken":
				mates = _show_link(_picked[0], _picked[1])
			"slot":
				sheet.say("%s 칸" % Words.turned(Relics.SLOTS[_picked[1]]), 22, Chart.TITLE)
				sheet.say("비어 있습니다. %s에 붙는 유물을 고르면 채워집니다." % Relics.SLOT_KEYS[_picked[1]], 16)
			_:
				_show_other(_picked[0], _picked[1])
	for cell in cells:
		cell.look(mates.has(cell.id) and cell.id != "", not mates.is_empty() and not mates.has(cell.id) and _picked != ["relic", cell.id])
	board.chosen = _picked
	board.queue_redraw()


## 이번 탐사에서 이 유물이 해낸 일. 좋은지 아닌지 그 자리에서 알 수 있게 한다
func _worked(id: String) -> String:
	var run := app.game.host as RunDirector
	var at := app.game.seats.find(who)
	if run == null or at < 0 or at >= run.state.kits.size():
		return ""
	var out: PackedStringArray = []
	for item: Dictionary in Ledger.relics(run.state.kits[at]):
		if item["id"] != id:
			continue
		if item["dealt"] >= 1.0:
			out.append("피해 %s" % ResultScreen.comma(item["dealt"]))
		if item["mend"] >= 1.0:
			out.append("회복 %s" % ResultScreen.comma(item["mend"]))
		if item["uses"] > 0:
			out.append("발동 %d번" % item["uses"])
	return "이번 탐사에서 " + ", ".join(out) if not out.is_empty() else ""


func _show_relic(id: String) -> Dictionary:
	var entry := who.mods.find("relic", id)
	var data: Dictionary = entry["data"]
	var ids: Array = _held().map(func(e: Dictionary) -> String: return e["id"])
	sheet.say(data["name"], 22, tone_of(entry).lightened(0.35))
	sheet.say(RelicSheet.about(data), 13, Chart.DIM)
	var rank := "" if data.get("tier", 1) >= 3 else "%s 등급    " % Offers.RARITY_NAMES[entry["rarity"]]
	var graded := sheet.say(rank + "레벨 %d" % entry["level"] + ("    전투 %d번 남음" % entry["left"] if entry["left"] > 0 else ""), 15, tone_of(entry).lightened(0.2))
	graded.add_theme_font_override("font", Chart.strong())
	if rank != "":
		GradeTip.watch(graded, data, entry["rarity"])
	sheet.tell(Mods.describe(data, entry), 16)
	if Offers.replies(data):
		sheet.say(Offers.READY % roundi(Hero.REPLY_WAIT), 14, Chart.SOFT)
	var done := _worked(id)
	if done != "":
		sheet.say(done, 15, Color(0.62, 0.88, 1.0)).add_theme_font_override("font", Chart.strong())
	if data.get("levels", true):
		var next := entry.merged({"level": entry["level"] + 1}, true)
		if Mods.describe(data, next) != Mods.describe(data, entry):
			sheet.head("레벨이 하나 오르면")
			sheet.tell(Mods.describe(data, entry, next), 14, Chart.SOFT)
	var mates := {}
	var on: Array = []
	var off: Array = []
	for key in Links.of_relic(id):
		if who.mods.find("resonance", key).is_empty():
			off.append(key)
			continue
		on.append(key)
		for group: Array in Links.RESONANCE[key]["needs"]:
			for one: String in group:
				if one != id and one in ids and not id in group:
					mates[one] = true
	for part: Array in [["켜진 공명", on, true], ["짝을 찾으면 켜질 공명", off, false]]:
		if not part[1].is_empty():
			sheet.head(part[0])
			for key: String in part[1]:
				sheet.link("resonance", key, who.hero.id, ids, _known(key), part[2], who.mods)
	if data["line"] != "far":
		sheet.head("조력")
		for line: String in [data["line"]] + ([data["line2"]] if data.has("line2") else []):
			var next := Links.next_of(ids, line)
			var count := Links.count_of(ids, line)
			sheet.say("%s의 유물 %d개%s" % [Relics.short(line), count, "  다음 단계는 %d개" % next[0] if not next.is_empty() else ""], 14, Chart.SOFT)
	return mates


func _show_link(source: String, id: String) -> Dictionary:
	var ids: Array = _held().map(func(e: Dictionary) -> String: return e["id"])
	var on := not who.mods.find(source, id).is_empty()
	sheet.link(source, id, who.hero.id, ids, source != "resonance" or _known(id), on, who.mods)
	var mates := {}
	for one: String in ids:
		if source == "awaken" and Links.count_of([one], id) > 0:
			mates[one] = true
		elif source == "resonance" and id in Links.of_relic(one):
			mates[one] = true
	if source == "resonance":
		sheet.say(Links.RESONANCE[id]["tie"], 14, Chart.DIM)
	sheet.head("이것을 켠 유물" if on and source == "resonance" else "지금까지 모은 유물")
	for one: String in mates:
		sheet.say("· " + Relics.ALL[one]["name"], 14, Chart.SOFT)
	return mates


func _show_other(source: String, id: String) -> void:
	var entry := who.mods.find(source, id)
	sheet.say(entry["data"]["name"], 22, Chart.TITLE)
	sheet.say(GROUPS[source], 13, Chart.DIM)
	if source == "keepsake":
		sheet.add_child(KeepsakeIcon.make(id, 72.0))
	sheet.tell(Mods.describe(entry["data"], entry) if source != "pact" else Pacts.describe(id), 16)
	if entry["left"] > 0:
		sheet.say("전투 %d번 남음" % entry["left"], 14, Chart.SOFT)


# --- 조작 ---

func _open_stats() -> void:
	screens.open(StatScreen.new())


func _open_map() -> void:
	if app.run != null and Rush.on(app.run.state):
		return
	screens.open(MapScreen.new())


## 위아래 키는 단추의 포커스 이동이 먼저 가져가므로 그 전에 받는다
func _input(event: InputEvent) -> void:
	if Keys.hit(event, &"relic_list"):
		get_viewport().set_input_as_handled()
		close()
		return
	if Keys.hit(event, &"stats"):
		get_viewport().set_input_as_handled()
		_open_stats()
		return
	if Keys.hit(event, &"map"):
		get_viewport().set_input_as_handled()
		_open_map()
		return
	var step := 0
	if event is InputEventJoypadButton and event.pressed:
		step = {JOY_BUTTON_LEFT_SHOULDER: -1, JOY_BUTTON_RIGHT_SHOULDER: 1}.get(event.button_index, 0)
	elif event.is_action_pressed(&"ui_page_down"):
		step = 1
	elif event.is_action_pressed(&"ui_page_up"):
		step = -1
	if step != 0 and _faces.size() > 1:
		get_viewport().set_input_as_handled()
		_turn(posmod(_faces.map(func(f: SeatTab) -> Seat: return f.who).find(who) + step, _faces.size()))
		return
	walk(event)


func _turn(at: int) -> void:
	look_at(_faces[at].who)
	focus_first()


## 숫자키는 볼 사람을 고른다
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode >= KEY_1 and event.physical_keycode <= KEY_9:
		var at: int = event.physical_keycode - KEY_1
		get_viewport().set_input_as_handled()
		if at < _faces.size():
			_turn(at)
		return
	super._unhandled_input(event)


# --- 부품 ---

## 판. 켜진 공명은 두 유물 사이를 별자리처럼 잇는다
class Threads extends VBoxContainer:
	## [칸, 칸, 색, 공명의 이름]
	var links: Array = []
	var chosen: Array = []

	func _ready() -> void:
		sort_children.connect(queue_redraw)

	func _draw() -> void:
		for link: Array in links:
			if not is_instance_valid(link[0]) or not is_instance_valid(link[1]):
				continue
			var ends: Array = [link[0], link[1]].map(func(c: RelicCell) -> Vector2: return c.global_position - global_position + Vector2(c.size.x * 0.5, 33.0))
			var on: bool = chosen == ["resonance", link[3]] or chosen == ["relic", link[0].id] or chosen == ["relic", link[1].id]
			draw_line(ends[0], ends[1], Color(link[2], 0.28 if on else 0.1), 9.0, true)
			draw_line(ends[0], ends[1], Color((link[2] as Color).lightened(0.25), 0.95 if on else 0.4), 2.0, true)
			Chart.star(self, ((ends[0] as Vector2) + ends[1]) * 0.5, 8.0 if on else 5.0, Color((link[2] as Color).lightened(0.4), 1.0 if on else 0.6))


## 함께하는 사람 하나
class SeatTab extends Button:
	var who: Seat
	var open: bool

	func _init(one: Seat, is_open: bool) -> void:
		who = one
		open = is_open
		custom_minimum_size = Vector2(280, 52)
		var clear := StyleBoxEmpty.new()
		for state: String in ["normal", "hover", "pressed", "focus"]:
			add_theme_stylebox_override(state, clear)

	func _draw() -> void:
		var tone := Portraits.color(who.hero.id)
		var bright := 0.42 if open else (0.24 if has_focus() or is_hovered() else 0.08)
		draw_polygon([Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y)], [Color(tone, bright), Color(tone, bright * 0.25), Color(tone, bright * 0.25), Color(tone, bright)])
		draw_rect(Rect2(0, 0, 4.0 if open else 2.0, size.y), tone)
		if has_focus():
			draw_rect(Rect2(Vector2.ZERO, size).grow(-1), Color(Chart.GOLD, 0.95), false, 1.5)
		Chart.round_picture(self, Chart.art_of(Portraits.FOLDER % [who.hero.id, "sad" if who.hero.dead else "neutral"]), Vector2(34, 26), 21.0, Portraits.crop(who.hero.id))
		draw_arc(Vector2(34, 26), 21.5, 0.0, TAU, 40, tone, 1.6, true)
		var hero_name: String = Heroes.ALL[who.hero.id]["name"]
		draw_string(Chart.strong(), Vector2(64, 23), who.name if who.name != "" else hero_name, HORIZONTAL_ALIGNMENT_LEFT, 130, 15, Color.WHITE)
		draw_string(Chart.body(), Vector2(64, 42), "%s · 유물 %d" % [hero_name, who.mods.of_source("relic").size()], HORIZONTAL_ALIGNMENT_LEFT, 130, 13, tone.lightened(0.4))
		var at := Vector2(size.x - 16, 26)
		for source: String in ["resonance", "awaken", "zenith"]:
			for entry in who.mods.of_source(source):
				if at.x > 196:
					Chart.star(self, at, 5.5 if source == "resonance" else 9.0, Links.color(entry["data"]).lightened(0.25))
					at.x -= 15.0


func termed() -> Array:
	return [sheet.told, sheet.get_global_rect()] if sheet != null and sheet.is_visible_in_tree() else []
