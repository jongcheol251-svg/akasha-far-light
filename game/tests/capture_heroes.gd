extends SceneTree
## 모험가마다 싸우는 화면과 출발 화면을 PNG로 저장한다(창이 필요하므로 --headless 없이).
## 실행: ... --path game --script res://tests/capture_heroes.gd -- 저장폴더 [boden sirius … ship depart]

const BOT := preload("res://tests/hero_bot.gd")

var app: App
var folder: String = ""


func _initialize() -> void:
	_run()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	folder = args[0]
	var only := args.slice(1)
	app = (load("res://scenes/app.tscn") as PackedScene).instantiate()
	app.save_path = "user://capture_%d.json" % OS.get_process_id()
	root.add_child(app)
	await process_frame
	app.save.data["settings"]["open_all"] = true
	if only.is_empty() or "ship" in only:
		MetaRules.pick_hero(app.save, "sirius")
		app.save.data["stats"]["runs"] = 3
		app.go_ship()
		await _wait(0.6)
		await _shot("ship")
	if only.is_empty() or "depart" in only:
		app.go_ship()
		await _wait(0.4)
		app.open_station("depart", Ship.STATIONS[0])
		await _shot("depart")
		app.screens.current.close()
	for id: String in Heroes.ALL:
		if only.is_empty() or id in only:
			await _hero(id)
	app.show_title()
	await process_frame
	for file: String in ["", ".bak", ".old"]:
		if FileAccess.file_exists(app.save_path + file):
			DirAccess.remove_absolute(app.save_path + file)
	app.queue_free()
	OS.delay_msec(200)
	await process_frame
	quit()


func _hero(id: String) -> void:
	MetaRules.pick_hero(app.save, id)
	app.start_run(4)
	await _wait(1.6)
	var bot: Object = BOT.new(app.game, "expert", 3)
	bot.run = app.run
	var seen := {}
	var last := {}
	for i in 60 * 40:
		bot.tick(1.0 / 60.0)
		app.game.hero.hp = maxf(app.game.hero.hp, 60.0)
		if i % 45 == 0 and app.game.phase == Game.Phase.FIGHT:
			for enemy: Enemy in app.game.enemies:
				enemy.hp = maxf(enemy.hp, 60.0)
			if app.game.enemies.size() < 4:
				app.game.spawn_enemy("robot", app.game.hero.position + Vector3(4, 0, 1))
		if i % 60 == 0 and app.game.hero.e_cooldown > 0.0:
			app.game.hero.e_cooldown = maxf(app.game.hero.e_cooldown - 3.0, 0.0)
		if app.game.frozen and app.screens.current != null:
			app.screens.current.close()
		if app.game.paused:
			app.game.set_paused(false)
		await physics_frame
		for key: StringName in [&"attack", &"skill_q", &"skill_e"]:
			var used: int = bot.actions.get(key, 0)
			if used > last.get(key, 0) and i > 200 and not seen.has(key):
				seen[key] = i + {&"attack": 16, &"skill_q": 14, &"skill_e": 24}[key]
			last[key] = used
			if seen.get(key, -1) == i:
				await _shot("%s_%s" % [id, key])
		if seen.size() == 3 and seen.values().all(func(at: int) -> bool: return at < i):
			break
	bot.run = null
	app.go_ship()
	await _wait(0.2)


func _wait(seconds: float) -> void:
	for i in roundi(seconds * 60.0):
		await physics_frame


func _shot(label: String) -> void:
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(folder.path_join(label + ".png"))
