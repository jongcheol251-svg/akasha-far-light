class_name KeysScreen
extends Screen
## 조작 바꾸기. 단추를 누르고 새 키를 누르면 바뀐다. 이미 쓰는 키면 두 동작이 서로 맞바뀐다

var _waiting: String = ""
var _rows: Dictionary = {}
var _note: Label


func build() -> void:
	add_label("조작 바꾸기", 30, Color(1.0, 0.9, 0.55))
	_note = add_label("", 18, Color(0.85, 0.88, 0.95))
	var grid := GridContainer.new()
	grid.columns = 6
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 8)
	box.add_child(grid)
	for title: String in ["", "키보드·마우스", "게임패드", "", "키보드·마우스", "게임패드"]:
		add_label(title, 15, Color(0.65, 0.7, 0.8), grid)
	for item: Array in Keys.LIST:
		add_label(item[1], 19, Color.WHITE, grid).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		var button := add_button("", _wait.bind(item[0]), grid)
		button.custom_minimum_size = Vector2(150, 0)
		_rows[item[0]] = button
		add_label(Keys.PAD[item[0]][2] if Keys.PAD.has(item[0]) else "왼쪽 스틱", 17, Color(0.7, 0.75, 0.85), grid)
	add_button("처음 배치로 되돌리기", _reset)
	add_button("닫기", close)
	_show("바꿀 키를 고르세요.")


func _show(text: String) -> void:
	_note.text = text
	for action: String in _rows:
		(_rows[action] as Button).text = "누를 키를 기다리는 중" if action == _waiting else Keys.label(action, false)


func _wait(action: String) -> void:
	_waiting = action
	_show("새로 쓸 키나 마우스 단추를 누르세요. 그만두려면 ESC를 누르세요.")


func _input(event: InputEvent) -> void:
	super._input(event)
	if _waiting == "" or not (event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton) or not event.is_pressed():
		return
	get_viewport().set_input_as_handled()
	if event is InputEventKey and event.echo:
		return
	var action := _waiting
	if event is InputEventJoypadButton or (event is InputEventKey and event.physical_keycode == KEY_ESCAPE):
		_waiting = ""
		_show("바꾸지 않았습니다.")
		return
	var data := Keys.read(event)
	if data.is_empty():
		_show("그 키는 다른 곳에 쓰여서 고를 수 없습니다. 다른 키를 누르세요.")
		return
	_waiting = ""
	var other := Keys.assign(app.save.data["settings"]["keys"], action, data)
	var text := "바꾸었습니다."
	for item: Array in Keys.LIST:
		if item[0] == other:
			text = "이미 쓰던 키라서 '%s'의 키와 맞바꾸었습니다." % item[1]
	_show(text)


func _reset() -> void:
	app.save.data["settings"]["keys"] = {}
	Keys.apply({})
	_show("처음 배치로 되돌렸습니다.")


func close() -> void:
	app.save.write()
	super.close()
