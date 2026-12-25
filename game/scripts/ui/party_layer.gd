class_name PartyLayer
extends CanvasLayer
## 함께하는 동안 어느 화면에서나 보이는 것: 들어오고 나간 알림, 항구와 탐사선에서는 왼쪽 위의 일행 목록

const HOLD := 4.0

var app: App
var _canvas: Control
var _notes: Array = []


func _init(owner_app: App) -> void:
	app = owner_app
	layer = 11
	_canvas = Control.new()
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_draw_all)
	add_child(_canvas)


func _ready() -> void:
	app.link.told.connect(tell)


func tell(text: String) -> void:
	_notes.append([Words.josa(text), HOLD])
	if _notes.size() > 3:
		_notes.pop_front()


func _process(delta: float) -> void:
	for note: Array in _notes:
		note[1] -= delta
	_notes = _notes.filter(func(note: Array) -> bool: return note[1] > 0.0)
	_canvas.visible = app.link.mode != Link.Mode.OFF or not _notes.is_empty()
	if _canvas.visible:
		_canvas.queue_redraw()


## 반응 속도의 글과 색
static func delay_text(delay: Variant) -> String:
	return "%dms" % delay if delay is int else "…"


static func delay_color(delay: Variant) -> Color:
	if not delay is int:
		return Chart.DIM
	return Color(0.6, 1.0, 0.7) if delay < 80 else (Color(1.0, 0.9, 0.5) if delay < 160 else Color(1.0, 0.6, 0.5))


func _draw_all() -> void:
	# 창이 열려 있으면 제목을 가리지 않게 창 위에 마지막 것만
	var open := app.screens.current != null
	var y := 36.0 if open else 96.0
	for note: Array in (_notes.slice(-1) if open else _notes):
		var wide := Chart.strong().get_string_size(note[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
		var shade := minf(note[1], 1.0)
		var left := (_canvas.size.x - wide) * 0.5
		_canvas.draw_rect(Rect2(left - 18, y - 21, wide + 36, 32), Color(Chart.NIGHT, 0.86 * shade))
		_canvas.draw_string(Chart.strong(), Vector2(left, y), note[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(Chart.TITLE, shade))
		y += 38.0
	if open or app.game == null or not app.game.host is Home or not app.link.together() or app.link.party.members.size() < 2:
		return
	y = 40.0
	for member in app.link.party.members:
		var tone := Portraits.color(member["hero"])
		_canvas.draw_rect(Rect2(18, y - 18, 246, 28), Color(Chart.NIGHT, 0.72))
		_canvas.draw_rect(Rect2(18, y - 18, 4, 28), tone)
		_canvas.draw_string(Chart.strong(), Vector2(32, y), member["name"], HORIZONTAL_ALIGNMENT_LEFT, 120, 16, Chart.TEXT)
		_canvas.draw_string(Chart.body(), Vector2(152, y), Heroes.ALL[member["hero"]]["name"], HORIZONTAL_ALIGNMENT_LEFT, 64, 14, tone.lightened(0.4))
		if app.link.party.is_host(member["id"]):
			_canvas.draw_string(Chart.body(), Vector2(216, y), "방장", HORIZONTAL_ALIGNMENT_RIGHT, 42, 13, Chart.GOLD)
		else:
			var delay: Variant = app.link.delays.get(member["id"])
			_canvas.draw_string(Chart.body(), Vector2(210, y), delay_text(delay), HORIZONTAL_ALIGNMENT_RIGHT, 48, 13, delay_color(delay))
		y += 32.0
