extends SceneTree
## 실제 화면을 열어 보는 시험: 보상 카드에 글과 그림이 빠짐없이 나오는가, 지도 굴리기, 돌입과 전투 종료 연출.
## 다른 시험은 고르는 화면을 흉내만 내므로(FakeUi) 카드가 비어 있어도 알지 못한다. 그 틈을 여기서 막는다.
## 실행: Godot --headless --fixed-fps 60 --path game --script res://tests/run_screen_tests.gd

var folder := "user://test_screens_%d/" % OS.get_process_id()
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
	await _cards()
	await _clear_face()
	await _fold()
	await _terms()
	await _stats()
	await _map()
	await _banners()
	await _debug()
	await _tips()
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


func _open(hero: String = "lisha") -> void:
	app = (load("res://scenes/app.tscn") as PackedScene).instantiate()
	app.save_path = folder + "%s.json" % hero
	root.add_child(app)
	await process_frame
	app.save.wipe()
	app.save.data["crew"][hero] = true
	app.save.data["hero"] = hero
	app.start_run(4)
	app.screens.close()


func _shut() -> void:
	app.run.over = true
	app.game.sfx.stop_all()
	root.remove_child(app)
	app.queue_free()
	await process_frame


# --- 보상 카드 ---

func _cards() -> void:
	for hero: String in Heroes.ALL:
		await _open(hero)
		_check(app.run.state.hero == hero, "%s(으)로 시작" % hero)
		_give(hero, {"type": "upgrade"}, "개조 부품")
		for line: String in Relics.LINES:
			_give(hero, {"type": "relic", "line": line}, Relics.LINES[line]["name"])
		_give(hero, {"type": "resonance", "amount": 1}, "연마석")
		for kind: String in ["shop", "fountain", "garden", "story", "link", "hub", "rest"]:
			app.run.enter(app.run._spec(kind, 3))
			for prop: Prop in app.game.props.duplicate():
				if is_instance_valid(prop) and prop.enabled and prop.action.is_valid() and prop.data.get("role", "") != "door":
					prop.use()
					if app.screens.current is ChoiceScreen:
						_look("%s %s %s" % [hero, kind, prop.label])
					app.screens.close()
		await _shut()


## 말과 가진 돈, 단추가 얼굴과 그 뒤의 고리에 가리지 않고, 창이 정해진 너비를 넘지 않는다
func _clear_face() -> void:
	await _open()
	app.save.data["seen"]["loan"] = true
	app.save.data["bonds"]["sirius"] = 9999
	app.run.state.credits = 90
	var shelf: Array = app.run._new_stock([])
	var opens := {
		"상점": func() -> void: app.run._sell(app.run._shop_name(), shelf),
		"재입고 값을 받는 상점": func() -> void:
			app.run.state.credits = 915
			app.run._restocked[app.game.seat.index] = true
			app.run._sell(app.run._shop_name(), shelf),
		"계약": func() -> void: app.run._offer_pact(app.run._roll_pacts(), true),
		"유물": func() -> void: app.run._pick_relic("venom", true, Callable()),
	}
	for what: String in opens:
		opens[what].call()
		for i in 4:
			await process_frame
		var screen := app.screens.current as ChoiceScreen
		var ring := Rect2(Screen.FACE_LEFT + Screen.FACE_SIZE * 0.5 - 181.0, screen.size.y - Screen.TALK_BOTTOM - Screen.FACE_SIZE * 0.6 - 181.0, 362.0, 385.0)
		var parts: Array = screen.box.get_children().filter(func(c: Node) -> bool: return c is Label) + screen.buttons
		_check(screen._face != null and parts.size() >= 5, what + ": 얼굴이 있는 창")
		for part: Control in parts:
			_check(not part.get_global_rect().intersects(ring), "%s: 얼굴에 가리지 않음 %s %s" % [what, part.get("text"), part.get_global_rect()])
		_check(absf(screen._panel.size.x - (screen.size.x - Screen.TALK_SIDE * 2.0)) < 1.0, "%s: 창의 너비 %.0f" % [what, screen._panel.size.x])
		app.screens.close()
	await _shut()


