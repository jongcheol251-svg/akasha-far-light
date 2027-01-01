class_name App
extends Node
## 앱의 시작 장면. 타이틀, 항구, 탐사선, 한 판, 훈련장을 오간다. 전투 한 칸(Game)은 갈 때마다 새로 만든다.

const STATION_FOLDER := "res://scripts/ui/meta/"

var save_path: String = "user://save.json"
## 이 파일이 실행 파일 옆에 있으면 디버그판: 모든 모험가가 합류해 있고, 저장을 따로 쓴다
const DEBUG_MARK := "AKASHA-debug.txt"
const DEBUG_SAVE := "user://debug_save.json"
var save: Save
var game: Game = null
var run: RunDirector = null
var screens: Screens
## 함께하기의 연결. 항구와 탐사선을 오가도 이어진다
var link: Link
## 인터넷으로 함께하는 탐사
var music: Music
var online: Online
## 훈련장에서 고른 것. 게임을 끌 때까지 기억한다
var drill := Drill.new()
var _count: int = -1


func _ready() -> void:
	if debug_marked():
		use_debug()
	save = Save.new(save_path)
	save.read()
	# 처음 켠 컴퓨터가 내장 그래픽이면 가벼운 화면으로 시작한다. 설정에서 바꿀 수 있다
	if not save.exists() and Look.can_draw() and RenderingServer.get_video_adapter_type() == RenderingDevice.DEVICE_TYPE_INTEGRATED_GPU:
		save.data["settings"]["light"] = true
	apply_settings()
	link = Link.new()
	link.token_path = save_path.get_basename() + "_seat.txt"
	add_child(link)
	online = Online.new(self)
	add_child(online)
	screens = Screens.new()
	screens.app = self
	add_child(screens)
	add_child(PartyLayer.new(self))
	add_child(Peek.new(self))
	# 창보다 뒤에 있어야 입력을 먼저 받는다
	add_child(PadMenu.new(self))
	Input.joy_connection_changed.connect(_pad_changed)
	# 게임 파일의 확인 번호는 묶음을 모두 읽어야 나온다. 방을 만들 때 멈추지 않게 미리 뒤에서 구해 둔다
	if Look.can_draw():
		_count = WorkerThreadPool.add_task(Link.build)
	Loading.ensure(get_tree())
	Loading.after = _uncovered
	music = Music.new()
	music.app = self
	add_child(music)
	show_title()


func _exit_tree() -> void:
	if _count >= 0:
		WorkerThreadPool.wait_for_task_completion(_count)
		_count = -1


func apply_settings() -> void:
	var settings: Dictionary = save.data["settings"]
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(settings["volume"], 0.0001)))
	for item: Array in [["Music", "music"], ["SFX", "sfx"]]:
		if AudioServer.get_bus_index(item[0]) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, item[0])
		AudioServer.set_bus_volume_db(AudioServer.get_bus_index(item[0]), linear_to_db(maxf(settings[item[1]], 0.0001)))
	Feedback.shake_scale = settings["shake"]
	Actor.flash_enabled = settings["flash"]
	Veil.apply(settings)
	HazardCry.apply(settings)
	DamagePops.on = settings["numbers"]
	if game != null and not DamagePops.on:
		game.numbers.clear()
	Hero.timing_scale = 1.5 if settings["easy_timing"] else 1.0
	Boden.chat_on = settings["chat"]
	Keys.apply(settings["keys"], settings["pads"])
	Look.on = settings["dots"]
	Look.pitch = 45.0 if settings["low_camera"] else Balance.CAMERA_PITCH
	Look.light = settings["light"]
	get_window().scaling_3d_scale = Look.LIGHT_SCALE if Look.light else 1.0
	if game != null and game.stage != null:
		game.stage.apply()


# --- 디버그판 ---

static func debug_marked() -> bool:
	return OS.get_cmdline_user_args().has("--unlock") or FileAccess.file_exists(OS.get_executable_path().get_base_dir().path_join(DEBUG_MARK))


func use_debug() -> void:
	Companions.all_joined = true
	save_path = DEBUG_SAVE


# --- 타이틀 ---

func show_title() -> void:
	# 함께하던 탐사를 그만두면 방에서도 나간다. 저장은 마지막 구역에 들어설 때로 돌아간다
	online.leave()
	_drop_game()
	var options := [{"title": "새로 시작", "do": _new_game}, {"title": "이어하기", "do": resume, "enabled": save.exists()},
		{"title": "훈련장", "do": start_training}, {"title": "설정", "do": open_settings}, {"title": "만든 사람들", "do": _open_credits}, {"title": "종료", "do": get_tree().quit}]
	var body := "먼 빛의 항로"
	if Companions.all_joined:
		body += "\n디버그판: 모든 모험가가 합류해 있습니다."
	if save.locked:
		body += "\n더 새로운 버전에서 저장한 기록이라, 이번에는 저장되지 않습니다."
	elif save.restored:
		body += "\n저장 파일이 손상되어 바로 전 기록으로 되돌렸습니다."
	screens.ask({"title": "AKASHA", "look": "title", "body": body, "options": options, "focus": 1, "on_pick": func(i: int) -> void: options[i]["do"].call()})


