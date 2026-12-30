class_name TaleScreen
extends Screen
## 모험가의 이야기를 장면으로 보여 준다: 위아래로 검은 띠가 들어오고, 풍경(Vista) 앞으로 모험가가 걸어 나와 선 뒤 말이 이어진다.
## 누르면 글이 다 나오고, 다시 누르면 다음 쪽. 스페이스를 꾹 누르면 장면 전체를 넘긴다. 화면이 없는 시험에서는 forced일 때만 뜬다

const CARD := 2.3
const BAR := 74.0
const PACE := 42.0
const OUT := 0.55
## 이야기 끝에 풍경이 아침으로 바뀌는 쪽의 수(결말만)
const EPILOGUE := {"lisha": 3}
const PLACES: Array[String] = ["starfall", "ohsone", "mutulus", "akitsu", "outer"]

## 쪽을 넘겼다. 함께할 때 아직 보고 있다고 알린다
signal moved

static var forced: bool = false

var who: String = ""
var key: String = ""
var head: String = ""
var small: String = ""
var pages: Array = []
## 함께할 때 자리를 비운 사람을 남들이 끝없이 기다리지 않게, 이만큼 손대지 않으면 저절로 닫는다. 0이면 없다
var limit: float = 0.0
var _idle: float = 0.0
var at: int = -1
var clock: float = 0.0
var hold: HoldSkip
var vista: Vista
var _typed: float = 0.0
var _since: float = 0.0
var _leaving: float = -1.0
var _art: TextureRect
var _old_art: TextureRect
var _front: Front


static func wanted() -> bool:
	return forced or Look.can_draw()


static func meet(hero: String, new_key: String) -> TaleScreen:
	var out := TaleScreen.new()
	out.who = hero
	out.key = new_key
	out.head = Tales.title(hero, new_key)
	out.pages = Tales.pages(hero, new_key)
	var number := int(new_key.substr(1))
	out.small = "%s의 이야기  ·  %s" % [Texts.NAMES[hero], Regions.ALL[number]["name"] if new_key[0] == "r" else ["", "첫 번째 귀환", "두 번째 귀환", "결말"][number]]
	return out


func build() -> void:
	can_cancel = false
	_panel.get_parent().visible = false
	_shade.color = Color.BLACK
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	vista = Vista.new(_place(0), who)
	add_child(vista)
	for i in 2:
		var art := TextureRect.new()
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		art.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		art.material = ShaderMaterial.new()
		(art.material as ShaderMaterial).shader = load("res://scripts/ui/face_fade.gdshader")
		art.modulate.a = 0.0
		add_child(art)
		if i == 0:
			_old_art = art
		else:
			_art = art
	_front = Front.new()
	_front.screen = self
	add_child(_front)
	# 함께하는 중에도 내 이야기는 나만 넘긴다
	hold = HoldSkip.new()
	hold.agreed.connect(finish)
	add_child(hold)
	_play("arrive")


func _place(page: int) -> String:
	if key == "":
		return "outer"
	if key[0] == "r":
		return PLACES[int(key.substr(1))]
	if key != "w%d" % Tales.ENDING:
		return "ship"
	return "dawn" if page >= pages.size() - int(EPILOGUE.get(who, 2)) else "light"


func _play(title: String) -> void:
	if app != null and app.game != null:
		app.game.sfx.play(title)


func finish() -> void:
	if _leaving < 0.0:
		_leaving = 0.0


func text() -> String:
	return Words.whole(Words.josa(pages[at][2])) if at >= 0 else ""


func next() -> void:
	if _leaving >= 0.0:
		return
	_idle = 0.0
	moved.emit()
	if at < 0:
		clock = maxf(clock, CARD)
		return
	if _typed < text().length():
		_typed = text().length()
		return
	if at + 1 >= pages.size():
		finish()
		return
	_turn(at + 1)


