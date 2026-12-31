class_name PadMenu
extends CanvasLayer
## 게임패드로 창을 다룬다. 창보다 뒤에 있는 노드라 입력을 먼저 받는다.
## A로 고르고 B로 닫는 것은 Keys.apply가 엔진의 ui_accept, ui_cancel에 단추를 넣어서 된다. 여기서는
## 왼쪽 스틱과 십자 단추로 칸 옮기기(누르고 있으면 이어서), 오른쪽 스틱으로 넘기기, 잃은 칸 되찾기, 아래의 단추 안내를 맡는다

## 누르고 있을 때 처음 이어지기까지와 그다음부터의 간격
const FIRST := 0.38
const AGAIN := 0.1
const ROLL := 1100.0
const WAYS := {Vector2.UP: &"ui_up", Vector2.DOWN: &"ui_down", Vector2.LEFT: &"ui_left", Vector2.RIGHT: &"ui_right"}
const CROSS := {JOY_BUTTON_DPAD_UP: Vector2.UP, JOY_BUTTON_DPAD_DOWN: Vector2.DOWN, JOY_BUTTON_DPAD_LEFT: Vector2.LEFT, JOY_BUTTON_DPAD_RIGHT: Vector2.RIGHT}

## ESC로 마우스를 풀어 주었다
var _let_go: bool = false
var app: App
var _pulled: Dictionary = {}
var _left: Vector2 = Vector2.ZERO
var _right: float = 0.0
var _cross: Vector2 = Vector2.ZERO
var _way: Vector2 = Vector2.ZERO
var _wait: float = 0.0
var _hint: Label


func _init(owner_app: App) -> void:
	app = owner_app
	layer = 11
	_hint = Label.new()
	_hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_hint.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_hint.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_hint.offset_right = -16.0
	_hint.offset_bottom = -6.0
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint.visible = false
	_hint.add_theme_font_override("font", Chart.strong())
	_hint.add_theme_font_size_override("font_size", 15)
	_hint.add_theme_color_override("font_color", Chart.TITLE)
	_hint.add_theme_color_override("font_outline_color", Chart.NIGHT)
	_hint.add_theme_constant_override("outline_size", 6)
	add_child(_hint)


func _input(event: InputEvent) -> void:
	# 마지막에 만진 것이 게임패드인지 키보드인지에 따라 화면의 키 이름이 바뀐다
	if event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf(event.axis_value) > 0.5):
		Keys.use_pad(true, Input.get_joy_name(event.device))
	elif event is InputEventKey or event is InputEventMouseButton or (event is InputEventMouseMotion and event.relative.length() > 3.0):
		Keys.use_pad(false)
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		_let_go = true
	elif event is InputEventMouseButton and event.pressed:
		_let_go = false
	_hold_mouse()
	if event is InputEventJoypadButton and CROSS.has(event.button_index):
		_cross = CROSS[event.button_index] if event.pressed else Vector2.ZERO
	elif event is InputEventJoypadMotion:
		match event.axis:
			JOY_AXIS_TRIGGER_LEFT, JOY_AXIS_TRIGGER_RIGHT:
				# 방아쇠는 당기고 있는 동안에도 신호가 이어진다. 처음 당긴 것만 남겨야 창이 열렸다 닫혔다 하지 않는다
				var down: bool = event.axis_value > 0.5
				if down and _pulled.get(event.axis, false):
					get_viewport().set_input_as_handled()
				_pulled[event.axis] = down
			JOY_AXIS_LEFT_X:
				_left.x = event.axis_value
			JOY_AXIS_LEFT_Y:
				_left.y = event.axis_value
			JOY_AXIS_RIGHT_Y:
				_right = event.axis_value
		if open() and event.axis in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y]:
			# 창에서는 아래의 _process가 칸을 옮긴다
			get_viewport().set_input_as_handled()


## 마우스를 창 안에 가둔다(설정 mouse_lock). ALT를 누르고 있거나, 게임을 멈췄거나, ESC를 누른 뒤 창을 다시 누를 때까지는 풀어 준다
func _hold_mouse() -> void:
	var mode := Input.MOUSE_MODE_VISIBLE
	if Keys.pad:
		mode = Input.MOUSE_MODE_HIDDEN
	elif app.save.data["settings"]["mouse_lock"] and get_window().has_focus() and not _let_go and not Input.is_key_pressed(KEY_ALT) and not (app.game != null and app.game.paused):
		mode = Input.MOUSE_MODE_CONFINED
	if Input.mouse_mode != mode:
		Input.mouse_mode = mode


## 창이나 일시정지가 떠 있는가
func open() -> bool:
	return app.screens.current != null or app.game != null and app.game.paused


func _process(delta: float) -> void:
	_hold_mouse()
	var screen := app.screens.current
	var on := Keys.pad and open()
	_tell(screen, on)
	if not on:
		_way = Vector2.ZERO
		return
	_regain(screen)
	if absf(_right) > 0.25 and screen != null:
		screen.roll(_right * ROLL * delta)
	var way := _cross
	if way == Vector2.ZERO and _left.length() > 0.55:
		way = Vector2(signf(_left.x), 0) if absf(_left.x) > absf(_left.y) else Vector2(0, signf(_left.y))
	if way != _way:
		_way = way
		_wait = FIRST
		# 십자 단추의 첫 번째는 엔진이 이미 옮겼다
		if way != Vector2.ZERO and _cross == Vector2.ZERO:
			_step(way)
	elif way != Vector2.ZERO:
		_wait -= delta
		if _wait <= 0.0:
			_wait = AGAIN
			_step(way)


func _step(way: Vector2) -> void:
	for down: bool in [true, false]:
		var event := InputEventAction.new()
		event.action = WAYS[way]
		event.pressed = down
		get_viewport().push_input(event)


## 고른 칸이 사라지거나 숨었으면 다시 고른다. 마우스로 누르다가 게임패드를 들어도 길을 잃지 않는다
func _regain(screen: Screen) -> void:
	var at := get_viewport().gui_get_focus_owner()
	if screen != null:
		if (at == null or not at.is_visible_in_tree() or not screen.is_ancestor_of(at)) and not screen.is_queued_for_deletion():
			screen.refocus()
	elif at == null or not at.is_visible_in_tree():
		app.game.hud.pause_focus.grab_focus()


func _tell(screen: Screen, on: bool) -> void:
	var at := get_viewport().gui_get_focus_owner() if on else null
	_hint.visible = at != null
	if at == null:
		return
	var words := "%s  고르기" % Keys.pad_name(["b", JOY_BUTTON_A])
	if screen == null or screen.can_cancel:
		words += "      %s  %s" % [Keys.pad_name(["b", JOY_BUTTON_B]), "닫기" if screen != null else "계속하기"]
	_hint.text = words
