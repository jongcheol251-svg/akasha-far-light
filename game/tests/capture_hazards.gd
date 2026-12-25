extends SceneTree
## 불길, 물기둥, 폭탄, 보급 포드가 떨어지는 화면을 PNG로 저장한다(창이 필요하므로 --headless 없이).
## 실행: ... --path game --script res://tests/capture_hazards.gd -- 저장폴더

func _initialize() -> void:
	_run()


func _run() -> void:
	var folder: String = OS.get_cmdline_user_args()[0]
	var app: App = (load("res://scenes/app.tscn") as PackedScene).instantiate()
	app.save_path = "user://capture_%d.json" % OS.get_process_id()
	root.add_child(app)
	await process_frame
	app.start_run(4)
	await create_timer(1.6).timeout
	var game := app.game
	for enemy: Enemy in game.enemies.duplicate():
		enemy.hp = 9999.0
		enemy.stun = 99.0
	game.hero.invuln = 99.0
	var at := game.hero.position
	var vent := TerrainMaker.trap({"type": "vents", "at": at, "delay": 1.2, "roam": false})
	var crack := TerrainMaker.trap({"type": "vents", "at": at, "delay": 1.2, "roam": true})
	var water := TerrainMaker.trap({"type": "geyser", "at": at, "delay": 1.2, "roam": true})
	game.add_zone(at + Vector3(-5, 0, -1), vent)
	game.add_zone(at + Vector3(-2, 0, -3), crack)
	game.add_zone(at + Vector3(1.5, 0, -3), water)
	if not game.enemies.is_empty():
		game.add_zone(at + Vector3(4, 0, 0), {"radius": 1.6, "damage": 1.0, "delay": 1.2, "lisha": true, "tags": ["bomb", "unblockable"], "color": Color(0.65, 0.2, 1.0), "attacker": game.enemies[0]})
	game.spawn_enemy("pod", at + Vector3(-5, 0, 2.5))
	for i in 8:
		await create_timer(0.2).timeout
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/hazard%d.png" % [folder, i])
	var path := app.save_path
	app.queue_free()
	OS.delay_msec(200)
	await process_frame
	for file: String in ["", ".bak", ".old"]:
		if FileAccess.file_exists(path + file):
			DirAccess.remove_absolute(path + file)
	quit()
