extends SceneTree
## 전투 장면을 자동 진행해 PNG로 저장한다(창이 필요하므로 --headless 없이).
## 실행: Godot_v4.8-stable_win64_console.exe --path game --script res://tests/capture.gd -- 저장폴더 [가로 세로]

var game: Game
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
	if args.size() >= 3:
		await process_frame
		root.size = Vector2i(int(args[1]), int(args[2]))
	game = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(game)
	game.input.cursor_override = Balance.DEVICE_POS
	await _wait(0.5)
	await _save("1_start")
	# 마우스 좌표 변환 확인: 바닥 → 화면 → 바닥
	var probe := Vector3(3, 0, 1)
	var screen := game.camera_rig.camera.unproject_position(probe)
	print("창 %s, 표시 영역 %s, 좌표 왕복 오차 %.4f" % [root.size, root.get_visible_rect().size,
		game.camera_rig.floor_point(screen).distance_to(probe)])
	var lisha := game.lisha
	lisha.position = Vector3(0, 0, 2.2)
	_send(&"interact", true)
	_send(&"interact", false)
	await _wait(3.6)
	await _save("2_wave1")
	# 로봇 예고와 막기
	lisha.invuln = 100.0
	await _until(func() -> bool: return game.enemies.any(func(e: Enemy) -> bool: return e.attack == Enemy.Attack.WINDUP))
	await _wait(0.25)
	lisha.invuln = 0.0
	game.input.cursor_override = game.enemies[0].position
	_send(&"guard", true)
	await _wait(0.15)
	await _save("3_guard_telegraph")
	_send(&"guard", false)
	await _wait(0.3)
	# 여러 종류, 방패 던지기, 포드 낙하
	lisha.invuln = 100.0
	game.spawn_enemy("drone", Vector3(6, 0, -2))
	var pod := game.spawn_enemy("pod", Vector3(-5, 0, 0)) as Pod
	await _wait(0.9)
	lisha.over = 30.0
	game.shield.throw_shield(Vector3.RIGHT)
	await _wait(0.6)
	await _save("4_shield_out_pod_fall")
	# 방패 돌진
	_send(&"skill_q", true)
	_send(&"skill_q", false)
	await _wait(0.05)
	await _save("5_leap")
	# 충격 고리 예고와 고리
	lisha.invuln = 100.0
	await _wait(0.5)
	lisha.position = pod.position + Vector3(4.5, 0, 0)
	game.input.cursor_override = pod.position
	game.camera_rig.reset(lisha.position)
	await _until(func() -> bool: return pod.ring_warning > 0.0 and pod.ring_warning < 0.2)
	await _save("6_ring_warning")
	await _until(func() -> bool: return not game.rings.is_empty())
	await _wait(0.4)
	_send(&"dash", true)
	_send(&"dash", false)
	await _wait(0.05)
	await _save("7_ring_dash")
	await _wait(0.5)
	_send(&"skill_e", true)
	_send(&"skill_e", false)
	await _wait(0.6)
	await _save("8_e_active")
	_send(&"pause", true)
	await _wait(0.2)
	await _save("9_pause")
	_send(&"pause", true)
	lisha.e_time = 0.0
	lisha.invuln = 0.0
	lisha.over = 0.0
	lisha.hp = 0.0
	lisha.dead = true
	await _wait(1.4)
	await _save("10_result")
	# 실제 마우스 이벤트로 '다시 시작' 누르기
	var at: Vector2 = root.get_final_transform() * game.hud.restart_button.get_global_rect().get_center()
	for down: bool in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = down
		click.position = at
		root.push_input(click)
		await process_frame
	print("다시 시작 클릭: ", "성공" if game.phase == Game.Phase.READY else "실패")
	game.sfx.stop_all()
	await _wait(0.2)
	quit()


func _send(action: StringName, down: bool) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = down
	root.push_input(event)


func _wait(seconds: float) -> void:
	var goal := game.tick_count + roundi(seconds * 60.0)
	while game.tick_count < goal:
		await physics_frame


func _until(condition: Callable) -> void:
	for i in 900:
		if condition.call():
			return
		await _wait(1.0 / 60.0)


func _save(label: String) -> void:
	# 무적 깜박임 때문에 리샤가 빠지지 않게 저장하는 동안만 끈다
	var invuln := game.lisha.invuln
	game.lisha.invuln = 0.0
	await _wait(1.0 / 60.0)
	await process_frame
	await RenderingServer.frame_post_draw
	var path := folder.path_join(label + ".png")
	var error := root.get_texture().get_image().save_png(path)
	print("%s: %s" % [path, error_string(error)])
	game.lisha.invuln = invuln
