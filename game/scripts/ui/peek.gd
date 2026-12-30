class_name Peek
extends CanvasLayer
## 누르고 있는 동안만 보이는 두 가지: 모두의 유물(V)과 이번 탐사의 조력자(Tab). 게임은 멈추지 않고 그대로 움직이고 싸울 수 있다.
## 하나하나의 설명은 유물 현황(I)에서 본다

const ROW := 86.0
const WIDE := 780.0
## 조력자 한 사람의 칸
const CARD := Vector2(128, 196)

## 시험과 화면 찍기용: 누르지 않아도 보인다
static var forced: bool = false
static var forced_helpers: bool = false
## 지금 보이는가. 같은 자리에 뜨는 연출이 비켜 준다
static var shown: bool = false

var app: App
var _canvas: Control


func _init(owner_app: App) -> void:
	app = owner_app
	layer = 9
	_canvas = Control.new()
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.visible = false
	_canvas.draw.connect(_draw_all)
	add_child(_canvas)


func wanted() -> bool:
	return (forced or Input.is_action_pressed(&"peek")) and app.run != null and _free() and not app.run.over


## 조력자를 보일 때인가. 탐사 밖(항구, 탐사선)에서는 다음 탐사에 고정한 사람을 보여 준다
func wants_helpers() -> bool:
	return (forced_helpers or Input.is_action_pressed(&"helpers")) and _free() and not wanted() and not app.game.host is Training and (app.run == null or not app.run.over)


func _free() -> bool:
	return app.screens.current == null and app.game != null and not app.game.paused


func _process(_delta: float) -> void:
	_canvas.visible = wanted() or wants_helpers()
	shown = _canvas.visible
	if _canvas.visible:
		_canvas.queue_redraw()


func _draw_all() -> void:
	if not wanted():
		_draw_helpers()
		return
	var seats: Array = app.game.seats.filter(func(who: Seat) -> bool: return not who.away and who.hero != null)
	var left := (_canvas.size.x - WIDE) * 0.5
	var y := 92.0
	_canvas.draw_rect(Rect2(left, y, WIDE, ROW * seats.size() + 12.0), Color(Chart.NIGHT, 0.88))
	_canvas.draw_rect(Rect2(left, y, WIDE, ROW * seats.size() + 12.0), Color(Chart.GOLD, 0.5), false, 1.0)
	y += 6.0
	for who: Seat in seats:
		_row(who, Vector2(left + 10.0, y))
		y += ROW


## 이번 탐사에 유물이 나오는 사람들. 고정한 사람은 맨 앞에 금빛으로 선다
func _draw_helpers() -> void:
	var state := app.run.state if app.run != null else null
	var next := app.helper_pinned()
	var pinned := state.pinned if state != null else (Companions.line_of(next) if next != "" else "")
	var lines: Array = state.helpers if state != null else ([pinned] if pinned != "" else [])
	var wide := maxf(CARD.x * lines.size() + 24.0, 420.0)
	var box := Rect2((_canvas.size.x - wide) * 0.5, 92.0, wide, 44.0 + (CARD.y if not lines.is_empty() else 40.0) + 10.0)
	_canvas.draw_rect(box, Color(Chart.NIGHT, 0.88))
	_canvas.draw_rect(box, Color(Chart.GOLD, 0.5), false, 1.0)
	var title := "이번 탐사의 조력자" if state != null else "다음 탐사에 고정한 조력자"
	_canvas.draw_string(Chart.strong(), box.position + Vector2(0, 30), title, HORIZONTAL_ALIGNMENT_CENTER, wide, 18, Chart.GOLD)
	if lines.is_empty():
		var none := "조력자가 없습니다." if state != null else "고정한 조력자가 없습니다."
		_canvas.draw_string(Chart.body(), box.position + Vector2(0, 66), none, HORIZONTAL_ALIGNMENT_CENTER, wide, 16, Chart.SOFT)
		return
	var x := (_canvas.size.x - CARD.x * lines.size()) * 0.5
	for line: String in lines:
		_helper(line, Vector2(x, box.position.y + 44.0), line == pinned)
		x += CARD.x


