class_name ResultScreen
extends Screen
## 결산: 어디까지 갔는지, 내 기술과 유물이 피해를 얼마나 냈는지, 이번 판에 얻은 유물마다의 몫.
## 함께한 판이면 사람마다 볼 수 있다. 수치는 run/ledger.gd의 장부에서 온다

const WIDE := 1130.0
const SIDE := 262.0
const LIST_HIGH := 322.0
const GROW := 0.7
const MINE := Color(0.98, 0.62, 0.42)
const RELIC := Color(0.42, 0.72, 0.98)
const LINK := Color(0.72, 1.0, 0.62)
const EXTRA := Color(0.62, 0.62, 0.74)
const HEAL := Color(0.6, 0.95, 0.68)

var run: RunDirector
var won: bool = false
var shown: int = 0
var _body: HBoxContainer
var _scroll: ScrollContainer
var _tabs: Array[Button] = []
## 보스 러시: 보스 기록과 유물·피해를 번갈아 본다
var _pages: Array[Button] = []
var page: int = 0


func _init(director: RunDirector = null, victory: bool = false) -> void:
	super()
	run = director
	won = victory
	guard = 0.8


func build() -> void:
	_panel.add_theme_stylebox_override("panel", ChartBox.plate(Chart.GOLD, 22.0))
	box.add_theme_constant_override("separation", 8)
	box.custom_minimum_size.x = WIDE
	var rush := Rush.on(run.state)
	add_label(("보스 러시를 완주했습니다" + ("  (위험도 %d)" % run.state.heat if run.state.heat > 0 else "")) if rush and won else ("보스 러시가 끝났습니다" if rush else "빛의 근원에 도달했습니다" if won else ("탐사를 마치고 탐사선으로 귀환했습니다" if run.returning else "탐사선으로 긴급 회수되었습니다")), 30, Chart.TITLE)
	box.add_child(Chart.Divider.new(520.0))
	var pay := int(run.game.me.kit.record.get("bean_pay", 0))
	if pay > 0:
		add_label("탐사 수당  원두 %d개" % pay, 17, Chart.SOFT)
	var paid: Dictionary = run.game.me.kit.record.get("rush_pay", {})
	if not paid.is_empty():
		add_label("탐사선에 가져온 것   " + Rush.pay_text(paid), 17, Color(1.0, 0.85, 0.45))
	var honors: Array = run.game.me.kit.record.get("honors", [])
	if not honors.is_empty():
		# 한꺼번에 여럿을 받아도 화면을 넘지 않는다
		var said := add_label("새 훈장  " + ",  ".join(honors.map(func(id: String) -> String: return "%s (%s)" % [Honors.find(id)["name"], Honors.KINDS[Honors.find(id)["kind"]]] if honors.size() <= 3 else Honors.find(id)["name"])), 18 if honors.size() <= 3 else 16, Color(1.0, 0.85, 0.45))
		said.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		said.custom_minimum_size.x = WIDE
	shown = maxi(run.state.kits.find(run.game.me.kit), 0)
	add_button("탐사선으로 돌아가기", close)
	var home: Button = buttons[0]
	if run.state.kits.size() > 1:
		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 10)
		box.add_child(row)
		for i in run.state.kits.size():
			var kit: Kit = run.state.kits[i]
			var who: String = Heroes.ALL[kit.hero]["name"]
			_tabs.append(add_button("%s · %s" % [who, kit.name] if kit.name != "" else who, _turn.bind(i), row))
	if rush:
		var flip := HBoxContainer.new()
		flip.alignment = BoxContainer.ALIGNMENT_CENTER
		flip.add_theme_constant_override("separation", 10)
		box.add_child(flip)
		for i in 2:
			_pages.append(add_button(["보스 기록", "유물과 피해"][i], _flip.bind(i), flip))
	_body = HBoxContainer.new()
	_body.add_theme_constant_override("separation", 22)
	box.add_child(_body)
	_fill()
	# 함께한 보스 러시는 단추 줄이 하나 더 있어 자리가 모자란다
	if not rush or _tabs.is_empty():
		add_label("TIP  " + Texts.tip(run.save, run.state.region), 15, Chart.SOFT)
	box.move_child(home, -1)
	home.size_flags_horizontal = Control.SIZE_SHRINK_CENTER


func _turn(index: int) -> void:
	shown = index
	_fill()


func _flip(index: int) -> void:
	page = index
	_fill()