func _turn(to: int) -> void:
	at = to
	_typed = 0.0
	_since = 0.0
	var page: Array = pages[at]
	var face: Texture2D = Portraits.face(page[0], page[1]) if page[0] != "" else null
	if face != _art.texture:
		var swap := _old_art
		_old_art = _art
		_art = swap
		_art.texture = face
		_art.modulate.a = 0.0
	# 이야기의 주인은 왼쪽, 곁에서 말하는 사람은 오른쪽
	var side := 640.0
	_art.size = Vector2(side, side)
	_art.position = Vector2(34.0 if page[0] == who or who == "" else size.x - side - 34.0, size.y - side - BAR + 34.0)
	_art.flip_h = page[0] != who and who != ""
	var place := _place(at)
	if place != vista.kind:
		vista.change(place)
		_front.flash = 1.0
		_play("resonate")
	if page[0] != "":
		screens.hear(page[0], Texts.NAMES[page[0]], Words.josa(page[2]))
		_play("tick_" + String(page[0]))


func _process(delta: float) -> void:
	_idle += delta
	delta = minf(delta, 0.05)
	clock += delta
	if at < 0 and clock >= CARD:
		_turn(0)
	if at >= 0:
		_typed = minf(_typed + delta * PACE, text().length())
		_since += delta
	_art.modulate.a = move_toward(_art.modulate.a, 1.0 if _art.texture != null else 0.0, delta * 5.0)
	_old_art.modulate.a = move_toward(_old_art.modulate.a, 0.0, delta * 6.0)
	_front.flash = move_toward(_front.flash, 0.0, delta * 1.1)
	if limit > 0.0 and _idle > limit:
		finish()
	if _leaving >= 0.0:
		_leaving += delta
		if _leaving >= OUT:
			close()
			return
	_front.queue_redraw()


func _input(event: InputEvent) -> void:
	if clock > 0.4 and event.is_pressed() and not event.is_echo():
		var click := event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT
		if click or HoldSkip.is_key(event) or event.is_action_pressed("interact"):
			next()
	hold.hear(event)


func _unhandled_input(_event: InputEvent) -> void:
	pass


