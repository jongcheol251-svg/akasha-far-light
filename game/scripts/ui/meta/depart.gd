extends Screen
## 출발 장치: 함께 떠날 모험가를 고른다. 아직 합류하지 않은 사람은 어둡게, 조건과 함께 보인다

const CARD := Vector2(116, 132)

var chosen: String = ""


func build() -> void:
	if chosen == "":
		chosen = app.save.data["hero"]
	add_title("누구와 떠날까요?")
	var open := MetaRules.heroes(app.save)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	box.add_child(row)
	for id: String in Heroes.ALL:
		row.add_child(_card(id, id in open))
	_details(chosen, chosen in open)
	var line := HBoxContainer.new()
	line.alignment = BoxContainer.ALIGNMENT_CENTER
	line.add_theme_constant_override("separation", 16)
	box.add_child(line)
	var start := add_button("%s(으)로 출발하기" % Heroes.ALL[chosen]["name"], _start, line)
	start.text = Words.josa(start.text)
	start.disabled = not chosen in open
	var swap := add_button("탐사선에서 이 모험가로 바꾸기", _swap, line)
	swap.disabled = not chosen in open or chosen == app.save.data["hero"]
	add_button("닫기", close, line)
	# 출발 단추에 먼저 초점이 가게 한다
	buttons.push_front(buttons.pop_at(buttons.find(start)))


func _card(id: String, open: bool) -> Button:
	var tone := Portraits.color(id)
	var button := Button.new()
	button.custom_minimum_size = CARD
	button.icon = Portraits.face(id)
	button.expand_icon = true
	button.text = Heroes.ALL[id]["name"]
	button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	button.add_theme_font_size_override("font_size", 16)
	button.modulate = Color.WHITE if open else Color(0.42, 0.42, 0.5)
	button.add_theme_font_override("font", Chart.serif())
	for state: String in ["normal", "hover", "pressed", "focus"]:
		var style := ChartBox.plate(tone if id == chosen or state != "normal" else Color(tone, 0.35), 6, id == chosen and state == "normal")
		style.top = tone.darkened(0.55 if id == chosen else 0.78)
		style.top.a = 0.0 if state == "focus" else 1.0
		style.bottom.a = 0.0 if state == "focus" else 1.0
		button.add_theme_stylebox_override(state, style)
	button.pressed.connect(func() -> void:
		chosen = id
		_redraw())
	buttons.append(button)
	return button


func _details(id: String, open: bool) -> void:
	var data: Dictionary = Heroes.ALL[id]
	var tone := Portraits.color(id)
	add_label("%s   %s" % [data["name"], data["line"]], 21, tone.lightened(0.2))
	if not open:
		var need: Dictionary = Companions.REQUESTS[id]
		add_label("아직 모험단에 합류하지 않았습니다.   %s %d / %d" % [need["what"], mini(Companions.counted(app.save, id), need["need"]), need["need"]], 17, Color(1.0, 0.75, 0.45))
	else:
		add_label("다루기 %s   장비 형태 '%s'" % [data["level"], Heroes.FORMS[app.save.data["form"] if id == app.save.data["hero"] else app.save.data["form_by"].get(id, data["forms"][0])]["name"]], 16, Color(0.7, 0.74, 0.82))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 24)
	grid.add_theme_constant_override("v_separation", 10)
	box.add_child(grid)
	for skill: Array in data["skills"]:
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 12)
		grid.add_child(line)
		var art := TextureRect.new()
		art.texture = load("res://assets/icons/%s_%s.png" % [id, skill[0]])
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.custom_minimum_size = Vector2(64, 64)
		art.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		line.add_child(art)
		var texts := VBoxContainer.new()
		line.add_child(texts)
		add_label("%s   %s" % [skill[1], skill[2]], 17, Color(1.0, 0.92, 0.65), texts).horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		var note := add_label(Words.whole(skill[3]), 15, Color(0.82, 0.85, 0.92), texts)
		note.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		note.custom_minimum_size = Vector2(470, 44)
	if data.has("timing"):
		add_label("박자  " + data["timing"], 15, Color(0.75, 0.9, 1.0))


func _redraw() -> void:
	clear()
	build()
	focus_first()


func _start() -> void:
	MetaRules.pick_hero(app.save, chosen)
	app.save.write()
	app.start_run()


func _swap() -> void:
	MetaRules.pick_hero(app.save, chosen)
	app.save.write()
	app.go_ship()
