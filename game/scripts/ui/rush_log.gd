class_name RushLog
extends VBoxContainer
## 보스 러시의 정산표: 행성마다 한 줄, 보스마다 카드 하나(모습, 걸린 시간, 받은 피해). 줄의 끝은 챌린지 보스의 자리다.
## 아래에는 이번 도전에서 활약한 유물이 서고, 카드를 가리키면 그 보스와 싸울 때 활약한 유물로 바뀐다.
## Rush.summary()만 읽으므로 끝난 직후의 결산과 지난 기록 다시 보기가 함께 쓴다

const TAG := 104.0
const GAP := 6.0
const COLUMNS := 4
const STRIP := 104.0
const WON := Color(0.62, 0.95, 0.7)
const LOST := Color(1.0, 0.55, 0.5)

static var _bounds: Dictionary = {}

var summary: Dictionary
var cards: Array[Card] = []
var strip: Strip
var _over: Card = null


func _init(data: Dictionary, wide: float, row_high: float = 58.0) -> void:
	summary = data
	custom_minimum_size.x = wide
	add_theme_constant_override("separation", 4)
	var card_wide := floorf((wide - TAG - GAP * COLUMNS) / COLUMNS)
	for region in Regions.ALL.size():
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", int(GAP))
		add_child(row)
		row.add_child(Tag.new(region, Vector2(TAG, row_high)))
		var sets: Array = Regions.ALL[region]["bosses"]
		for i in COLUMNS:
			var dare := i == COLUMNS - 1
			if not dare and i >= sets.size():
				var gap := Control.new()
				gap.custom_minimum_size = Vector2(card_wide, row_high)
				row.add_child(gap)
				continue
			var card := Card.new(sets[i] if not dare else [Challengers.OF[region]], _fight_of(region, sets[i] if not dare else [Challengers.OF[region]]), dare, region, Vector2(card_wide, row_high))
			row.add_child(card)
			cards.append(card)
			card.mouse_entered.connect(func() -> void: _point(card))
			card.mouse_exited.connect(func() -> void: _point(null))
			card.focus_entered.connect(func() -> void: _point(null))
			card.focus_exited.connect(func() -> void: _point(null))
	strip = Strip.new(summary)
	add_child(strip)


func _fight_of(region: int, kinds: Array) -> Dictionary:
	for fight: Dictionary in summary["fights"]:
		if int(fight["region"]) == region and fight["kinds"][0] == kinds[0]:
			return fight
	return {}


## 마우스가 가리키는 카드, 없으면 고른 카드의 유물을 보인다
func _point(card: Card) -> void:
	_over = card
	var now := _over
	if now == null:
		for one in cards:
			if one.has_focus():
				now = one
	strip.show_fight(now.fight if now != null else {}, now.title if now != null else "")


## 카드에 적을 짧은 이름
static func short(kinds: Array) -> String:
	var data := Bosses.find(kinds[0])
	var out: String = data.get("pair", data["name"]) if kinds.size() > 1 else data["name"]
	if out.begins_with("지즈 강습 기체 · "):
		return out.trim_prefix("지즈 강습 기체 · ") + " 기체"
	return out.trim_prefix("지즈 합체 기체 · ")


## 칸 안에 들어가는 가장 큰 글자로 쓴다
static func fit(on: CanvasItem, font: Font, at: Vector2, text: String, room: float, letters: int, ink: Color, least: int = 10) -> void:
	while letters > least and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, letters).x > room:
		letters -= 1
	on.draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, room, letters, ink)


## 행성의 이름과 이긴 수
class Tag extends Control:
	var region: int

	func _init(which: int, area: Vector2) -> void:
		region = which
		custom_minimum_size = area
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var tone: Color = RegionIntro.TONES[region]
		draw_rect(Rect2(Vector2.ZERO, size), Color(tone, 0.1))
		draw_rect(Rect2(0, 0, 3, size.y), tone)
		RushLog.fit(self, Chart.strong(), Vector2(12, size.y * 0.5 + 6), Regions.ALL[region]["name"], size.x - 16, 16, tone.lightened(0.4))


