class_name KeysScreen
extends Screen
## 조작 바꾸기. 단추를 누르고 새 키를 누르면 바뀐다. 이미 쓰는 키면 두 동작이 서로 맞바뀐다.
## 키보드·마우스와 게임패드의 배치를 따로 바꾼다. 게임패드만으로도 바꿀 수 있다

var _waiting: String = ""
## 기다리는 것이 게임패드의 단추인가
var _on_pad: bool = false
var _rows: Dictionary = {}
var _pad_rows: Dictionary = {}
var _note: Label


func build() -> void:
	add_title("조작 바꾸기")
	_note = add_label("", 18, Chart.SOFT)
	var grid := GridContainer.new()
	grid.columns = 6
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 5)
	box.add_child(grid)
	for title: String in ["", "키보드·마우스", "게임패드", "", "키보드·마우스", "게임패드"]:
		add_label(title, 15, Chart.DIM, grid)
	for item: Array in Keys.LIST:
		add_label(item[1], 17, Color.WHITE, grid).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_rows[item[0]] = _cell(item[0], false, grid)
		if Keys.PAD.has(item[0]):
			_pad_rows[item[0]] = _cell(item[0], true, grid)
		else:
			add_label("왼쪽 스틱", 16, Chart.DIM, grid)
	var line := HBoxContainer.new()
	line.alignment = BoxContainer.ALIGNMENT_CENTER
	line.add_theme_constant_override("separation", 14)
	box.add_child(line)
	add_button("모두 처음 배치로 되돌리기", _reset, line)
	add_button("닫기", close, line)
	_show("바꿀 칸을 고르세요. 게임패드의 오른쪽 스틱은 바라볼 곳을 정합니다.")


func _cell(action: String, on_pad: bool, grid: Control) -> Button:
	var button := add_button("", _wait.bind(action, on_pad), grid)
	button.custom_minimum_size = Vector2(128, 0)
	return button


func _show(text: String) -> void:
	_note.text = text
	for action: String in _rows:
		(_rows[action] as Button).text = "기다리는 중" if action == _waiting and not _on_pad else Keys.label(action, false)
	for action: String in _pad_rows:
		(_pad_rows[action] as Button).text = "기다리는 중" if action == _waiting and _on_pad else Keys.label(action, true)


func _wait(action: String, on_pad: bool = false) -> void:
	_waiting = action
	_on_pad = on_pad
	if on_pad:
		_show("새로 쓸 게임패드의 단추를 누르세요. 그만두려면 %s 단추나 ESC를 누르세요." % Keys.pad_name(["b", JOY_BUTTON_START]))
	else:
		_show("새로 쓸 키나 마우스 단추를 누르세요. 그만두려면 ESC를 누르세요.")


func _input(event: InputEvent) -> void:
	super._input(event)
	if _waiting == "":
		return
	if event is InputEventJoypadMotion:
		# 기다리는 동안 스틱으로 칸이 옮겨 가지 않게 한다
		get_viewport().set_input_as_handled()
		if not _on_pad or Keys.read_pad(event).is_empty():
			return
	elif not (event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton) or not event.is_pressed():
		return
	get_viewport().set_input_as_handled()
	if event is InputEventKey and event.echo:
		return
	var from_pad := event is InputEventJoypadButton or event is InputEventJoypadMotion
	var stop: bool = event is InputEventKey and event.physical_keycode == KEY_ESCAPE or event is InputEventJoypadButton and event.button_index == JOY_BUTTON_START
	if stop or from_pad != _on_pad:
		_waiting = ""
		_show("바꾸지 않았습니다.")
		return
	var data := Keys.read_pad(event) if from_pad else Keys.read(event)
	if data.is_empty():
		_show("그 단추는 다른 곳에 쓰여서 고를 수 없습니다. 다른 단추를 누르세요." if from_pad else "그 키는 다른 곳에 쓰여서 고를 수 없습니다. 다른 키를 누르세요.")
		return
	var action := _waiting
	_waiting = ""
	var settings: Dictionary = app.save.data["settings"]
	var other := Keys.assign_pad(settings["keys"], settings["pads"], action, data) if from_pad else Keys.assign(settings["keys"], action, data)
	var text := "바꾸었습니다."
	for item: Array in Keys.LIST:
		if item[0] == other:
			text = "이미 쓰던 %s라서 '%s'의 %s와 맞바꾸었습니다." % (["단추", item[1], "단추"] if from_pad else ["키", item[1], "키"])
	_show(text)


func _reset() -> void:
	app.save.data["settings"]["keys"] = {}
	app.save.data["settings"]["pads"] = {}
	Keys.apply({})
	_show("처음 배치로 되돌렸습니다.")


func close() -> void:
	app.save.write()
	super.close()
