class_name App
extends Node
## 앱의 시작 장면. 타이틀, 탐사선, 한 판, 훈련실을 오간다. 전투 한 칸(Game)은 갈 때마다 새로 만든다.

const STATION_FOLDER := "res://scripts/ui/meta/"

var save_path: String = "user://save.json"
var save: Save
var game: Game = null
var run: RunDirector = null
var screens: Screens


func _ready() -> void:
	save = Save.new(save_path)
	save.read()
	apply_settings()
	screens = Screens.new()
	screens.app = self
	add_child(screens)
	show_title()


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
	Look.on = settings["dots"]
	Look.pitch = 45.0 if settings["low_camera"] else Balance.CAMERA_PITCH
	if game != null and game.stage != null:
		game.stage.apply()


# --- 타이틀 ---

func show_title() -> void:
	_drop_game()
	var options := [{"title": "새로 시작", "do": _new_game}, {"title": "이어하기", "do": resume, "enabled": save.exists()},
		{"title": "훈련실", "do": start_training}, {"title": "설정", "do": open_settings}, {"title": "종료", "do": get_tree().quit}]
	var body := "먼 빛의 항로"
	if save.locked:
		body += "\n저장 파일이 더 새로운 버전이라 이번에는 저장하지 않는다"
	elif save.restored:
		body += "\n저장 파일이 깨져 바로 전 사본으로 되돌렸다"
	screens.ask({"title": "AKASHA", "title_size": 64, "body": body, "options": options, "focus": 1, "on_pick": func(i: int) -> void: options[i]["do"].call()})


func _new_game() -> void:
	if not save.exists():
		_wipe_and_go()
		return
	screens.ask({"title": "새로 시작", "body": "지금까지의 기록이 처음으로 돌아간다. 계속할까?", "options": [{"title": "새로 시작한다"}], "focus": 1,
		"cancel": "돌아가기", "on_cancel": show_title, "on_pick": func(_i: int) -> void: _wipe_and_go()})


func _wipe_and_go() -> void:
	save.wipe()
	go_ship()


func resume() -> void:
	if save.has_run():
		_open_run(RunState.from_dict(save.data["run"]))
	else:
		go_ship()


func open_settings() -> void:
	var screen := SettingsScreen.new()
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
	if host is RunDirector:
		(host as RunDirector).attach_to(game)
	elif host != null:
		host.game = game
	add_child(game)
	for player in game.sfx.get_children():
		(player as AudioStreamPlayer).bus = &"SFX"


func start_training() -> void:
	_open_game(null)


func go_ship() -> void:
	var ship := Ship.new(self)
	_open_game(ship)
	save.write()
	ship.enter()


func start_run(seed_value: int = 0) -> void:
	_open_run(Loadout.new_run(save, seed_value if seed_value != 0 else int(randi()) + 1))


func _open_run(state: RunState) -> void:
	var director := RunDirector.new(state, save, screens)
	_open_game(director)
	run = director
	director.run_over.connect(_show_result)
	director.begin()


func _show_result(won: bool) -> void:
	var state := run.state
	var record := state.record
	@warning_ignore("integer_division")
	var minutes := int(record["time"]) / 60
	var relics: PackedStringArray = []
	for entry in state.mods.of_source("relic"):
		relics.append(entry["data"]["name"])
	var body := "%s %d번 구역\n전투 시간 %d분 %02d초   처치 %d\n준 피해 %d   받은 피해 %d\n유물: %s" % [Regions.ALL[state.region]["name"], state.number,
		minutes, int(record["time"]) % 60, record["kills"], roundi(record["dealt"]), roundi(record["taken"]), ", ".join(relics) if not relics.is_empty() else "없음"]
	screens.ask({"title": "빛의 근원에 닿았다" if won else "쓰러졌다", "body": body, "options": [{"title": "탐사선으로"}], "guard": 0.8, "on_pick": func(_i: int) -> void: go_ship()})


# --- 탐사선의 자리 ---

func open_station(id: String, info: Dictionary = {}) -> void:
	if id == "depart":
		start_run()
		return
	var path := STATION_FOLDER + id + ".gd"
	if ResourceLoader.exists(path):
		var screen: Screen = (load(path) as GDScript).new()
		screen.set_meta("info", info)
		screens.open(screen)
	else:
		screens.ask({"title": info.get("name", "물건 보관함"), "body": "준비 중", "options": [], "cancel": "닫기"})


func _unhandled_input(event: InputEvent) -> void:
	# 시험 중인 2.5D 화면을 바로 비교한다
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode in [KEY_F2, KEY_F3]:
		var key := "dots" if event.physical_keycode == KEY_F2 else "low_camera"
		save.data["settings"][key] = not save.data["settings"][key]
		apply_settings()
		save.write()
		return
	if run == null or screens.current != null or game.paused or run.over:
		return
	if event.is_action_pressed(&"relic_list"):
		get_viewport().set_input_as_handled()
		screens.open(ModsScreen.new())
	elif event.is_action_pressed(&"map"):
		get_viewport().set_input_as_handled()
		screens.open(MapScreen.new())
