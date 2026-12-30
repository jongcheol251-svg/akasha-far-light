extends SceneTree
## 규칙 시험. 실패가 있으면 종료 코드 1.
## 일부만 실행: 끝에 -- ring,dash 처럼 이름을 붙인다. 나눠서 동시에 돌릴 때 쓴다.
## 실행: Godot_v4.8-stable_win64_console.exe --headless --fixed-fps 60 --path game --script res://tests/run_tests.gd

var game: Game
var checks: int = 0
var failures: int = 0
var section: String = ""


func _initialize() -> void:
	_run()


func _run() -> void:
	game = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(game)
	# 화면 없이 실행하면 정사각형이 되므로 실제 화면 비율에 맞춘다
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_IGNORE
	root.content_scale_size = Vector2i(1280, 720)
	await physics_frame
	_check(root.get_visible_rect().size == Vector2(1280, 720), "시험 화면 비율 %s" % root.get_visible_rect().size)
	var only: PackedStringArray = ",".join(OS.get_cmdline_user_args()).split(",", false)
	for test: Callable in [_t_bindings, _t_move, _t_device, _t_attack, _t_guard, _t_shield, _t_recall, _t_leap,
			_t_dash, _t_ring, _t_e, _t_cancel, _t_both_clicks, _t_feedback, _t_enemy_attacks, _t_pod, _t_turns,
			_t_waves, _t_end, _t_pause, _t_ui_clicks, _t_poses]:
		section = test.get_method().trim_prefix("_t_")
		if not only.is_empty() and not section in only:
			continue
		_fresh()
		await test.call()
		print("[%s] 끝" % section)
	print("검사 %d개, 실패 %d개" % [checks, failures])
	game.sfx.stop_all()
	# 소리 스레드가 재생을 놓을 시간
	OS.delay_msec(300)
	game.queue_free()
	await process_frame
	await process_frame
	quit(1 if failures > 0 else 0)


## 리샤의 두 벌: 장수가 정해진 대로이고, 없는 장면을 고르지 않는다
func _t_poses() -> void:
	for sheet: String in ["lisha", "lisha_bare"]:
		for want: Array in [["idle", 4], ["run", 8], ["slash_a", 4], ["slash_b", 4], ["smash", 5], ["guard", 3], ["throw", 3], ["dash", 2], ["leap", 2], ["burst", 4], ["hurt", 1], ["down", 3]]:
			_check(DotActor.frames(sheet, want[0]) == want[1], "%s의 %s %d장" % [sheet, want[0], want[1]])
	_check(PoseCheck.bad(game.hero).is_empty(), "방패를 든 리샤: %s" % ", ".join(PoseCheck.bad(game.hero).slice(0, 3)))
	var swing: Dictionary = game.hero.attacks()[2]
	game.hero.state = Hero.State.ATTACK
	game.hero.attack_step = 3
	game.hero.state_time = swing["windup"] + 0.01
	_check(game.hero.pose() == ["smash", 2], "내려치는 장면은 판정과 함께: %s" % [game.hero.pose()])
	game.hero.state = Hero.State.FREE
	game.shield.throw_shield(Vector3.BACK)
	_check(game.hero.sheet() == "lisha_bare" and PoseCheck.bad(game.hero).is_empty(), "방패를 던진 리샤")


# --- 도우미 ---

func _check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("실패 [%s] %s" % [section, what])


func _near(a: float, b: float, what: String, tolerance: float = 0.01) -> void:
	_check(absf(a - b) <= tolerance, "%s: 기대 %.3f, 실제 %.3f" % [what, b, a])


func _fresh() -> void:
	game.restart()
	game.input.cursor_override = Vector3(5, 0, 3)


func _frames(n: int) -> void:
	var goal := game.tick_count + n
	while game.tick_count < goal:
		await physics_frame


func _secs(s: float) -> void:
	await _frames(roundi(s * 60.0))


func _send(action: StringName, down: bool) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = down
	root.push_input(event)


func _tap(action: StringName) -> void:
	_send(action, true)
	await _frames(1)
	_send(action, false)


## 커서를 리샤 기준 위치에 둔다
func _aim(offset: Vector3) -> void:
	game.input.cursor_override = game.lisha.position + offset


func _dummy(pos: Vector3, kind: String = "robot") -> Enemy:
	var enemy := game.spawn_enemy(kind, pos)
	enemy.stun = 1000000.0
	enemy.hp = 1000.0
	enemy.max_hp = 1000.0
	return enemy


func _lost(enemy: Enemy) -> float:
	return 1000.0 - enemy.hp


func _until(condition: Callable, limit: float = 6.0) -> bool:
	for i in roundi(limit * 60.0):
		if condition.call():
			return true
		await _frames(1)
	return false


func _hurt(amount: float, from: Vector3, tags: Array[String] = []) -> String:
	return game.combat.apply(game.lisha, amount, "hurt", from, null, tags)


# --- 시험 ---

const MOVES: Array[StringName] = [&"move_up", &"move_down", &"move_left", &"move_right"]


func _hold(actions: Array, down: bool) -> void:
	for action: StringName in actions:
		_send(action, down)


func _t_bindings() -> void:
	var keys := {&"move_up": KEY_W, &"move_down": KEY_S, &"move_left": KEY_A, &"move_right": KEY_D,
		&"skill_q": KEY_Q, &"skill_e": KEY_E, &"dash": KEY_SPACE, &"interact": KEY_F}
	for action: StringName in keys:
		var event := InputEventKey.new()
		event.physical_keycode = keys[action]
		event.pressed = true
		root.push_input(event)
		_check(game.input.is_held(action), "물리 키가 동작에 연결: " + action)
		game.input.release_all()
	var escape := InputEventKey.new()
	escape.physical_keycode = KEY_ESCAPE
	escape.pressed = true
	_check(escape.is_action(&"pause"), "Esc는 일시정지")
	for pair: Array in [[&"attack", MOUSE_BUTTON_LEFT], [&"guard", MOUSE_BUTTON_RIGHT]]:
		var click := InputEventMouseButton.new()
		click.button_index = pair[1]
		click.pressed = true
		root.push_input(click)
		_check(game.input.is_held(pair[0]), "마우스가 동작에 연결: " + pair[0])
		game.input.release_all()
	for gone: StringName in [&"move", &"skill_w", &"skill_r"]:
		_check(not InputMap.has_action(gone), "예전 동작 제거: " + gone)
	_send(&"guard", true)
	game.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	_check(not game.input.is_held(&"guard"), "포커스를 잃으면 입력 해제")


func _t_move() -> void:
	var lisha := game.lisha
	var dirs := [[[&"move_up"], Vector3(0, 0, -1)], [[&"move_down"], Vector3(0, 0, 1)],
		[[&"move_left"], Vector3(-1, 0, 0)], [[&"move_right"], Vector3(1, 0, 0)],
		[[&"move_up", &"move_left"], Vector3(-1, 0, -1)], [[&"move_up", &"move_right"], Vector3(1, 0, -1)],
		[[&"move_down", &"move_left"], Vector3(-1, 0, 1)], [[&"move_down", &"move_right"], Vector3(1, 0, 1)]]
	for pair: Array in dirs:
		_fresh()
		lisha.position = Vector3(0, 0, 2)
		game.input.cursor_override = Vector3(9, 0, -7)
		var from := lisha.position
		_hold(pair[0], true)
		await _frames(30)
		_hold(pair[0], false)
		var moved := lisha.position - from
		_check(moved.distance_to((pair[1] as Vector3).normalized() * 3.0) < 0.02, "8방향 속도 6: %s %s" % [pair[0], moved])
		var at := lisha.position
		await _frames(5)
		_check(lisha.position == at, "떼면 즉시 멈춤")
		_check(lisha.facing.angle_to(Shapes.flat_dir(lisha.position, game.input.cursor, Vector3.ZERO)) < 0.01, "이동과 상관없이 커서를 봄")
	_fresh()
	_aim(Vector3(0, 0, 5))
	await _frames(1)
	_aim(Vector3(0.2, 0, 0))
	await _frames(2)
	_check(lisha.facing.is_equal_approx(Vector3(0, 0, 1)), "커서 0.3 이내는 방향 유지")
	lisha.position = Vector3(11, 0, 3)
	_send(&"move_right", true)
	await _secs(0.5)
	_near(lisha.position.x, Balance.ROOM_HALF.x - Balance.LISHA_RADIUS, "방 안으로 제한")


