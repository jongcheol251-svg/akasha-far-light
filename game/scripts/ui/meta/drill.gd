class_name DrillScreen
extends Screen
## 훈련장의 '훈련 준비': 모험가와 장비 형태, 유물, 개조 부품, 허수아비를 고른다. 고른 것은 창을 닫을 때 붙는다(App.apply_drill).
## 유물은 도감에서 찾은 것만 담을 수 있다. 개조 부품은 도감에 없으므로 그 모험가의 것을 모두 보여 준다

const Codex := preload("res://scripts/ui/meta/album.gd")
const PAGES: Array = [["hero", "모험가와 장비"], ["relic", "유물"], ["part", "개조 부품"], ["dummy", "허수아비"]]
const TALL := 500.0
const MOST_LEVEL := 10

## 마지막에 보던 장과 새로 담을 때의 등급, 레벨을 이번 실행 동안 기억한다
static var page: String = "hero"
static var line: String = "lisha"
static var grade: int = 0
static var level: int = 1

var drill: Drill
var picked: String = ""
var tabs: Dictionary = {}
var cells: Array[RelicCell] = []
var cards: Array[Card] = []
var sheet: RelicSheet = null
var _body: HBoxContainer
var _pages: HBoxContainer
var _left: VBoxContainer
var _middle: VBoxContainer
var _aside: VBoxContainer
var _scroll: ScrollContainer
var _page_side: ScrollContainer
var _tools: VBoxContainer
var _clear: Button

var save: Save:
	get:
		return app.save


func build() -> void:
	drill = app.drill
	on_close = app.apply_drill
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	box.add_child(top)
	add_label("훈련 준비 ", 28, Chart.TITLE, top)
	_pages = top
	for item: Array in PAGES:
		var button := add_button(item[1], turn.bind(item[0]), top)
		button.add_theme_font_size_override("font_size", 17)
		button.custom_minimum_size.x = 212
		button.set_meta("page", item[0])
	_body = HBoxContainer.new()
	_body.add_theme_constant_override("separation", 14)
	_body.custom_minimum_size = Vector2(1172, TALL)
	box.add_child(_body)
	var foot := HBoxContainer.new()
	foot.alignment = BoxContainer.ALIGNMENT_CENTER
	foot.add_theme_constant_override("separation", 14)
	box.add_child(foot)
	_clear = add_button("모두 빼기", _empty, foot)
	var start := add_button("훈련 시작", close, foot)
	for button: Button in [_clear, start]:
		button.custom_minimum_size.x = 300
	turn(page)


func focus_first() -> void:
	for button: Button in _pages.get_children().filter(func(n: Node) -> bool: return n is Button):
		if button.get_meta("page") == page:
			button.grab_focus()


func turn(to: String) -> void:
	page = to
	Words.hero = drill.hero
	for child in _body.get_children():
		_body.remove_child(child)
		child.queue_free()
	cells.clear()
	cards.clear()
	tabs.clear()
	sheet = null
	picked = ""
	match to:
		"hero":
			_build_hero()
		"relic":
			_build_relic()
		"part":
			_build_part()
		_:
			_build_dummy()
	_count()


## 위쪽의 장 이름에 고른 수를 적고, 지금 장을 밝힌다
func _count() -> void:
	var numbers := {"relic": drill.held().size(), "part": drill.worn().size()}
	for button: Node in _pages.get_children():
		if button is Button:
			var id: String = button.get_meta("page")
			button.text = PAGES.filter(func(item: Array) -> bool: return item[0] == id)[0][1] + (" %d" % numbers[id] if numbers.get(id, 0) > 0 else "")
			var on: bool = id == page
			for state: String in ["normal", "hover", "pressed", "focus"]:
				var style := ChartBox.line(Color(Chart.GOLD, 0.3 if on else 0.05), Color(Chart.GOLD, 1.0 if state == "focus" else (0.75 if on else 0.3)))
				style.set_content_margin_all(7)
				button.add_theme_stylebox_override(state, style)
	_clear.visible = page in ["relic", "part"]
	_clear.disabled = numbers.get(page, 0) == 0


func _empty() -> void:
	if page == "relic":
		drill.relics.clear()
	else:
		drill.parts.erase(drill.hero)
	turn(page)