func _fill() -> void:
	for i in _pages.size():
		_pages[i].modulate = Color.WHITE if i == page else Color(0.72, 0.72, 0.82)
	_scroll = null
	for i in _tabs.size():
		_tabs[i].modulate = Color.WHITE if i == shown else Color(0.72, 0.72, 0.82)
	for child in _body.get_children():
		_body.remove_child(child)
		child.queue_free()
	var kit: Kit = run.state.kits[shown]
	_draw_side(kit)
	if not _pages.is_empty() and page == 0:
		_body.add_child(RushLog.new(Rush.summary(kit, won), WIDE - SIDE - 22.0, 58.0 if _tabs.is_empty() else 50.0))
		return
	_draw_main(kit)


# --- 왼쪽: 모험가와 판의 기록 ---

func _draw_side(kit: Kit) -> void:
	var column := VBoxContainer.new()
	column.custom_minimum_size.x = SIDE
	column.add_theme_constant_override("separation", 6)
	_body.add_child(column)
	column.add_child(Portrait.new(kit.hero, "happy" if won else ("neutral" if run.returning else "concerned")))
	add_label(Heroes.ALL[kit.hero]["name"], 23, Portraits.color(kit.hero).lightened(0.4), column)
	var place := "%s · %d번 구역" % [Regions.ALL[run.state.region]["name"], run.state.number]
	if Rush.on(run.state):
		place = "보스 %d / %d   챌린지 보스 %d" % [run.state.rush["beaten"].size(), Rush._people(), run.state.rush["won"].size()]
	else:
		column.add_child(Route.new(run.state.region, kit.record["bosses"], won))
	add_label(place, 16, Chart.SOFT, column)
	var foe: String = kit.record.get("foe", "")
	var harm := _harm(kit)
	if harm != null:
		add_label("쓰러뜨린 공격  %s" % Harm.words(harm.ended["cause"]), 15, Color(1.0, 0.7, 0.66), column).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	elif not won and foe != "" and not run.returning:
		add_label("마지막으로 맞선 적  %s" % foe, 15, Color(1.0, 0.7, 0.66), column)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 6)
	column.add_child(grid)
	var seconds := int(kit.record["time"])
	@warning_ignore("integer_division")
	var tiles: Array = [["전투 시간", "%d:%02d" % [seconds / 60, seconds % 60]], ["쓰러뜨린 적", comma(kit.record["kills"])], ["받은 피해", comma(kit.record["taken"])], ["번 크레딧", comma(kit.record.get("earned", 0))]]
	if int(kit.record.get("perfects", 0)) > 0:
		tiles.append(["피해 없이 이긴 전투", "%d번" % int(kit.record["perfects"])])
	var healed := Ledger.total(Ledger.of(kit.record), "mend", "relic:")
	if healed >= 1.0:
		tiles.append(["유물의 회복", comma(healed)])
	for tile: Array in tiles:
		var cell := VBoxContainer.new()
		cell.custom_minimum_size.x = (SIDE - 8) * 0.5
		cell.add_theme_constant_override("separation", -2)
		grid.add_child(cell)
		add_label(tile[0], 14, Chart.DIM, cell).horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		var value := add_label(tile[1], 21, Chart.TEXT, cell)
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		value.add_theme_font_override("font", Chart.strong())


# --- 오른쪽: 피해의 몫 ---

