class_name SettingsScreen
extends Screen


func build() -> void:
	add_title("설정")
	box.add_theme_constant_override("separation", 5)
	var sliders := GridContainer.new()
	sliders.columns = 2
	sliders.add_theme_constant_override("h_separation", 36)
	box.add_child(sliders)
	_slider("전체 음량", "volume", sliders)
	_slider("음악", "music", sliders)
	_slider("효과음", "sfx", sliders)
	_slider("화면 흔들림", "shake", sliders)
	_effects("내 이펙트", "fx", "fx_dim", sliders)
	_effects("동료 이펙트", "mate_fx", "mate_fx_dim", sliders)
	_effects("적 공격 예고 문구", "cry", "cry_dim", sliders)
	var pair := HBoxContainer.new()
	pair.add_theme_constant_override("separation", 60)
	box.add_child(pair)
	for item: Array in [["numbers", "적에게 준 피해를 숫자로 보이기"], ["flash", "피해를 받을 때 화면 번쩍임"]]:
		var choice := CheckButton.new()
		choice.text = item[1]
		choice.button_pressed = app.save.data["settings"][item[0]]
		choice.toggled.connect(func(on: bool) -> void: _change(item[0], on))
		pair.add_child(choice)
	var assist := CheckButton.new()
	assist.text = "도움 모드: 받는 피해가 20% 줄어들고, 쓰러질 때마다 2%씩 더 줄어듭니다. (최대 80%)"
	assist.button_pressed = app.save.data["settings"]["assist"]
	assist.toggled.connect(func(on: bool) -> void: _change("assist", on))
	box.add_child(assist)
	for item: Array in [["mouse_lock", "마우스를 게임 창 안에 가두기: ESC나 ALT를 누르면 풀립니다."], ["light", "가벼운 화면: 게임이 끊길 때 켜세요. 배경이 조금 거칠어지고 훨씬 부드럽게 움직입니다."], ["dots", "2.5D 도트 화면 (게임 중 F2)"], ["low_camera", "낮은 카메라 (2.5D 화면에서만, 게임 중 F3)"]]:
		var choice := CheckButton.new()
		choice.text = item[1]
		choice.button_pressed = app.save.data["settings"][item[0]]
		choice.toggled.connect(func(on: bool) -> void: _change(item[0], on))
		box.add_child(choice)
	for item: Array in [["easy_timing", "박자 넉넉하게: 알맞은 때에 눌러 덤을 얻는 시간이 1.5배로 길어집니다."], ["chat", "보든의 방송 채팅창 보이기"], ["lesson", "처음 쓰는 모험가의 조작 안내 보이기"], ["skip_vs", "보스와 지역의 등장 연출 건너뛰기"],
			["open_all", "의뢰서 없이 모든 모험가로 출발하기"]]:
		var choice := CheckButton.new()
		choice.text = item[1]
		choice.button_pressed = app.save.data["settings"][item[0]]
		choice.toggled.connect(func(on: bool) -> void: _change(item[0], on))
		box.add_child(choice)
	var line := HBoxContainer.new()
	line.alignment = BoxContainer.ALIGNMENT_CENTER
	line.add_theme_constant_override("separation", 12)
	box.add_child(line)
	add_button("조작 바꾸기", _open_keys, line)
	# 문제가 생겼을 때 보내 줄 기록(godot.log)과 저장 파일이 있는 곳
	add_button("저장과 오류 기록 폴더 열기", func() -> void: OS.shell_open(ProjectSettings.globalize_path("user://")), line)
	add_button("닫기", close, line)


func _slider(title: String, key: String, holder: Container) -> void:
	var row := HBoxContainer.new()
	holder.add_child(row)
	var label := add_label(title, 20, Chart.TEXT, row)
	label.custom_minimum_size.x = 110
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	var slider := HSlider.new()
	slider.max_value = 1.0
	slider.step = 0.05
	slider.value = app.save.data["settings"][key]
	slider.custom_minimum_size = Vector2(260, 32)
	slider.value_changed.connect(func(v: float) -> void: _change(key, v))
	row.add_child(slider)


## 켜고 끄는 단추와 흐림 정도. 끄면 흐림은 고를 수 없다
func _effects(title: String, key: String, dim: String, holder: Container) -> void:
	var choice := CheckButton.new()
	choice.text = title
	choice.button_pressed = app.save.data["settings"][key]
	holder.add_child(choice)
	var row := HBoxContainer.new()
	holder.add_child(row)
	var label := add_label("", 20, Chart.TEXT, row)
	label.custom_minimum_size.x = 110
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	var slider := HSlider.new()
	slider.max_value = 0.9
	slider.step = 0.1
	slider.value = app.save.data["settings"][dim]
	slider.custom_minimum_size = Vector2(260, 32)
	row.add_child(slider)
	var show_now := func() -> void:
		slider.editable = choice.button_pressed
		label.text = "흐림 %d%%" % roundi(slider.value * 100.0) if choice.button_pressed else "꺼짐"
	show_now.call()
	choice.toggled.connect(func(on: bool) -> void:
		_change(key, on)
		show_now.call())
	slider.value_changed.connect(func(v: float) -> void:
		_change(dim, v)
		show_now.call())


func _change(key: String, value: Variant) -> void:
	app.save.data["settings"][key] = value
	app.apply_settings()


func _open_keys() -> void:
	app.save.write()
	var screen := KeysScreen.new()
	var back := on_close
	# 이 화면은 곧 사라지므로 앱을 따로 붙들어 둔다
	var to := app
	screen.on_close = func() -> void: to.open_settings(back)
	screens.open(screen)


func close() -> void:
	app.save.write()
	super.close()