func _column(gap: int, wide: float = 0.0) -> VBoxContainer:
	var out := VBoxContainer.new()
	out.add_theme_constant_override("separation", gap)
	out.custom_minimum_size.x = wide
	_body.add_child(out)
	return out


func _say(text: String, size_value: int, color: Color, parent: Container, wide: float) -> Label:
	var label := add_label(Words.whole(text), size_value, color, parent)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.x = wide
	return label


# --- 모험가와 장비 ---

func _build_hero() -> void:
	_left = _column(2)
	for id: String in Heroes.ALL:
		var tab := Codex.Tab.new(id, Heroes.ALL[id]["name"], "")
		tab.pressed.connect(choose.bind(id))
		_left.add_child(tab)
		tabs[id] = tab
	_middle = _column(8, 640)
	_aside = _column(6, 330)
	_show_hero()


func choose(id: String) -> void:
	if id == drill.hero:
		return
	drill.hero = id
	Words.hero = id
	if app.game != null:
		app.game.sfx.play("tick_" + id)
	_show_hero()
	_count()


func _show_hero() -> void:
	for id: String in tabs:
		(tabs[id] as Button).set("open", id == drill.hero)
		(tabs[id] as Button).queue_redraw()
	for column: VBoxContainer in [_middle, _aside]:
		for child in column.get_children():
			column.remove_child(child)
			child.queue_free()
	cards.clear()
	var data: Dictionary = Heroes.ALL[drill.hero]
	var tone := Portraits.color(drill.hero)
	add_label("장비 형태", 20, Chart.GOLD, _middle).horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	for form: String in data["forms"]:
		var card := Card.new(Heroes.FORMS[form]["name"], "", tone, Vector2(640, 88))
		card.id = form
		card.pressed.connect(_wear.bind(form))
		_middle.add_child(card)
		cards.append(card)
	_say("이미 연 형태를 고르면 탐사에도 그 장비로 나갑니다. 아직 열지 않은 형태는 훈련장에서만 1단계로 써 볼 수 있습니다.", 14, Chart.DIM, _middle, 640)
	_mark_forms()
	var face := TextureRect.new()
	face.texture = Portraits.face(drill.hero, Portraits.OWN.get(drill.hero, "neutral"))
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	face.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	face.custom_minimum_size = Vector2(330, 330)
	face.material = ShaderMaterial.new()
	(face.material as ShaderMaterial).shader = load("res://scripts/ui/face_fade.gdshader")
	_aside.add_child(face)
	add_label(data["title"], 16, tone.lightened(0.45), _aside)
	add_label(data["name"], 30, Color.WHITE, _aside)
	_say(data["line"], 14, Chart.SOFT, _aside, 330).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


func _wear(form: String) -> void:
	if drill.wear(save, form) and save.exists():
		save.write()
	_mark_forms()


func _mark_forms() -> void:
	var now := drill.form(save)
	for card in cards:
		var known := Drill.opened(save, card.id)
		var steps := maxi(MetaRules.form_level(save, card.id), maxi(int(Heroes.FORMS[card.id]["base"]), 1))
		card.words.text = Words.whole(Keys.say(Words.josa(Mods.describe(Heroes.FORMS[card.id], {"level": steps}))))
		card.mark("강화 %d/5" % MetaRules.form_rank(save, card.id) if known else "아직 열지 않음 · 여기서만 사용", card.id == now)


# --- 유물 ---

func _build_relic() -> void:
	_left = _column(0)
	for id: String in ["held"] + Codex.PEOPLE + ["far"]:
		var tab := Codex.Tab.new(id, {"held": "담은 유물", "far": "먼 빛"}.get(id, Texts.NAMES.get(id, "")), "")
		tab.pressed.connect(_open_line.bind(id))
		_left.add_child(tab)
		tabs[id] = tab
	_scroll = ScrollContainer.new()
	_scroll.custom_minimum_size = Vector2(556, TALL)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.follow_focus = true
	_body.add_child(_scroll)
	_middle = VBoxContainer.new()
	_middle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_middle.add_theme_constant_override("separation", 6)
	_scroll.add_child(_middle)
	_aside = _column(6)
	_tools = VBoxContainer.new()
	_tools.add_theme_constant_override("separation", 6)
	_aside.add_child(_tools)
	_page_side = ScrollContainer.new()
	_page_side.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_page_side.custom_minimum_size.x = RelicSheet.WIDTH + 14
	_page_side.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_aside.add_child(_page_side)
	sheet = RelicSheet.new()
	_page_side.add_child(sheet)
	_open_line(line)