func _t_device() -> void:
	await _secs(0.5)
	_check(game.phase == Game.Phase.READY and game.enemies.is_empty(), "F 전에는 시작하지 않음")
	game.lisha.position = Vector3(0, 0, 3)
	await _tap(&"interact")
	_check(game.phase == Game.Phase.READY, "2.5 밖의 F는 무시")
	game.lisha.position = Vector3(0, 0, 2.4)
	await _tap(&"attack")
	_check(game.phase == Game.Phase.READY, "좌클릭으로는 시작하지 않음")
	await _secs(0.5)
	game.lisha.position = Vector3(0, 0, 2.4)
	await _tap(&"interact")
	_check(game.phase == Game.Phase.STARTING, "2.5 안에서 F")
	await _secs(1.9)
	_check(game.waves.wave == 0, "2.0 전에는 물결 없음")
	await _secs(0.2)
	_check(game.waves.wave == 1 and game.waves.pending.size() == 3, "물결 1: 로봇 3 등장 표시")
	for item in game.waves.pending:
		_check(Shapes.flat_distance(item["pos"], game.lisha.position) >= 6.0, "등장 지점은 6 이상")
	await _secs(1.05)
	_check(game.enemies.size() == 3, "등장 표시 1.0 뒤 생성")


## 좌클릭을 누른 채 타 시작 프레임을 기록한다. 히트스톱으로 멈춘 프레임은 뺀다
func _attack_starts(count: int) -> Array:
	var lisha := game.lisha
	var starts: Array = []
	var played := 0
	var idle := 0
	var step := 0
	_send(&"attack", true)
	for i in count * 40:
		var before_time := lisha.state_time
		var before_step := step
		await _frames(1)
		if lisha.state != Lisha.State.ATTACK:
			idle += 1
		step = lisha.attack_step
		if step == before_step and lisha.state_time == before_time:
			continue
		if step != before_step:
			starts.append([step, played])
		played += 1
		if starts.size() > count:
			break
	_send(&"attack", false)
	_check(idle == 0, "누르는 동안 공격이 아닌 프레임 없음: %d" % idle)
	return starts


func _check_cycle(starts: Array, what: String) -> void:
	var order := true
	for i in starts.size():
		order = order and starts[i][0] == i % 3 + 1
	_check(order, what + ": 1→2→3 반복")
	var firsts: Array = []
	for item: Array in starts:
		if item[0] == 1:
			firsts.append(item[1])
	for i in range(1, firsts.size()):
		_near((firsts[i] - firsts[i - 1]) / 60.0, 0.91, what + ": 1타부터 다음 1타", 0.017)
	# 한 주기는 54~55프레임이므로 평균은 여러 주기일 때만 본다
	if firsts.size() >= 8:
		_near((firsts[-1] - firsts[0]) / 60.0 / (firsts.size() - 1), 0.91, what + ": 평균 주기", 0.004)
	for i in range(1, starts.size()):
		var expected := 0.24 if starts[i - 1][0] < 3 else 0.43
		_near((starts[i][1] - starts[i - 1][1]) / 60.0, expected, what + ": %d타 길이" % starts[i - 1][0], 0.017)


func _t_attack() -> void:
	var lisha := game.lisha
	var shield := game.shield
	_aim(Vector3(5, 0, 0))
	_check_cycle(await _attack_starts(30), "빈 방")
	_fresh()
	lisha.position = Vector3.ZERO
	var enemy := _dummy(Vector3(2.2, 0, 0))
	_aim(Vector3(5, 0, 0))
	# 전진해도 적과의 거리가 유지되도록 밀리지 않게 둔다
	enemy.immovable = true
	enemy.position = Vector3(2.6, 0, 0)
	_check_cycle(await _attack_starts(3), "적을 때릴 때")
	# 한 번 눌러도 한 타, 피해와 전진
	for data: Array in [[1, 11.0, 0.3], [2, 12.0, 0.3], [3, 24.0, 0.6]]:
		_fresh()
		var target := _dummy(Vector3(2.9, 0, 3))
		target.immovable = true
		lisha.combo_next = data[0]
		lisha.combo_time = 0.6
		_aim(Vector3(5, 0, 0))
		await _tap(&"attack")
		await _secs(0.8)
		_near(_lost(target), data[1], "%d타 피해" % data[0])
		_near(lisha.position.x, data[2], "%d타 전진" % data[0])
		_check(lisha.state == Lisha.State.FREE, "한 번 누르면 한 타")
	# 부채꼴 각도: 70도는 1타 밖, 3타 안
	for data: Array in [[1, 0.0], [3, 24.0]]:
		_fresh()
		var side := _dummy(Vector3(cos(deg_to_rad(68)), 0, sin(deg_to_rad(68))) * 2.0 + Vector3(0, 0, 3))
		side.immovable = true
		lisha.combo_next = data[0]
		lisha.combo_time = 0.6
		_aim(Vector3(5, 0, 0))
		await _tap(&"attack")
		await _secs(0.8)
		_near(_lost(side), data[1], "%d타 각도" % data[0])
	# 마무리 뒤 0.6 안이면 다음 타, 지나면 1타
	_fresh()
	await _tap(&"attack")
	await _secs(0.7)
	await _tap(&"attack")
	_check(lisha.attack_step == 2, "0.6 안에 다시: 2타")
	await _secs(0.95)
	await _tap(&"attack")
	_check(lisha.attack_step == 1, "0.6 지나면 1타")
	# 방향은 타를 시작할 때 고정, 공격하며 걷기
	_fresh()
	_aim(Vector3(5, 0, 0))
	_send(&"attack", true)
	await _frames(1)
	game.input.cursor_override = lisha.position + Vector3(0, 0, -5)
	await _frames(5)
	_check(lisha.facing.is_equal_approx(Vector3.RIGHT), "타 중에는 방향 고정")
	await _secs(0.25)
	_check(lisha.attack_step == 2 and lisha.facing.angle_to(Vector3.FORWARD) < 0.2, "다음 타는 새 커서 방향")
	_fresh()
	lisha.position = Vector3(-5, 0, 3)
	_aim(Vector3(0, 0, -100000))
	_hold([&"attack", &"move_right"], true)
	await _secs(1.0)
	_near(lisha.position.x, -2.0, "공격 중 이동 3.0", 0.06)
	_hold([&"attack", &"move_right"], false)
	# 방패가 나가 있어도 똑같음
	_fresh()
	shield.throw_shield(Vector3.BACK)
	var target := _dummy(Vector3(2.0, 0, 3))
	_aim(Vector3(5, 0, 0))
	await _tap(&"attack")
	await _secs(0.1)
	_near(_lost(target), 11.0, "방패 없이도 1타")
	_check(not shield.in_hand(), "공격은 방패와 무관")
	_fresh()
	_aim(Vector3(5, 0, 0))
	shield.throw_shield(Vector3.BACK)
	_check_cycle(await _attack_starts(6), "방패가 나가 있을 때")
	_fresh()
	_aim(Vector3(5, 0, 0))
	lisha.combo_next = 3
	lisha.combo_time = 0.6
	await _tap(&"attack")
	await _secs(0.3)
	_check(shield.in_hand(), "3타도 방패를 던지지 않음")


