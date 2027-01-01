class_name BonusBoard
extends MetaScreen
## 탐사단 현황판. 위에는 모두의 얼굴과 호감도, 가운데에는 고른 사람의 지원과 다음에 열리는 것, 아래에는 지금 출발하면 듣는 수치를 갈래마다 모은다.
## 조력자는 여기서도 고정한다. 나머지를 고치는 곳은 저마다의 시설이다

const WIDE := 1168.0
const PIPS := Companions.MAX_LEVEL
## 수치의 갈래 [이름, 그림, 들어가는 수치]. 적힌 곳이 없는 수치는 처음 갈래(공격)에 든다
const GROUPS: Array = [
	["공격", "mark_power", []],
	["생존", "mark_heart", ["max_hp", "max_over", "damage_taken", "dodge", "heal", "hurt_invuln", "revive_ratio", "room_heal", "fountain_heal", "guard_convert", "guard_cooldown", "guard_haste", "start_revives", "onyx_heal", "pebbles_guard", "sweet_heal"]],
	["움직임과 기술", "mark_speed", ["move_speed", "guard_move_speed", "dash_count", "dash_cooldown", "dash_distance", "throw_cooldown", "e_cooldown", "q_haste", "e_haste", "dash_haste", "call_start", "call_gain"]],
	["탐사", "mark_coin", ["rare_chance", "epic_chance", "legend_chance", "gold_chance", "credit_gain", "shard_gain", "part_gain", "price", "region_interest", "vending_time", "start_credits", "start_dice", "start_pick_dice", "chest_reward"]],
	["위험 항로", "mark_foe", ["enemy_hp", "enemy_damage", "enemy_speed", "enemy_pace", "enemy_count", "boss_hp", "time_limit", "choice_less", "rage_early", "escort", "breath_less", "gift_less"]],
]

var chosen: String = ""
var tiles: Dictionary = {}
var pin_button: Button
var _about: VBoxContainer
var _next: VBoxContainer
var _note: Label
## 방금 고정한 사람의 대답을 보여 준다
var _answer: String = ""


func title_text() -> String:
	return "탐사단 현황판"


func who() -> String:
	return app.link.hero() if app.link != null and app.link.together() else String(save.data["hero"])


func build() -> void:
	var state := preview()
	var pinned := app.helper_pinned()
	if chosen == "":
		chosen = pinned if pinned != "" else ("lisha" if who() not in Companions.AIDS else who())
	box.add_theme_constant_override("separation", 10)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 20)
	box.add_child(head)
	add_label(title_text(), 28, Chart.TITLE, head)
	var note := add_label("모험가 %s    위험도 %d" % [Heroes.ALL[who()]["name"], state.heat], 16, Chart.SOFT, head)
	note.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	var row_of := HBoxContainer.new()
	row_of.custom_minimum_size.x = WIDE
	row_of.add_theme_constant_override("separation", 6)
	box.add_child(row_of)
	for id: String in Companions.AIDS:
		tiles[id] = Face.new(self, id)
		row_of.add_child(tiles[id])
		buttons.append(tiles[id])
	_detail()
	scroll = ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(WIDE, 272)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	list = VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 8)
	scroll.add_child(list)
	_numbers(state)
	_sources()
	add_button("닫기", close, head)
	_show()


func focus_first() -> void:
	tiles[chosen].grab_focus()


## 지금 출발하면 되는 탐사. 예약한 물건이나 커피를 써 버리지 않도록 저장을 베껴서 만든다
func preview() -> RunState:
	var copy := Save.new("")
	copy.data = save.data.duplicate(true)
	var together := app.link != null and app.link.together()
	var state := Loadout.new_run(copy, 1, who() if together else "", app.link.party.contracts if together else null, app.helper_pinned())
	MetaRules.attach_ship_mods(copy, state)
	return state


# --- 고른 사람 ---