func _open_line(to: String) -> void:
	line = to
	picked = ""
	_scroll.scroll_vertical = 0
	for id: String in tabs:
		(tabs[id] as Button).set("open", id == to)
	_fill_line()
	_show_relic()


func _line_of(id: String) -> String:
	return id if id == "far" else Companions.line_of(id)


func _fill_line() -> void:
	for child in _middle.get_children():
		_middle.remove_child(child)
		child.queue_free()
	cells.clear()
	if line == "held":
		var held := drill.held()
		_section("담은 유물", held, Chart.GOLD)
		if held.is_empty():
			_say("아직 담은 유물이 없습니다. 왼쪽에서 사람을 고르고 유물을 누르면 담깁니다.", 16, Chart.DIM, _middle, 540)
		var lit := Links.active(held)
		if not lit.is_empty():
			_heading("켜진 공명과 각성  %d" % lit.size(), Chart.GOLD)
			var grid := GridContainer.new()
			grid.columns = 2
			grid.add_theme_constant_override("h_separation", 6)
			grid.add_theme_constant_override("v_separation", 4)
			_middle.add_child(grid)
			for item: Array in lit:
				var chip := LinkChip.new(item[0], item[1], true)
				chip.focus_entered.connect(_show_link.bind(item[0], item[1]))
				grid.add_child(chip)
	else:
		var ids: Array = Codex.ids_of(_line_of(line))
		var tone: Color = Relics.LINES[_line_of(line)]["color"]
		_section("기술에 붙는 유물", ids.filter(func(id: String) -> bool: return Relics.ALL[id].get("slot", "") != ""), tone)
		_section("몸에 지니는 유물" if line != "far" else "저주와 축복", ids.filter(func(id: String) -> bool: return Relics.ALL[id].get("slot", "") == "" and Relics.ALL[id].get("tier", 1) < 3), tone)
		_section("전설과 융합", ids.filter(func(id: String) -> bool: return Relics.ALL[id].get("tier", 1) >= 3), tone)
	_mark()


func _heading(text: String, tone: Color) -> void:
	var label := add_label(text, 16, tone.lightened(0.35), _middle)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT


func _section(title: String, ids: Array, tone: Color) -> void:
	if ids.is_empty():
		return
	_heading("%s  %d / %d" % [title, ids.filter(func(id: String) -> bool: return Drill.found(save, id)).size(), ids.size()] if line != "held" else "%s  %d" % [title, ids.size()], tone)
	var grid := HFlowContainer.new()
	grid.add_theme_constant_override("h_separation", 0)
	grid.add_theme_constant_override("v_separation", 0)
	_middle.add_child(grid)
	for id: String in ids:
		var cell := RelicCell.make(id, drill.hero)
		cell.unseen = not Drill.found(save, id)
		cell.focus_entered.connect(_point.bind(id))
		cell.pressed.connect(_press.bind(id))
		grid.add_child(cell)
		cells.append(cell)


## 담은 것에 표시를 하고, 왼쪽 장마다 담은 수를 적는다
func _mark() -> void:
	var held := drill.held()
	for cell in cells:
		cell.taken = cell.id in held
		cell.level = int(drill.relics[cell.id]["level"]) if cell.taken else 1
		cell.faded = not cell.unseen and not drill.fits(cell.id)
		if cell.taken and RelicSheet.graded(cell.data):
			cell.tone = Offers.RARITY_COLORS[drill.relics[cell.id]["rarity"]]
		else:
			cell.tone = RelicCell.kind_color(cell.data)
		cell.queue_redraw()
	for id: String in tabs:
		var mine: int = held.size() if id == "held" else Codex.ids_of(_line_of(id)).filter(func(one: String) -> bool: return one in held).size()
		(tabs[id] as Button).set("count", "%d" % mine if mine > 0 else "")
		(tabs[id] as Button).queue_redraw()
	_count()


func can_take(id: String) -> bool:
	return Drill.found(save, id) and drill.fits(id)