func _give(hero: String, reward: Dictionary, title: String) -> void:
	app.run.give(reward, Callable())
	var screen := app.screens.current as ChoiceScreen
	if screen == null:
		_check(reward.get("line", "") != "" and Relics.LINES[reward["line"]].get("special", false), "%s: %s 고르는 화면이 열림" % [hero, title])
		return
	_look("%s %s" % [hero, title])
	screen._pick(0)
	app.screens.close()


## 카드마다 제목과 설명이 있고, 아이콘 파일이 있다
func _look(what: String) -> void:
	var screen := app.screens.current as ChoiceScreen
	var options: Array = screen.request["options"]
	var said := _texts(screen)
	said.append_array(screen.buttons.map(func(b: Button) -> String: return b.text))
	var all := _plain("\n".join(said))
	for option: Dictionary in options:
		_check(option["title"] != "" and all.contains(_plain(Keys.say(Words.josa(option["title"])))), "%s: '%s' 카드의 글" % [what, option["title"]])
		if option.has("line"):
			_check(option.get("text", "") != "", "%s: '%s' 카드의 설명" % [what, option["title"]])
			_check(option.has("kind"), "%s: '%s' 카드의 계열" % [what, option["title"]])
			for path: String in ["disc/%s" % option.get("kind", ""), "glyph/line_%s" % option.get("kind", ""), "line_%s" % option.get("kind", "")]:
				_check(ResourceLoader.exists("res://assets/icons/%s.png" % path), "%s: 그림 %s" % [what, path])
			_check(option.get("icon", "") == "" or ResourceLoader.exists(option["icon"]), "%s: 그림 %s" % [what, option.get("icon", "")])


func _texts(node: Node) -> Array:
	return node.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text) + node.find_children("*", "RichTextLabel", true, false).map(func(l: RichTextLabel) -> String: return l.get_parsed_text())


## 띄어쓰기와 줄바꿈을 막는 보이지 않는 글자를 뺀다
func _plain(text: String) -> String:
	return text.replace("\u2060", "").replace(" ", "")


## 고르는 창을 숨겼다가 다시 연다
func _fold() -> void:
	await _open()
	app.run.give({"type": "relic", "line": "storm"}, Callable())
	var screen := app.screens.current as ChoiceScreen
	var had := app.game.mods.of_source("relic").size()
	screen.guard = 0.0
	screen.fold(true)
	await process_frame
	_check(screen.folded and not screen._panel.is_visible_in_tree() and not screen._shade.visible and not app.game.hud.quiet and app.game.frozen, "숨기면 싸움터와 기술 칸이 보이고 게임은 멈춰 있음")
	var one := InputEventKey.new()
	one.physical_keycode = KEY_1
	one.pressed = true
	screen._unhandled_input(one)
	_check(app.screens.current == screen and app.game.mods.of_source("relic").size() == had, "숨긴 동안에는 숫자키로 골라지지 않음")
	screen._reopen.pressed.emit()
	await process_frame
	_check(not screen.folded and screen._panel.is_visible_in_tree() and app.game.hud.quiet and not screen._reopen.visible, "다시 열림")
	screen._pick(0)
	_check(app.game.mods.of_source("relic").size() == had + 1, "다시 연 뒤에 고를 수 있음")
	app.screens.close()
	await _shut()
	# 낱말 강조: 짚는 말에만 색이 들어가고, 글은 그대로다
	var text := "[시험] 약화된 적에게 치명타를 냅니다. 공간의 균열과 가시 화원, 젖은 적"
	var label := Chart.rich(text, 16, Color.WHITE, 400.0)
	root.add_child(label)
	_check(_plain(label.get_parsed_text()) == _plain(text), "강조해도 글은 그대로")
	_check(label.text.count("[color=#%s]" % Words.BAD_TONE) == 2 and label.text.count("[color=#%s]" % Words.GOOD_TONE) == 1, "버프와 디버프의 이름만 짚음")
	label.queue_free()
	# 색으로 짚는 말은 모두 SHIFT로 풀어 볼 수 있다
	for word: String in Words.BAD + Words.GOOD:
		_check(Words.TERMS.has(word), "'%s'의 풀이" % word)
	_check(Words.notes("공간의 균열과 가시 화원").is_empty() and Words.notes("정령이 꼬입니다. 가시를 박습니다.").size() == 2, "같은 글자의 다른 말은 풀지 않음")