func _new_game() -> void:
	if not save.exists():
		_wipe_and_go()
		return
	screens.ask({"title": "새로 시작", "body": "지금까지의 기록이 모두 사라집니다. 정말 처음부터 시작할까요?", "options": [{"title": "새로 시작"}], "focus": 1,
		"cancel": "돌아가기", "on_cancel": show_title, "on_pick": func(_i: int) -> void: _wipe_and_go()})


func _wipe_and_go() -> void:
	save.wipe()
	come_home()


func resume() -> void:
	if save.has_run():
		_open_run(RunState.from_dict(save.data["run"]))
	else:
		come_home()


func open_settings(back: Callable = show_title) -> void:
	var screen := SettingsScreen.new()
	screen.on_close = back
	screens.open(screen)


func _open_credits() -> void:
	var screen := CreditsScreen.new()
	screen.on_close = show_title
	screens.open(screen)


# --- 전투 한 칸 바꾸기 ---

func _drop_game() -> void:
	# 판을 중간에 두고 나가면 마지막 저장(구역에 들어갈 때)으로 되돌린다.
	# 이어하면 그 구역을 다시 하므로, 그 사이에 얻은 것이 남으면 두 번 받게 된다
	if run != null and not run.over:
		save.read()
	run = null
	if game == null:
		return
	game.sfx.stop_all()
	game.host = null
	remove_child(game)
	game.queue_free()
	game = null


func _open_game(host: RoomHost) -> void:
	screens.close()
	_drop_game()
	game = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	game.host = host
	game.on_quit = show_title
	game.on_menu = _open_from_pause
	if host is RunDirector:
		(host as RunDirector).attach_to(game)
	elif host is Training:
		(host as Training).attach_to(game)
	elif host != null:
		host.game = game
	add_child(game)
	for player in game.sfx.get_children():
		(player as AudioStreamPlayer).bus = &"SFX"


## 일시정지 창에서 여는 화면. 닫으면 다시 일시정지 창이다
func _open_from_pause(what: String) -> void:
	var back := func() -> void: game.hud.pause_focus.grab_focus()
	if what == "settings":
		open_settings(back)
	elif what == "home":
		_ask_home(back)
	else:
		var screen := LogScreen.new()
		screen.on_close = back
		screens.open(screen)


## 탐사 도중에 탐사선으로 귀환하기. 함께할 때는 모두가 동의해야 돌아간다
func _ask_home(back: Callable) -> void:
	if online.catching != null:
		screens.ask({"title": "합류 그만두기", "body": "합류하지 않고 탐사선으로 돌아갑니다. 방에서도 나갑니다.", "options": [{"title": "돌아가기"}], "cancel": "계속 기다리기", "on_cancel": back, "on_pick": func(_i: int) -> void: game.on_quit.call()})
		return
	if run == null or not run.can_go_home():
		screens.ask({"title": "탐사선으로 귀환", "body": "지금은 귀환할 수 없습니다. 장면이 끝난 뒤에 다시 시도해 주세요.", "options": [], "cancel": "닫기", "on_cancel": back})
		return
	var body := "여기서 탐사를 마치고 탐사선으로 돌아갑니다.\n\n원두와 재료, 도감과 훈장의 기록은 모두 가지고 돌아갑니다.\n이번 탐사에서 얻은 유물과 크레딧은 사라지고, 이 탐사는 이어서 할 수 없습니다."
	var choice := "귀환하기"
	var shared: SharedRun = run.net
	if shared == null:
		body += "\n\n잠시 쉬려는 것이라면 '타이틀로'를 고르세요. 이 구역부터 이어서 할 수 있습니다."
	elif shared.homes.has(shared.mine):
		body = "귀환에 동의했습니다. 일행이 모두 동의하면 돌아갑니다. (%d/%d)" % [shared.homes.size(), run.people().size()]
		choice = "동의를 거두기"
	else:
		body += "\n\n일행이 모두 동의해야 돌아갑니다. (지금 %d/%d)" % [shared.homes.size(), run.people().size()]
		choice = "귀환에 동의하기"
	screens.ask({"title": "탐사선으로 귀환", "body": body, "options": [{"title": choice}], "cancel": "계속 탐사하기", "focus": 1, "on_cancel": back, "on_pick": func(_i: int) -> void:
		game.set_paused(false)
		if shared == null:
			run.go_home()
		else:
			shared.order(["home", not shared.homes.has(shared.mine)])})