func _detail() -> void:
	var plate := PanelContainer.new()
	var style := ChartBox.plate(Color(Chart.GOLD, 0.5), 10, false)
	style.content_margin_left = 18
	style.content_margin_right = 14
	plate.add_theme_stylebox_override("panel", style)
	plate.custom_minimum_size.y = 112
	box.add_child(plate)
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 22)
	plate.add_child(line)
	_about = _column(line, 440)
	_next = _column(line, 340)
	_next.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var act := _column(line, 268)
	pin_button = add_button("", _pin, act)
	pin_button.add_theme_font_size_override("font_size", 16)
	for state: String in ["normal", "hover", "pressed", "focus", "disabled"]:
		var skin := (pin_button.get_theme_stylebox(state) as ChartBox).duplicate() as ChartBox
		skin.content_margin_left = 28
		skin.content_margin_right = 14
		pin_button.add_theme_stylebox_override(state, skin)
	_note = _words("", 14, Chart.DIM, act)


func _column(parent: Container, wide: float) -> VBoxContainer:
	var out := VBoxContainer.new()
	out.custom_minimum_size.x = wide
	out.alignment = BoxContainer.ALIGNMENT_CENTER
	out.add_theme_constant_override("separation", 4)
	parent.add_child(out)
	return out


func _words(text: String, letters: int, color: Color, parent: Container) -> Label:
	var out := add_label(Words.whole(text), letters, color, parent)
	out.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	out.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	out.custom_minimum_size.x = 100.0
	out.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return out


func pick(id: String) -> void:
	if id == chosen:
		return
	chosen = id
	_answer = ""
	_show()


func _show() -> void:
	for id: String in tiles:
		tiles[id].queue_redraw()
	for column: VBoxContainer in [_about, _next]:
		for child in column.get_children():
			column.remove_child(child)
			child.queue_free()
	var level := Companions.level(save, chosen)
	var tone := Portraits.color(chosen).lightened(0.35)
	_words("%s   호감도 %d%s" % [Texts.NAMES[chosen], level, " (최대)" if level >= PIPS else ""], 22, tone, _about)
	if _answer != "":
		_words("“%s”" % _answer, 16, Chart.TEXT, _about)
	elif level >= 2:
		_words("영구 지원 '%s'\n%s" % [Companions.AIDS[chosen]["name"], Companions.aid_text(chosen, level)], 16, Chart.TEXT, _about)
	else:
		_words("호감도 2부터 영구 지원 '%s' 효과를 받습니다." % Companions.AIDS[chosen]["name"], 16, Chart.SOFT, _about)
	if chosen in Companions.WHO:
		_words(Companions.PERKS[chosen][Companions.perk(save, chosen)], 14, Chart.SOFT, _about)
	if level < PIPS:
		var from: int = Companions.STEPS[level - 1] if level > 0 else 0
		var have := Companions.points(save, chosen)
		_words("다음 호감도까지 %d점 남았습니다" % (Companions.STEPS[level] - have), 16, Chart.SOFT, _next)
		_next.add_child(Meter.new(float(have - from) / float(Companions.STEPS[level] - from), Portraits.color(chosen)))
		_words("호감도 %d   %s" % [level + 1, Companions.opened(chosen, level + 1)], 14, Chart.DIM, _next)
	else:
		_words("호감도가 가득 찼습니다.", 16, Chart.SOFT, _next)
	_pin_state(level)


## 조력자 고정: 탐사선의 대화창(talk.gd)과 같은 규칙이다
func _pin_state(level: int) -> void:
	var now := Companions.pinned(save)
	pin_button.disabled = not Companions.can_pin(save, chosen)
	pin_button.text = "조력자 고정 풀기" if now == chosen else "조력자로 고정하기"
	var text := "다음 탐사에 반드시 나오고, 유물도 더 자주 보입니다." if now == chosen else ("지금은 %s을(를) 고정했습니다." % Texts.NAMES[now] if now != "" else "고정하면 다음 탐사에 반드시 나오고, 유물도 더 자주 보입니다.")
	if chosen != "lisha" and not Companions.joined(save, chosen):
		text = "모험단에 합류한 뒤에 고정할 수 있습니다."
	elif level < Companions.PIN_LEVEL:
		text = "호감도 %d부터 고정할 수 있습니다." % Companions.PIN_LEVEL
	elif app.link != null and app.link.together() and not app.link.hosting:
		text = "함께할 때는 방장이 고정한 조력자와 갑니다."
	_note.text = Words.whole(Words.josa(text))