func _t_guard() -> void:
	var lisha := game.lisha
	var near := _dummy(Vector3(-4, 0, 3))
	var far := _dummy(Vector3(-9, 0, -6))
	_aim(Vector3(5, 0, 0))
	_send(&"guard", true)
	await _frames(1)
	_check(lisha.state == Lisha.State.GUARD_WINDUP, "누르는 즉시 막기 준비")
	await _secs(0.4)
	_check(lisha.is_blocking(), "0.04 뒤 막기")
	_check(near.taunt > 0.0 and far.taunt == 0.0, "반지름 6 도발")
	_check(_hurt(12.0, lisha.position + Vector3(2, 0, 0)) == "blocked", "정면 막기")
	_near(lisha.hp, 100.0, "HP 그대로")
	_near(lisha.over, 7.2, "과생명 60%")
	_check(lisha.invuln == 0.0 and lisha.state == Lisha.State.GUARD_HOLD, "막기 성공은 경직·무적 없음")
	var edge := Vector3(cos(deg_to_rad(74)), 0, sin(deg_to_rad(74))) * 2.0
	_check(_hurt(1.0, lisha.position + edge) == "blocked", "74도는 막음")
	_hurt(500.0, lisha.position + Vector3(2, 0, 0))
	_near(lisha.over, 50.0, "과생명 최대 50")
	_near(game.stats["blocked"], 513.0, "막은 피해 합계")
	# 방패 게이지: 들 때 10, 1초에 20, 막을 때마다 피해의 1.2배(많아도 40)
	_check(lisha.guard_gauge < 28.0 and lisha.guard_gauge > 0.0, "막을수록 게이지가 닳음: %.1f" % lisha.guard_gauge)
	_check(await _until(func() -> bool: return not lisha.is_blocking(), 3.0) and lisha.guard_broken, "바닥나면 방패가 밀려남")
	var frames := 0
	while not lisha.is_blocking() and frames < 200:
		await _frames(1)
		frames += 1
	_near(frames / 60.0, 0.6 + 45.0 / 42.0, "계속 누르고 있으면 45까지 찬 뒤 다시", 0.1)
	lisha.guard_gauge = 100.0
	var hp := lisha.hp
	var shot := Projectile.new()
	game.add_child(shot)
	shot.setup(game, lisha.position + Vector3(1.5, 0, 0), Vector3.LEFT)
	game.projectiles.append(shot)
	var blocked: float = game.stats["blocked"]
	await _secs(0.3)
	_check(game.projectiles.is_empty() and lisha.hp == hp, "정면 투사체 막고 소멸")
	_near(game.stats["blocked"], blocked + 8.0, "탄 피해 막음")
	var over := lisha.over
	_check(_hurt(12.0, lisha.position + Vector3(-2, 0, 0)) == "hit", "뒤는 맞음")
	_near(lisha.over, over - 12.0, "과생명이 먼저 흡수")
	_near(lisha.invuln, 0.6, "피격 무적 0.6")
	_check(lisha.state == Lisha.State.HURT, "피격 경직")
	_check(_hurt(12.0, lisha.position + Vector3(-2, 0, 0)) == "ignored", "무적 중 무시")
	_fresh()
	lisha.position = Vector3(-5, 0, 3)
	_aim(Vector3(0, 0, -5))
	_hold([&"guard", &"move_right"], true)
	await _secs(1.0)
	_near(lisha.position.x, -2.5, "막는 중 이동 2.5", 0.06)
	_hold([&"guard", &"move_right"], false)
	await _frames(1)
	_near(lisha.guard_gauge, 100.0 - 10.0 - 20.0, "1초 들고 있으면 30이 닳음", 1.5)
	await _secs(1.6)
	_near(lisha.guard_gauge, 100.0, "내려 두면 다시 참", 0.1)
	_fresh()
	_aim(Vector3(5, 0, 0))
	_send(&"guard", true)
	await _secs(0.2)
	_check(_hurt(20.0, lisha.position + Vector3(2, 0, 0), ["unblockable"]) == "hit", "막기 불가")
	_near(lisha.hp, 80.0, "막기 불가 피해")
	_fresh()
	lisha.over = 30.0
	await _secs(2.9)
	_near(lisha.over, 30.0, "3.0 전에는 유지")
	await _secs(1.1)
	_near(lisha.over, 25.0, "초당 5 감소", 0.2)
	_send(&"guard", true)
	await _secs(1.0)
	_near(lisha.over, 25.0, "막는 중에는 감소 없음", 0.3)
	await _just_guard()


## 저스트 가드: 누른 뒤 0.35초 안에 막기
func _just_guard() -> void:
	var lisha := game.lisha
	var tags: Array[String] = ["melee"]
	for late: bool in [false, true]:
		_fresh()
		game.stats["perfect"] = 0
		var foe := _dummy(lisha.position + Vector3(1.5, 0, 0))
		foe.stun = 0.0
		foe.attack = Enemy.Attack.WINDUP
		_aim(Vector3(5, 0, 0))
		_send(&"guard", true)
		await _secs(0.45 if late else 0.25)
		foe.stagger = 0.0
		_check(game.combat.apply(lisha, 10.0, "hurt", foe.position, foe, tags) == "blocked", "막음")
		_near(lisha.over, 6.0 if late else 14.0, "늦으면 보통 막기" if late else "저스트 가드는 보호막 +8", 0.1)
		_check((game.stats["perfect"] == 1) != late and (foe.stagger >= 0.6) != late, "늦으면 비틀거리지 않음" if late else "때린 적이 비틀거림")
		if not late:
			_check(foe.attack == Enemy.Attack.NONE, "공격이 끊김")
			_hurt(10.0, lisha.position + Vector3(2, 0, 0))
			_near(lisha.over, 20.0, "한 번 누를 때 덤은 한 번", 0.1)
		_check((lisha.guard_gauge > 85.0) != late, "저스트 가드는 게이지를 쓰지 않음: %.1f" % lisha.guard_gauge)
		_send(&"guard", false)
		await _secs(0.15)
		_check(lisha.guard_ready(), "바로 다시 막을 수 있음")
	# 짧게 눌렀다 떼도, 등 뒤에서 와도 된다
	_fresh()
	game.stats["perfect"] = 0
	_aim(Vector3(5, 0, 0))
	await _tap(&"guard")
	await _secs(0.2)
	_check(_hurt(10.0, lisha.position + Vector3(-2, 0, 0)) == "blocked" and game.stats["perfect"] == 1, "짧게 누르고 등 뒤에서 맞아도 저스트 가드")
	_check(lisha.facing.x < -0.9, "막은 쪽으로 돌아섬")
	await _secs(0.45)
	_check(lisha.state == Lisha.State.FREE, "막은 뒤에는 떼어 둔 대로 풀림")
	# 맞기 직전의 신호
	_fresh()
	game.stats["parry_cues"] = 0
	game.stats["perfect"] = 0
	var robot := game.spawn_enemy("robot", lisha.position + Vector3(1.4, 0, 0))
	robot.cooldown = 0.0
	_check(await _until(func() -> bool: return game.stats["parry_cues"] == 1), "내려치기 직전에 신호")
	_near(Balance.ROBOT["windup"] - robot.attack_time, Lisha.JUST_LEAD, "0.42초 전", 0.05)
	await _secs(0.2)
	_send(&"guard", true)
	await _secs(0.3)
	_send(&"guard", false)
	_check(game.stats["perfect"] == 1, "신호를 보고 0.2초 뒤에 눌러도 성공")
	_check(game.stats["parry_cues"] == 1, "신호는 공격마다 한 번")


func _t_shield() -> void:
	var lisha := game.lisha
	var shield := game.shield
	var enemy := _dummy(Vector3(5, 0, 3))
	enemy.immovable = true
	_aim(Vector3(5, 0, 0))
	await _tap(&"skill_q")
	await _frames(4)
	_check(shield.in_hand() and lisha.q_cooldown == 0.0, "던지기 준비 0.1")
	await _frames(3)
	_check(shield.state == Shield.State.OUT, "Q에 방패가 날아감")
	_near(lisha.q_cooldown, 5.0, "던질 때부터 대기 5", 0.03)
	_check(await _until(func() -> bool: return shield.state == Shield.State.HOVER), "머묾")
	_near(Shapes.flat_distance(shield.position, lisha.position), 9.0, "최대 거리 9", 0.05)
	_near(_lost(enemy), 20.0, "나가는 방패 20")
	var frames := 0
	while shield.state == Shield.State.HOVER:
		await _frames(1)
		frames += 1
	_near(frames / 60.0, 1.2, "머묾 1.2", 0.03)
	_check(await _until(func() -> bool: return shield.in_hand()), "귀환 후 잡음")
	_near(_lost(enemy), 34.0, "귀환 14")
	# 손에 있고 대기 중인 Q는 실패
	var fails: int = game.sfx.played.get("fail", 0)
	await _tap(&"skill_q")
	_check(shield.in_hand() and lisha.state == Lisha.State.FREE and lisha.q_fail > 0.0, "대기 중 Q: 흔들림")
	_check(game.sfx.played.get("fail", 0) == fails + 1, "실패음")
	await _secs(5.0)
	_check(shield.in_hand() and lisha.q_cooldown == 0.0, "실패한 Q는 뒤늦게 나가지 않음")
	_fresh()
	lisha.position = Vector3(10, 0, 3)
	shield.throw_shield(Vector3.RIGHT)
	await _secs(0.3)
	_check(shield.state == Shield.State.HOVER and shield.position.x <= 11.41, "벽에서 멈춤")
	shield.age = 3.99
	await _frames(2)
	_check(shield.in_hand(), "4.0 지나면 손으로")


