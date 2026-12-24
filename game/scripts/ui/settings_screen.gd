class_name SettingsScreen
extends Screen


func build() -> void:
	add_label("설정", 30, Color(1.0, 0.9, 0.55))
	_slider("전체 음량", "volume")
	_slider("음악", "music")
	_slider("효과음", "sfx")
	_slider("화면 흔들림", "shake")
	var flash := CheckButton.new()
	flash.text = "맞을 때 번쩍임"
	flash.button_pressed = app.save.data["settings"]["flash"]
	flash.toggled.connect(func(on: bool) -> void: _change("flash", on))
	box.add_child(flash)
	var assist := CheckButton.new()
	assist.text = "도움 모드: 받는 피해 -20% (쓰러질 때마다 -2%p 더, 최대 80%)"
	assist.button_pressed = app.save.data["settings"]["assist"]
	assist.toggled.connect(func(on: bool) -> void: _change("assist", on))
	box.add_child(assist)
	add_button("닫기", close)


func _slider(title: String, key: String) -> void:
	var row := HBoxContainer.new()
	box.add_child(row)
	add_label(title, 20, Color.WHITE, row).custom_minimum_size.x = 150
	var slider := HSlider.new()
	slider.max_value = 1.0
	slider.step = 0.05
	slider.value = app.save.data["settings"][key]
	slider.custom_minimum_size = Vector2(260, 32)
	slider.value_changed.connect(func(v: float) -> void: _change(key, v))
	row.add_child(slider)


func _change(key: String, value: Variant) -> void:
	app.save.data["settings"][key] = value
	app.apply_settings()


func close() -> void:
	app.save.write()
	super.close()