func _point(id: String) -> void:
	picked = id
	_show_relic()


func _press(id: String) -> void:
	picked = id
	if can_take(id):
		drill.toggle(id, grade if RelicSheet.graded(Relics.ALL[id]) else 0, level if Relics.ALL[id].get("levels", true) else 1)
		_mark()
	_show_relic()


## 담은 유물이면 그것을 바꾸고, 다음에 담을 유물에도 쓴다
func _tune(what: String, to: int) -> void:
	if what == "rarity":
		grade = to
	else:
		level = clampi(to, 1, MOST_LEVEL)
		to = level
	if drill.relics.has(picked):
		drill.relics[picked][what] = to
		_mark()
	_show_relic()


func _show_relic() -> void:
	# 등급과 레벨의 단추를 누른 채로 다시 그려도 고른 자리를 지킨다
	var at := -1
	var owner_of := get_viewport().gui_get_focus_owner() if is_inside_tree() else null
	if owner_of != null and owner_of.has_meta("tool"):
		at = owner_of.get_meta("tool")
	for child in _tools.get_children():
		_tools.remove_child(child)
		child.queue_free()
	sheet.clear()
	if picked == "":
		sheet.say("유물을 누르면 담기고, 한 번 더 누르면 빠집니다.", 17, Chart.SOFT)
		sheet.say("도감에서 찾은 유물만 담을 수 있습니다. 같은 기술에 붙는 유물도 여러 개 담을 수 있습니다.", 15, Chart.DIM)
		return
	var data: Dictionary = Relics.ALL[picked]
	var mine: bool = drill.relics.has(picked) and drill.fits(picked)
	var known := Drill.found(save, picked)
	var by_grade := known and RelicSheet.graded(data)
	var by_level: bool = known and data.get("levels", true)
	var now := {"rarity": maxi(drill.relics[picked]["rarity"] if mine else (grade if by_grade else 0), data.get("least", 0)), "level": drill.relics[picked]["level"] if mine else (level if by_level else 1), "data": data}
	var made: Array[Button] = []
	if by_grade:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 4)
		_tools.add_child(row)
		for i in range(data.get("least", 0), 4):
			var button := Codex.Grade.new(i)
			button.open = i == now["rarity"]
			GradeTip.watch(button, data, i)
			button.pressed.connect(_tune.bind("rarity", i))
			row.add_child(button)
			made.append(button)
	if by_level:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		_tools.add_child(row)
		for item: Array in [["−", -1], ["+", 1]]:
			var button := Button.new()
			button.text = item[0]
			button.custom_minimum_size = Vector2(64, 30)
			for state: String in ["normal", "hover", "pressed", "focus", "disabled"]:
				var style := ChartBox.line(Color(Chart.GOLD, 0.18 if state == "hover" else 0.05), Color(Chart.GOLD, 1.0 if state == "focus" else 0.4))
				style.set_content_margin_all(2)
				button.add_theme_stylebox_override(state, style)
			button.disabled = int(now["level"]) + int(item[1]) < 1 or int(now["level"]) + int(item[1]) > MOST_LEVEL
			button.pressed.connect(_tune.bind("level", int(now["level"]) + int(item[1])))
			made.append(button)
			if item[1] == 1:
				add_label("레벨 %d" % now["level"], 16, Chart.TITLE, row).custom_minimum_size.x = 90
			row.add_child(button)
	for i in made.size():
		made[i].set_meta("tool", i)
	if at >= 0 and at < made.size():
		if made[at].disabled:
			at = at + 1 if at + 1 < made.size() and not made[at + 1].disabled else at - 1
		made[at].grab_focus()
	sheet.say(data["name"] + ("  담음" if mine else ""), 22, RelicCell.kind_color(data).lightened(0.35))
	sheet.say(RelicSheet.about(data), 13, Chart.DIM)
	if not known:
		sheet.say("아직 도감에서 찾지 못한 유물입니다. 탐사에서 한 번 고르면 여기서도 쓸 수 있습니다.", 15, Color(1.0, 0.75, 0.45))
		return
	if not drill.fits(picked):
		sheet.say(Words.josa("%s은(는) 쓸 수 없는 유물입니다. %s의 탐사에서만 나옵니다." % [Heroes.ALL[drill.hero]["name"], ", ".join((data["heroes"] as Array).map(func(who: String) -> String: return Texts.NAMES[who]))]), 15, Color(1.0, 0.75, 0.45))
	sheet.tell(Mods.describe(data, now), 16)
	for words in _notes(data):
		sheet.say(words, 14, Color(1.0, 0.85, 0.55))
	var held := drill.held()
	var found := Links.of_relic(picked)
	if not found.is_empty():
		sheet.head("이 유물이 들어가는 공명")
	for key in found:
		var on: bool = Links.RESONANCE[key]["needs"].all(func(group: Array) -> bool: return group.any(func(one: String) -> bool: return one in held))
		sheet.link("resonance", key, drill.hero, held, on or Album.lit(save, "resonance:" + key) > 0, on)