func _t_recall() -> void:
	var lisha := game.lisha
	var shield := game.shield
	for wanted: Shield.State in [Shield.State.OUT, Shield.State.HOVER, Shield.State.RETURN]:
		_fresh()
		var enemy := _dummy(Vector3(4, 0, 3))
		enemy.immovable = true
		shield.throw_shield(Vector3.RIGHT)
		if wanted == Shield.State.OUT:
			await _until(func() -> bool: return shield.travelled > 6.0)
		else:
			await _until(func() -> bool: return shield.state == wanted)
		if wanted == Shield.State.RETURN:
			await _until(func() -> bool: return shield.position.x < 3.0)
		enemy.hp = 1000.0
		enemy.hitstop = 0.0
		if wanted == Shield.State.RETURN:
			enemy.position = Vector3(1.6, 0, 3)
			shield.hit_list.append(enemy)
		_aim(Vector3(-3, 0, 0))
		var fails: int = game.sfx.played.get("fail", 0)
		_send(&"guard", true)
		await _frames(1)
		_check(shield.state == Shield.State.RECALL, "우클릭으로 불러들임 " + str(wanted))
		_check(game.sfx.played.get("fail", 0) == fails, "실패음 없음")
		_check(await _until(func() -> bool: return shield.in_hand(), 1.5), "불러들이기 완료 " + str(wanted))
		_near(_lost(enemy), 16.0, "불러들이기 피해 16, 상태 " + str(wanted))
		# 잡는 다음 틱에 준비, 0.04 뒤 막기
		await _frames(1)
		_check(lisha.state == Lisha.State.GUARD_WINDUP, "잡는 즉시 막기 시작 " + str(wanted))
		await _frames(3)
		_check(lisha.is_blocking(), "불러들인 뒤 바로 막기 " + str(wanted))
		_send(&"guard", false)
	# 막다가 던진 경우: 누르고 있던 우클릭은 방금 던진 방패를 불러들이지 않는다
	_fresh()
	_aim(Vector3(5, 0, 0))
	_send(&"guard", true)
	await _secs(0.2)
	await _tap(&"skill_q")
	await _secs(0.3)
	_check(shield.state in [Shield.State.OUT, Shield.State.HOVER], "누르고 있던 우클릭은 회수 안 함")
	_send(&"guard", false)
	await _frames(1)
	_send(&"guard", true)
	await _frames(1)
	_check(shield.state == Shield.State.RECALL, "다시 누르면 불러들임")
	# 던지기 준비 중에 누른 우클릭은 던진 뒤 불러들인다
	_fresh()
	_aim(Vector3(5, 0, 0))
	await _tap(&"skill_q")
	await _frames(2)
	_send(&"guard", true)
	await _secs(0.2)
	_check(shield.state == Shield.State.RECALL or lisha.is_blocking(), "Q 뒤 우클릭: 불러들이기")


func _t_leap() -> void:
	var lisha := game.lisha
	var shield := game.shield
	for wanted: Shield.State in [Shield.State.OUT, Shield.State.HOVER, Shield.State.RETURN, Shield.State.RECALL]:
		_fresh()
		shield.throw_shield(Vector3.RIGHT)
		lisha.q_cooldown = 5.0
		if wanted == Shield.State.OUT:
			await _until(func() -> bool: return shield.travelled > 6.0)
		else:
			await _until(func() -> bool: return shield.state == (Shield.State.HOVER if wanted == Shield.State.RECALL else wanted))
		if wanted == Shield.State.RETURN:
			await _until(func() -> bool: return shield.position.x < 7.0)
		if wanted == Shield.State.RECALL:
			await _tap(&"guard")
		_check(shield.state == wanted, "준비 상태 " + str(wanted))
		var enemy := _dummy(Vector3(2.5, 0, 3))
		enemy.immovable = true
		enemy.hitstop = 0.0
		var goal := Vector3(shield.position.x, 0, shield.position.z)
		_aim(Vector3(0, 0, -5))
		var from := lisha.position
		await _tap(&"skill_q")
		_check(lisha.state in [Lisha.State.LEAP, Lisha.State.LEAP_RECOVER], "Q로 방패 돌진 " + str(wanted))
		# 0.5만큼 첫 틱에 움직인다
		_near(Shapes.flat_distance(from, lisha.position), minf(0.5, Shapes.flat_distance(from, goal)), "속도 30 " + str(wanted), 0.02)
		_check(_hurt(10.0, Vector3.ZERO) == "ignored", "돌진 중 무적 " + str(wanted))
		var target := lisha.leap_target
		_check(await _until(func() -> bool: return lisha.state == Lisha.State.FREE, 1.5), "돌진 끝 " + str(wanted))
		_check(shield.in_hand(), "도착하면 잡음 " + str(wanted))
		_check(Shapes.flat_distance(target, goal) < 0.6 and Shapes.flat_distance(lisha.position, target) < 0.01,
			"누른 순간의 방패 위치까지 %s: %s → %s" % [wanted, goal, lisha.position])
		_near(_lost(enemy), 18.0, "지나는 적 한 번 18, 상태 " + str(wanted))
	# 0.06 마무리
	_fresh()
	shield.throw_shield(Vector3.RIGHT)
	await _secs(0.5)
	await _tap(&"skill_q")
	await _until(func() -> bool: return lisha.state == Lisha.State.LEAP_RECOVER, 1.0)
	var frames := 0
	while lisha.state == Lisha.State.LEAP_RECOVER:
		await _frames(1)
		frames += 1
	_near(frames / 60.0, 0.06, "돌진 마무리 0.06", 0.015)
	# 돌진 중에는 아무것도 못 끊음
	_fresh()
	shield.throw_shield(Vector3.RIGHT)
	await _secs(0.5)
	await _tap(&"skill_q")
	for action: StringName in [&"dash", &"skill_e", &"attack", &"guard"]:
		_send(action, true)
	await _frames(2)
	_check(lisha.state == Lisha.State.LEAP, "돌진은 못 끊음")
	# 포드가 가로막으면 그 앞에서 멈추고 방패를 잡는다
	_fresh()
	shield.throw_shield(Vector3.RIGHT)
	await _secs(0.5)
	var pod := _dummy(Vector3(4, 0, 3), "pod") as Pod
	pod.targetable = true
	pod.attack = Enemy.Attack.NONE
	await _tap(&"skill_q")
	await _secs(0.4)
	_near(lisha.position.x, 4.0 - 1.4, "포드 앞에서 멈춤", 0.02)
	_check(shield.in_hand(), "방패 즉시 손에")
	_near(_lost(pod), 18.0, "막은 포드도 한 번 맞음")


func _t_dash() -> void:
	var lisha := game.lisha
	var dirs := [[[&"move_up"], Vector3(0, 0, -1)], [[&"move_down"], Vector3(0, 0, 1)],
		[[&"move_left"], Vector3(-1, 0, 0)], [[&"move_right"], Vector3(1, 0, 0)],
		[[&"move_up", &"move_left"], Vector3(-1, 0, -1)], [[&"move_up", &"move_right"], Vector3(1, 0, -1)],
		[[&"move_down", &"move_left"], Vector3(-1, 0, 1)], [[&"move_down", &"move_right"], Vector3(1, 0, 1)]]
	for pair: Array in dirs:
		_fresh()
		lisha.position = Vector3.ZERO
		_aim(Vector3(3, 0, 1))
		_hold(pair[0], true)
		_send(&"dash", true)
		await _frames(1)
		# 도착 전에 이동 키를 떼어 대쉬 거리만 잰다
		_hold(pair[0], false)
		_check(_hurt(10.0, Vector3.ZERO) == "ignored", "대쉬 무적 " + str(pair[0]))
		await _secs(0.4)
		_check(lisha.position.distance_to((pair[1] as Vector3).normalized() * 4.0) < 0.02, "대쉬 방향 4.0: %s %s" % [pair[0], lisha.position])
	_fresh()
	lisha.position = Vector3.ZERO
	_aim(Vector3(-3, 0, -3))
	await _tap(&"dash")
	await _secs(0.3)
	_check(lisha.position.distance_to(Vector3(-1, 0, -1).normalized() * 4.0) < 0.02, "이동 키가 없으면 커서 방향")
	# 무적 0.24, 대기 0.9
	_fresh()
	await _tap(&"dash")
	var safe := 1
	while _hurt(0.0, Vector3.ZERO) == "ignored" and safe < 60:
		await _frames(1)
		safe += 1
	_near((safe - 1) / 60.0, 0.24, "무적 0.24", 0.018)
	_fresh()
	await _tap(&"dash")
	_near(lisha.dash.cooldown, 0.9, "시작부터 대기 0.9", 0.01)
	await _secs(0.65)
	var at := lisha.position
	await _tap(&"dash")
	await _secs(0.3)
	_check(lisha.position == at, "0.2 넘게 남으면 버림")
	_fresh()
	lisha.dash.cooldown = 0.15
	await _tap(&"dash")
	await _secs(0.4)
	_check(lisha.position != Balance.LISHA_START, "0.2 안에 끝나면 실행")
	# 방패 상태를 바꾸지 않고 적을 통과
	_fresh()
	_dummy(Vector3(2, 0, 3))
	_aim(Vector3(5, 0, 0))
	game.shield.throw_shield(Vector3.BACK)
	await _frames(2)
	await _tap(&"dash")
	_check(game.shield.state == Shield.State.OUT, "대쉬는 방패를 바꾸지 않음")
	await _secs(0.3)
	_near(lisha.position.x, 4.0, "적 통과")
	_check(game.shield.state != Shield.State.RECALL and not game.shield.in_hand(), "방패는 그대로")
	# 포드: 정면이면 멈춤, 비스듬하면 미끄러짐
	for data: Array in [[0.0, true], [1.0, false]]:
		_fresh()
		var pod := _dummy(Vector3(3, 0, 3 + data[0]), "pod") as Pod
		pod.targetable = true
		pod.attack = Enemy.Attack.NONE
		_aim(Vector3(5, 0, 0))
		await _tap(&"dash")
		await _secs(0.3)
		if data[1]:
			_check(lisha.position.x < 1.7 and lisha.position.x > 1.0, "포드 정면에서 멈춤 %.2f" % lisha.position.x)
		else:
			_check(lisha.position.x > 2.5 and lisha.position.z < 2.6, "포드 옆으로 미끄러짐 %s" % lisha.position)
		_check(Shapes.flat_distance(pod.position, lisha.position) >= 1.38, "포드와 겹치지 않음")