func _pin() -> void:
	if not Companions.pin(save, chosen):
		return
	save.write()
	_answer = String(Texts.PINNED[chosen]).replace("(임시) ", "") if Companions.pinned(save) == chosen else ""
	_show()


# --- 수치 ---

static func group_of(title: String) -> int:
	for i in GROUPS.size():
		if title in GROUPS[i][2]:
			return i
	return 0


func _numbers(state: RunState) -> void:
	heading("지금 출발하면 듣는 효과")
	var found: Array = GROUPS.map(func(_g: Array) -> Array: return [])
	for title: String in StatScreen.NAMES:
		var sum := state.mods.sum_of(title)
		var text := StatScreen.written(title, sum)
		if text != "":
			found[group_of(title)].append([title, text, StatScreen._tone(title, sum), sum["from"]])
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 10)
	list.add_child(line)
	for i in GROUPS.size():
		# 계약을 맺지 않았으면 '위험 항로'는 없다
		if i == GROUPS.size() - 1 and found[i].is_empty():
			continue
		var column := _card(line, Color(Chart.GOLD, 0.4))
		column.add_child(Header.new(GROUPS[i][0], GROUPS[i][1]))
		for item: Array in found[i]:
			_number(column, item)
		if found[i].is_empty():
			_words("아직 없습니다.", 14, Chart.DIM, column)


## 한 수치: 이름과 큰 숫자, 그 아래에 어디에서 얻었는가
func _number(parent: Container, item: Array) -> void:
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 6)
	parent.add_child(line)
	var texts := VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.add_theme_constant_override("separation", 0)
	line.add_child(texts)
	_words(Mods.fill(StatScreen.NAMES[item[0]][0]), 15, Chart.TEXT, texts)
	_words(", ".join(StatScreen.unique(item[3])), 13, Chart.DIM, texts)
	var big := add_label(item[1], 20, item[2], line)
	big.add_theme_font_override("font", Chart.strong())


func _card(parent: Container, edge: Color) -> VBoxContainer:
	var plate := PanelContainer.new()
	var style := ChartBox.plate(edge, 12, false)
	style.top = Color(Chart.DUSK, 0.55)
	style.bottom = Color(Chart.NIGHT, 0.55)
	plate.add_theme_stylebox_override("panel", style)
	plate.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# 글의 길이와 상관없이 칸의 너비가 같다
	plate.custom_minimum_size.x = 100.0
	parent.add_child(plate)
	var out := VBoxContainer.new()
	out.add_theme_constant_override("separation", 7)
	plate.add_child(out)
	return out


# --- 어디에서 얻었는가 ---