## SHIFT를 누르고 있는 동안만 효과를 풀어 보여 준다
func _terms() -> void:
	await _open("baekha")
	app.game.enemies.clear()
	await process_frame
	var hud := app.game.hud
	app.game.mods.attach("relic", "storm_attack")
	var info := {"say": "적을 약화시킵니다.", "facts": [], "items": [], "all": []}
	hud._tip._fill(info, false, "3")
	var brief := "\n".join(_texts(hud._tip))
	hud._tip._fill(info, true, "3")
	var full := "\n".join(_texts(hud._tip))
	_check(brief.contains(TermBox.HINT) and not _plain(brief).contains("30%") and _plain(full).contains("약화:") and _plain(full).contains("30%"), "기술 설명창의 상세보기")
	app.screens.ask({"title": "시험", "options": [{"title": "하나", "text": "적을 약화시킵니다."}, {"title": "둘", "text": "빨라집니다."}], "cancel": "닫기"})
	var screen := app.screens.current as ChoiceScreen
	await process_frame
	_check(not _plain("\n".join(_texts(screen))).contains("30%"), "카드에는 풀이를 늘 적지 않음")
	screen._show_terms(true)
	_check(screen._terms.visible and _plain("\n".join(_texts(screen._terms))).contains("30%"), "고른 카드의 풀이가 뜸")
	screen.buttons[1].grab_focus()
	screen._show_terms(true)
	_check(not screen._terms.visible, "용어가 없는 카드에는 뜨지 않음")
	screen.buttons[0].grab_focus()
	screen._show_terms(true)
	screen._show_terms(false)
	_check(not screen._terms.visible, "떼면 사라짐")
	app.screens.close()
	await _shut()


# --- 능력치 ---

func _stats() -> void:
	# 데이터에 있는 수치에는 모두 화면에 보일 이름이 있다. 다른 화면이 이미 보여 주는 것과 안에서만 쓰는 것은 뺀다
	var named := 0
	for file: String in DirAccess.get_files_at("res://scripts/data"):
		if not file.ends_with(".gd"):
			continue
		var text := FileAccess.get_file_as_string("res://scripts/data/" + file)
		for hit in RegEx.create_from_string('"stat": "([a-z_]+)"').search_all(text):
			named += 1
			_check(StatScreen.NAMES.has(hit.get_string(1)), "%s의 화면 이름" % hit.get_string(1))
	_check(named > 100, "수치 %d개를 확인" % named)
	for hero: String in Heroes.ALL:
		await _open(hero)
		var mods := app.game.mods
		mods.attach_data("relic", "zz_a", {"name": "시험 하나", "line": "ember", "stats": [{"stat": "damage", "add": 0.2}, {"stat": "max_hp", "flat": 25.0}, {"stat": "crit", "flat": 0.15}]})
		mods.attach_data("upgrade", "zz_b", {"name": "시험 둘", "stats": [{"stat": "attack_damage", "add": 0.3}, {"stat": "damage_taken", "mul": 0.8}, {"stat": "q_damage", "add": 0.5, "when": {"back": true}}], "desc": "등 뒤에서만"})
		app.screens.open(StatScreen.new())
		await process_frame
		var said := "\n".join(app.screens.current.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text))
		_check(said.contains("+50%") and said.contains("+20%") and said.contains("-20%") and said.contains("+25") and said.contains("15%"), "%s: 더한 수치가 보임" % hero)
		_check(said.contains("시험 하나") and said.contains("시험 둘") and said.contains("등 뒤에서만"), "%s: 어디서 얻었는지 보임" % hero)
		_check(not said.contains("{") and not said.contains("%d") and not said.contains("이(가)"), "%s: 빈칸이 남지 않음" % hero)
		app.screens.close()
		await _shut()