## 중심에서 퍼지는 고리를 distance에 선 리샤에게 보낸다. 반환: 받은 피해
func _ring_case(distance: float, during: Callable) -> float:
	_fresh()
	var lisha := game.lisha
	# 방 크기(세로 반 9) 안에 두고 고리 중심을 거리만큼 떨어뜨린다
	lisha.position = Vector3(0, 0, minf(distance, 4.0))
	_aim(Vector3(0, 0, -5))
	var ring := game.add_ring(lisha.position - Vector3(0, 0, distance))
	await during.call(ring)
	await _secs(1.7)
	_check(game.rings.is_empty(), "고리는 끝 반지름에서 사라짐")
	_hold(MOVES, false)
	_send(&"guard", false)
	return 100.0 - lisha.hp


## 고리가 몸에 닿기 lead 프레임 전에 대쉬
func _dash_case(distance: float, keys: Array, lead: int) -> float:
	return await _ring_case(distance, func(ring: ShockRing) -> void:
		var contact := distance - Balance.LISHA_RADIUS
		await _until(func() -> bool: return ring.reach >= contact - lead * Balance.POD["ring_speed"] / 60.0 - 0.01, 2.0)
		_hold(keys, true)
		_send(&"dash", true)
		await _frames(1)
		_send(&"dash", false)
		_hold(keys, false))


func _t_ring() -> void:
	var lisha := game.lisha
	_near(await _ring_case(4.0, func(_r: ShockRing) -> void: pass), 12.0, "서 있으면 12")
	_near(await _ring_case(2.0, func(_r: ShockRing) -> void: _send(&"move_down", true)), 12.0, "걸어서 달아나도 맞음(2.0에서)")
	_near(await _ring_case(4.0, func(_r: ShockRing) -> void: _send(&"move_up", true)), 12.0, "걸어 들어가도 맞음")
	_near(await _ring_case(4.0, func(_r: ShockRing) -> void: _send(&"guard", true)), 12.0, "막아도 맞음")
	_near(await _ring_case(20.5, func(_r: ShockRing) -> void: pass), 0.0, "20 밖은 안전(반지름 더함)")
	_near(await _dash_case(4.0, [&"move_up"], 3), 0.0, "대쉬로 안쪽 통과")
	_near(await _dash_case(4.0, [&"move_up"], 0), 12.0, "이미 닿은 뒤의 대쉬는 늦음")
	# 예고를 보자마자 걸어 나가도 달아날 수 없다
	for start: float in [2.5, 4.0, 6.0]:
		_fresh()
		var pod := game.spawn_enemy("pod", Vector3(-9, 0, -6)) as Pod
		lisha.position = Vector3(5, 0, 5)
		await _until(func() -> bool: return not pod.falling(), 3.0)
		pod.ring_timer = 0.01
		lisha.position = pod.position + Vector3(start, 0, 0)
		await _until(func() -> bool: return pod.ring_warning > 0.0, 2.0)
		_hold([&"move_right", &"move_down"], true)
		await _until(func() -> bool: return pod.ring_warning == 0.0, 2.0)
		await _until(func() -> bool: return game.rings.is_empty(), 2.0)
		_hold(MOVES, false)
		_near(lisha.hp, 88.0, "예고부터 걸어 나가도 맞음(거리 %.1f)" % start)
	# 어느 방향으로 대쉬해도 닿기 직전이면 피한다
	for data: Array in [["안쪽", [&"move_up"]], ["옆", [&"move_right"]], ["바깥", [&"move_down"]]]:
		var good: Array[int] = []
		for lead in range(1, 19):
			if await _dash_case(4.0, data[1], lead) == 0.0:
				good.append(lead)
		print("  대쉬 %s 회피 가능 시점(닿기 N프레임 전, 거리 4): %s" % [data[0], good])
		_check(good.size() >= 9 and good.has(1) and good.has(8), "%s 대쉬 회피 여유 %s" % [data[0], good])
	# 피해는 고리 하나에 한 번
	_fresh()
	lisha.position = Vector3(0, 0, 4)
	game.add_ring(Vector3.ZERO)
	await _until(func() -> bool: return lisha.hp < 100.0, 2.0)
	lisha.invuln = 0.0
	lisha.hitstop = 0.0
	lisha.knock_time = 0.0
	lisha.position = Vector3(0, 0, game.rings[0].reach)
	await _secs(1.2)
	_near(lisha.hp, 88.0, "고리 하나는 한 번만")


func _t_e() -> void:
	var lisha := game.lisha
	var enemy := _dummy(Vector3(5, 0, 3))
	var outside := _dummy(Vector3(-8, 0, 3))
	await _tap(&"skill_e")
	_near(lisha.over, 20.0, "시전 즉시 과생명 +20")
	_check(_hurt(10.0, Vector3.ZERO) == "ignored", "준비 중 무적")
	await _secs(0.18)
	_check(lisha.state == Lisha.State.E_WINDUP, "준비 0.25")
	await _secs(0.12)
	_check(lisha.e_time > 4.8 and game.stats["e_used"] == 1, "지속 시작")
	_hurt(999.0, lisha.position + Vector3.LEFT)
	_near(lisha.hp, 1.0, "HP 1 아래로 내려가지 않음")
	_check(not lisha.dead, "죽지 않음")
	lisha.over = 35.0
	enemy.stun = 100.0
	enemy.position = Vector3(5, 0, 3)
	await _secs(3.5)
	_near(lisha.over, 35.0, "지속 중 감소 없음")
	_check(await _until(func() -> bool: return lisha.e_time == 0.0), "종료")
	_near(_lost(enemy), 100.0, "30 + 과생명 35 x 2")
	_near(enemy.stun, 2.0, "2.0 정지", 0.03)
	_near(_lost(outside), 0.0, "반지름 6 밖")
	_near(lisha.over, 0.0, "과생명 0")
	_near(lisha.e_cooldown, 25.0, "종료부터 대기 25", 0.05)
	await _secs(0.3)
	var at := enemy.position
	await _secs(1.0)
	_check(enemy.position == at, "정지 중 이동 없음")
	_fresh()
	var other := _dummy(Vector3(3, 0, 3))
	await _tap(&"skill_e")
	await _secs(0.4)
	lisha.over = 50.0
	await _until(func() -> bool: return lisha.e_time == 0.0)
	_near(_lost(other), 130.0, "최대 130")
	_fresh()
	await _tap(&"skill_e")
	await _secs(0.5)
	game.phase = Game.Phase.STARTING
	game.phase_time = 0.01
	await _frames(3)
	_check(lisha.e_time == 0.0 and lisha.e_cooldown == 0.0 and game.stats["e_used"] == 0, "전투 시작 때 대기·횟수 초기화")
	_fresh()
	await _tap(&"skill_e")
	game.phase = Game.Phase.STARTING
	game.phase_time = 0.01
	await _secs(0.5)
	_check(lisha.e_time == 0.0 and lisha.e_cooldown == 0.0, "시작 직전에 쓴 E는 이어지지 않음")
	# Q 연타와 Q·우클릭 동시 입력은 방패를 던지기만 한다
	for gap: int in [2, 6, 12]:
		_fresh()
		_aim(Vector3(5, 0, 0))
		await _tap(&"skill_q")
		await _frames(gap)
		await _tap(&"skill_q")
		await _secs(0.25)
		_check(game.shield.state in [Shield.State.OUT, Shield.State.HOVER] and lisha.state != Lisha.State.LEAP, "Q 연타 %d프레임" % gap)
	_fresh()
	_aim(Vector3(5, 0, 0))
	_hold([&"skill_q", &"guard"], true)
	await _secs(0.4)
	_check(game.shield.state in [Shield.State.OUT, Shield.State.HOVER], "Q와 우클릭 동시: 던지기만")
	_hold([&"skill_q", &"guard"], false)


## 상태를 만든 뒤 action을 눌러 바로 wanted가 되는지
func _cut(setup: Callable, action: StringName, wanted: Lisha.State, what: String) -> void:
	_fresh()
	_aim(Vector3(5, 0, 0))
	await setup.call()
	_send(action, true)
	await _frames(1)
	_check(game.lisha.state == wanted, "%s: %s (실제 %d)" % [what, action, game.lisha.state])


