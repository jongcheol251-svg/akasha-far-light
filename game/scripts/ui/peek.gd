class_name Peek
extends CanvasLayer
## 누르고 있는 동안(V)만 모두의 유물을 한눈에 보여 준다. 게임은 멈추지 않고 그대로 움직이고 싸울 수 있다.
## 하나하나의 설명은 유물 현황(I)에서 본다

const ROW := 86.0
const WIDE := 780.0

## 시험과 화면 찍기용: 누르지 않아도 보인다
static var forced: bool = false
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
	return (forced or Input.is_action_pressed(&"peek")) and app.run != null and app.screens.current == null and app.game != null and not app.game.paused and not app.run.over


func _process(_delta: float) -> void:
	_canvas.visible = wanted()
	shown = _canvas.visible
	if _canvas.visible:
		_canvas.queue_redraw()


func _draw_all() -> void:
	var seats: Array = app.game.seats.filter(func(who: Seat) -> bool: return not who.away and who.hero != null)
	var left := (_canvas.size.x - WIDE) * 0.5
	var y := 92.0
	_canvas.draw_rect(Rect2(left, y, WIDE, ROW * seats.size() + 12.0), Color(Chart.NIGHT, 0.88))
	_canvas.draw_rect(Rect2(left, y, WIDE, ROW * seats.size() + 12.0), Color(Chart.GOLD, 0.5), false, 1.0)
	y += 6.0
	for who: Seat in seats:
		_row(who, Vector2(left + 10.0, y))
		y += ROW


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
	for source: String in ["awaken", "resonance"]:
		for entry in who.mods.of_source(source):
			var ink := Links.color(entry["data"]).lightened(0.4)
			var wide := Chart.strong().get_string_size(entry["data"]["name"], HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
			if words.x + wide + 20.0 > at.x + WIDE - 24.0:
				return
			Chart.star(_canvas, words + Vector2(6, -4), 6.0 if source == "awaken" else 4.0, ink)
			_canvas.draw_string(Chart.strong(), words + Vector2(14, 0), entry["data"]["name"], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, ink)
			words.x += wide + 26.0


func _relic(who: Seat, entry: Dictionary, center: Vector2, r: float) -> void:
	var data: Dictionary = entry["data"]
	Chart.medal(_canvas, center, r * 1.9, data["line"], Offers.icon(who.hero.id, data))
	_canvas.draw_arc(center, r, 0.0, TAU, 32, ModsScreen.tone_of(entry), 2.0, true)
	if entry["level"] > 1:
		_canvas.draw_string_outline(Chart.strong(), center + Vector2(r * 0.35, -r * 0.45), str(entry["level"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, 4, Chart.NIGHT)
		_canvas.draw_string(Chart.strong(), center + Vector2(r * 0.35, -r * 0.45), str(entry["level"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color.WHITE)