## 탐사와 다른 점
func _notes(data: Dictionary) -> PackedStringArray:
	var out: PackedStringArray = []
	var slot: String = data.get("slot", "")
	if slot != "" and drill.held().any(func(id: String) -> bool: return id != picked and Relics.ALL[id].get("slot", "") == slot):
		out.append("같은 기술에 붙는 유물을 이미 담았습니다. 탐사에서는 하나만 지닐 수 있습니다.")
	var events: Array = data.get("on", []).map(func(on: Dictionary) -> String: return on["event"])
	if "room_end" in events:
		out.append("전투를 마칠 때 듣는 효과는 훈련장에서 볼 수 없습니다.")
	if "kill" in events and not drill.falls:
		out.append("적을 쓰러뜨릴 때 듣는 효과를 보려면 '허수아비' 장에서 쓰러지는 허수아비를 켜세요.")
	return out


func _show_link(source: String, id: String) -> void:
	picked = ""
	for child in _tools.get_children():
		_tools.remove_child(child)
		child.queue_free()
	sheet.clear()
	sheet.link(source, id, drill.hero, drill.held(), true, true)


# --- 개조 부품 ---

func _build_part() -> void:
	var column := _column(8, 1172)
	_say("%s의 개조 부품입니다. 원하는 만큼 고를 수 있습니다. 함께 쓸 수 없는 부품을 고르면 먼저 고른 쪽이 빠집니다." % Heroes.ALL[drill.hero]["name"], 15, Chart.DIM, column, 1172)
	_scroll = ScrollContainer.new()
	_scroll.custom_minimum_size = Vector2(1172, TALL - 40)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.follow_focus = true
	column.add_child(_scroll)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 8)
	_scroll.add_child(grid)
	for id: String in Drill.parts_of(drill.hero):
		var data: Dictionary = Upgrades.ALL[id]
		var card := Card.new(data["name"], Mods.describe(data, {"level": 1}), Portraits.color(drill.hero), Vector2(574, 88))
		card.id = id
		card.pressed.connect(_put_part.bind(id))
		grid.add_child(card)
		cards.append(card)
	_mark_parts()


func _put_part(id: String) -> void:
	drill.toggle_part(id)
	_mark_parts()
	_count()


func _mark_parts() -> void:
	for card in cards:
		var on: bool = card.id in drill.worn()
		card.mark("동료가 있어야 듣습니다" if Upgrades.ALL[card.id].get("party", false) else ("담음" if on else ""), on)


# --- 허수아비 ---

func _build_dummy() -> void:
	var column := _column(12, 1172)
	for item: Array in [["strikes", "허수아비가 공격함", "가장 가까운 허수아비가 가까우면 나무칼을 휘두르고, 멀면 탄환을 쏩니다. 모두 막을 수 있는 공격이라 막기와 저스트 가드, 대쉬를 연습할 수 있습니다. 훈련장의 '허수아비의 공격' 장치 앞에서 F를 눌러도 바뀝니다."],
			["falls", "허수아비가 쓰러짐", "허수아비의 체력이 보통 적만큼 줄고, 쓰러지면 잠시 뒤에 다시 일어섭니다. 적을 쓰러뜨릴 때 듣는 유물을 시험할 때 켜세요. 꺼 두면 쓰러지지 않고 계속 버팁니다."],
			["mend", "내 체력이 저절로 참", "3초 동안 다치지 않으면 체력이 모두 찹니다. 체력이 낮을 때 듣는 유물을 시험할 때 끄세요. 꺼 두어도 체력이 다하면 곧바로 모두 채워집니다."]]:
		var card := Card.new(item[1], item[2], Chart.GOLD, Vector2(1172, 104))
		card.id = item[0]
		card.pressed.connect(_flip.bind(item[0]))
		column.add_child(card)
		cards.append(card)
	_mark_options()