func _draw_main(kit: Kit) -> void:
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 6)
	_body.add_child(column)
	var book := Ledger.of(kit.record)
	var all := Ledger.total(book)
	var mine := Ledger.total(book, "dealt", "slot:")
	var relics := Ledger.total(book, "dealt", "relic:")
	var linked := Ledger.total(book, "dealt", "resonance:") + Ledger.total(book, "dealt", "awaken:")
	var list := Ledger.relics(kit)
	var head := HBoxContainer.new()
	column.add_child(head)
	var sum := add_label("입힌 피해  %s" % comma(all), 24, Chart.TITLE, head)
	sum.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sum.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	if not list.is_empty() and list[0]["dealt"] > 0.0:
		head.add_child(Chart.Medal.new(list[0]["data"]["line"], Offers.icon(kit.hero, list[0]["data"]), 34.0))
		add_label("  가장 빛난 유물  %s" % list[0]["data"]["name"], 18, Relics.LINES[list[0]["data"]["line"]]["color"].lightened(0.4), head)
	column.add_child(Share.new([["내 기술", mine, MINE], ["유물", relics, RELIC], ["공명과 각성", linked, LINK], ["개조와 그 밖", all - mine - relics - linked, EXTRA]]))
	_scroll = ScrollContainer.new()
	_scroll.custom_minimum_size.y = LIST_HIGH - (46.0 if not _tabs.is_empty() else 0.0) - (46.0 if not _pages.is_empty() else 0.0)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(_scroll)
	var rows := VBoxContainer.new()
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.add_theme_constant_override("separation", 3)
	_scroll.add_child(rows)
	# 막대의 길이는 내 기술과 유물을 한 자로 잰다
	var most := 1.0
	for key: String in book["dealt"]:
		most = maxf(most, book["dealt"][key])
	_draw_fall(rows, _harm(kit))
	_draw_peak(rows, kit)
	var links := Ledger.links(kit)
	if not links.is_empty():
		_head(rows, "공명과 각성  %d개" % links.size(), "유물을 모아 발동한 추가 효과")
	for i in links.size():
		var item := links[i]
		var tone := Links.color(item["data"])
		var note: PackedStringArray = [Links.kind_of(item["source"]) if item["source"] != "resonance" else "%s + %s" % [Relics.short(item["data"]["line"]), Relics.short(item["data"]["line2"])]]
		if item["uses"] > 0:
			note.append("%s번 발동" % comma(item["uses"]))
		var row := Row.new(item["data"]["name"], " · ".join(note), item["dealt"], most, all, tone, i)
		row.art = Links.art(item["source"], item["id"])
		if row.art == "":
			row.medal = [item["data"]["line"], ""]
		row.idle = "피해 대신 다른 도움을 준 조합"
		row.tooltip_text = _wrap(Mods.describe(item["data"], {"data": item["data"]}))
		rows.add_child(row)
	_head(rows, "이번 탐사의 유물  %d개" % list.size(), "피해에 보탠 몫이 큰 차례")
	if list.is_empty():
		add_label("이번 탐사에서는 유물을 얻지 못했습니다.", 16, Chart.DIM, rows)
	for i in list.size():
		var item := list[i]
		var line: Dictionary = Relics.LINES[item["data"]["line"]]
		var note: PackedStringArray = [Offers.RARITY_NAMES[item["rarity"]] + (" · 레벨 %d" % item["level"] if item["level"] > 1 else "") if item["held"] else "도중에 떠난 유물"]
		if item["uses"] > 0:
			note.append("%s번 발동" % comma(item["uses"]))
		if item["mend"] >= 1.0:
			note.append("회복·보호막 %s" % comma(item["mend"]))
		var row := Row.new(item["data"]["name"], " · ".join(note), item["dealt"], most, all, line["color"], i)
		row.medal = [item["data"]["line"], Offers.icon(kit.hero, item["data"])]
		row.idle = _idle(item)
		row.faded = not item["held"]
		row.tooltip_text = _wrap(Mods.describe(item["data"], {"rarity": item["rarity"], "level": item["level"]}))
		rows.add_child(row)
	_head(rows, "내 기술", "유물이 키운 몫을 뺀 피해")
	var skills: Array = []
	for slot in Ledger.SLOTS:
		var dealt := float(book["dealt"].get("slot:" + slot, 0.0))
		if dealt >= 0.5:
			skills.append([skill_name(kit.hero, slot), dealt, slot])
	skills.sort_custom(func(a: Array, b: Array) -> bool: return a[1] > b[1])
	if all - mine - relics - linked >= 0.5:
		skills.append(["개조 부품과 물건", all - mine - relics - linked, ""])
	for i in skills.size():
		var row := Row.new(skills[i][0], "", skills[i][1], most, all, MINE if skills[i][2] != "" else EXTRA, list.size() + i)
		row.art = skill_art(kit.hero, skills[i][2])
		rows.add_child(row)


## 쓰러진 채로 끝났으면 그 장부. 이겼거나 스스로 귀환했으면 없다
func _harm(kit: Kit) -> Harm:
	if won or run.returning:
		return null
	for who in run.game.seats:
		if who.kit == kit and who.hero != null and who.hero.dead and not who.harm.ended.is_empty():
			return who.harm
	return null