func _helper(line: String, at: Vector2, held: bool) -> void:
	var data: Dictionary = Relics.LINES[line]
	var one: String = data["who"]
	var tone := Portraits.color(one)
	var area := Rect2(at + Vector2(4, 0), CARD - Vector2(8, 0))
	var middle := at.x + CARD.x * 0.5
	_canvas.draw_rect(area, Color(tone, 0.2 if held else 0.1))
	_canvas.draw_rect(area, Chart.GOLD if held else Color(tone, 0.5), false, 2.0 if held else 1.0)
	Chart.round_picture(_canvas, Chart.art_of(Portraits.FOLDER % [one, "neutral"]), Vector2(middle, at.y + 56), 34.0, Portraits.crop(one))
	_canvas.draw_arc(Vector2(middle, at.y + 56), 34.5, 0.0, TAU, 48, Chart.GOLD if held else tone, 2.5, true)
	if held:
		_line(Chart.strong(), "★ 고정", area, at.y + 16, 13, Chart.GOLD)
	_line(Chart.strong(), Texts.NAMES[one], area, at.y + 110, 17, Color.WHITE)
	_line(Chart.strong(), data["kind"], area, at.y + 129, 13, tone.lightened(0.45))
	_canvas.draw_multiline_string(Chart.body(), Vector2(area.position.x + 5, at.y + 148), Words.whole(data["about"]), HORIZONTAL_ALIGNMENT_CENTER, area.size.x - 10, 12, 2, Chart.SOFT)
	if app.run != null:
		var count := app.game.me.mods.of_source("relic").filter(func(e: Dictionary) -> bool: return e["data"]["line"] == line).size()
		_line(Chart.body(), "가진 유물 %d" % count, area, at.y + 187, 12, Chart.TEXT if count > 0 else Chart.DIM)


func _line(font: Font, text: String, area: Rect2, y: float, tall: int, ink: Color) -> void:
	_canvas.draw_string(font, Vector2(area.position.x, y), text, HORIZONTAL_ALIGNMENT_CENTER, area.size.x, tall, ink)


func _row(who: Seat, at: Vector2) -> void:
	var tone := Portraits.color(who.hero.id)
	_canvas.draw_rect(Rect2(at, Vector2(WIDE - 20.0, ROW - 6.0)), Color(tone, 0.1))
	_canvas.draw_rect(Rect2(at, Vector2(3, ROW - 6.0)), tone)
	Chart.round_picture(_canvas, Chart.art_of(Portraits.FOLDER % [who.hero.id, "neutral"]), at + Vector2(38, 30), 24.0, Portraits.crop(who.hero.id))
	_canvas.draw_arc(at + Vector2(38, 30), 24.5, 0.0, TAU, 40, tone, 2.0, true)
	_canvas.draw_string(Chart.strong(), at + Vector2(4, 72), who.name if who.name != "" else String(Heroes.ALL[who.hero.id]["name"]), HORIZONTAL_ALIGNMENT_CENTER, 78, 13, Chart.TEXT)
	var held := who.mods.of_source("relic")
	var x := at.x + 108.0
	for slot: String in Relics.SLOTS:
		var center := Vector2(x, at.y + 29.0)
		var found := held.filter(func(e: Dictionary) -> bool: return e["data"].get("slot", "") == slot)
		if found.is_empty():
			_canvas.draw_circle(center, 20.0, Color(Chart.NIGHT, 0.8))
			_canvas.draw_texture_rect(Chart.art_of(Offers.icon(who.hero.id, {"slot": slot})), Rect2(center - Vector2.ONE * 16, Vector2.ONE * 32), false, Color(0.5, 0.55, 0.8, 0.3))
			_canvas.draw_arc(center, 20.0, 0.0, TAU, 36, Color(Chart.DIM, 0.4), 1.0, true)
		else:
			_relic(who, found[0], center, 20.0)
		x += 44.0
	x += 4.0
	var rest := held.filter(func(e: Dictionary) -> bool: return e["data"].get("slot", "") == "")
	for i in mini(rest.size(), 22):
		_relic(who, rest[i], Vector2(x + (i % 11) * 34.0, at.y + 15.0 + (i / 11) * 33.0), 14.0)
	# 켜진 공명과 각성
	var words := at + Vector2(88, 74)
	for source: String in ["zenith", "awaken", "resonance"]:
		for entry in who.mods.of_source(source):
			var ink := Links.color(entry["data"]).lightened(0.4)
			var wide := Chart.strong().get_string_size(entry["data"]["name"], HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
			if words.x + wide + 20.0 > at.x + WIDE - 24.0:
				return
			Chart.star(_canvas, words + Vector2(6, -4), 4.0 if source == "resonance" else 6.0, ink)
			_canvas.draw_string(Chart.strong(), words + Vector2(14, 0), entry["data"]["name"], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, ink)
			words.x += wide + 26.0


func _relic(who: Seat, entry: Dictionary, center: Vector2, r: float) -> void:
	var data: Dictionary = entry["data"]
	Chart.medal(_canvas, center, r * 1.9, data["line"], Offers.icon(who.hero.id, data))
	_canvas.draw_arc(center, r, 0.0, TAU, 32, ModsScreen.tone_of(entry), 2.0, true)
	if entry["level"] > 1:
		_canvas.draw_string_outline(Chart.strong(), center + Vector2(r * 0.35, -r * 0.45), str(entry["level"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, 4, Chart.NIGHT)
		_canvas.draw_string(Chart.strong(), center + Vector2(r * 0.35, -r * 0.45), str(entry["level"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color.WHITE)