## 풍경과 인물 위에 덮이는 것: 검은 띠, 제목, 말
class Front extends Control:
	var screen: TaleScreen
	var flash: float = 0.0

	func _init() -> void:
		set_anchors_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _text(font: Font, at: Vector2, text: String, big: int, color: Color, align := HORIZONTAL_ALIGNMENT_LEFT, wide: float = -1.0) -> void:
		draw_string_outline(font, at, text, align, wide, big, 7, Color(0.0, 0.0, 0.03, 0.75 * color.a))
		draw_string(font, at, text, align, wide, big, color)

	func _draw() -> void:
		var come := 1.0 - pow(1.0 - clampf(screen.clock / 0.7, 0.0, 1.0), 3.0)
		if flash > 0.0:
			draw_rect(Rect2(Vector2.ZERO, size), Color(1.0, 0.97, 0.9, flash * flash))
		_card()
		if screen.at >= 0:
			_words()
		for low: bool in [false, true]:
			var tall := TaleScreen.BAR * come
			draw_rect(Rect2(0, size.y - tall if low else 0.0, size.x, tall), Color.BLACK)
			var y := size.y - tall if low else tall
			draw_line(Vector2(0, y), Vector2(size.x, y), Color(Chart.GOLD, 0.35), 1.5)
		if screen.at >= 0:
			_text(Chart.body(), Vector2(44, TaleScreen.BAR * 0.62), screen.small + "  ·  " + screen.head, 17, Color(Chart.GOLD, 0.9))
			for i in screen.pages.size():
				Chart.star(self, Vector2(size.x - 44 - (screen.pages.size() - 1 - i) * 22, TaleScreen.BAR * 0.55), 7.0 if i == screen.at else 4.5, Chart.GOLD if i <= screen.at else Color(1, 1, 1, 0.3))
		var dark := maxf(1.0 - screen.clock / 0.6, screen._leaving / TaleScreen.OUT)
		if dark > 0.0:
			draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, clampf(dark, 0.0, 1.0)))

	func _card() -> void:
		var clock := screen.clock
		var show_now := smoothstep(0.35, 0.9, clock) * (1.0 - smoothstep(TaleScreen.CARD - 0.35, TaleScreen.CARD, clock))
		if show_now <= 0.0:
			return
		var y := size.y * 0.34
		var left := 120.0 - (1.0 - smoothstep(0.35, 1.1, clock)) * 40.0
		var tone := Portraits.color(screen.who) if screen.who != "" else Chart.GOLD
		Chart.star(self, Vector2(left + 8, y - 66), 12.0, Color(tone, show_now))
		_text(Chart.body(), Vector2(left + 30, y - 58), screen.small, 22, Color(tone.lightened(0.45), show_now))
		_text(Chart.serif(), Vector2(left, y + 14), screen.head, 62, Color(1.0, 0.98, 0.93, show_now))
		draw_line(Vector2(left, y + 44), Vector2(left + 520.0 * smoothstep(0.5, 1.3, clock), y + 44), Color(tone, 0.8 * show_now), 2.0, true)

	func _words() -> void:
		var page: Array = screen.pages[screen.at]
		var whole := screen.text()
		var said := whole.left(int(screen._typed))
		var font := Chart.body()
		var tone := Portraits.color(page[0]) if page[0] != "" else Color.WHITE
		var mine: bool = page[0] == screen.who or screen.who == ""
		var come := smoothstep(0.0, 0.25, screen._since)
		# 글 뒤만 어둡게
		var top := size.y - TaleScreen.BAR - 216.0
		draw_polygon(PackedVector2Array([Vector2(0, top), Vector2(size.x, top), Vector2(size.x, size.y), Vector2(0, size.y)]), PackedColorArray([Color(0, 0, 0.03, 0), Color(0, 0, 0.03, 0), Color(0, 0, 0.03, 0.9), Color(0, 0, 0.03, 0.9)]))
		var middle: bool = page[0] == ""
		var left := size.x * 0.5 - 520.0 if middle else (640.0 if mine else 170.0)
		var wide := 1040.0 if middle else minf(size.x - 640.0 - 70.0, 980.0)
		var y := size.y - TaleScreen.BAR - 112.0
		# 줄은 다 나온 글을 기준으로 미리 나눠, 나오는 동안 글자가 옮겨 다니지 않게 한다
		var big := 26 if middle else 27
		var para := TextParagraph.new()
		para.width = wide
		para.break_flags = TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
		para.add_string(whole, font, big)
		# 세 줄이면 아래 띠에 닿지 않게 이름까지 함께 올린다
		if para.get_line_count() > 2:
			y -= 16.0
		if not middle:
			var name_text: String = Texts.NAMES[page[0]]
			_text(Chart.serif(), Vector2(left, y - 20), name_text, 30, Color(tone.lightened(0.3), come))
			var name_wide := Chart.serif().get_string_size(name_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x
			draw_line(Vector2(left + name_wide + 18, y - 30), Vector2(left + name_wide + 18 + 170.0 * come, y - 30), Color(tone, 0.55), 1.5, true)
			if not mine:
				_text(font, Vector2(left + name_wide + 30, y - 38), "통신", 14, Color(tone.lightened(0.2), 0.8 * come))
		var line_y := y + (52.0 if middle else 24.0)
		for i in para.get_line_count():
			var span := para.get_line_range(i)
			if said.length() <= span.x:
				break
			var part := said.substr(span.x, mini(span.y, said.length()) - span.x).strip_edges(false, true)
			var full := whole.substr(span.x, span.y - span.x).strip_edges(false, true)
			var x := left
			if middle:
				x = size.x * 0.5 - font.get_string_size(full, HORIZONTAL_ALIGNMENT_LEFT, -1, big).x * 0.5
			_text(font, Vector2(x, line_y), part, big, Color(0.98, 0.97, 0.94) if not middle else Color(0.86, 0.9, 1.0))
			line_y += big * 1.5
		if said.length() >= whole.length():
			var spot := Vector2(size.x - 48.0 if mine or middle else left + wide + 30.0, size.y - TaleScreen.BAR - 34.0 + sin(screen.clock * 4.0) * 3.0)
			draw_colored_polygon(PackedVector2Array([spot + Vector2(-9, -6), spot + Vector2(9, -6), spot + Vector2(0, 7)]), Chart.GOLD)