## 쓰러진 까닭: 쓰러지기까지 잃은 체력을 누가 얼마나 가져갔는가
func _draw_fall(rows: Container, harm: Harm) -> void:
	if harm == null:
		return
	_head(rows, "쓰러진 까닭", "쓰러지기까지 잃은 체력의 몫")
	var list := harm.top(6)
	var longest := 1.0
	for item: Array in list:
		longest = maxf(longest, item[2])
	for i in list.size():
		var item: Array = list[i]
		var last: bool = item[0] == harm.ended["cause"][0] and item[1] == harm.ended["cause"][1]
		var note: PackedStringArray = [item[1]] if item[1] != "" else []
		if last:
			note.append("마지막 공격")
		var row := Row.new(item[0], " · ".join(note), item[2], longest, harm.ended["all"], FallCard.HOT if last else Color(0.72, 0.6, 0.78), i)
		row.art = "res://assets/icons/glyph/mark_foe.png"
		row.idle = "거의 잃지 않음"
		rows.add_child(row)


## 이번 탐사의 정점: 세 가지 기록과, 그때 함께 터진 것들
func _draw_peak(rows: Container, kit: Kit) -> void:
	var peak := Peak.of(kit.record)
	if float(peak["hit"]) < 1.0:
		return
	_head(rows, "이번 탐사의 정점", "그 순간 함께 발동한 효과")
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 10)
	rows.add_child(line)
	for kind: String in Peak.NAMES:
		line.add_child(PeakCard.new(kind, peak, kit.hero, kind in kit.record.get("peak_new", [])))


func _head(rows: Container, title: String, note: String) -> void:
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 12)
	rows.add_child(line)
	add_label(title, 18, Chart.GOLD, line).add_theme_font_override("font", Chart.strong())
	var small := add_label(note, 14, Chart.DIM, line)
	small.size_flags_vertical = Control.SIZE_SHRINK_END


static func skill_name(hero: String, slot: String) -> String:
	for item: Array in Heroes.ALL[hero]["skills"]:
		if item[0] == ("guard" if slot == "magic" else slot):
			return item[2]
	return {"dash": "대쉬", "call": "지원 요청"}.get(slot, "그 밖의 공격")


static func skill_art(hero: String, slot: String) -> String:
	if slot in ["", "etc"]:
		return "res://assets/icons/glyph/mark_power.png"
	return "res://assets/icons/glyph/%s_%s.png" % ["common" if slot in ["dash", "call"] else hero, "guard" if slot == "magic" else slot]


## 피해를 내지 않은 유물이 한 일
static func _idle(item: Dictionary) -> String:
	if item["mend"] >= 1.0:
		return "체력과 보호막을 채워 준 유물"
	if item["uses"] > 0:
		return "피해 대신 다른 도움을 준 유물"
	return "능력치를 바꿔 준 유물" if item["data"].get("on", []).is_empty() else "한 번도 발동하지 않은 유물"


## 떠오르는 설명이 화면보다 길어지지 않게 끊는다
static func _wrap(text: String) -> String:
	var out := ""
	var wide := 0
	for word: String in text.split(" "):
		if wide + word.length() > 34:
			out += "\n"
			wide = 0
		out += word + " "
		wide += word.length() + 1
	return out.strip_edges()


## 12345 → "12,345"
static func comma(value: float) -> String:
	var text := str(roundi(value))
	var at := text.length() - 3
	while at > 0:
		text = text.insert(at, ",")
		at -= 3
	return text


func _input(event: InputEvent) -> void:
	super(event)
	if guard > 0.0:
		return
	if _scroll == null:
		walk(event)
		return
	var way := int(event.is_action_pressed(&"ui_down", true) or event.is_action_pressed(&"move_down", true)) - int(event.is_action_pressed(&"ui_up", true) or event.is_action_pressed(&"move_up", true))
	if way != 0:
		get_viewport().set_input_as_handled()
		_scroll.scroll_vertical += 60 * way


## 모험가의 얼굴. 둘레에 별이 돈다
class Portrait extends Control:
	var who: String
	var art: Texture2D
	var tone: Color
	var clock: float = 0.0

	func _init(hero: String, mood: String) -> void:
		who = hero
		art = Portraits.face(hero, mood)
		tone = Portraits.color(hero)
		custom_minimum_size = Vector2(0, 142)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(delta: float) -> void:
		clock += delta
		queue_redraw()

	func _draw() -> void:
		var center := Vector2(size.x * 0.5, 72)
		draw_circle(center, 62.0, Color(tone.darkened(0.6), 0.85))
		if art != null:
			var wide := art.get_width() * 0.74
			Chart.round_picture(self, art, center, 61.0, Portraits.crop(who, wide, 0.0))
		draw_arc(center, 62.0, 0.0, TAU, 72, tone, 2.0, true)
		draw_arc(center, 68.0, 0.0, TAU, 72, Color(Chart.GOLD, 0.55), 1.0, true)
		for i in 5:
			Chart.star(self, center + Vector2.from_angle(clock * 0.25 + TAU * i / 5.0) * 68.0, 7.0 if i == 0 else 4.0)


