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
	if app.online.active() and app.game != null:
		_draw_run()
		return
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


# --- 함께하는 탐사 ---

func _draw_run() -> void:
	var online := app.online
	if online.notice != "":
		_plate(Vector2(_canvas.size.x * 0.5, 150), online.notice, 19, Color(1.0, 0.85, 0.5))
	var shared := online.shared
	if shared == null or shared.over or not is_instance_valid(shared.game):
		return
	_draw_delay()
	if app.screens.current == null:
		_canvas.draw_string(Chart.body(), Vector2(_canvas.size.x - 232, _canvas.size.y - 14), Keys.label("peek") + ": 모두의 유물", HORIZONTAL_ALIGNMENT_RIGHT, 132, 13, Chart.DIM)
	if app.screens.current != null:
		return
	# 고르는 사람이 있으면 기다리는 까닭을 알려 준다
	var picking: PackedStringArray = []
	var watching: PackedStringArray = []
	for who in shared.run.people():
		if who == shared.game.me:
			continue
		if shared.asks.has(who.index):
			picking.append(who.name)
		if shared.waiting.has(who.index):
			watching.append(who.name)
	var late: Array = shared.run.owing().filter(func(who: Seat) -> bool: return who != shared.game.me).map(func(who: Seat) -> String: return who.name)
	if not picking.is_empty():
		_plate(Vector2(_canvas.size.x * 0.5, 112), "%s 님이 고르는 중" % ", ".join(picking), 16, Chart.SOFT)
	elif not watching.is_empty() and not shared.waiting.has(shared.mine):
		_plate(Vector2(_canvas.size.x * 0.5, 112), "%s 님이 %s 보는 중" % [", ".join(watching), "이야기를" if shared.waiting.values().any(func(v: Dictionary) -> bool: return v["tale"]) else "장면을"], 16, Chart.SOFT)
	elif not late.is_empty() and not shared.run.owes(shared.game.me):
		_plate(Vector2(_canvas.size.x * 0.5, 112), "%s 님이 아직 보상을 줍지 않았습니다" % ", ".join(late), 16, Chart.SOFT)
	# 보상을 고르며 합류를 기다리는 사람
	var coming: Array = app.link.party.members.filter(func(m: Dictionary) -> bool: return online.number(m["id"]) < 0).map(func(m: Dictionary) -> String: return m["name"])
	if not coming.is_empty():
		_canvas.draw_string(Chart.body(), Vector2(_canvas.size.x - 432, _canvas.size.y - 34), "%s 님이 합류를 준비하는 중" % ", ".join(coming), HORIZONTAL_ALIGNMENT_RIGHT, 332, 14, Chart.SOFT)
	if not shared.homes.is_empty():
		var agreed: Array = shared.run.people().filter(func(who: Seat) -> bool: return shared.homes.has(who.index))
		var count := "(%d/%d)" % [agreed.size(), shared.run.people().size()]
		var ask := "귀환에 동의했습니다. 다른 사람을 기다리는 중 " + count if shared.homes.has(shared.mine) \
			else "%s 님이 탐사선으로 귀환하자고 합니다 %s   %s 창에서 동의할 수 있습니다" % [", ".join(agreed.map(func(who: Seat) -> String: return who.name)), count, Keys.label("pause")]
		_plate(Vector2(_canvas.size.x * 0.5, 188), ask, 17, Color(0.7, 0.92, 1.0))
	if shared.votes.is_empty():
		return
	var people := shared.run.people()
	for prop: Prop in shared.game.props:
		var chosen := shared.voters(prop)
		if chosen.is_empty():
			continue
		var at := shared.game.camera_rig.camera.unproject_position(prop.position + Vector3(0, 3.3, 0))
		var left := at.x - (chosen.size() - 1) * 18.0
		for who in chosen:
			var tone := Portraits.color(who.hero.id)
			var face := Portraits.face(who.hero.id)
			_canvas.draw_circle(Vector2(left, at.y), 17.0, Color(Chart.NIGHT, 0.9))
			if face != null:
				_canvas.draw_texture_rect(face, Rect2(left - 14, at.y - 14, 28, 28), false)
			_canvas.draw_arc(Vector2(left, at.y), 16.5, 0.0, TAU, 32, tone, 2.5, true)
			left += 36.0
	var words := "갈 곳을 고른 사람 %d/%d   모두 고르면 떠납니다 (%d초)" % [shared.votes.size(), people.size(), ceili(shared.door_left)]
	if not shared.votes.has(shared.mine):
		words = ("보상을 먼저 받아 주세요   " if shared.run.owes(shared.game.me) else "갈 곳을 골라 주세요   ") + words
	_plate(Vector2(_canvas.size.x * 0.5, 74), words, 17, Color(1.0, 0.9, 0.55) if not shared.votes.has(shared.mine) else Chart.TEXT)


## 방장까지의 반응 속도. 방장에게는 가장 느린 사람의 것
func _draw_delay() -> void:
	var delay: Variant = app.link.delays.get(app.link.me)
	if app.link.hosting:
		delay = app.link.delays.values().max() if not app.link.delays.is_empty() else null
	if delay is int:
		_canvas.draw_string(Chart.body(), Vector2(_canvas.size.x - 92, _canvas.size.y - 14), "반응 " + delay_text(delay), HORIZONTAL_ALIGNMENT_RIGHT, 82, 13, delay_color(delay))


func _plate(at: Vector2, words: String, size: int, tone: Color) -> void:
	var text := Words.josa(words)
	var wide := Chart.strong().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	_canvas.draw_rect(Rect2(at.x - wide * 0.5 - 16, at.y - size - 4, wide + 32, size + 15), Color(Chart.NIGHT, 0.8))
	_canvas.draw_string(Chart.strong(), Vector2(at.x - wide * 0.5, at.y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, tone)