func _t_cancel() -> void:
	var lisha := game.lisha
	var shield := game.shield
	# 공격의 준비·판정·마무리 어디서든 즉시
	for wait: int in [1, 6, 12]:
		for pair: Array in [[&"dash", Lisha.State.DASH], [&"guard", Lisha.State.GUARD_WINDUP],
				[&"skill_q", Lisha.State.THROW_WINDUP], [&"skill_e", Lisha.State.E_WINDUP]]:
			await _cut(func() -> void:
				await _tap(&"attack")
				await _frames(wait - 1), pair[0], pair[1], "공격 %d프레임" % wait)
	# 막기 중
	for pair: Array in [[&"dash", Lisha.State.DASH], [&"skill_q", Lisha.State.THROW_WINDUP], [&"skill_e", Lisha.State.E_WINDUP]]:
		await _cut(func() -> void:
			_send(&"guard", true)
			await _secs(0.2), pair[0], pair[1], "막는 중")
	await _cut(func() -> void:
		_send(&"guard", true)
		await _secs(0.2), &"attack", Lisha.State.GUARD_HOLD, "우클릭을 누른 채 공격 불가")
	_send(&"guard", false)
	await _frames(2)
	_check(lisha.state != Lisha.State.ATTACK, "방패를 내리는 동안에는 공격이 나가지 않음")
	_check(await _until(func() -> bool: return lisha.state == Lisha.State.ATTACK, 0.45), "내린 뒤 공격")
	# 대쉬 중에는 E만
	for action: StringName in [&"attack", &"guard", &"skill_q"]:
		await _cut(func() -> void: await _tap(&"dash"), action, Lisha.State.DASH, "대쉬 중")
	await _cut(func() -> void: await _tap(&"dash"), &"skill_e", Lisha.State.E_WINDUP, "대쉬 중 E")
	_fresh()
	_send(&"attack", true)
	await _tap(&"dash")
	await _secs(0.25)
	_check(lisha.state == Lisha.State.ATTACK, "대쉬가 끝나면 누르던 공격")
	# 던지기 준비: SPACE, E만. 방패와 대기는 그대로
	await _cut(func() -> void: await _tap(&"skill_q"), &"attack", Lisha.State.THROW_WINDUP, "던지기 준비 중")
	await _cut(func() -> void: await _tap(&"skill_q"), &"guard", Lisha.State.THROW_WINDUP, "던지기 준비 중")
	for pair: Array in [[&"dash", Lisha.State.DASH], [&"skill_e", Lisha.State.E_WINDUP]]:
		await _cut(func() -> void: await _tap(&"skill_q"), pair[0], pair[1], "던지기 준비 중")
		await _secs(0.5)
		_check(shield.in_hand() and lisha.q_cooldown == 0.0, "방패 유지, Q 대기 안 씀")
	# E 준비는 못 끊음
	for action: StringName in [&"attack", &"guard", &"skill_q", &"dash"]:
		await _cut(func() -> void: await _tap(&"skill_e"), action, Lisha.State.E_WINDUP, "E 준비 중")
	# E 지속 중 다른 동작
	_fresh()
	await _tap(&"skill_e")
	await _secs(0.3)
	await _tap(&"attack")
	_check(lisha.state == Lisha.State.ATTACK and lisha.e_time > 0.0, "E 지속 중 공격")
	# 피격 경직: SPACE, E만
	for action: StringName in [&"attack", &"guard", &"skill_q"]:
		await _cut(func() -> void: _hurt(5.0, Vector3.ZERO), action, Lisha.State.HURT, "경직 중")
	for pair: Array in [[&"dash", Lisha.State.DASH], [&"skill_e", Lisha.State.E_WINDUP]]:
		await _cut(func() -> void:
			_hurt(5.0, Vector3.ZERO)
			await _frames(5), pair[0], pair[1], "경직 중")
	# 같은 프레임 우선순위 E > SPACE > Q > 우클릭 > 좌클릭
	var order := [[&"skill_e", Lisha.State.E_WINDUP], [&"dash", Lisha.State.DASH],
		[&"skill_q", Lisha.State.THROW_WINDUP], [&"guard", Lisha.State.GUARD_WINDUP], [&"attack", Lisha.State.ATTACK]]
	for i in order.size():
		_fresh()
		for j in range(i, order.size()):
			_send(order[j][0], true)
		await _frames(1)
		_check(lisha.state == order[i][1], "같은 프레임 우선 " + str(order[i][0]))
	# 새 입력이 덮어씀
	_fresh()
	lisha.hitstop = 0.3
	await _tap(&"skill_e")
	await _tap(&"attack")
	_check(lisha.buffer == &"attack", "새 입력이 버퍼를 덮어씀")
	_fresh()
	lisha.hitstop = 0.5
	await _tap(&"skill_q")
	await _secs(0.55)
	_check(lisha.state == Lisha.State.THROW_WINDUP, "히트스톱 중 버퍼 시간 정지")
	# 마무리 0.2 전 안에 누른 공격은 이어진다
	_fresh()
	await _tap(&"attack")
	await _frames(5)
	await _tap(&"attack")
	await _secs(0.2)
	_check(lisha.state == Lisha.State.ATTACK and lisha.attack_step == 2, "미리 받은 다음 타")
	# 불러들이는 중 Q
	_fresh()
	shield.throw_shield(Vector3.RIGHT)
	await _secs(0.3)
	await _tap(&"guard")
	await _tap(&"skill_q")
	_check(lisha.state in [Lisha.State.LEAP, Lisha.State.LEAP_RECOVER], "불러들이는 중 Q는 돌진")


func _t_both_clicks() -> void:
	var lisha := game.lisha
	var shield := game.shield
	_aim(Vector3(5, 0, 0))
	_send(&"attack", true)
	await _frames(4)
	_send(&"guard", true)
	await _frames(1)
	_check(lisha.state == Lisha.State.GUARD_WINDUP, "공격 중 우클릭: 막기")
	await _secs(1.0)
	_check(lisha.is_blocking(), "둘 다 누르면 막기 우선")
	_send(&"guard", false)
	_check(await _until(func() -> bool: return lisha.state == Lisha.State.ATTACK, 0.3), "우클릭을 떼면 공격 재개")
	# 방패가 나가 있을 때 둘 다: 불러들이는 동안 공격, 잡으면 막기
	_fresh()
	_aim(Vector3(5, 0, 0))
	shield.throw_shield(Vector3.BACK)
	await _secs(0.3)
	_hold([&"attack", &"guard"], true)
	await _frames(2)
	_check(shield.state == Shield.State.RECALL and lisha.state == Lisha.State.ATTACK, "불러들이며 공격")
	_check(await _until(func() -> bool: return shield.in_hand()), "귀환")
	await _frames(5)
	_check(lisha.is_blocking(), "잡는 즉시 막기 우선")
	# 막기 대기 중에는 공격, 대기가 끝나면 막기
	_fresh()
	_aim(Vector3(5, 0, 0))
	lisha.guard_cooldown = 0.5
	_hold([&"attack", &"guard"], true)
	await _frames(2)
	_check(lisha.state == Lisha.State.ATTACK, "막기 대기 중에는 공격")
	await _secs(0.55)
	_check(lisha.is_blocking(), "대기가 끝나는 즉시 막기")


func _t_feedback() -> void:
	var enemy := _dummy(Vector3(2, 0, 3))
	var other := _dummy(Vector3(-6, 0, 3))
	enemy.stun = 0.0
	enemy.cooldown = 100.0
	game.turns.gap = 100.0
	_aim(Vector3(5, 0, 0))
	var slashes: int = game.sfx.played.get("slash", 0)
	var kills: int = game.sfx.played.get("kill", 0)
	var air: int = game.sfx.played.get("swing_blade", 0)
	await _tap(&"attack")
	await _until(func() -> bool: return _lost(enemy) > 0.0, 0.5)
	_check(enemy.hitstop > 0.0 and game.lisha.hitstop > 0.0 and other.hitstop == 0.0, "히트스톱은 당사자만")
	_check(enemy.flash > 0.0, "번쩍임")
	# 번쩍일 때 색만 바꾼다. 재질의 종류를 바꾸면 그때마다 그림을 새로 준비하느라 멈칫한다
	for pair: Array in enemy._painted:
		_check((pair[0] as StandardMaterial3D).emission_enabled, "번쩍여도 재질의 종류는 그대로")
	_check(enemy.knock_time > 0.0, "밀림")
	_check(game.camera_rig.shake_time > 0.0, "흔들림")
	_check(game.sfx.played.get("slash", 0) == slashes + 1, "타격음")
	_check(game.sfx.played.get("swing_blade", 0) == air + 1, "휘두르는 소리")
	_check(enemy.stagger == 0.0, "1타는 로봇 경직 없음")
	game.combat.apply(enemy, 1.0, "heavy", game.lisha.position, null)
	_near(enemy.stagger, 0.3, "방패·3타 경직")
	var drone := _dummy(Vector3(0, 0, -5), "drone")
	game.combat.apply(drone, 1.0, "slash", game.lisha.position, null)
	_near(drone.stagger, 0.3, "드론은 모든 타격에 경직")
	game.combat.apply(drone, 2000.0, "slash", game.lisha.position, null)
	_check(game.sfx.played.get("kill", 0) == kills + 1, "처치음")
	await _frames(2)
	_check(game.enemies.size() == 2, "죽은 적 제거")

