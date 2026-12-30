extends SceneTree
## 유물 도감과 유물 현황, 훑어보기 시험. 혼자와 넷이서 함께하는 탐사 모두에서 연다.
## 실행: … --headless --fixed-fps 60 --path game --script res://tests/run_codex_tests.gd [-- lines album status party]

var folder := "user://test_codex_%d/" % OS.get_process_id()
var checks: int = 0
var failures: int = 0
var app: App


func _initialize() -> void:
	_go()


func _go() -> void:
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_IGNORE
	root.content_scale_size = Vector2i(1280, 720)
	DirAccess.make_dir_recursive_absolute(folder)
	await process_frame
	var only := OS.get_cmdline_user_args()
	for test: Callable in [_t_lines, _t_album, _t_status, _t_party]:
		var section := test.get_method().trim_prefix("_t_")
		if only.is_empty() or section in only:
			await test.call()
			print("[%s] 끝" % section)
	for file in DirAccess.get_files_at(folder):
		DirAccess.remove_absolute(folder + file)
	DirAccess.remove_absolute(folder)
	print("검사 %d개, 실패 %d개" % [checks, failures])
	OS.delay_msec(200)
	await process_frame
	quit(1 if failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("실패 %s" % what)


func _open(heroes: Array) -> void:
	app = (load("res://scenes/app.tscn") as PackedScene).instantiate()
	app.save_path = folder + "save.json"
	root.add_child(app)
	await process_frame
	app.save.wipe()
	app.save.data["settings"]["lesson"] = false
	var state := Loadout.new_run(app.save, 4)
	state.kits[0].hero = heroes[0]
	for i in range(1, heroes.size()):
		var mate := Loadout.new_run(Save.new(""), 5).kit
		mate.hero = heroes[i]
		mate.save = Save.new("")
		mate.name = "동료%d" % i
		state.add(mate)
	app._open_run(state)
	app.screens.close()


func _shut() -> void:
	app.run.over = true
	app.game.sfx.stop_all()
	root.remove_child(app)
	app.queue_free()
	await process_frame


func _words(node: Node) -> String:
	var out := ""
	for child: Label in node.find_children("*", "Label", true, false):
		out += child.text + "\n"
	for child: RichTextLabel in node.find_children("*", "RichTextLabel", true, false):
		out += child.get_parsed_text() + "\n"
	# 낱말이 끊기지 않게 넣은 보이지 않는 글자를 뺀다
	return out.replace("\u2060", "")


func _tap(action: StringName) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	Input.parse_input_event(event)
	await process_frame
	event = event.duplicate()
	event.pressed = false
	Input.parse_input_event(event)
	await process_frame


# --- 말 ---

func _t_lines() -> void:
	var said := {}
	for id: String in Relics.ALL:
		var data: Dictionary = Relics.ALL[id]
		var lines := CodexLines.of_relic(id)
		if data["line"] == "far":
			_check(lines.is_empty(), "먼 빛은 말이 없음: " + id)
			continue
		_check(lines.size() == (2 if data.has("line2") else 1), "말이 있음: " + id)
		for line: Array in lines:
			_line(line, id)
			_check(not said.has(line[2]), "같은 말이 두 번 나오지 않음: " + id)
			said[line[2]] = true
	for id: String in CodexLines.RELICS:
		_check(Relics.ALL.has(id), "없는 유물의 말: " + id)
	for who: String in ["lisha", "louis", "rubelia", "sirius", "baekha", "boden", "robin", "bryn", "florain", "cheshire", "iskazena"]:
		var faces := {}
		for rarity in 4:
			var line := CodexLines.of_grade(who, rarity)
			_line(line, "%s 등급 %d" % [who, rarity])
			faces[line[1]] = true
		_check(faces.size() == 4, "등급마다 표정이 다름: " + who)
		_line([who] + CodexLines.UNSEEN[who], who + " 못 찾음")
	for line: String in Links.AWAKEN:
		_check(CodexLines.AWAKENED.has(line), "각성의 말: " + line)


func _line(line: Array, what: String) -> void:
	_check(line.size() == 3 and ResourceLoader.exists(Portraits.FOLDER % [line[0], line[1]]), "표정 그림이 있음: %s %s" % [what, line])
	_check(String(line[2]).length() >= 6 and String(line[2]).length() <= 64, "길이 %d: %s" % [String(line[2]).length(), what])


# --- 도감 ---

func _t_album() -> void:
	await _open(["louis"])
	var album: Dictionary = app.save.data["album"]
	album["relics"] = {"storm_attack": 1, "duo_storm_bond": 1}
	album["links"] = {"resonance:storm_bond": 1}
	app.open_station("album", {})
	await process_frame
	var screen: Variant = app.screens.current
	_check(screen.tabs.size() == 15, "책갈피 열다섯")
	var seen := {}
	for page: String in screen.tabs:
		screen.turn(page)
		await process_frame
		for cell: RelicCell in screen.cells:
			seen[cell.id] = true
			screen.pick(cell.id)
			var text := _words(screen.sheet)
			_check(text.contains(Relics.ALL[cell.id]["name"]), "이름: " + cell.id)
			_check(not text.contains("{"), "빈칸이 남지 않음: " + cell.id)
			_check(cell.unseen == not album["relics"].has(cell.id), "찾은 것과 못 찾은 것: " + cell.id)
			_check(screen.grades.visible == (cell.id == "storm_attack"), "등급 단추는 찾은 것 가운데 등급이 있는 것에만: " + cell.id)
	_check(seen.size() == Relics.ALL.size(), "모든 유물이 도감에 있음 %d / %d" % [seen.size(), Relics.ALL.size()])
	# 등급을 바꾸면 수치와 말이 함께 바뀐다
	screen.turn("louis")
	screen.pick("storm_attack")
	var before := _words(screen.sheet)
	screen._set_grade(3)
	_check(_words(screen.sheet) != before, "신화 등급의 수치")
	for id: String in Links.RESONANCE:
		screen.pick_link("resonance", id)
		var text := _words(screen.sheet)
		_check(text.contains(Links.RESONANCE[id]["name"]) == (id == "storm_bond"), "켜 본 공명만 이름이 보임: " + id)
		for group: Array in Links.RESONANCE[id]["needs"]:
			for one: String in group:
				_check(text.contains(Relics.ALL[one]["name"]), "조건은 언제나 보임: %s %s" % [id, one])
	for line: String in Links.AWAKEN:
		screen.pick_link("awaken", line)
		_check(_words(screen.sheet).contains(Links.AWAKEN[line]["name"]), "각성은 처음부터 보임: " + line)
	await _tap(&"ui_page_down")
	_check(screen.page != "louis", "페이지 키로 다음 장")
	await _shut()


# --- 유물 현황 ---

func _t_status() -> void:
	for hero: String in Heroes.ALL:
		await _open([hero])
		var mods: Mods = app.game.me.mods
		for id: String in ["storm_attack", "bond_q", "storm_cloud", "storm_swell", "storm_double", "tide_pound"]:
			mods.attach("relic", id, {"rarity": 1, "level": 2})
		await _tap(&"relic_list")
		var screen: Variant = app.screens.current
		_check(screen is ModsScreen, "I키로 열림: " + hero)
		_check(screen._faces.is_empty(), "혼자면 사람 단추가 없음")
		_check(screen.cells.size() == Relics.SLOTS.size() + 4, "기술 칸과 지닌 유물 넷: %d" % screen.cells.size())
		_check(screen.board.links.size() == 1, "켜진 공명 하나가 이어짐")
		_check(screen._note.text.contains("유물 6개") and screen._note.text.contains("공명 1"), "세어 알림: " + screen._note.text)
		for cell: RelicCell in screen.cells:
			cell.grab_focus()
			await process_frame
			var text := _words(screen.sheet)
			_check(not text.contains("{") and text.length() > 5, "설명: %s %s" % [hero, cell.id])
			if cell.id != "":
				_check(text.contains("레벨 2") and text.contains("희귀"), "등급과 레벨: " + cell.id)
		screen._pick("relic", "storm_attack")
		_check(_words(screen.sheet).contains(Links.RESONANCE["storm_bond"]["name"]), "켜진 공명의 이름")
		_check(screen.cells.filter(func(c: RelicCell) -> bool: return c.id == "bond_q").size() == 1, "짝이 판에 있음")
		# 보고 있는 동안 바뀌면 따라 바뀐다. 고른 것은 그대로다
		mods.attach("relic", "storm_bounce")
		mods.attach("relic", "storm_static")
		await create_timer(0.35).timeout
		_check(screen.cells.size() == Relics.SLOTS.size() + 6 and screen._note.text.contains("각성 1"), "바로 바뀜: " + screen._note.text)
		_check(screen._picked == ["relic", "storm_attack"], "고른 것은 그대로")
		for sort: String in ["rarity", "got", "who"]:
			ModsScreen.sort = sort
			screen.refill()
			_check(screen.cells.size() == Relics.SLOTS.size() + 6, "정렬해도 빠지지 않음: " + sort)
		await _tap(&"relic_list")
		_check(app.screens.current == null, "I키로 닫힘")
		await _shut()


# --- 함께하는 탐사 ---

func _t_party() -> void:
	await _open(["louis", "robin", "baekha", "bryn"])
	var seats: Array = app.game.seats
	_check(seats.size() == 4, "네 사람")
	seats[1].mods.attach("relic", "frost_attack", {"rarity": 2, "level": 3})
	seats[1].mods.attach("relic", "storm_static")
	await _tap(&"relic_list")
	var screen: Variant = app.screens.current
	_check(screen is ModsScreen and screen._faces.size() == 4 and screen.who == app.game.me, "내 것부터 보임")
	var mine: String = Words.hero
	screen.look_at(seats[1])
	_check(screen._note.text.contains("동료1") and screen._note.text.contains("유물 2개"), "아군의 이름과 수: " + screen._note.text)
	_check(screen._note.text.contains("공명 1"), "아군의 공명: " + screen._note.text)
	screen._pick("relic", "frost_attack")
	var text := _words(screen.sheet)
	_check(text.contains("영웅") and text.contains("레벨 3"), "아군의 등급과 레벨")
	_check(Words.hero == mine, "내 말투와 기술 이름은 그대로")
	seats[1].mods.attach("relic", "frost_soul")
	await create_timer(0.35).timeout
	_check(screen._note.text.contains("유물 3개"), "아군이 얻으면 바로 보임: " + screen._note.text)
	await _tap(&"ui_page_down")
	_check(screen.who == seats[2], "페이지 키로 다음 사람")
	seats[2].hero.dead = true
	await process_frame
	seats[2].hero.dead = false
	_check(not app.game.paused or app.game.seats.size() == 1, "함께하는 탐사는 멈추지 않음")
	app.screens.close()
	await process_frame
	# 훑어보기: 누르는 동안만 보이고 게임을 멈추지 않는다
	var peek: Peek = null
	for child in app.get_children():
		if child is Peek:
			peek = child
	_check(peek != null and not peek._canvas.visible, "누르지 않으면 보이지 않음")
	Input.action_press(&"peek")
	await process_frame
	await process_frame
	_check(peek._canvas.visible and not app.game.paused and app.screens.current == null, "누르는 동안 보임")
	Input.action_release(&"peek")
	await process_frame
	await process_frame
	_check(not peek._canvas.visible, "떼면 사라짐")
	# 조력자: Tab을 누르는 동안. 지도는 열리지 않는다
	app.run.state.pinned = app.run.state.helpers[0] if not app.run.state.helpers.is_empty() else ""
	for down: bool in [true, false]:
		var tab := InputEventKey.new()
		tab.physical_keycode = KEY_TAB
		tab.keycode = KEY_TAB
		tab.pressed = down
		Input.parse_input_event(tab)
		Input.flush_buffered_events()
		await process_frame
		await process_frame
		_check(peek._canvas.visible == down and peek.wants_helpers() == down and app.screens.current == null and not app.game.paused, "Tab을 누르는 동안 조력자: %s" % down)
	# 게임패드: 유물 창에서 십자 단추는 칸을 옮기고 창을 닫지 않는다. 당기고 있는 방아쇠는 한 번만 센다
	app.screens.open(ModsScreen.new())
	await process_frame
	for button: JoyButton in [JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN]:
		var press := InputEventJoypadButton.new()
		press.button_index = button
		press.pressed = true
		root.push_input(press)
		await process_frame
		_check(app.screens.current is ModsScreen, "십자 단추로 유물 창이 닫히지 않음")
	app.screens.close()
	Keys.apply({}, {"relic_list": ["a", int(JOY_AXIS_TRIGGER_RIGHT)]})
	for value: float in [0.7, 0.8, 0.9, 1.0]:
		var pull := InputEventJoypadMotion.new()
		pull.axis = JOY_AXIS_TRIGGER_RIGHT
		pull.axis_value = value
		root.push_input(pull)
		await process_frame
		_check(app.screens.current is ModsScreen, "방아쇠로 연 창이 열린 채로 남음 %.1f" % value)
	app.screens.close()
	Keys.apply({})
	Keys.use_pad(false)
	await _shut()