func _flip(what: String) -> void:
	drill.set(what, not drill.get(what))
	_mark_options()


func _mark_options() -> void:
	for card in cards:
		card.mark("켬" if drill.get(card.id) else "끔", drill.get(card.id))


# --- 조작 ---

func termed() -> Array:
	return [sheet.told, sheet.get_global_rect()] if sheet != null and sheet.is_visible_in_tree() else []


func _input(event: InputEvent) -> void:
	super._input(event)
	if Keys.hit(event, &"relic_list"):
		get_viewport().set_input_as_handled()
		close()
		return
	if walk(event):
		return
	var step := 0
	if event is InputEventJoypadButton and event.pressed:
		step = {JOY_BUTTON_LEFT_SHOULDER: -1, JOY_BUTTON_RIGHT_SHOULDER: 1}.get(event.button_index, 0)
	elif event.is_action_pressed(&"ui_page_down"):
		step = 1
	elif event.is_action_pressed(&"ui_page_up"):
		step = -1
	if step != 0:
		get_viewport().set_input_as_handled()
		var ids := PAGES.map(func(item: Array) -> String: return item[0])
		turn(ids[posmod(ids.find(page) + step, ids.size())])
		focus_first()


## 켜고 끄는 넓은 단추: 이름, 오른쪽의 상태, 설명
class Card extends Button:
	var id: String
	var tone: Color
	var words: Label
	var _state: Label
	var _name: Label
	var _on: bool = false

	func _init(title: String, about: String, color: Color, area: Vector2) -> void:
		tone = color
		custom_minimum_size = area
		var clear := StyleBoxEmpty.new()
		for state: String in ["normal", "hover", "pressed", "focus"]:
			add_theme_stylebox_override(state, clear)
		var pad := MarginContainer.new()
		pad.set_anchors_preset(Control.PRESET_FULL_RECT)
		pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
		for side: String in ["left", "right"]:
			pad.add_theme_constant_override("margin_" + side, 18)
		pad.add_theme_constant_override("margin_top", 7)
		add_child(pad)
		var column := VBoxContainer.new()
		column.mouse_filter = Control.MOUSE_FILTER_IGNORE
		column.add_theme_constant_override("separation", 2)
		pad.add_child(column)
		var top := HBoxContainer.new()
		top.mouse_filter = Control.MOUSE_FILTER_IGNORE
		column.add_child(top)
		_name = _label(title, 18, Color.WHITE, top)
		_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_state = _label("", 15, Chart.DIM, top)
		words = _label(Words.whole(Keys.say(Words.josa(about))), 14, Chart.SOFT, column)
		words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	func _label(text_of: String, letters: int, color: Color, parent: Container) -> Label:
		var out := Label.new()
		out.text = text_of
		out.mouse_filter = Control.MOUSE_FILTER_IGNORE
		out.add_theme_font_size_override("font_size", letters)
		out.add_theme_color_override("font_color", color)
		parent.add_child(out)
		return out

	func mark(state: String, on: bool) -> void:
		_on = on
		_state.text = state
		_state.add_theme_color_override("font_color", tone.lightened(0.45) if on else Chart.DIM)
		_name.add_theme_color_override("font_color", Chart.TITLE if on else Color.WHITE)
		queue_redraw()

	func _draw() -> void:
		var fill := 0.34 if _on else (0.16 if is_hovered() or has_focus() else 0.06)
		draw_polygon([Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y)], [Color(tone, fill), Color(tone, fill * 0.35), Color(tone, fill * 0.35), Color(tone, fill)])
		draw_rect(Rect2(0, 0, 5.0 if _on else 2.0, size.y), tone)
		draw_rect(Rect2(Vector2.ZERO, size).grow(-1), Color(Chart.GOLD, 1.0) if has_focus() else Color(tone, 0.75 if _on else 0.25), false, 1.6 if has_focus() or _on else 1.0)