func _sources() -> void:
	var form := MetaRules.form_of(save, who())
	var step := maxi(MetaRules.form_level(save, form), maxi(int(Heroes.FORMS[form]["base"]), 1))
	var worn: Array = [["장비 형태", Heroes.FORMS[form]["name"], "강화 %d/5" % MetaRules.form_rank(save, form), Mods.describe(Heroes.FORMS[form], {"level": step})]]
	var held: String = save.data["keepsake"]
	if Keepsakes.ALL.has(held):
		var level := int(save.data["keepsakes"].get(held, {}).get("level", 1))
		worn.append(["소지품", Keepsakes.ALL[held]["name"], "%d등급" % level, Mods.describe(Keepsakes.ALL[held], {"level": level}), held])
	else:
		worn.append(["소지품", "없음", "", "지닌 것이 없습니다."])
	for kind: Array in [["brew", "커피"], ["kit", "보급품"]]:
		var id: String = save.data["cafe"].get(kind[0], "")
		if Cafe.table(kind[0]).has(id):
			worn.append([kind[1], Cafe.table(kind[0])[id]["name"], "이번 탐사만", Mods.fill(Cafe.table(kind[0])[id]["desc"])])
	var fitted := Bench.chosen(save, who())
	if fitted != "":
		worn.append(["개조 부품", Upgrades.ALL[fitted]["name"], "이번 탐사만", Mods.describe(Upgrades.ALL[fitted])])
	_shelf("장비와 소지품", worn, "")
	_shelf("항해 기록기", RecorderData.ALL.keys().filter(func(id: String) -> bool: return int(save.data["recorder"].get(id, 0)) > 0 and Loadout.is_on(save, id)).map(func(id: String) -> Array:
		var level := int(save.data["recorder"][id])
		return ["", RecorderData.ALL[id]["name"], "%d단계" % level, Mods.describe(RecorderData.ALL[id], {"level": level})]), "켠 기록이 없습니다. 기록 조각으로 항해 기록기를 채울 수 있습니다.")
	_shelf("탐사선 공사", Works.ALL.keys().filter(func(id: String) -> bool: return Works.owned(save, id)).map(func(id: String) -> Array: return ["", Works.ALL[id]["name"], "", Works.ALL[id]["desc"]]), "마친 공사가 없습니다.")
	_shelf("훈장의 강화", Honors.own(save, "perk").map(func(id: String) -> Array: return ["", Honors.find(id)["name"], "보스 러시에서만" if Honors.RUSH.has(id) else "", Honors.find(id)["desc"]]),
		"위험 항로 계약을 맺고 빛의 근원에 도달하거나 보스 러시를 완주하면 받습니다.")


## 세 칸씩 놓은 카드 [갈래, 이름, 단계, 설명, 소지품이면 그 id]
func _shelf(title: String, items: Array, none: String) -> void:
	heading("%s   %d" % [title, items.size()] if items.size() > 0 and none != "" else title)
	if items.is_empty():
		_words(none, 15, Chart.DIM, list)
		return
	var grid := GridContainer.new()
	grid.columns = 3
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 8)
	list.add_child(grid)
	for item: Array in items:
		var column := _card(grid, Color(Chart.GOLD, 0.25))
		var top := HBoxContainer.new()
		column.add_child(top)
		if item.size() > 4:
			top.add_child(KeepsakeIcon.make(item[4], 40.0))
		_words(item[1] if item[0] == "" else "%s · %s" % [item[0], item[1]], 16, Chart.TITLE, top)
		if item[2] != "":
			add_label(item[2], 14, Chart.GOLD, top)
		_words(item[3], 14, Chart.SOFT, column)
	# 마지막 줄이 덜 찼어도 칸의 너비를 지킨다
	for i in posmod(-items.size(), 3):
		var gap := Control.new()
		gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(gap)


## 방향키와 휠로 굴린다
func _process(delta: float) -> void:
	super(delta)
	var way := Input.get_axis(&"ui_up", &"ui_down")
	if way != 0.0:
		scroll.scroll_vertical += int(way * delta * 900.0)


## 갈래의 이름과 그림
class Header extends Control:
	var _text: String
	var _art: Texture2D

	func _init(text: String, art: String) -> void:
		_text = text
		_art = Chart.art_of("res://assets/icons/glyph/%s.png" % art)
		custom_minimum_size.y = 30
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		draw_texture_rect(_art, Rect2(-4, -3, 34, 34), false)
		draw_string(Chart.serif(), Vector2(34, 22), _text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Chart.GOLD)
		draw_line(Vector2(0, 31), Vector2(size.x, 31), Color(Chart.GOLD, 0.35), 1.0)