func _pad_changed(_id: int, connected: bool) -> void:
	# 게임패드가 빠지면 싸움을 멈춘다
	if not connected and Keys.pad and game != null and not game.paused and not game.frozen and game.phase in [Game.Phase.STARTING, Game.Phase.FIGHT]:
		game.set_paused(true)


## 불러오는 화면이 걷혔다. 덮여 있는 동안 떼거나 누른 키를 맞춘다
func _uncovered() -> void:
	if game != null and game.net == null and not game.paused and not game.frozen:
		game.input.release_all()
		game.input.sync_held()


## 다음 탐사에 반드시 함께 갈 조력자. 함께할 때 손님에게는 방장이 고정한 사람이다
func helper_pinned() -> String:
	return link.party.pinned if link != null and link.together() and not link.hosting else Companions.pinned(save)


## from_harbor: 항구의 훈련장에서 들어왔으면 나갈 때 항구로 돌아간다
func start_training(from_harbor: bool = false) -> void:
	_stay_back()
	if drill.hero == "":
		drill.hero = save.data["hero"]
	_open_training(from_harbor)
	if not drill.greeted:
		drill.greeted = true
		open_drill()


func _open_training(from_harbor: bool, at: Variant = null) -> void:
	Loading.cover("훈련장")
	Supplies.leave()
	var host := Training.new(self, drill)
	_open_game(host)
	game.set_meta("from_harbor", from_harbor)
	if from_harbor:
		game.on_quit = go_harbor.bind(Harbor.FROM_TRAINING)
		game.hud.name_quit("항구로")
	host.enter(at)
	host.equip()


## 훈련장에서 모험가, 장비, 유물, 부품, 허수아비를 고른다
func open_drill() -> void:
	var screen: Screen = load(STATION_FOLDER + "drill.gd").new()
	screens.open(screen)


## 고르는 화면을 닫았다. 모험가가 바뀌었으면 훈련장을 새로 연다
func apply_drill() -> void:
	if game == null or not game.host is Training:
		return
	if game.hero.id != drill.hero:
		_open_training(game.get_meta("from_harbor", false), game.hero.position)
	else:
		(game.host as Training).equip()


func go_ship(at: Variant = null) -> void:
	_go(Ship.new(self), at)


func go_harbor(at: Variant = null) -> void:
	_go(Harbor.new(self), at)


func _go(home: Home, at: Variant) -> void:
	# 친구와 이어져 있으면 세우지 않는다
	Loading.cover("항구" if home.side() == "harbor" else "탐사선", not link.together())
	Supplies.leave()
	_open_game(home)
	save.write()
	home.enter(at)
	if not Loading.busy():
		_fade_in()


## 항구나 탐사선에 선 채로 모험가만 바뀐다
func change_hero(at: Vector3) -> void:
	if game == null or not game.host is Home:
		return
	if (game.host as Home).side() == "harbor":
		go_harbor(at)
	else:
		go_ship(at)


## 장소를 옮길 때 어두운 화면에서 밝아진다
func _fade_in() -> void:
	if not Look.can_draw():
		return
	var layer := CanvasLayer.new()
	layer.layer = 5
	var cover := ColorRect.new()
	cover.color = Color(0.01, 0.015, 0.05)
	cover.set_anchors_preset(Control.PRESET_FULL_RECT)
	cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(cover)
	game.add_child(layer)
	var tween := layer.create_tween()
	tween.tween_interval(0.08)
	tween.tween_property(cover, "color:a", 0.0, 0.4)
	tween.tween_callback(layer.queue_free)


## 처음 시작하면 본부의 항구에서, 탐사를 다녀온 뒤에는 탐사선에서. 볼 때가 된 이야기가 있으면 한 편을 보여 준다
func come_home() -> void:
	if int(save.data["stats"]["runs"]) == 0:
		go_harbor()
	else:
		go_ship()
	_tell_next()


## 볼 때가 된 이야기를 한 편. 처음에는 모두의 머리말, 그 뒤로는 이기고 돌아온 모험가의 이야기. 그 사람의 결말 뒤에는 만든 사람들
func _tell_next() -> void:
	if not TaleScreen.wanted():
		return
	if not Voyage.seen(save):
		var first := Voyage.scene()
		first.on_close = func() -> void:
			save.data["voyage"]["seen"] = 1
			save.write()
		screens.open(first)
		return
	for who: String in Tales.ALL:
		var key := Tales.homecoming(save, who)
		if key == "":
			continue
		var scene := TaleScreen.meet(who, key)
		scene.on_close = func() -> void:
			Tales.mark(save, who, key)
			save.write()
			if key == "w%d" % Tales.ENDING:
				screens.open(CreditsScreen.new())
		screens.open(scene)
		return