func _t_enemy_attacks() -> void:
	var lisha := game.lisha
	var robot := game.spawn_enemy("robot", Vector3(1.7, 0, 3))
	_check(await _until(func() -> bool: return robot.attack == Enemy.Attack.WINDUP, 1.0), "로봇 예고")
	var frames := 0
	while lisha.hp >= 100.0 and frames < 120:
		await _frames(1)
		frames += 1
	_near(frames / 60.0, 0.95, "예고 0.95 뒤 판정", 0.1)
	_near(lisha.hp, 88.0, "로봇 피해 12")
	_fresh()
	var drone := game.spawn_enemy("drone", Vector3(7, 0, 3))
	_check(await _until(func() -> bool: return drone.attack == Enemy.Attack.WINDUP, 1.0), "드론 예고")
	await _secs(1.12)
	_check(game.projectiles.is_empty(), "1.2 전에는 탄 없음")
	await _secs(0.13)
	_check(game.projectiles.size() == 1, "직선탄 발사")
	await _secs(1.0)
	_near(lisha.hp, 92.0, "드론 피해 8")
	_fresh()
	var away := game.spawn_enemy("drone", Vector3(11, 0, -8))
	game.lisha.position = Vector3(-10, 0, 8)
	game.camera_rig.reset(lisha.position)
	away.stun = 0.0
	_check(not game.camera_rig.is_on_screen(away.position), "화면 밖")
	await _secs(0.5)
	_check(away.attack == Enemy.Attack.NONE, "화면 밖은 공격 시작 안 함")


func _t_pod() -> void:
	var lisha := game.lisha
	var pod := game.spawn_enemy("pod", Vector3(1.5, 0, 3)) as Pod
	_send(&"guard", true)
	await _secs(1.4)
	_near(lisha.hp, 100.0, "낙하 전 피해 없음")
	_check(game.combat.apply(pod, 10.0, "slash", lisha.position) == "ignored", "낙하 중 공격 불가")
	await _secs(0.2)
	_near(lisha.hp, 80.0, "낙하 20, 막기 불가")
	_send(&"guard", false)
	var frames := 0
	while pod.calling == 0.0 and frames < 300:
		await _frames(1)
		frames += 1
		lisha.invuln = 1.0
	_near(frames / 60.0, 2.9, "첫 호출 3.0", 0.15)
	_check(game.enemies.size() == 1, "예고 중")
	await _secs(1.05)
	_check(game.enemies.size() == 2, "1.0 뒤 로봇")
	var most := 0
	for i in 40 * 60:
		lisha.invuln = 1.0
		await _frames(1)
		most = maxi(most, game.enemies.size() - 1)
	_check(most == 3 and pod.called_total == 3, "살아 있는 호출 로봇 최대 3")
	for i in 30 * 60:
		lisha.invuln = 1.0
		for enemy in game.enemies:
			if enemy is Robot:
				enemy.dead = true
		await _frames(1)
	_check(pod.called_total == 4, "총 4기: " + str(pod.called_total))
	# 충격 고리 주기: 착지 4.0에 예고, 0.8 뒤 고리, 이후 6.0
	_fresh()
	pod = game.spawn_enemy("pod", Vector3(-6, 0, -4)) as Pod
	var warns: Array[float] = []
	var shots: Array[float] = []
	var sounds: int = game.sfx.played.get("ring", 0)
	var was_warning := false
	var count := 0
	var landed := -1
	for i in 20 * 60:
		lisha.invuln = 1.0
		await _frames(1)
		if landed < 0 and pod.targetable:
			landed = i
		if pod.ring_warning > 0.0 and not was_warning:
			warns.append((i - landed) / 60.0)
		was_warning = pod.ring_warning > 0.0
		if game.rings.size() > count:
			shots.append((i - landed) / 60.0)
		count = game.rings.size()
	_check(warns.size() == 3 and shots.size() == 3, "고리 3번: %s %s" % [warns, shots])
	if warns.size() == 3 and shots.size() == 3:
		_near(warns[0], 4.0, "첫 고리 예고", 0.05)
		_near(shots[0] - warns[0], 0.8, "예고 0.8", 0.03)
		_near(warns[1] - warns[0], 6.0, "간격 6.0", 0.05)
	_check(game.sfx.played.get("ring", 0) == sounds + 3, "예고 소리")
	# 정지된 포드는 새 고리를 내지 않고, 퍼지는 고리는 남는다
	pod.ring_timer = 0.05
	pod.stun = 3.0
	await _secs(1.5)
	_check(game.rings.is_empty() and pod.ring_warning == 0.0, "정지 중 새 고리 없음")
	pod.stun = 0.0
	await _until(func() -> bool: return pod.ring_warning > 0.0, 1.0)
	await _frames(2)
	_check(pod.body.scale.x > 1.0, "예고 중 부풂")
	await _until(func() -> bool: return not game.rings.is_empty(), 1.5)
	pod.dead = true
	await _frames(3)
	_check(not game.enemies.any(func(e: Enemy) -> bool: return e is Pod), "포드 파괴")
	_check(game.rings.size() == 1, "퍼지는 고리는 남음")
	# 물결 3: 포드는 리샤에게 떨어지고, 착지 8.0 뒤에 다음 조가 나온다
	_fresh()
	game.phase = Game.Phase.FIGHT
	game.waves.start_wave(3)
	pod = game.enemies[0] as Pod
	_near(Shapes.flat_distance(pod.position, lisha.position), 0.0, "포드가 리샤 위치를 노림")
	await _secs(1.6)
	_near(lisha.hp, 80.0, "피하지 않으면 낙하 피해")
	_check(Shapes.flat_distance(pod.position, lisha.position) >= pod.radius + lisha.radius - 0.01, "포드 밖으로 밀려남")
	lisha.invuln = 100.0
	pod.call_timer = 1000.0
	await _secs(7.5)
	_check(game.waves.group == 1, "착지 8.0 전에는 다음 조 없음")
	await _secs(1.2)
	_check(game.waves.group == 2, "착지 8.0 뒤 다음 조")
	for spot: Vector3 in [Vector3(11.6, 0, 0), Vector3(0, 0, 8.6), Vector3(-11.6, 0, -8.6)]:
		_fresh()
		lisha.position = spot
		var dropped := game.spawn_enemy("pod", game.waves._pod_point()) as Pod
		await _secs(1.6)
		dropped.call_timer = 1000.0
		_check(Shapes.flat_distance(dropped.position, lisha.position) >= dropped.radius + lisha.radius - 0.02, "벽 근처 포드와 겹치지 않음 " + str(spot))
		await _secs(0.4)
		var before := lisha.position
		game.input.cursor_override = Vector3(-spot.z, 0, spot.x) if spot.x * spot.z == 0.0 else Vector3(spot.x, 0, 0)
		await _tap(&"dash")
		await _secs(0.4)
		_check(Shapes.flat_distance(before, lisha.position) > 1.0, "벽 근처 포드 옆에서 대쉬 " + str(spot))
	for corner: Vector3 in [Vector3(-11.6, 0, -8.6), Vector3(11.6, 0, 8.6), Vector3(0, 0, 0)]:
		_fresh()
		game.spawn_enemy("pod", Shapes.clamp_room(corner, Balance.POD["radius"]))
		lisha.position = corner
		var point := game.waves._pod_point()
		_check(Shapes.flat_distance(point, game.enemies[0].position) >= Balance.POD["gap"] - 0.01, "포드끼리 겹치지 않음")
		_check(point.is_equal_approx(Shapes.clamp_room(point, Balance.POD["radius"])), "포드가 방 안에 떨어짐")