# --- 지도 ---

func _map() -> void:
	await _open()
	app.screens.open(MapScreen.new())
	await process_frame
	await process_frame
	var view := (app.screens.current as MapScreen).view
	var nodes: Array = app.run.state.map["nodes"]
	_check(view.length() > view.size.y * 2.0, "지도가 창보다 두 배 넘게 길다")
	var near := INF
	for a: Dictionary in nodes:
		for b: Dictionary in nodes:
			if a["id"] < b["id"]:
				near = minf(near, view.place(a).distance_to(view.place(b)))
	_check(near > MapView.PLACE * 3.0, "가장 가까운 두 방 사이 %.0f" % near)
	_check(Rect2(Vector2.ZERO, view.size).has_point(view.place(nodes[0])), "열면 지금 있는 방이 보임")
	_check(not Rect2(Vector2.ZERO, view.size).has_point(view.place(nodes[-1])), "보스는 굴려야 보임")
	var start := view.scroll
	_wheel(view, MOUSE_BUTTON_WHEEL_UP)
	for i in 30:
		await process_frame
	_check(view.scroll < start - 50.0, "휠로 위로")
	view.move(-99999.0)
	for i in 60:
		await process_frame
	_check(Rect2(Vector2.ZERO, view.size).has_point(view.place(nodes[-1])) and view.scroll < 1.0, "끝까지 올리면 보스가 보임")
	# 끌면 움직이기만 하고 고르지 않는다. 가만히 누르면 고른다
	var spot := view.place(nodes[-1])
	_mouse(view, spot, true)
	var drag := InputEventMouseMotion.new()
	drag.position = spot - Vector2(0, 40)
	drag.relative = Vector2(0, -40)
	view._gui_input(drag)
	_mouse(view, spot - Vector2(0, 40), false)
	_check(view.scroll > 30.0 and app.run.state.goal == -1, "끌어서 움직이기")
	spot = view.place(nodes[-1])
	_mouse(view, spot, true)
	_mouse(view, spot, false)
	_check(app.run.state.goal == nodes.size() - 1, "눌러서 목적지 정하기")
	# 오른쪽의 작은 지도
	_mouse(view, Vector2(view.size.x - 8.0, view.size.y - 12.0), true)
	_mouse(view, Vector2(view.size.x - 8.0, view.size.y - 12.0), false)
	_check(view.aim > view.length() * 0.4, "작은 지도를 눌러 아래로")
	Input.action_press(&"move_up")
	for i in 20:
		await process_frame
	Input.action_release(&"move_up")
	_check(view.aim < view._limit() - 50.0, "키로 위로")
	app.screens.close()
	app.run._open_region(Regions.LAST)
	app.run.enter(app.run._spec("hub", 1))
	app.screens.open(MapScreen.new())
	for i in 5:
		await process_frame
	_check((app.screens.current as MapScreen).view.scroll == 0.0, "외우주 지도는 한 화면")
	app.screens.close()
	await _shut()


func _wheel(view: MapView, which: MouseButton) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = which
	event.pressed = true
	event.factor = 1.0
	view._gui_input(event)