## 다음 호감도까지 찬 만큼
class Meter extends Control:
	var _share: float
	var _tone: Color

	func _init(share: float, tone: Color) -> void:
		_share = clampf(share, 0.0, 1.0)
		_tone = tone
		custom_minimum_size.y = 10
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		draw_rect(Rect2(0, 1, size.x, 8), Color(1, 1, 1, 0.12))
		draw_rect(Rect2(0, 1, size.x * _share, 8), _tone)


## 한 사람: 얼굴, 이름, 호감도 열 칸, 영구 지원의 이름과 크기
class Face extends Button:
	const ART := 92.0
	var id: String
	var _board: BonusBoard
	var _art: Texture2D

	func _init(board: BonusBoard, who_is: String) -> void:
		_board = board
		id = who_is
		_art = Portraits.face(id)
		custom_minimum_size = Vector2(60, 172)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		for state: String in ["normal", "hover", "pressed", "focus", "disabled"]:
			add_theme_stylebox_override(state, StyleBoxEmpty.new())
		focus_entered.connect(func() -> void: _board.pick(id))
		pressed.connect(func() -> void:
			_board.pick(id)
			if not _board.pin_button.disabled:
				_board.pin_button.grab_focus())
		mouse_entered.connect(queue_redraw)
		mouse_exited.connect(queue_redraw)

	func _draw() -> void:
		var save := _board.save
		var level := Companions.level(save, id)
		var here := id == "lisha" or Companions.joined(save, id)
		var on := _board.chosen == id
		var tone := Portraits.color(id)
		var wide := size.x
		draw_rect(Rect2(Vector2.ZERO, size), tone.darkened(0.55 if on else 0.8))
		if _art != null:
			var crop := Portraits.crop(id, 640.0, 30.0)
			crop.size.y = crop.size.x * ART / wide
			draw_texture_rect_region(_art, Rect2(0, 0, wide, ART), crop, Color.WHITE if here else Color(0.36, 0.38, 0.52))
		draw_polygon(PackedVector2Array([Vector2(0, ART - 34), Vector2(wide, ART - 34), Vector2(wide, ART), Vector2(0, ART)]), PackedColorArray([Color(0.02, 0.03, 0.09, 0.0), Color(0.02, 0.03, 0.09, 0.0), Color(0.02, 0.03, 0.09, 0.95), Color(0.02, 0.03, 0.09, 0.95)]))
		_text(Texts.NAMES[id], ART - 7, 15, Color.WHITE if here else Chart.DIM)
		var each := (wide - 16.0) / PIPS
		for i in PIPS:
			var cell := Rect2(8 + i * each, ART + 8, each - 2.0, 7)
			draw_rect(cell, tone.lightened(0.15) if i < level else Color(1, 1, 1, 0.15))
			if i == Companions.PIN_LEVEL - 1:
				# 여기부터 조력자로 고정할 수 있다
				draw_rect(cell.grow(1.5), Chart.GOLD, false, 1.0)
		_text("호감도 %d" % level, ART + 32, 14, Chart.SOFT)
		_text(Companions.AIDS[id]["short"], ART + 51, 13, Chart.SOFT if level >= 2 else Chart.DIM)
		_text(Companions.aid_mark(id, level) if level >= 2 else "호감도 2부터", ART + 72, 19 if level >= 2 else 13, Color.WHITE if level >= 2 else Chart.DIM)
		if _board.app.helper_pinned() == id:
			var ribbon := Rect2(0, 0, 44, 20)
			draw_rect(ribbon, Chart.GOLD)
			draw_string(Chart.strong(), Vector2(9, 15), "고정", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.05, 0.05, 0.12))
		draw_rect(Rect2(Vector2.ZERO, size).grow(-1.0), tone.lightened(0.35) if on else Color(tone, 0.7 if is_hovered() else 0.35), false, 2.5 if on else 1.0)
		if on:
			Chart.star(self, Vector2(wide * 0.5, 0), 8.0)

	func _text(text: String, y: float, letters: int, color: Color) -> void:
		draw_string(Chart.strong(), Vector2(0, y), text, HORIZONTAL_ALIGNMENT_CENTER, size.x, letters, color)
