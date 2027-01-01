class_name Screen
extends Control
## 화면 하나의 공통 모양. 새 화면은 이 클래스를 잇고 build()에서 box에 내용을 넣는다.
## 단추는 add_button으로 만들면 마우스, 방향키와 Enter, 숫자키(1~9)로 쓸 수 있다.

var app: App
var screens: Screens
var box: VBoxContainer
var buttons: Array[Button] = []
var _shade: ColorRect
var _panel: PanelContainer
var _face: TextureRect = null
var _speech: Label = null
var _ring: Ring = null
var _name: PanelContainer = null
var _terms: TermBox = null
## 대화창의 오른쪽 위에 쌓이는 선택지
var _side: VBoxContainer = null
## 카드가 있는 대화창: 이름과 말이 창의 왼쪽 끝에서 시작해 얼굴 위까지 넓게 놓인다
var wide: bool = false
## Esc로 닫을 수 있는가. 닫을 때 부를 것
var can_cancel: bool = true
var on_close: Callable = Callable()
## 전투 중에 저절로 뜨는 화면에서, 연타하던 입력이 바로 고르지 않도록 막는 시간(초)
var guard: float = 0.0
## 대화창이 화면 옆과 아래에서 떨어진 거리, 얼굴 그림의 크기, 얼굴이 있을 때 창이 시작하는 곳
const TALK_SIDE := 56.0
const TALK_BOTTOM := 40.0
const FACE_SIZE := 348.0
const FACE_LEFT := 34.0
## 얼굴과 말 사이. 얼굴 뒤의 고리는 얼굴보다 조금 넓다
const FACE_GAP := 14.0
const TALK_LEFT := 322.0
## 카드가 있는 대화창의 왼쪽 안쪽 여백
const WIDE_LEFT := 34.0


func build() -> void:
	pass


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	theme = Chart.theme()
	_shade = ColorRect.new()
	_shade.color = Color(0.015, 0.02, 0.07, 0.68)
	_shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_shade)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	_panel = PanelContainer.new()
	center.add_child(_panel)
	box = VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	_panel.add_child(box)


func add_label(text: String, size_value: int = 20, color: Color = Chart.TEXT, parent: Container = null) -> Label:
	var label := Label.new()
	label.text = Keys.say(Words.josa(text.replace("(임시) ", "")))
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", size_value)
	label.add_theme_color_override("font_color", color)
	if size_value >= 22:
		label.add_theme_font_override("font", Chart.serif())
	(parent if parent != null else box).add_child(label)
	return label


## 화면의 제목과 그 아래의 별 장식
func add_title(text: String, size_value: int = 30) -> Label:
	var group := VBoxContainer.new()
	group.add_theme_constant_override("separation", 2)
	box.add_child(group)
	var label := add_label(text, size_value, Chart.TITLE, group)
	group.add_child(Chart.Divider.new())
	return label


func add_button(text: String, action: Callable, parent: Container = null) -> Button:
	var button := Button.new()
	button.text = Keys.say(text)
	button.pressed.connect(action)
	if parent == null and _side != null:
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		parent = _side
	(parent if parent != null else box).add_child(button)
	buttons.append(button)
	return button


## 대화창 모양으로 바꾸고 이름과 말을 넣는다. 화면 아래의 넓은 창, 왼쪽에 창 밖으로 솟은 얼굴 그림.
## 이 뒤에 add_button으로 만든 단추는 창의 오른쪽 위에 선택지로 쌓인다
func speak(who: String, mood: String, title: String, text: String) -> void:
	var tint := Portraits.color(who)
	var face := Portraits.face(who, mood)
	if _panel.get_parent() != self:
		theme = Chart.theme(tint)
		_shade.color.a = 0.42
		_panel.reparent(self, false)
		_panel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
		_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
		_panel.offset_left = TALK_SIDE
		_panel.offset_right = -TALK_SIDE
		_panel.offset_top = -TALK_BOTTOM
		_panel.offset_bottom = -TALK_BOTTOM
		var style := ChartBox.plate(Chart.GOLD.lerp(tint, 0.35), 28)
		style.content_margin_top = 34
		style.content_margin_bottom = 22
		if wide:
			style.content_margin_left = WIDE_LEFT
		if face != null and not wide:
			style.content_margin_left = FACE_LEFT + FACE_SIZE - TALK_SIDE + FACE_GAP
		_panel.add_theme_stylebox_override("panel", style)
		box.custom_minimum_size.y = 92.0
		if face != null:
			# 창 → 고리 → 얼굴의 차례로 겹친다. 인물은 창 안에서 위로 솟아 있고, 아래 끝은 창 속으로 스며든다
			_ring = Ring.new(tint)
			add_child(_ring)
			_face = TextureRect.new()
			_face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			_face.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			_face.mouse_filter = Control.MOUSE_FILTER_IGNORE
			# 그림의 아래쪽 끝은 창의 색으로 스며든다
			_face.material = ShaderMaterial.new()
			(_face.material as ShaderMaterial).shader = load("res://scripts/ui/face_fade.gdshader")
			add_child(_face)
			_face.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
			_face.offset_left = FACE_LEFT
			_face.offset_right = FACE_LEFT + FACE_SIZE
			_face.offset_top = -TALK_BOTTOM - 3.0 - FACE_SIZE
			_face.offset_bottom = -TALK_BOTTOM - 3.0
		_name = PanelContainer.new()
		_name.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var tag := ChartBox.plate(tint.lightened(0.35), 4, false)
		tag.top = tint.lightened(0.12)
		tag.bottom = tint.darkened(0.08)
		tag.content_margin_left = 24
		tag.content_margin_right = 24
		_name.add_theme_stylebox_override("panel", tag)
		add_child(_name)
		_side = VBoxContainer.new()
		_side.add_theme_constant_override("separation", 8)
		_side.custom_minimum_size.x = 400
		add_child(_side)
		for part: Control in [_panel, _side, _name]:
			part.resized.connect(_settle)
	if _face != null and face != null:
		_face.texture = face
	screens.hear(who, title, text)
	for old in _name.get_children():
		_name.remove_child(old)
		old.queue_free()
	add_label(title, 22, Color(0.05, 0.05, 0.12), _name)
	_speech = add_label(text, 21)
	var label := _speech
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.x = 400.0
	label.add_theme_constant_override("line_spacing", 7)