class Card extends Button:
	var kinds: Array
	var fight: Dictionary
	var dare: bool
	var region: int
	var title: String

	func _init(who: Array, found: Dictionary, challenge: bool, where: int, area: Vector2) -> void:
		kinds = who
		fight = found
		dare = challenge
		region = where
		title = RushLog.short(who) if not fight.is_empty() or not dare else "챌린지 보스"
		custom_minimum_size = area
		disabled = fight.is_empty()
		focus_mode = Control.FOCUS_NONE if disabled else Control.FOCUS_ALL
		clip_contents = true
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		for state: String in ["normal", "hover", "pressed", "disabled", "focus"]:
			add_theme_stylebox_override(state, StyleBoxEmpty.new())
		for changed: Signal in [mouse_entered, mouse_exited, focus_entered, focus_exited]:
			changed.connect(queue_redraw)

	func _draw() -> void:
		var tone: Color = Chart.GOLD if dare else RegionIntro.TONES[region]
		var met := not fight.is_empty()
		var on := met and (has_focus() or is_hovered())
		draw_rect(Rect2(Vector2.ZERO, size), Color(tone, 0.24 if on else 0.12) if met else Color(1, 1, 1, 0.025))
		if met:
			for i in kinds.size():
				_face(kinds[i], Rect2(3.0 + 20.0 * i, 3, size.y - 4 if kinds.size() == 1 else size.y - 18, size.y - 5))
		else:
			draw_string(Chart.serif(), Vector2(0, size.y * 0.5 + 9), "?" if dare else "·", HORIZONTAL_ALIGNMENT_CENTER, size.y, 24, Color(tone, 0.35))
		draw_rect(Rect2(Vector2.ONE * 0.5, size - Vector2.ONE), Chart.GOLD if on else Color(tone, 0.55 if met else 0.18), false, 1.6 if on else 1.0)
		var left := size.y + 6.0
		# 글 세 줄의 자리. 함께한 판은 줄이 낮다
		var lines: Array[float] = [size.y * 0.33, size.y * 0.62, size.y * 0.88]
		var room := size.x - left - 6.0
		if dare:
			Chart.star(self, Vector2(left + 5, lines[0] - 5), 6.0, Color(Chart.GOLD, 1.0 if met and fight["how"] == "won" else 0.35))
		RushLog.fit(self, Chart.strong(), Vector2(left + (14 if dare else 0), lines[0]), title, room - (14 if dare else 0), 14, Chart.TEXT if met else Chart.DIM)
		if not met:
			draw_string(Chart.body(), Vector2(left, lines[1]), "도전하지 않음" if dare else "만나지 못함", HORIZONTAL_ALIGNMENT_LEFT, room, 12, Chart.DIM)
			return
		var how: String = {"won": "이김", "lost": "짐", "left": "싸우다 귀환"}[fight["how"]]
		draw_string(Chart.strong(), Vector2(left, lines[1]), "%s  %s" % [how, Rush.clock(fight["time"])], HORIZONTAL_ALIGNMENT_LEFT, room, 13, RushLog.WON if fight["how"] == "won" else RushLog.LOST if fight["how"] == "lost" else Chart.SOFT)
		var hurt := float(fight["taken"])
		RushLog.fit(self, Chart.body(), Vector2(left, lines[2]), "받은 피해 %s" % ResultScreen.comma(hurt) if hurt >= 0.5 else "한 번도 다치지 않음", room, 12, Chart.SOFT if hurt >= 0.5 else Color(1.0, 0.85, 0.45))

	## 게임에서 보던 도트에서 여백을 뺀 몸만. 도트가 없는 보스(해룡)는 적 표시로 대신한다
	func _face(kind: String, area: Rect2) -> void:
		var about := Bosses.find(kind)
		var sheet := DotActor.sheet_for(kind, about)
		var faded := Color(0.5, 0.45, 0.52) if fight["how"] == "won" else Color.WHITE
		if sheet == "":
			draw_texture_rect(Chart.art_of("res://assets/icons/glyph/mark_foe.png"), Rect2(area.get_center() - Vector2.ONE * 17, Vector2.ONE * 34), false)
			return
		var info: Dictionary = DotSheets.ALL[sheet]
		var cell := Vector2(info["cell"])
		var body := RushLog.body_of(sheet, cell, info["rows"]["idle"][0])
		# 몸 전체를 줄이면 알아보기 어려우니 위쪽(얼굴과 어깨)을 크게 보인다
		var side := minf(maxf(body.size.x, body.size.y * 0.62), body.size.y)
		var from := Rect2(body.get_center().x - side * 0.5, body.position.y + info["rows"]["idle"][0] * cell.y, side, side)
		from.size.y = minf(from.size.y, body.size.y)
		var tone := Color(about["tint"]).lightened(0.35) if about.get("stand_in", "") == sheet else Color.WHITE
		var wide := minf(area.size.x, area.size.y * from.size.x / from.size.y)
		draw_texture_rect_region(Chart.art_of("res://assets/dots/%s.png" % sheet), Rect2(area.get_center().x - wide * 0.5, area.position.y, wide, wide * from.size.y / from.size.x), from, tone * faded.lerp(Color.WHITE, 0.75))