## 지나온 지역. 보스를 쓰러뜨린 곳은 빛나는 별
class Route extends Control:
	var region: int
	var beaten: Array
	var won: bool

	func _init(now: int, bosses: Array, victory: bool) -> void:
		region = now
		beaten = bosses
		won = victory
		custom_minimum_size = Vector2(0, 26)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var count := Regions.ALL.size()
		var points := PackedVector2Array()
		for i in count:
			points.append(Vector2(size.x * (0.14 + 0.72 * i / (count - 1.0)), 13 + (4 if i % 2 == 0 else -4)))
		draw_polyline(points, Color(Chart.GOLD, 0.3), 1.2, true)
		if region > 0:
			draw_polyline(points.slice(0, region + 1), Color(Chart.GOLD, 0.95), 1.8, true)
		for i in count:
			if beaten.has(i) or (won and i == count - 1):
				Chart.star(self, points[i], 10.0)
			elif i == region:
				draw_circle(points[i], 5.0, Color(1.0, 0.45, 0.45))
				draw_arc(points[i], 8.5, 0.0, TAU, 24, Color(1.0, 0.45, 0.45, 0.8), 1.4, true)
			else:
				draw_circle(points[i], 4.0, Chart.DUSK)
				draw_arc(points[i], 4.0, 0.0, TAU, 20, Color(Chart.GOLD, 0.7), 1.2, true)


## 피해 전체를 셋으로 나눈 띠. 글은 띠 아래에, 색은 작은 네모로 알려 준다
class Share extends Control:
	var parts: Array
	var grow: float = 0.0

	func _init(list: Array) -> void:
		parts = list
		custom_minimum_size = Vector2(0, 42)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(delta: float) -> void:
		if grow < 1.0:
			grow = minf(grow + delta / GROW, 1.0)
			queue_redraw()

	func _draw() -> void:
		var sum := 0.0
		for part: Array in parts:
			sum += maxf(part[1], 0.0)
		draw_rect(Rect2(0, 0, size.x, 14), Color(1, 1, 1, 0.07))
		var x := 0.0
		var text := 0.0
		for part: Array in parts:
			var ratio: float = maxf(part[1], 0.0) / sum if sum > 0.0 else 0.0
			if ratio < 0.0005:
				continue
			var wide := size.x * ratio * (1.0 - pow(1.0 - grow, 3.0))
			draw_rect(Rect2(x, 0, maxf(wide - 2.0, 1.0), 14), part[2])
			x += wide
			var words := "%s  %d%%" % [part[0], roundi(ratio * 100.0)]
			draw_rect(Rect2(text, 24, 11, 11), part[2])
			draw_string(Chart.body(), Vector2(text + 17, 35), words, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Chart.TEXT)
			text += Chart.body().get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 44


