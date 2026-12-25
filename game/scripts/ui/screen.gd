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
## Esc로 닫을 수 있는가. 닫을 때 부를 것
var can_cancel: bool = true
var on_close: Callable = Callable()
## 전투 중에 저절로 뜨는 화면에서, 연타하던 입력이 바로 고르지 않도록 막는 시간(초)
var guard: float = 0.0
static var _theme: Theme
## 대화창이 화면 옆과 아래에서 떨어진 거리, 얼굴 그림의 크기
const TALK_SIDE := 48.0
const TALK_BOTTOM := 24.0
const FACE_SIZE := 360.0


func build() -> void:
	pass


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	theme = shared_theme()
	_shade = ColorRect.new()
	_shade.color = Color(0.02, 0.03, 0.05, 0.72)
	_shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_shade)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	_panel = PanelContainer.new()
	center.add_child(_panel)
	box = VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	_panel.add_child(box)


static func shared_theme() -> Theme:
	if _theme != null:
		return _theme
	_theme = Theme.new()
	var font := SystemFont.new()
	font.font_names = PackedStringArray(["Malgun Gothic", "맑은 고딕"])
	_theme.default_font = font
	_theme.default_font_size = 20
	_theme.set_stylebox("panel", "PanelContainer", _style(Color(0.08, 0.09, 0.13, 0.97), 24))
	_theme.set_stylebox("normal", "Button", _style(Color(0.17, 0.2, 0.28), 12))
	_theme.set_stylebox("hover", "Button", _style(Color(0.26, 0.31, 0.43), 12))
	_theme.set_stylebox("pressed", "Button", _style(Color(0.12, 0.14, 0.2), 12))
	_theme.set_stylebox("disabled", "Button", _style(Color(0.12, 0.13, 0.16), 12))
	var focus := _style(Color(0, 0, 0, 0), 12)
	focus.set_border_width_all(3)
	focus.border_color = Color(1.0, 0.85, 0.35)
	_theme.set_stylebox("focus", "Button", focus)
	return _theme


static func _style(color: Color, margin: float) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_content_margin_all(margin)
	style.set_corner_radius_all(6)
	return style


func add_label(text: String, size_value: int = 20, color: Color = Color.WHITE, parent: Container = null) -> Label:
	var label := Label.new()
	label.text = Keys.say(Words.josa(text.replace("(임시) ", "")))
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", size_value)
	label.add_theme_color_override("font_color", color)
	(parent if parent != null else box).add_child(label)
	return label


func add_button(text: String, action: Callable, parent: Container = null) -> Button:
	var button := Button.new()
	button.text = Keys.say(text)
	button.pressed.connect(action)
	(parent if parent != null else box).add_child(button)
	buttons.append(button)
	return button


## 대화창 모양으로 바꾸고 이름과 말을 넣는다. 화면 아래의 넓은 창, 왼쪽에 창 밖으로 솟은 얼굴 그림
func speak(who: String, mood: String, title: String, text: String) -> void:
	var tint := Portraits.color(who)
	var face := Portraits.face(who, mood)
	if _panel.get_parent() != self:
		_shade.color.a = 0.45
		_panel.reparent(self, false)
		_panel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
		_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
		_panel.offset_left = TALK_SIDE
		_panel.offset_right = -TALK_SIDE
		_panel.offset_top = -TALK_BOTTOM
		_panel.offset_bottom = -TALK_BOTTOM
		var style := _style(Color(0.05, 0.06, 0.13, 0.96), 24)
		style.set_border_width_all(2)
		style.border_color = tint.lerp(Color(0.5, 0.52, 0.6), 0.35)
		if face != null:
			style.content_margin_left = FACE_SIZE + 8.0
		_panel.add_theme_stylebox_override("panel", style)
		box.custom_minimum_size.y = 150.0
	if face != null:
		if _face == null:
			_face = TextureRect.new()
			_face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			_face.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			_face.mouse_filter = Control.MOUSE_FILTER_IGNORE
			add_child(_face)
			_face.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
			_face.offset_left = TALK_SIDE + 2.0
			_face.offset_right = TALK_SIDE + 2.0 + FACE_SIZE
			_face.offset_top = -TALK_BOTTOM - 2.0 - FACE_SIZE
			_face.offset_bottom = -TALK_BOTTOM - 2.0
		_face.texture = face
	screens.hear(who, title, text)
	add_label(title, 26, tint).horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	var label := add_label(text, 21, Color(0.95, 0.96, 1.0))
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.x = 400.0


func focus_first() -> void:
	for button in buttons:
		if not button.disabled:
			button.grab_focus()
			return


func close() -> void:
	screens.close()
	if on_close.is_valid():
		on_close.call()


func _process(delta: float) -> void:
	guard = maxf(guard - delta, 0.0)


func _input(event: InputEvent) -> void:
	if guard > 0.0 and (event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton):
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