## 한 칸 안에서 그림이 있는 자리
static func body_of(sheet: String, cell: Vector2, row: int) -> Rect2:
	if not _bounds.has(sheet):
		var image := Chart.art_of("res://assets/dots/%s.png" % sheet).get_image()
		if image.is_compressed():
			image.decompress()
		_bounds[sheet] = Rect2(image.get_region(Rect2i(0, row * int(cell.y), int(cell.x), int(cell.y))).get_used_rect())
	return _bounds[sheet]


## 활약한 유물 다섯. 가장 큰 몫을 낸 유물에는 별이 붙는다
class Strip extends Control:
	var summary: Dictionary
	var fight: Dictionary = {}
	var title: String = ""
	var list: Array = []
	var clock: float = 0.0

	func _init(data: Dictionary) -> void:
		summary = data
		custom_minimum_size = Vector2(0, RushLog.STRIP)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		show_fight({}, "")

	func show_fight(found: Dictionary, name_text: String) -> void:
		if found == fight and name_text == title and clock > 0.0:
			return
		fight = found
		title = name_text
		clock = 0.0001
		list = (summary["relics"] if fight.is_empty() else fight["relics"]).filter(func(item: Array) -> bool: return Relics.ALL.has(item[0])).slice(0, Rush.TOP)
		queue_redraw()

	func _process(delta: float) -> void:
		if clock < 0.5:
			clock += delta
			queue_redraw()

	func _draw() -> void:
		draw_rect(Rect2(0, 4, size.x, size.y - 4), Color(Chart.NIGHT, 0.55))
		draw_line(Vector2(0, 4), Vector2(size.x, 4), Color(Chart.GOLD, 0.6), 1.0)
		Chart.star(self, Vector2(16, 19), 6.0)
		draw_string(Chart.strong(), Vector2(28, 25), "이번 도전에서 활약한 유물" if fight.is_empty() else Words.josa("%s과(와) 싸울 때 활약한 유물" % title), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Chart.GOLD)
		var all := maxf(float(summary["dealt"] if fight.is_empty() else fight["dealt"]), 1.0)
		var note := "보스를 가리키면 그 보스와 싸울 때의 유물을 봅니다" if fight.is_empty() else "입힌 피해 %s   받은 피해 %s   %s" % [ResultScreen.comma(fight["dealt"]), ResultScreen.comma(fight["taken"]), Rush.clock(fight["time"])]
		draw_string(Chart.body(), Vector2(size.x - 430, 25), note, HORIZONTAL_ALIGNMENT_RIGHT, 418, 14, Chart.SOFT)
		if list.is_empty():
			draw_string(Chart.body(), Vector2(0, 66), "피해를 준 유물이 없습니다.", HORIZONTAL_ALIGNMENT_CENTER, size.x, 15, Chart.DIM)
			return
		var wide := (size.x - 16.0) / Rush.TOP
		for i in list.size():
			var item: Array = list[i]
			var data: Dictionary = Relics.ALL[item[0]]
			var at := Vector2(8 + wide * i, 34)
			var tone := RelicCell.kind_color(data)
			Chart.medal(self, at + Vector2(27, 31), 48.0, data["line"], Offers.icon(summary["hero"], data))
			if i == 0 and float(item[1]) >= 1.0:
				Chart.star(self, at + Vector2(8, 10), 9.0)
			var room := wide - 62.0
			RushLog.fit(self, Chart.strong(), at + Vector2(56, 18), data["name"], room, 14, tone.lightened(0.45))
			if float(item[1]) >= 1.0:
				draw_string(Chart.strong(), at + Vector2(56, 37), ResultScreen.comma(item[1]), HORIZONTAL_ALIGNMENT_LEFT, room, 15, Chart.TEXT)
				var part := float(item[1]) / all
				var full := 1.0 - pow(1.0 - clampf(clock / 0.5, 0.0, 1.0), 3.0)
				draw_rect(Rect2(at + Vector2(56, 45), Vector2(room, 5)), Color(1, 1, 1, 0.08))
				draw_rect(Rect2(at + Vector2(56, 45), Vector2(room * minf(part, 1.0) * full, 5)), tone)
				draw_string(Chart.body(), at + Vector2(56, 64), "피해의 %s%%" % (str(roundi(part * 100.0)) if part >= 0.01 else "1 미만"), HORIZONTAL_ALIGNMENT_LEFT, room, 12, Chart.DIM)
			else:
				var did := "회복·보호막 %s" % ResultScreen.comma(item[2]) if item.size() > 2 and float(item[2]) >= 1.0 else ("%d번 발동" % int(item[3]) if item.size() > 3 and int(item[3]) > 0 else "능력치를 바꿔 줌")
				RushLog.fit(self, Chart.body(), at + Vector2(56, 38), did, room, 13, Chart.SOFT)
