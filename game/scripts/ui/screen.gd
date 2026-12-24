class_name Screen
extends Control
## 화면 하나의 공통 모양. 새 화면은 이 클래스를 잇고 build()에서 box에 내용을 넣는다.
## 단추는 add_button으로 만들면 마우스, 방향키와 Enter, 숫자키(1~9)로 쓸 수 있다.

var app: App
var screens: Screens
var box: VBoxContainer
var buttons: Array[Button] = []
## Esc로 닫을 수 있는가. 닫을 때 부를 것
var can_cancel: bool = true
var on_close: Callable = Callable()
## 전투 중에 저절로 뜨는 화면에서, 연타하던 입력이 바로 고르지 않도록 막는 시간(초)
var guard: float = 0.0
static var _theme: Theme


func build() -> void:
	pass


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	theme = shared_theme()
	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.03, 0.05, 0.72)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := PanelContainer.new()
	center.add_child(panel)
	box = VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	panel.add_child(box)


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
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", size_value)
	label.add_theme_color_override("font_color", color)
	(parent if parent != null else box).add_child(label)
	return label


func add_button(text: String, action: Callable, parent: Container = null) -> Button:
	var button := Button.new()
	button.text = text
	button.pressed.connect(action)
	(parent if parent != null else box).add_child(button)
	buttons.append(button)
	return button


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
	if guard > 0.0 and (event is InputEventKey or event is InputEventMouseButton):
		get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"pause") and can_cancel:
		get_viewport().set_input_as_handled()
		close()
	elif event is InputEventKey and event.pressed and not event.echo:
		var number: int = event.physical_keycode - KEY_1
		if number >= 0 and number < mini(buttons.size(), 9) and not buttons[number].disabled:
			get_viewport().set_input_as_handled()
			buttons[number].pressed.emit()