## 탐사를 떠난다. 선착장의 배가 떠오르는 장면이 끝나면 첫 지역이다
func depart() -> void:
	if not Launch.wanted():
		start_run()
		return
	go_harbor(Harbor.FROM_SHIP)
	var scene := Launch.new()
	scene.app = self
	game.add_child(scene)


func start_run(seed_value: int = 0) -> void:
	if online.active():
		online.open()
		return
	_stay_back()
	var pledged := save.pledged()
	save.rushing = false
	_open_run(Loadout.new_run(save, seed_value if seed_value != 0 else int(randi()) + 1, "", pledged))


func _open_run(state: RunState) -> void:
	Loading.cover(Regions.ALL[state.region]["name"])
	var director := RunDirector.new(state, save, screens)
	_open_game(director)
	run = director
	director.run_over.connect(_show_result)
	director.begin()


## 함께하는 탐사를 연다. 틱은 net/online.gd가 넣는다
func open_shared(director: RunDirector) -> void:
	Loading.cover(Regions.ALL[director.state.region]["name"], false)
	_open_game(director)
	game.hud.name_quit("탐사 그만두기")
	run = director
	director.run_over.connect(_show_result)
	director.begin()


## 늦게 온 사람이 밀린 보상을 고르며 기다리는 작은 구역(net/catch_up.gd)
func open_waiting(director: RunDirector) -> void:
	Loading.cover(Regions.ALL[director.state.region]["name"], false)
	_open_game(director)
	game.hud.name_quit("합류 그만두기")
	game.on_quit = func() -> void:
		online.leave()
		go_ship()
	run = director
	director.begin()


## 혼자 떠나거나 훈련장에 들어가면 함께 떠날 준비는 풀린다
func _stay_back() -> void:
	if link.together():
		link.set_ready(false)


func _show_result(won: bool) -> void:
	var screen := ResultScreen.new(run, won)
	screen.on_close = come_home
	screens.open(screen)


# --- 항구와 탐사선의 자리 ---

func open_station(id: String, info: Dictionary = {}) -> void:
	match id:
		"board":
			go_ship(Ship.FROM_HARBOR)
			return
		"leave":
			go_harbor(Harbor.FROM_SHIP)
			return
		"training":
			start_training(true)
			return
		"depart":
			# 함께하는 중이면 여기서도 준비하고 함께 떠난다
			if link.together():
				open_station("party", info)
				return
		"rush":
			# 함께하는 중이면 방장이 보스 러시로 떠날 준비를 한다
			if link.together():
				save.rushing = link.hosting
				open_station("party", info)
				return
		"rush_contracts":
			open_station("contracts", info.merged({"rush": true}))
			return
	var path := STATION_FOLDER + id + ".gd"
	if ResourceLoader.exists(path):
		var screen: Screen = (load(path) as GDScript).new()
		screen.set_meta("info", info)
		screens.open(screen)
	else:
		screens.ask({"title": info.get("name", "소지품 보관함"), "body": "아직 이용할 수 없습니다.", "options": [], "cancel": "닫기"})


func _unhandled_input(event: InputEvent) -> void:
	# 시험 중인 2.5D 화면을 바로 비교한다
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode in [KEY_F2, KEY_F3]:
		var key := "dots" if event.physical_keycode == KEY_F2 else "low_camera"
		save.data["settings"][key] = not save.data["settings"][key]
		apply_settings()
		save.write()
		return
	if screens.current != null or game == null or game.paused:
		return
	if game.host is Training:
		if event.is_action_pressed(&"relic_list"):
			get_viewport().set_input_as_handled()
			open_drill()
		elif event.is_action_pressed(&"stats"):
			get_viewport().set_input_as_handled()
			screens.open(StatScreen.new())
		return
	if run == null or run.over:
		return
	if event.is_action_pressed(&"relic_list"):
		get_viewport().set_input_as_handled()
		screens.open(ModsScreen.new())
	elif event.is_action_pressed(&"stats"):
		get_viewport().set_input_as_handled()
		screens.open(StatScreen.new())
	elif event.is_action_pressed(&"map"):
		get_viewport().set_input_as_handled()
		if Rush.on(run.state):
			run.say("보스 러시에는 갈림길 지도가 없습니다.")
		else:
			screens.open(MapScreen.new())
