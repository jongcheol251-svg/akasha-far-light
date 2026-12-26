extends SceneTree
## 한 판의 화면을 차례로 PNG로 저장한다(창이 필요하므로 --headless 없이). 사용자의 저장 파일은 건드리지 않는다.
## 실행: Godot_v4.8-stable_win64_console.exe --path game --script res://tests/capture_run.gd -- 저장폴더

var app: App
var folder: String = ""


func _initialize() -> void:
	_run()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty() or not DirAccess.dir_exists_absolute(args[0]):
		printerr("저장할 폴더(이미 있는 것)를 인자로 주세요.")
		quit(1)
		return
	folder = args[0]
	app = (load("res://scenes/app.tscn") as PackedScene).instantiate()
	app.save_path = "user://capture_%d.json" % OS.get_process_id()
	root.add_child(app)
	await _shot("01_title")
	app.open_settings()
	await _shot("02_settings")
	app.screens.current.close()
	app.go_ship()
	await _wait(0.5)
	app.game.lisha.position = Vector3(-7, 0, -3.5)
	await _shot("03_ship")
	app.game.props[4].use()
	await _shot("04_station_empty")
	app.screens.current.close()
	app.start_run(4)
	var run := app.run
	run.state.dice = 2
	run.state.credits = 260
	await _wait(2.2)
	await _shot("05_fight")
	await _clear()
	run.extras = {"vending": true, "link": true}
	await _shot("06_reward")
	run._remove("reward")
	run.pending_reward = {}
	run.give({"type": "relic", "line": "storm"}, run._after_reward)
	await _shot("07_relic_pick")
	app.screens.current._pick(0)
	app.game.lisha.position = run.doors[0].position + Vector3(0, 0, 1.5)
	app.game.input.cursor_override = run.doors[0].position
	await _wait(0.4)
	await _shot("08_doors")
	run.enter(run._spec("shop", 7))
	await _wait(0.3)
	run.game.props.filter(func(p: Prop) -> bool: return p.data.get("role", "") == "shop")[0].use()
	await _shot("09_shop")
	app.screens.current.close()
	app.screens.open(ModsScreen.new())
	await _shot("10_mods")
	app.screens.current.close()
	run.state.call = 2.4
	run.enter(run._spec("boss", 14))
	app.game.lisha.invuln = 60.0
	for i in 600:
		await _wait(1.0 / 60.0)
		if app.game.enemies.any(func(e: Enemy) -> bool: return e is Foe and (e as Foe).current != null and e.attack == Enemy.Attack.WINDUP and e.attack_time > 0.4):
			break
	await _shot("11_boss")
	# 기둥과 잘린 모서리, 함정, 정예
	run._open_region(1)
	run.enter(run._spec("fight", 5, {"skull": true}))
	Arena.use({"half": Vector2(12, 9), "cut": 4.0, "pillars": [Vector3(-5, 1, -3), Vector3(5, 0.8, 2)]})
	app.game._build_room({"color": Regions.ALL[1]["color"]})
	app.game.add_zone(Vector3(4, 0, -3), {"radius": 1.6, "damage": 10.0, "delay": 2.0, "cycle": 3.0, "color": Color(1.0, 0.45, 0.1)})
	await _wait(1.6)
	await _shot("12_room_shape")
	run._open_region(Regions.LAST)
	run.enter(run._spec("hub", 1))
	await _wait(0.4)
	await _shot("13_outer_hub")
	app.game.lisha.invuln = 0.0
	app.game.combat.apply(app.game.lisha, 9999.0, "hurt", Vector3.ZERO)
	await _wait(1.3)
	await _shot("14_result")
	app.show_title()
	app.start_training()
	await _wait(0.4)
	await _shot("15_training")
	app.show_title()
	await process_frame
	for file: String in ["", ".bak", ".old"]:
		if FileAccess.file_exists(app.save_path + file):
			DirAccess.remove_absolute(app.save_path + file)
	app.queue_free()
	OS.delay_msec(200)
	await process_frame
	quit()


func _clear() -> void:
	while app.game.phase == Game.Phase.FIGHT:
		app.game.lisha.invuln = 5.0
		for enemy: Enemy in app.game.enemies.duplicate():
			app.game.combat.apply(enemy, 9999.0, "slash", Vector3.ZERO)
		await physics_frame
	app.game.lisha.invuln = 0.0


func _wait(seconds: float) -> void:
	for i in roundi(seconds * 60.0):
		await physics_frame


func _shot(label: String) -> void:
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var error := root.get_texture().get_image().save_png(folder.path_join(label + ".png"))
	print("%s: %s" % [label, error_string(error)])