## 창을 다시 그리지 않고 말과 표정만 바꾼다
func change_words(who: String, mood: String, title: String, text: String) -> void:
	_speech.text = Keys.say(Words.josa(text))
	_speech.modulate.a = 0.0
	create_tween().tween_property(_speech, "modulate:a", 1.0, 0.25)
	var face := Portraits.face(who, mood)
	if _face != null and face != null:
		_face.texture = face
	screens.hear(who, title, text)


## 이름표는 창의 위쪽 선에 걸치고, 선택지는 창 위에 쌓는다
func _settle() -> void:
	_name.position = _panel.position + Vector2(FACE_LEFT + FACE_SIZE - TALK_SIDE + 10.0 if _face != null and not wide else 30.0, -_name.size.y * 0.62)
	_side.position = Vector2(_panel.position.x + _panel.size.x - _side.size.x, _panel.position.y - _side.size.y - 18.0)


## 얼굴 뒤의 별자리 고리. 바깥 고리와 안쪽 별은 서로 반대로 천천히 돈다
class Ring extends Control:
	const FAR := 181.0
	var tone: Color
	var _clock: float = 0.0

	func _init(color: Color) -> void:
		tone = color
		set_anchors_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(delta: float) -> void:
		_clock += delta
		queue_redraw()

	func _draw() -> void:
		var center := Vector2(FACE_LEFT + FACE_SIZE * 0.5, size.y - TALK_BOTTOM - FACE_SIZE * 0.6)
		var turn := _clock * 0.11
		draw_circle(center, 176.0, Color(tone.darkened(0.6), 0.3))
		# 안쪽: 크고 옅은 별 하나와 그것을 잇는 고리
		for i in 8:
			var way := Vector2.from_angle(-turn * 0.8 + TAU * i / 8.0)
			var far := 158.0 if i % 2 == 0 else 104.0
			var side := way.orthogonal() * (17.0 if i % 2 == 0 else 11.0)
			draw_colored_polygon(PackedVector2Array([center + way * far, center + way * 26.0 + side, center + way * 26.0 - side]), Color(tone.lightened(0.25), 0.13 if i % 2 == 0 else 0.09))
		draw_arc(center, 128.0, 0.0, TAU, 72, Color(tone, 0.28), 1.0, true)
		draw_arc(center, 176.0, 0.0, TAU, 96, Color(tone, 0.75), 1.5, true)
		for i in 60:
			draw_circle(center + Vector2.from_angle(turn + TAU * i / 60.0) * 187.0, 1.9 if i % 5 == 0 else 1.2, Color(Chart.GOLD, 0.95 if i % 5 == 0 else 0.6))
		# 고리를 따라 도는 별들과 그 사이를 잇는 별자리 선
		var last := Vector2.ZERO
		for item: Array in [[-90.0, 10.0], [-28.0, 7.0], [36.0, 5.0], [112.0, 8.0], [-168.0, 7.0], [-131.0, 4.0]]:
			var at := center + Vector2.from_angle(deg_to_rad(item[0]) + turn) * FAR
			if last != Vector2.ZERO:
				draw_line(last, at, Color(tone.lightened(0.4), 0.2), 1.0, true)
			last = at
			Chart.star(self, at, item[1] * (1.0 + 0.16 * sin(_clock * 1.7 + item[0])))