func _t_turns() -> void:
	var lisha := game.lisha
	lisha.position = Vector3.ZERO
	game.camera_rig.reset(lisha.position)
	for i in 6:
		var a := TAU * i / 6.0
		game.spawn_enemy("robot", Vector3(cos(a), 0, sin(a)) * 2.0)
	for i in 4:
		var a := TAU * i / 4.0 + 0.4
		game.spawn_enemy("drone", Vector3(cos(a), 0, sin(a)) * 6.0)
	var max_melee := 0
	var max_ranged := 0
	var starts: Array[int] = []
	var was := {}
	for i in 900:
		lisha.invuln = 1.0
		await _frames(1)
		max_melee = maxi(max_melee, game.turns.count(false))
		max_ranged = maxi(max_ranged, game.turns.count(true))
		for enemy in game.enemies:
			var now := enemy.attack == Enemy.Attack.WINDUP
			if now and not was.get(enemy, false):
				starts.append(i)
			was[enemy] = now
	_check(max_melee == 2, "근접 동시 2: " + str(max_melee))
	_check(max_ranged == 2 or max_ranged == 1, "원거리 동시 2 이하: " + str(max_ranged))
	_check(starts.size() > 8, "공격이 이어짐: " + str(starts.size()))
	var smallest := 999
	for i in range(1, starts.size()):
		smallest = mini(smallest, starts[i] - starts[i - 1])
	_check(smallest >= 24, "예고 시작 간격 0.4: " + str(smallest))
	# 도발된 적이 먼저
	_fresh()
	var first := game.spawn_enemy("robot", Vector3(-1.7, 0, 3))
	var taunted := game.spawn_enemy("robot", Vector3(1.7, 0, 3))
	first.cooldown = 0.0
	taunted.cooldown = 0.0
	first.waited = 5.0
	taunted.taunt = 3.0
	await _frames(1)
	_check(taunted.attack == Enemy.Attack.WINDUP and first.attack == Enemy.Attack.NONE, "도발 우선")


func _group_now() -> Dictionary:
	var found := {}
	for item in game.waves.pending:
		found[item["kind"]] = found.get(item["kind"], 0) + 1
	for enemy in game.enemies:
		if enemy is Pod and (enemy as Pod).falling():
			found["pod"] = found.get("pod", 0) + 1
	return found


func _t_waves() -> void:
	game.phase = Game.Phase.FIGHT
	game.waves.start_wave(1)
	var seen := [[], [], []]
	var last := ""
	var clear_frames := 0
	var breaks: Array[float] = []
	for i in 60 * 60:
		if game.phase != Game.Phase.FIGHT:
			break
		game.lisha.invuln = 1.0
		var key := "%d-%d" % [game.waves.wave, game.waves.group]
		if key != last:
			last = key
			seen[game.waves.wave - 1].append(_group_now())
			if game.waves.group == 1 and game.waves.wave > 1:
				breaks.append(clear_frames / 60.0)
			clear_frames = 0
		if game.enemies.is_empty() and game.waves.pending.is_empty():
			clear_frames += 1
		if game.waves.pending.is_empty():
			var falling := game.enemies.any(func(e: Enemy) -> bool: return e is Pod and (e as Pod).falling())
			if not falling:
				for enemy in game.enemies:
					enemy.dead = true
		await _frames(1)
	for w in 3:
		_check(seen[w] == Balance.WAVES[w], "물결 %d 구성: %s" % [w + 1, str(seen[w])])
	for b in breaks:
		_near(b, 3.0, "물결 사이 3.0", 0.1)
	_check(game.won, "세 물결 뒤 승리")
	# 남은 적 2면 대기, 1이면 다음 조
	_fresh()
	game.phase = Game.Phase.FIGHT
	game.waves.start_wave(1)
	await _secs(1.1)
	game.lisha.invuln = 100.0
	game.enemies[0].dead = true
	await _frames(3)
	_check(game.waves.group == 1, "남은 2: 다음 조 없음")
	game.enemies[0].dead = true
	await _frames(3)
	_check(game.waves.group == 2 and game.waves.pending.size() == 4, "남은 1: 다음 조")


func _final_group() -> Enemy:
	game.phase = Game.Phase.FIGHT
	game.waves.wave = 3
	game.waves.group = 3
	return _dummy(Vector3(5, 0, 3))


func _t_end() -> void:
	var lisha := game.lisha
	var enemy := _final_group()
	game.combat.apply(enemy, 5000.0, "slash", lisha.position)
	_hurt(5000.0, Vector3.ZERO)
	_check(lisha.dead, "HP 0")
	await _frames(1)
	_check(game.phase == Game.Phase.ENDING and game.won, "동시 사망은 승리")
	_check(not game.hud.result_panel.visible, "1.0 전에는 결과창 없음")
	await _secs(1.1)
	_check(game.phase == Game.Phase.RESULT and game.hud.result_panel.visible, "승리 결과창")
	_check(game.hud.result_label.text.begins_with("승리"), "승리 표시")
	_send(&"pause", true)
	_check(not game.paused, "결과창에서 Esc 무시")
	_fresh()
	enemy = _final_group()
	lisha.q_cooldown = 3.0
	lisha.e_cooldown = 9.0
	lisha.guard_cooldown = 0.5
	lisha.dash.cooldown = 0.5
	lisha.over = 10.0
	game.shield.throw_shield(Vector3.RIGHT)
	game.add_ring(Vector3(8, 0, -6))
	_hurt(5000.0, Vector3.ZERO)
	await _secs(1.2)
	_check(not game.won and game.hud.result_label.text.begins_with("패배"), "패배 결과창")
	for word: String in ["전투 시간", "도달 웨이브", "받은 피해", "막은 피해", "E 사용"]:
		_check(word in game.hud.result_label.text, "결과 항목 " + word)
	_near(game.stats["taken"], 110.0, "받은 피해(과생명 흡수 10 포함)")
	game.hud.restart_button.pressed.emit()
	_check(game.phase == Game.Phase.READY and not game.hud.result_panel.visible, "다시 시작")
	_check(lisha.hp == 100.0 and lisha.over == 0.0 and not lisha.dead, "HP·과생명 초기화")
	_check(lisha.q_cooldown == 0.0 and lisha.e_cooldown == 0.0 and lisha.e_time == 0.0 \
		and lisha.guard_cooldown == 0.0 and lisha.dash.cooldown == 0.0, "대기 초기화")
	_check(game.enemies.is_empty() and game.projectiles.is_empty() and game.rings.is_empty() and game.waves.wave == 0, "적·고리·물결 초기화")
	_check(game.shield.in_hand() and lisha.position == Balance.LISHA_START and lisha.state == Lisha.State.FREE, "방패·위치 초기화")
	_check(game.stats["taken"] == 0.0 and game.stats["time"] == 0.0, "기록 초기화")


func _t_pause() -> void:
	var lisha := game.lisha
	_send(&"pause", true)
	_check(game.paused and game.hud.pause_panel.visible, "Esc 일시정지")
	_send(&"skill_e", true)
	await _secs(0.3)
	_check(lisha.position == Balance.LISHA_START and lisha.state == Lisha.State.FREE, "정지 중 진행 없음")
	_send(&"pause", true)
	_check(not game.paused, "다시 누르면 계속")
	# 누르고 있던 이동·공격·막기는 이어 간다
	for action: StringName in [&"move_right", &"attack", &"guard"]:
		_fresh()
		_send(&"pause", true)
		Input.action_press(action)
		_send(&"pause", true)
		await _secs(0.2)
		_check(game.input.is_held(action), "일시정지 해제 뒤 이어 감: " + action)
		Input.action_release(action)


func _click(at: Vector2, button: MouseButton = MOUSE_BUTTON_LEFT, down: bool = true) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = button
	event.pressed = down
	event.position = root.get_final_transform() * at
	root.push_input(event)


func _t_ui_clicks() -> void:
	var lisha := game.lisha
	var size := root.get_visible_rect().size
	# 화면 표시(다섯 칸, HP 막대, 안내) 위를 눌러도 공격
	for at: Vector2 in [Vector2(size.x * 0.5, size.y - 60), Vector2(100, size.y - 40), Vector2(100, 60)]:
		_fresh()
		_click(at)
		await _frames(1)
		_check(lisha.state == Lisha.State.ATTACK, "화면 표시 위 클릭도 공격 " + str(at))
		_click(at, MOUSE_BUTTON_LEFT, false)
	_fresh()
	_send(&"pause", true)
	await _secs(0.2)
	var resume := game.hud.pause_panel.get_child(0).get_child(1) as Button
	var at := resume.get_global_rect().get_center()
	_click(at)
	_click(at, MOUSE_BUTTON_LEFT, false)
	await _secs(0.2)
	_check(not game.paused, "계속 단추가 눌림")
	_check(lisha.state == Lisha.State.FREE and not game.input.is_held(&"attack"), "계속 단추 클릭은 공격이 아님")
	_fresh()
	_final_group().dead = true
	await _secs(1.3)
	_check(game.hud.result_panel.visible, "결과창")
	at = game.hud.restart_button.get_global_rect().get_center()
	_click(at)
	_click(at, MOUSE_BUTTON_LEFT, false)
	await _secs(0.2)
	_check(game.phase == Game.Phase.READY, "다시 시작 단추가 눌림")
	_check(lisha.state == Lisha.State.FREE and not game.input.is_held(&"attack"), "다시 시작 클릭은 공격이 아님")