func _mouse(view: MapView, at: Vector2, down: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = down
	event.position = at
	view._gui_input(event)


# --- 돌입과 전투 종료 ---

func _banner() -> FightBanner:
	return app.game.hud.get_node_or_null("FightBanner") as FightBanner


func _until_open() -> void:
	for i in 400:
		if app.screens.current == null:
			return
		await process_frame


func _banners() -> void:
	await _open()
	_check(_banner() == null, "화면이 없으면 뜨지 않음")
	FightBanner.forced = true
	app.run._shown_region = -1
	app.run.enter(app.run.state.room)
	# 탐사의 첫 장면은 도울 여섯 사람, 그다음이 지역의 돌입 장면
	var helpers := app.screens.current as HelperIntro
	_check(helpers != null and app.game.frozen and helpers.lines == app.run.state.helpers and helpers.lines.size() == 6, "도우미 여섯 명을 불러 세움")
	for i in 400:
		if app.screens.current is RegionIntro:
			break
		await process_frame
	_check(helpers == null or not is_instance_valid(helpers) or helpers._landed == 6, "여섯 명이 모두 나옴")
	var intro := app.screens.current as RegionIntro
	_check(intro != null and app.game.frozen and intro.total == RegionIntro.LONG, "처음 가는 지역은 길게, 싸움은 멈춤")
	await _until_open()
	_check(app.screens.current == null and not app.game.frozen and _banner() != null and _banner().title == "돌입", "장면이 끝나면 돌입 띠")
	_check(app.game.sfx.played.get("arrive", 0) == 1 and app.game.sfx.played.get("dive", 0) >= 1, "도착과 돌입 소리")
	for i in 150:
		await process_frame
	_check(_banner() == null, "띠는 저절로 사라짐")
	for item: Array in [["fight", "돌입"], ["mid", "강적 출현"], ["sealed", "봉쇄 구역 돌입"], ["shop", ""], ["rest", ""]]:
		app.run.enter(app.run._spec(item[0], 6))
		_check(app.screens.current == null, "%s: 같은 지역에서는 돌입 장면이 없음" % item[0])
		_check(_banner() == null if item[1] == "" else _banner() != null and _banner().title == item[1] and _banner().covered, "%s 띠" % item[0])
		if _banner() != null:
			_banner().free()
	# 보상마다 모형이 있다(없으면 보석 하나로 대신하므로 알아채기 어렵다)
	var model := Trinket.new()
	for kind: String in Relics.LINES.keys() + Rewards.NAMES.keys().filter(func(k: String) -> bool: return not k in ["relic", "trial"]):
		_check(model.has_method("_" + kind), "모형이 없는 보상: " + kind)
	model.free()
	# 적이 나타나기 전에 화면이 다 열린다
	_check(FightBanner.OPEN < 0.6, "적의 등장 표시 1초 안에 판이 걷힘")
	for kind: String in ["fight", "boss"]:
		app.run.enter(app.run._spec(kind, 6, {"reward": {"type": "credits"}}))
		app.screens.close()
		for i in 5:
			await physics_frame
		for enemy in app.game.enemies:
			enemy.queue_free()
		app.game.enemies.clear()
		app.run._cleared()
		var banner := _banner()
		_check(banner.ending and banner.title == ("보스 격파" if kind == "boss" else "완벽한 전투!") and banner.note.contains("전투 시간") and banner.note.contains("한 번도 맞지 않음"), "%s: 끝을 알리는 띠" % kind)
		_check(Engine.time_scale < 0.5, "%s: 마지막 순간은 느리게" % kind)
		for i in 90:
			await process_frame
		_check(Engine.time_scale == 1.0, "%s: 원래 빠르기로 돌아옴" % kind)
	# 느려진 동안 나가도 빠르기가 돌아온다
	app.run._cleared()
	_check(Engine.time_scale < 0.5, "다시 느려짐")
	_banner().free()
	_check(Engine.time_scale == 1.0, "도중에 사라져도 원래 빠르기")
	Feedback.shake_scale = 0.0
	app.run._cleared()
	_check(Engine.time_scale == 1.0 and _banner() != null, "화면 흔들림을 끄면 느려지지 않음")
	Feedback.shake_scale = 1.0
	# 통관 절차는 돌입 장면이 끝난 뒤에
	app.run.state.mods.attach("relic", Relics.ALL.keys()[0])
	app.run.state.toll = true
	app.run._open_region(1)
	app.run.enter(app.run._spec("empty", 1, {"node": 0}))
	_check(app.screens.current is RegionIntro, "새 지역의 돌입 장면")
	(app.screens.current as RegionIntro).clock = 1.0
	(app.screens.current as RegionIntro).skip()
	for i in 90:
		if app.screens.current is ChoiceScreen:
			break
		await process_frame
	_check(app.screens.current is ChoiceScreen, "장면 뒤에 통관 절차")
	app.screens.current._pick(0)
	app.screens.close()
	_check(not app.run.state.toll and not app.game.frozen, "내놓으면 이어서 진행")
	await _path()
	await _rise_cards()
	FightBanner.forced = false
	await _shut()


## 외우주: 좌표를 찾고 신전으로 돌아오면 길이 열리는 장면이 한 번 나온다
func _path() -> void:
	var run := app.run
	run._open_region(Regions.LAST)
	run._shown_region = Regions.LAST
	run.state.tunnels.merge({"done": [2], "holder": 2, "found": true, "fresh": true}, true)
	for skipped: bool in [false, true]:
		run.state.tunnels["fresh"] = true
		run.enter(run._spec("hub", 1))
		var scene := app.screens.current as PathScene
		var gate := run.doors[-1]
		_check(scene != null and app.game.frozen and not gate.visible, "길이 열리는 장면: 문은 아직 보이지 않음")
		if scene == null:
			return
		_check(scene.from.distance_to(run._gate_place({"tunnel": 2})[0]) < 0.1, "빛무리는 좌표를 찾은 통로에서 나옴")
		if skipped:
			for i in 20:
				await process_frame
			_check(is_instance_valid(scene) and not scene.opened, "넘기기 전에는 아직 길이 놓이는 중")
			scene.hold.vote(scene.hold.me)
		var frames := 0
		while app.screens.current != null and frames < 900:
			frames += 1
			await process_frame
		_check(app.screens.current == null and not app.game.frozen, "%s 게임으로 돌아옴 (%d)" % ["넘기면" if skipped else "끝나면", frames])
		await process_frame
		_check(gate.visible and gate.scale.is_equal_approx(Vector3.ONE * 1.25) and gate.enabled, "문은 온전한 모습으로 열려 있음 %s" % gate.scale)
	run.enter(run._spec("hub", 1))
	_check(app.screens.current == null and run.doors[-1].visible, "다시 돌아오면 장면이 나오지 않음")
	run.state.tunnels["fresh"] = true
	app.save.data["settings"]["skip_vs"] = true
	run.enter(run._spec("hub", 1))
	_check(app.screens.current == null and run.doors[-1].visible and not run.state.tunnels.has("fresh"), "등장 연출을 끄면 문만 서 있음")
	app.save.data["settings"]["skip_vs"] = false


## 무작위로 오른 유물은 카드가 지나가며 보여 준다. 글로는 알리지 않는다
func _rise_cards() -> void:
	var run := app.run
	run.state.mods.entries.assign(run.state.mods.entries.filter(func(e: Dictionary) -> bool: return e["source"] != "relic"))
	var levels := func() -> Dictionary:
		var out := {}
		for e in run.state.mods.of_source("relic"):
			out[e["data"]["name"]] = [e["level"], e["rarity"]]
		return out
	run.give({"type": "resonance", "amount": 1, "random": true}, Callable())
	_check(not app.game.has_node("RiseCards"), "유물이 없으면 카드도 없음")
	run.change_mods(func() -> void:
		for id: String in ["storm_attack", "tide_q", "edge_magic", "venom_e", "bond_q"]:
			run.state.mods.attach("relic", id))
	for kind: Array in [["resonance", 1, "level", 0], ["resonance", 3, "level", 0], ["rarity_up", 2, "rarity", 1]]:
		run.notice = ""
		var before: Dictionary = levels.call()
		run.give({"type": kind[0], "amount": kind[1], "random": true}, Callable())
		var after: Dictionary = levels.call()
		var up: Array = before.keys().filter(func(n: String) -> bool: return after[n][kind[3]] > before[n][kind[3]])
		var on := app.game.get_node_or_null("RiseCards/Cards") as RiseCards
		_check(on != null and not app.game.frozen and up.size() == kind[1], "%s: 카드가 지나가고 게임은 멈추지 않음 %s" % [kind, up])
		if on == null:
			continue
		_check(not run.notice.contains("→"), "글로 겹쳐 알리지 않음: " + run.notice)
		var marked := on.cards.filter(func(c: Dictionary) -> bool: return c.has("now"))
		var names: Array = marked.map(func(c: Dictionary) -> String: return c["name"])
		names.sort()
		up.sort()
		_check(names == up and on.stops.size() == up.size(), "멈추는 카드가 오른 유물과 같음 %s" % [names])
		for card: Dictionary in marked:
			var now: int = after[card["name"]][kind[3]]
			_check(card["now"] == ("레벨 %d" % now if kind[2] == "level" else Offers.RARITY_NAMES[now]) and card["was"] != card["now"], "전과 후: %s → %s" % [card["was"], card["now"]])
		for stop: Array in on.stops:
			on.clock = (stop[1] + stop[2]) * 0.5
			_check(is_equal_approx(on.place(), stop[0]) and on.cards[stop[0]].has("now"), "오를 카드에서 멈춤")
		var long := on.total()
		if kind[1] == 1:
			# 지나가는 중에 또 오르면 뒤에 이어 붙는다
			run.give({"type": "resonance", "amount": 1, "random": true}, Callable())
			_check(on.stops.size() == 2 and on.total() > long and app.game.get_children().filter(func(c: Node) -> bool: return c.name.begins_with("RiseCards")).size() == 1, "이어 붙은 카드")
		on.clock = 0.0
		_check(on.total() < 4.0, "길어야 4초: %.2f" % on.total())
		for i in 500:
			if not app.game.has_node("RiseCards"):
				break
			await process_frame
		_check(not app.game.has_node("RiseCards"), "스스로 사라짐")


	# 로빈의 '정령의 보은'도 세 번째 전투마다 무작위로 등급을 올린다
	run.state.mods.entries.assign(run.state.mods.entries.filter(func(e: Dictionary) -> bool: return e["source"] != "relic"))
	run.change_mods(func() -> void:
		for id: String in ["frost_crop", "storm_attack", "tide_q"]:
			run.state.mods.attach("relic", id))
	for i in 3:
		_check(not app.game.has_node("RiseCards"), "%d번째 전투까지는 뜨지 않음" % i)
		app.game.event("room_end", {"kind": "fight", "hurt": false})
	var crop := app.game.get_node_or_null("RiseCards/Cards") as RiseCards
	_check(crop != null and crop.stops.size() == 1 and crop.cards[crop.stops[0][0]].get("now", "") == "희귀", "정령의 보은: 등급이 오르는 카드")
	if crop != null:
		crop.clock = 99.0
		await process_frame
		await process_frame


# --- 기술 칸의 설명창 ---

func _tips() -> void:
	for hero: String in Heroes.ALL:
		await _open(hero)
		var hud := app.game.hud
		var mods := app.game.mods
		app.game.enemies.clear()
		await process_frame
		hud.pause_panel.visible = false
		_check(hud._spots.size() >= 5, "%s: 기술 칸 %d개" % [hero, hud._spots.size()])
		for slot: String in SkillInfo.KEYS:
			var info := SkillInfo.of(app.game.hero, slot)
			_check(info["say"].length() > 10 and info["say"].length() < 70 and not info["say"].contains("{"), "%s %s: 짧은 기술 설명" % [hero, slot])
		# 기술 칸을 차지하는 유물은 반드시 그 기술에, 다른 기술에는 말할 때만
		for id: String in Relics.ALL:
			var data: Dictionary = Relics.ALL[id]
			if data.has("slot"):
				var home: String = data["slot"] if data["slot"] != "magic" else "guard"
				_check(home in SkillInfo.touches(hero, data), "%s: %s" % [hero, data["name"]])
		# 개조 부품과 장비 형태는 어딘가의 기술에 붙는다
		for id: String in Upgrades.ALL:
			# 곁을 지키는 원혼은 어느 기술과도 상관없이 저절로 감싼다
			if Upgrades.ALL[id]["hero"] == hero and id != "iskazena_vigil":
				_check(not SkillInfo.touches(hero, Upgrades.ALL[id]).is_empty() or SkillInfo._lifts_all(Upgrades.ALL[id]), "%s: 개조 부품 %s" % [hero, Upgrades.ALL[id]["name"]])
				mods.attach("upgrade", id)
		for id: String in ["storm_attack", "storm_q"]:
			mods.attach("relic", id)
		var spot: Rect2 = hud._spots[0]["rect"]
		var tip := hud._tip
		tip.hide_now()
		tip.follow(hud, hud._spots, Vector2(5, 5), false, 0.2)
		_check(not tip.visible, "%s: 칸 밖에서는 뜨지 않음" % hero)
		for i in 3:
			tip.follow(hud, hud._spots, spot.get_center(), false, 0.1)
		var said := _plain("\n".join(_texts(tip)))
		_check(tip.visible and said.contains(_plain(Relics.ALL["storm_attack"]["name"])) and not said.contains(_plain(Relics.ALL["storm_q"]["name"])), "%s: 기본 공격에는 기본 공격의 유물만" % hero)
		var first := _plain(_texts(tip)[0] + "\n" + SkillInfo.of(app.game.hero, "attack")["say"])
		_check(not first.contains(_plain(Heroes.ALL[hero]["skills"][0][2])) and not first.contains("좌클릭"), "%s: 칸 아래에 있는 이름과 단추는 되풀이하지 않음" % hero)
		await process_frame
		for slot: Dictionary in hud._spots.duplicate():
			for i in 3:
				tip.follow(hud, hud._spots, slot["rect"].get_center(), false, 0.1)
			_check(Rect2(0, 0, 1280, 720).encloses(Rect2(tip.position, tip.size)), "%s %s: 화면 안에 다 들어감 %s" % [hero, slot["slot"], Rect2(tip.position, tip.size)])
		tip.follow(hud, hud._spots, Vector2(5, 5), false, 0.1)
		_check(not tip.visible, "%s: 치우면 사라짐" % hero)
		# 싸우는 중에는 스친 것으로는 뜨지 않는다
		tip.follow(hud, hud._spots, spot.get_center(), true, 0.0)
		tip.follow(hud, hud._spots, spot.get_center(), true, 0.2)
		_check(not tip.visible, "%s: 싸우다 스치면 뜨지 않음" % hero)
		_check(Heroes.ALL[hero].get("title", "") != "" and Heroes.ALL[hero]["title"] != Heroes.ALL[hero]["line"], "%s: 이명" % hero)
		await _shut()
	_check(Heroes.ALL["bryn"]["title"] == "가시화원의 주인", "브린의 이명")


# --- 디버그판 ---

func _debug() -> void:
	_check(not App.debug_marked() and not Companions.all_joined, "평소에는 디버그판이 아님")
	app = (load("res://scenes/app.tscn") as PackedScene).instantiate()
	app.use_debug()
	_check(app.save_path == App.DEBUG_SAVE and app.save_path != "user://save.json", "저장을 따로 씀")
	app.save_path = folder + "debug.json"
	root.add_child(app)
	await process_frame
	_check(app.screens.current.request["body"].contains("디버그판"), "타이틀에 디버그판이라고 알림")
	app.save.wipe()
	_check(MetaRules.heroes(app.save).size() == Heroes.ALL.size() and Heroes.ALL.size() == 11, "열한 명 모두 출발 가능")
	app.come_home()
	await process_frame
	app.screens.close()
	_check(app.game.props.size() == Harbor.STATIONS.size(), "항구에 남은 사람이 없음")
	app.go_ship()
	await process_frame
	app.screens.close()
	_check(app.game.props.size() == Ship.STATIONS.size() + 10, "열 명이 탐사선에 있음 (%d)" % app.game.props.size())
	for id: String in Heroes.ALL:
		_check(MetaRules.pick_hero(app.save, id), "%s 고르기" % id)
		app.start_run(7)
		_check(app.run.state.hero == id and app.game.hero != null, "%s(으)로 출발" % id)
		app.screens.close()
	_check(app.save.data["crew"].is_empty(), "저장에는 합류한 것으로 남기지 않음")
	await _shut()
	Companions.all_joined = false