## 한 줄: 그림, 이름과 등급, 막대, 피해와 몫
class Row extends Control:
	const HIGH := 42.0
	const NAME := 262.0
	const NUMBERS := 150.0
	var title: String
	var note: String
	var amount: float
	var most: float
	var all: float
	var tone: Color
	var idle: String = ""
	var medal: Array = []
	var art: String = ""
	var faded: bool = false
	var clock: float
	var hovered: bool = false

	func _init(name_text: String, small: String, dealt: float, longest: float, sum: float, color: Color, order: int) -> void:
		title = name_text
		note = small
		amount = dealt
		most = longest
		all = maxf(sum, 1.0)
		tone = color
		clock = -0.06 * mini(order, 12)
		custom_minimum_size = Vector2(0, HIGH)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mouse_filter = Control.MOUSE_FILTER_PASS
		mouse_entered.connect(func() -> void:
			hovered = true
			queue_redraw())
		mouse_exited.connect(func() -> void:
			hovered = false
			queue_redraw())

	func _process(delta: float) -> void:
		if clock < GROW:
			clock += delta
			queue_redraw()

	func _draw() -> void:
		var ink := 0.55 if faded else 1.0
		if hovered:
			draw_rect(Rect2(0, 0, size.x, HIGH), Color(1, 1, 1, 0.06))
		if not medal.is_empty():
			Chart.medal(self, Vector2(21, HIGH * 0.5), 34.0, medal[0], medal[1])
		elif art != "":
			draw_texture_rect(Chart.art_of(art), Rect2(3, HIGH * 0.5 - 18, 36, 36), false)
		draw_string(Chart.strong(), Vector2(46, 18 if note != "" else 27), title, HORIZONTAL_ALIGNMENT_LEFT, NAME - 50, 17, Color(Chart.TEXT, ink))
		if note != "":
			draw_string(Chart.body(), Vector2(46, 35), note, HORIZONTAL_ALIGNMENT_LEFT, NAME - 46, 13, Color(Chart.DIM, ink))
		var room := size.x - NAME - NUMBERS - 16
		if amount < 0.5:
			draw_string(Chart.body(), Vector2(NAME, 27), idle, HORIZONTAL_ALIGNMENT_LEFT, room + NUMBERS, 14, Color(HEAL if idle.begins_with("체력") else Chart.DIM, ink))
			return
		var full := 1.0 - pow(1.0 - clampf(clock / GROW, 0.0, 1.0), 3.0)
		draw_rect(Rect2(NAME, HIGH * 0.5 - 6, room, 12), Color(1, 1, 1, 0.05))
		var bar := StyleBoxFlat.new()
		bar.bg_color = Color(tone, ink)
		bar.corner_radius_top_right = 4
		bar.corner_radius_bottom_right = 4
		draw_style_box(bar, Rect2(NAME, HIGH * 0.5 - 6, maxf(room * amount / most * full, 2.0), 12))
		var right := size.x - 12
		draw_string(Chart.strong(), Vector2(right - 52 - 90, 27), ResultScreen.comma(amount), HORIZONTAL_ALIGNMENT_RIGHT, 90, 17, Color(Chart.TEXT, ink))
		var part := amount / all * 100.0
		draw_string(Chart.body(), Vector2(right - 50, 27), "%s%%" % (str(roundi(part)) if part >= 1.0 else "1 미만"), HORIZONTAL_ALIGNMENT_RIGHT, 50, 15 if part >= 1.0 else 12, Color(Chart.SOFT, ink))


## 정점 하나: 숫자와, 그때 터진 유물의 그림
class PeakCard extends Control:
	var kind: String
	var value: float
	var by: Array = []
	var fresh: bool

	func _init(what: String, peak: Dictionary, hero: String, best: bool) -> void:
		kind = what
		value = float(peak[what])
		fresh = best
		for key: String in peak.get(what + "_by", []):
			by.append(Ledger.about(key, hero))
		custom_minimum_size = Vector2(0, 78)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if not by.is_empty():
			tooltip_text = ", ".join(by.map(func(item: Dictionary) -> String: return item["name"]))

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color(1.0, 0.6, 0.25, 0.08))
		draw_line(Vector2(0, 0), Vector2(0, size.y), Color(1.0, 0.66, 0.3), 2.0)
		draw_string(Chart.body(), Vector2(12, 19), Peak.NAMES[kind], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Chart.SOFT)
		if fresh:
			draw_string(Chart.strong(), Vector2(size.x - 96, 19), "최고 기록", HORIZONTAL_ALIGNMENT_RIGHT, 86, 13, Color(1.0, 0.82, 0.4))
		draw_string(Chart.strong(), Vector2(12, 46), ResultScreen.comma(value) + ("번" if kind == "chain" else ""), HORIZONTAL_ALIGNMENT_LEFT, -1, 25, Color(1.0, 0.86, 0.55))
		if kind == "chain":
			draw_string(Chart.body(), Vector2(12, 67), "맞지 않고 2초 안에 이어 때린 수", HORIZONTAL_ALIGNMENT_LEFT, size.x - 20, 13, Chart.DIM)
		for i in by.size():
			var at := Vector2(22 + i * 27.0, 63)
			if by[i]["line"] != "":
				Chart.medal(self, at, 24.0, by[i]["line"], by[i]["icon"])
			else:
				draw_texture_rect(Chart.art_of(by[i]["icon"]), Rect2(at - Vector2.ONE * 12, Vector2.ONE * 24), false)