## 연출 화면의 '꾹 눌러 건너뛰기'. 함께하는 중이면 사람 수만큼 표가 모여야 넘어간다
func add_hold(skip: Callable) -> HoldSkip:
	var people := app.link.party.members.size() if app.link != null and app.link.together() else 1
	# 탐사 중에는 함께 싸우는 사람만 센다. 합류를 기다리는 사람은 장면을 보지 않는다
	if app.online != null and app.online.shared != null and is_instance_valid(app.online.shared.game):
		people = app.online.shared.run.people().size()
	var out := HoldSkip.new(people, app.link.me if people > 1 else 0)
	out.agreed.connect(skip)
	add_child(out)
	if app.online != null and app.online.active():
		app.online.watch(out)
	return out


## 내용을 모두 비운다. 같은 화면을 다시 그릴 때 쓴다
## 목록을 다시 그린 뒤 굴린 자리를 at에 붙잡아 둔다. 글이 줄바꿈되며 길이가 몇 번에 나뉘어 정해지는데,
## 그 사이에 자리를 한 번만 되돌리면 맨 아래에서 위로 튄다. 길이가 바뀔 때마다 그리기 전에 다시 맞춘다
func hold_scroll(list: ScrollContainer, at: int) -> void:
	var bar := list.get_v_scroll_bar()
	var put := func() -> void: list.scroll_vertical = at
	var follow: bool = list.get_meta("follow", list.follow_focus)
	list.set_meta("follow", follow)
	list.follow_focus = false
	bar.changed.connect(put)
	put.call_deferred()
	for i in 4:
		if not is_inside_tree():
			return
		await get_tree().process_frame
		if not is_instance_valid(list) or not list.is_inside_tree():
			return
	bar.changed.disconnect(put)
	list.follow_focus = follow


func clear() -> void:
	for holder: Container in [box, _side]:
		if holder != null:
			for child in holder.get_children():
				holder.remove_child(child)
				child.queue_free()
	buttons.clear()


func focus_first() -> void:
	for button in buttons:
		if not button.disabled:
			button.grab_focus()
			return


## 게임패드를 쓰다가 고른 칸을 잃었을 때
func refocus() -> void:
	focus_first()


## 게임패드의 오른쪽 스틱으로 넘기기. 고른 칸이 든 목록, 없으면 처음 보이는 목록이 굴러간다
func roll(by: float) -> void:
	var node: Node = get_viewport().gui_get_focus_owner()
	while node != null and node != self and not node is ScrollContainer:
		node = node.get_parent()
	if not node is ScrollContainer:
		var lists := find_children("*", "ScrollContainer", true, false).filter(func(one: ScrollContainer) -> bool: return one.is_visible_in_tree() and one.get_v_scroll_bar().max_value > one.size.y)
		if lists.is_empty():
			return
		node = lists[0]
	(node as ScrollContainer).scroll_vertical += roundi(by)


## 이동 키(WASD)로도 고른 칸을 옮긴다. 방향키는 엔진이 옮겨 준다
func walk(event: InputEvent) -> bool:
	for item: Array in [[&"move_up", SIDE_TOP], [&"move_down", SIDE_BOTTOM], [&"move_left", SIDE_LEFT], [&"move_right", SIDE_RIGHT]]:
		if event is InputEventKey and event.is_action_pressed(item[0], true) and not event.is_action_pressed(&"ui_up", true) and not event.is_action_pressed(&"ui_down", true):
			var from := get_viewport().gui_get_focus_owner()
			var to: Control = from.find_valid_focus_neighbor(item[1]) if from != null else null
			get_viewport().set_input_as_handled()
			if to != null:
				to.grab_focus()
			return true
	return false


func close() -> void:
	screens.close()
	if on_close.is_valid():
		on_close.call()


func _process(delta: float) -> void:
	guard = maxf(guard - delta, 0.0)
	_show_terms(TermBox.held())


## SHIFT로 풀어 볼 글과 그 자리 [글, Rect2]. 화면마다 정한다
func termed() -> Array:
	return []


func _show_terms(on: bool) -> void:
	var about := termed() if on else []
	if about.is_empty():
		if _terms != null:
			_terms.visible = false
		return
	if _terms == null:
		_terms = TermBox.new()
		add_child(_terms)
	_terms.look(about[0], about[1], Words.crit_times(app.game.me.mods) if app != null and app.game != null else "3")


func _input(event: InputEvent) -> void:
	if guard > 0.0 and (event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton):
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and (event as InputEventKey).echo and (event as InputEventKey).keycode == KEY_TAB:
		# Tab을 누르고 있어도 고른 단추가 계속 옮겨 다니지 않는다
		get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if (event.is_action_pressed(&"pause") or (event is InputEventJoypadButton and event.is_action_pressed(&"ui_cancel"))) and can_cancel:
		get_viewport().set_input_as_handled()
		close()
	elif event is InputEventKey and event.pressed and not event.echo:
		var number: int = event.physical_keycode - KEY_1
		if number >= 0 and number < mini(buttons.size(), 9) and not buttons[number].disabled:
			get_viewport().set_input_as_handled()
			buttons[number].pressed.emit()
