class_name MapScreen
extends Screen
## 지도(M). 길은 문으로 걸어가서 고르고, 여기서는 보고 '갈 곳'만 정한다

var view: MapView
var _title: Label
var _about: Label
var run: RunDirector


func build() -> void:
	run = app.run
	var head := HBoxContainer.new()
	head.alignment = BoxContainer.ALIGNMENT_CENTER
	head.add_theme_constant_override("separation", 18)
	box.add_child(head)
	add_label("%s  %d번 구역" % [Regions.ALL[run.state.region]["name"], run.state.number], 24, Chart.TITLE, head)
	# 게임패드의 십자 단추는 지도를 옮기는 데 쓴다. 가진 유물은 지도를 닫고 연다
	add_button("가진 유물 (I)", _open_mods, head).visible = not Keys.pad
	add_button("닫기 (M)", close, head)
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 20)
	box.add_child(body)
	view = MapView.new()
	view.run = run
	view.custom_minimum_size = Vector2(700, 580)
	view.hovered.connect(_describe)
	view.picked.connect(_pick)
	body.add_child(view)
	var side := VBoxContainer.new()
	side.custom_minimum_size = Vector2(300, 0)
	side.add_theme_constant_override("separation", 10)
	body.add_child(side)
	_title = add_label("", 22, Chart.TITLE, side)
	_about = add_label("", 17, Chart.SOFT, side)
	for label: Label in [_title, _about]:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_about.custom_minimum_size = Vector2(300, 120)
	side.add_child(MapLegend.new())
	_describe(-1)
	if Keys.pad:
		view.start_pad()


func _describe(id: int) -> void:
	_tell(id)
	_about.text = Words.whole(_about.text)


func _tell(id: int) -> void:
	var state := run.state
	if state.region == Regions.LAST:
		_title.text = "외우주"
		_about.text = "항로 좌표를 찾았습니다. 중앙 구역에서 빛의 근원으로 갈 수 있습니다." if state.tunnels["found"] else "어느 한 통로의 끝에 항로 좌표가 있습니다. 좌표를 찾으면 빛의 근원으로 가는 길이 열립니다."
		return
	if id < 0:
		_title.text = "항로 지도"
		_about.text = "십자 단추나 왼쪽 스틱으로 구역을 옮겨 가며 설명을 볼 수 있습니다. %s 단추를 누르면 목적지로 정해지고, 그쪽으로 가는 문에 ▶ 표시가 나타납니다. 지도는 오른쪽 스틱으로도 움직일 수 있습니다." % Keys.pad_name(["b", JOY_BUTTON_A]) if Keys.pad else "구역에 마우스를 올리면 설명을 볼 수 있습니다. 구역을 누르면 목적지로 정해지고, 그쪽으로 가는 문에 ▶ 표시가 나타납니다. 지도는 휠이나 위아래 키로 움직일 수 있고, 잡고 끌어도 됩니다."
		return
	var node: Dictionary = state.map["nodes"][id]
	var icon := RunMap.icon(node)
	_title.text = MapIcons.NAMES[icon]
	_about.text = MapIcons.ABOUT[icon]
	if node["kind"] == "boss":
		_title.text = "보스: " + run.boss_name()
	elif node["kind"] == "fight":
		var spec := run.door_to(id)
		if not spec.is_empty():
			_about.text += "\n보상: " + Rewards.title(spec["reward"])
		elif not state.trail.has(id):
			_about.text += "\n보상: " + ("탐사선에 가져가는 보상" if node["blue"] else "이번 탐사에 쓰는 보상")
	if id == state.node:
		_about.text += "\n지금 있는 곳입니다."
	elif state.trail.has(id):
		_about.text += "\n이미 지나온 곳입니다."
	elif not RunMap.reaches(state.map, state.node, id):
		_about.text += "\n이제는 갈 수 없는 곳입니다."


func _pick(id: int) -> void:
	run.set_goal(id)
	view.queue_redraw()


func _open_mods() -> void:
	screens.open(ModsScreen.new())


func _input(event: InputEvent) -> void:
	if (event is InputEventJoypadButton or event is InputEventAction) and _pad(event):
		get_viewport().set_input_as_handled()
		return
	if (event.is_action(&"map") or event.is_action(&"relic_list")) and not Keys.steers(event):
		# 누르고 있을 때 되풀이되는 것도 여기서 삼킨다. 놓아두면 단추의 포커스가 왔다 갔다 한다
		get_viewport().set_input_as_handled()
		if event.is_action_pressed(&"map"):
			close()
		elif event.is_action_pressed(&"relic_list"):
			_open_mods()
	elif [&"ui_up", &"ui_down", &"move_up", &"move_down"].any(func(action: StringName) -> bool: return event.is_action(action)):
		# 지도를 굴리는 키. 움직이는 일은 MapView가 한다
		get_viewport().set_input_as_handled()


## 게임패드: 십자 단추와 왼쪽 스틱으로 구역을 옮겨 가며 보고, A로 목적지를 정한다
func _pad(event: InputEvent) -> bool:
	if run.state.region == Regions.LAST:
		return false
	for way: Vector2 in PadMenu.WAYS:
		if event.is_action(PadMenu.WAYS[way]):
			if event.is_pressed():
				view.step(way)
			return true
	if event.is_action(&"ui_accept"):
		if event.is_pressed() and view.hover >= 0:
			_pick(view.hover)
		return true
	return false


func focus_first() -> void:
	if Keys.pad and run.state.region != Regions.LAST:
		view.focus_mode = Control.FOCUS_ALL
		view.grab_focus()
	else:
		super()


func roll(by: float) -> void:
	view.move(by)


## 그림의 뜻
class MapLegend extends Control:
	const SHOWN := ["fight", "skull", "mid", "shop", "fountain", "garden", "mystery", "boss"]

	func _init() -> void:
		custom_minimum_size = Vector2(300, 330)

	func _draw() -> void:
		var font := get_theme_default_font()
		for i in SHOWN.size():
			MapIcons.draw(self, SHOWN[i], Vector2(16, 18 + i * 31), 11.0, Color(0.9, 0.92, 1.0))
			draw_string(font, Vector2(42, 24 + i * 31), MapIcons.NAMES[SHOWN[i]], HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(0.8, 0.83, 0.9))
		for item: Array in [[Rewards.GOLD_COLOR, "이번 탐사에 쓰는 보상"], [Rewards.BLUE_COLOR, "탐사선에 가져가는 보상"]]:
			var y := 274.0 if item[0] == Rewards.GOLD_COLOR else 303.0
			draw_arc(Vector2(16, y), 9.0, 0.0, TAU, 24, item[0], 3.0, true)
			draw_string(font, Vector2(42, y + 6), item[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 17, item[0])
