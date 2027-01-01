extends SceneTree
## 적, 중간 보스, 보스, 무작위 편성 시험. 실패가 있으면 종료 코드 1.
## 실행: Godot_v4.8-stable_win64_console.exe --headless --fixed-fps 60 --path game --script res://tests/run_foe_tests.gd
## 일부만: -- foes,mids,bosses,rules  또는  -- soak:1 (지역 1의 편성 200번. 지역 1~4를 따로 돌린다. soak:1:0-100처럼 나눌 수 있다)

const DELTA := 1.0 / 60.0
const SOAK_RUNS := 200

var checks: int = 0
var failures: int = 0
var section: String = ""
var game: Game


func _initialize() -> void:
	_go()


func _go() -> void:
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_IGNORE
	root.content_scale_size = Vector2i(1280, 720)
	await process_frame
	var args := ",".join(OS.get_cmdline_user_args()).split(",", false)
	if args.is_empty():
		args = ["rules", "purple", "source", "planet", "signs", "dances", "gimmicks", "foes", "mids", "bosses:1", "bosses:2", "bosses:3", "bosses:4", "bosses:5", "fury", "challengers", "patterns"]
	for item in args:
		section = item
		if item.begins_with("bossrooms:"):
			await _t_bossrooms(int(item.get_slice(":", 1)) - 1)
		elif item.begins_with("bosses:"):
			await _t_bosses(int(item.get_slice(":", 1)) - 1)
		elif item.begins_with("patterns:"):
			await _t_patterns([Challengers.OF[int(item.get_slice(":", 1)) - 1]])
		elif item.begins_with("challenger:"):
			await _challenger(Challengers.OF[int(item.get_slice(":", 1)) - 1])
		elif item.begins_with("soak:"):
			var part := item.get_slice(":", 2) if item.count(":") > 1 else "0-%d" % SOAK_RUNS
			await _t_soak(int(item.get_slice(":", 1)) - 1, int(part.get_slice("-", 0)), int(part.get_slice("-", 1)))
		else:
			await call("_t_" + item)
		print("[%s] 끝" % section)
	await _drop()
	print("검사 %d개, 실패 %d개" % [checks, failures])
	OS.delay_msec(200)
	await process_frame
	quit(1 if failures > 0 else 0)


# --- 도우미 ---

func _check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("실패 [%s] %s" % [section, what])


func _drop() -> void:
	if game != null:
		game.sfx.stop_all()
		game.queue_free()
		game = null
	await process_frame


func _new_game() -> void:
	await _drop()
	game = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(game)
	game.set_physics_process(false)


## 빈 방. 보정 하나를 붙여 상태 이상까지 도는 상태로 만든다
func _lab() -> void:
	if game == null:
		await _new_game()
	game.load_room({"half": Vector2(14, 10)})
	game.mods = Mods.new()
	game.mods.attach_data("test", "watch", {"stats": [{"stat": "move_speed", "add": 0.0}]})
	game.lisha.reset()
	game.lisha.position = Vector3.ZERO
	game.camera_rig.reset(Vector3.ZERO)
	game.input.cursor_override = Vector3(9, 0, 0)


## 막을 수 없는 공격: 예고가 1.1초 이상이고, '지금 대쉬' 신호를 보고 0.25초 늦게 대쉬한 사람이 피할 수 있다
func _t_purple() -> void:
	var specs: Array = []
	for table: Dictionary in [Foes.ALL, Bosses.ALL]:
		for kind: String in table:
			for spec: Dictionary in table[kind].get("attacks", []) + table[kind].get("mid", []):
				if spec.get("unblockable", spec["type"] == "bomb") and not specs.any(func(s: Array) -> bool: return s[1] == spec):
					specs.append([kind, spec])
	_check(specs.size() >= 15, "보라색 공격을 모두 찾음: %d" % specs.size())
	for item: Array in specs:
		var spec: Dictionary = item[1]
		var spots: Array = {"fan": [1.8, 2.8], "ring": [2.0, 4.0, 7.0], "leap": [4.0, 7.0], "charge": [4.0, 8.0], "beam": [3.0, 6.0], "bomb": [6.0], "tide": [3.0, 7.0], "pull": [5.0], "mine": [6.0], "safe": [4.0], "lanes": [5.0], "logs": [3.0, 7.0], "verdict": [5.0], "cage": [5.0], "bloomfall": [5.0], "pierce": [5.0], "leash": [4.0],
			# 고리와 빛, 육등분은 따로 본다(_t_source, _t_dances, _edicts, _sextants)
			"meteors": [], "edict": [], "penance": [], "sextant": [], "planet": [], "bells": [], "torii": [], "twins": []}[spec["type"]]
		for distance: float in spots:
			for pace: float in [1.0, 1.4]:
				for dodge: bool in [true, false]:
					await _purple_case(item[0], spec, distance, pace, dodge)
	# 두 적이 보라색 공격을 겹쳐 예고하지 않는다
	await _lab()
	var one := game.spawn_enemy("seeker", Vector3(0, 0, -4)) as Foe
	var two := game.spawn_enemy("seeker", Vector3(3, 0, -3)) as Foe
	one.start_attack(one.attacks[1])
	_check(not two.attacks[1].usable(), "예고가 겹치지 않음")


## 빛의 근원: 두 번째 막대는 숨겨져 있다가 열리고, 도는 광선은 반 바퀴 넘게 돌며 다른 공격이 함께 나온다
## 파도를 부르다 쓰러지면 솟던 물이 함께 사라진다
func _t_tide() -> void:
	await _lab()
	var spec: Dictionary = {}
	for one: Dictionary in Bosses.ALL["leviathan"]["attacks"]:
		if one["type"] == "tide":
			spec = one
	var foe := Foe.new()
	game.add_child(foe)
	foe.setup(game, {"hp": 10.0, "radius": 0.9, "speed": 0.0, "attacks": [spec]})
	game.enemies.append(foe)
	foe.start_attack(foe.attacks[0])
	for i in 10:
		_step()
	var walls := func() -> int: return game.get_children().filter(func(n: Node) -> bool: return n is RollingWall and not n.is_queued_for_deletion()).size()
	_check(walls.call() == 1, "파도가 솟는 중")
	var blow := Combat.Hit.new()
	blow.target = foe
	blow.amount = 999.0
	blow.kind = "effect"
	foe.receive(blow)
	for i in 5:
		_step()
	await process_frame
	await process_frame
	_check(walls.call() == 0, "쓰러지면 파도도 사라짐")


func _t_source() -> void:
	await _t_tide()
	await _lab()
	var boss := game.spawn_enemy("light_source", Vector3(0, 0, -5)) as Boss
	for spec in boss.data["attacks"]:
		for pair: Array in spec.get("with", []):
			_check(pair[1] < boss.attacks.size() and boss.attacks[pair[1]].spec.get("chained", false), "곁들이는 공격은 홀로 쓰이지 않음")
	for which: int in [8, 14]:
		boss.position = Vector3(0, 0, -5)
		game.projectiles.clear()
		game.zones.clear()
		game.lisha.hp = 100.0
		boss.start_attack(boss.attacks[which])
		var turned := 0.0
		var ways := {}
		var with_it := 0
		var last := boss.attack_dir
		for i in 600:
			_step()
			game.lisha.hp = 100.0
			if boss.attack == Enemy.Attack.ACTIVE:
				var step := last.signed_angle_to(boss.attack_dir, Vector3.UP)
				turned += absf(step)
				if absf(step) > 0.001:
					ways[signf(step)] = true
			last = boss.attack_dir
			with_it = maxi(with_it, game.projectiles.size() + game.zones.size())
			if boss.attack in [Enemy.Attack.RECOVER, Enemy.Attack.NONE]:
				break
		_check(rad_to_deg(turned) >= 180.0, "도는 광선 %d: 반 바퀴 이상 (%.0f도)" % [which, rad_to_deg(turned)])
		_check(ways.size() == (2 if which == 8 else 1), "도는 광선 %d: %s" % [which, "양쪽으로 번갈아" if which == 8 else "한쪽으로"])
		_check(with_it >= 3, "도는 광선 %d: 다른 공격과 함께 (%d)" % [which, with_it])
		boss.cancel_attack(9.0)


	await _last_stand()


## 무너지는 제단, 유성우의 빈틈, 저절로 줄어드는 마지막 막대
func _last_stand() -> void:
	await _lab()
	var layout := {"half": Vector2(18, 15), "pillars": [], "patches": [], "floor": RoomFloor.make(Rooms.BOSSES["outer"][0])}
	layout["half"] = (layout["floor"] as RoomFloor).half
	RunDirector.lay_channels(layout)
	game.load_room(layout)
	game.phase = Game.Phase.FIGHT
	var floor := Arena.floor
	var spots: Array[Vector3] = [Vector3(12.5, 0, -8), Vector3(12.5, 0, 8), Vector3(-12.5, 0, 8), Vector3(-12.5, 0, -8)]
	_check(floor.crumbles.size() == 4 and spots.all(func(p: Vector3) -> bool: return floor.contains(p, 0.3)), "제단: 처음에는 모서리에 설 수 있음")
	var boss := game.spawn_enemy("light_source", Vector3(0, 0, -5)) as Boss
	boss.cooldown = 1.0e6
	game.lisha.position = Vector3(0, 0, 3)
	var device := game.terrain.add_gimmick({"type": "crumble", "first": 0.5, "every": 0.5})
	var order: Array[int] = []
	var warned := 0.0
	for i in 60 * 16:
		boss.cooldown = 1.0e6
		game.lisha.invuln = 1.0
		_step()
		if order.is_empty() and device.call("doomed", spots[0]):
			warned += DELTA
		for k in 4:
			if not k in order and not floor.contains(spots[k], 0.3):
				order.append(k)
	_check(str(order) == "[0, 1, 2, 3]", "제단: 오른쪽 위부터 시계 방향으로 무너짐 %s" % str(order))
	_check(warned > 2.8, "제단: 3초 전에 알림 (%.1f)" % warned)
	_check(floor.contains(Vector3(0, 0, 13), 0.4) and floor.contains(Vector3(16, 0, 0), 0.4) and floor.route(Vector3(0, 0, -13), Vector3(16, 0, 0), 0.4)["length"] < 40.0, "제단: 남은 바닥은 이어져 있음")
	# 무너진 곳에 서면 떨어졌다가 바닥으로 돌아온다
	game.lisha.invuln = 0.0
	game.lisha.fall_safe = 0.0
	game.lisha.hp = 100.0
	game.lisha.position = spots[1]
	_step(60)
	_check(game.lisha.hp < 100.0 and floor.contains(game.lisha.position, 0.2), "제단: 무너진 곳에서는 떨어짐 (%.0f, %s)" % [game.lisha.hp, game.lisha.position])
	# 유성우: 빈틈을 따라 걸으면 다치지 않고, 가만히 있으면 맞는다
	for walk: bool in [true, false]:
		game.lisha.position = Vector3(0, 0, 4)
		game.lisha.hp = 100.0
		game.rings.clear()
		boss.start_attack(boss.attacks[21])
		var most := 0
		var away := 0.0
		for i in 60 * 11:
			game.lisha.invuln = 0.0
			if walk:
				for ring in game.rings:
					var out := ring.refuge(game.lisha.position)
					if out != Vector3.INF:
						game.lisha.position = game.lisha.position.move_toward(out, Balance.MOVE_SPEED * DELTA)
						break
			_step()
			most = maxi(most, game.rings.size())
			away = maxf(away, game.lisha.position.length())
			if boss.attack == Enemy.Attack.NONE and game.rings.is_empty():
				break
		_check(most >= 2 and (game.lisha.hp >= 100.0) == walk, "유성우: %s (%.0f, 고리 %d)" % ["빈틈으로 걸어서 피함" if walk else "서 있으면 맞음", game.lisha.hp, most])
	# 세 갈래: 본체는 사라지고, 셋을 모두 쓰러뜨려야 다시 하나가 된다
	boss.bar = 1
	boss.next_phase = 1
	boss.sign_left = 1.0e6
	boss.hp = 2.0
	boss.shifting = 0.0
	boss.targetable = true
	game.lisha.position = Vector3(0, 0, 4)
	_hit(boss, 1.0e6)
	var shards := game.enemies.filter(func(e: Enemy) -> bool: return e is Shard)
	_check(boss.bar == 2 and boss.visible and not boss.targetable and shards.is_empty(), "세 갈래: 먼저 컷신이 나옴")
	_step(roundi((boss.awaken - Boss.AWAKE_REST) * 60.0) + 2)
	shards = game.enemies.filter(func(e: Enemy) -> bool: return e is Shard)
	_check(boss.bar == 2 and not boss.visible and not boss.targetable and shards.size() == 3, "세 갈래: 빛이 터지며 셋으로 갈라짐 (%d)" % shards.size())
	_check(shards.all(func(e: Enemy) -> bool: return not e.targetable), "세 갈래: 컷신이 끝날 때까지는 다치지 않음")
	_step(120)
	var whole := shards.map(func(e: Enemy) -> float: return e.hp)
	_hit(shards[0], 50.0)
	_check(shards[0].hp < whole[0] and shards[1].hp == whole[1] and shards[2].hp == whole[2] and boss.hp == boss.max_hp, "세 갈래: 체력이 따로임")
	# 넓은 공격은 한 번에 하나만
	var wide := 0
	for i in 60 * 25:
		game.lisha.invuln = 1.0
		_step()
		wide = maxi(wide, shards.filter(func(e: Boss) -> bool: return e.attack in [Enemy.Attack.WINDUP, Enemy.Attack.ACTIVE] and e.current.spec.get("big", false)).size())
	_check(wide == 1, "세 갈래: 넓은 공격은 한 번에 하나 (%d)" % wide)
	for k in 3:
		_check(boss.bar == 2 and not boss.visible, "세 갈래: %d명이 남아 있으면 이어짐" % (3 - k))
		var shard := shards[k] as Shard
		shard.shifting = 0.0
		shard.targetable = true
		shard.hp = shard.max_hp
		shard._passed = false
		shard.due = false
		var before := shard.shown
		_hit(shard, 1.0e6)
		_check(shard.due and not shard.dead and shard.hp >= shard.max_hp * 0.5 - 0.1, "세 갈래: 한 번에 큰 피해를 받아도 절반에서 멈춤 (%s)" % shard.kind)
		_hit(shard, 1.0e6)
		_check(not shard.dead, "세 갈래: 큰 공격을 보여 주기 전에는 쓰러지지 않음 (%s)" % shard.kind)
		for i in 60 * 14:
			if not shard.due:
				break
			game.lisha.invuln = 1.0
			_step()
		_check(not shard.due and shard.shown == before + 1, "세 갈래: 큰 공격을 반드시 보여 줌 (%s)" % shard.kind)
		_hit(shard, 1.0e6)
		_step(10)
	# 컷신: 바깥에 서 있던 사람은 안으로 끌려오고, 바깥 바닥이 모두 무너져 둥근 바닥만 남는다
	_step(3)
	_check(boss.bar == 3 and boss.awaken > 5.0 and boss.visible, "발악: 컷신이 나옴 (%.1f)" % boss.awaken)
	game.lisha.position = Vector3(16.5, 0, 0)
	_check(floor.contains(game.lisha.position, 0.3), "발악: 무너지기 전에는 바깥에 설 수 있음")
	_step(roundi(float(boss.bars[3]["collapse"]) * 60.0) + 2)
	_check(Vector2(game.lisha.position.x, game.lisha.position.z).length() < floor.island - 0.4, "발악: 바깥에 있던 사람은 안으로 옮겨 옴 %s" % game.lisha.position)
	var left := 0
	for i in 36:
		for far: float in [11.0, 14.0, 17.0]:
			var p := Vector2.from_angle(TAU * i / 36.0) * far
			left += 1 if floor.contains(Vector3(p.x, 0, p.y)) else 0
	_check(left == 0 and floor.contains(Vector3(0, 0, -9), 0.3) and floor.contains(Vector3(-6.3, 0, 6.3), 0.3) and floor.rifts.is_empty(), "발악: 둥근 바닥만 남음 (%d)" % left)
	_check(game.terrain.gimmicks.all(func(g: Gimmick) -> bool: return g.spec["type"] != "crumble") and game.terrain.patches.all(func(q: Dictionary) -> bool: return q["type"] != "gap"), "발악: 더 무너질 곳도, 떨어질 틈도 없음")
	_step(roundi(boss.awaken * 60.0) + 4)
	# 마지막 발악: 때리지 않아도 17초쯤이면 끝나고, 다섯 번 돌진하며 지나간 길이 두 번 터진다
	_check(not boss.dead and boss.bar == 3 and boss.visible and boss.barrier > 0.0, "발악: 다시 하나가 되어 보호막을 두름")
	var keep := boss.hp
	boss.targetable = true
	_hit(boss, 100.0)
	_check(boss.hp >= keep - 0.01 and boss.barrier < boss.max_hp * 0.3 and boss.barrier > 0.0, "발악: 보호막이 먼저 깎임")
	boss.cooldown = 0.0
	var time := 0.0
	var cuts := {}
	var burst := {}
	var out_of := 0.0
	while not boss.dead and time < 30.0:
		game.lisha.invuln = 1.0
		_step()
		time += DELTA
		out_of = maxf(out_of, Vector2(boss.position.x, boss.position.z).length())
		if boss.current != null and boss.attack == Enemy.Attack.ACTIVE:
			cuts[boss.attacks.find(boss.current)] = true
		for zone in game.zones:
			if zone.spec.get("lisha", false):
				burst[zone.radius] = true
	_check(boss.dead and time > 14.0 and time < 20.0, "발악: 버티면 저절로 끝남 (%.1f초)" % time)
	_check(out_of < floor.island, "발악: 보스도 둥근 바닥을 벗어나지 않음 (%.1f)" % out_of)
	_check(cuts.size() == 5, "발악: 다섯 번의 돌진 %s" % str(cuts.keys()))
	_check(burst.has(1.25) and burst.has(1.9), "발악: 길에서 빛기둥이 솟고 한 번 더 터짐 %s" % str(burst.keys()))
	await _sextants()
	await _vampires()
	await _fox()



## 여우 무녀의 방울춤, 도리이 행렬, 여우 둔갑: 서 있으면 맞고, 알려 주는 자리로 걸으면 다치지 않는다. 진짜를 때리면 둔갑이 풀리고, 가짜는 꽃잎이 된다
func _t_dances() -> void:
	for wild: bool in [false, true]:
		for number: int in [13, 14, 15]:
			for walk: bool in [true, false]:
				var hurt := 0
				for turn in 4:
					await _lab()
					game.fight_rng.seed = 40 + turn
					var boss := game.spawn_enemy("fox_miko", Vector3(0, 0, -4)) as Miko
					if wild:
						boss.enrage()
					boss._use([])
					game.lisha.position = Vector3(3, 0, 2)
					boss.start_attack(boss.attacks[number])
					for i in 60 * 14:
						game.lisha.invuln = 0.0
						for shot in game.projectiles:
							shot.queue_free()
						game.projectiles.clear()
						if walk:
							var out := boss.refuge(game.lisha.position)
							if out != Vector3.INF:
								game.lisha.position = game.lisha.position.move_toward(out, Balance.MOVE_SPEED * DELTA)
						_step()
						if boss.attack in [Enemy.Attack.RECOVER, Enemy.Attack.NONE]:
							break
					hurt += int(game.lisha.hp < game.lisha.max_hp())
				var name: String = Bosses.ALL["fox_miko"]["attacks"][number]["way"]
				_check(hurt == 0 if walk else hurt >= 3, "%s%s: %s (%d/4)" % [name, " 광폭화" if wild else "", "걸어서 피함" if walk else "서 있으면 맞음", hurt])
	for real: bool in [true, false]:
		await _lab()
		var fox := game.spawn_enemy("fox_miko", Vector3(0, 0, -4)) as Miko
		fox._use([])
		fox.start_attack(fox.attacks[15])
		while fox.attack != Enemy.Attack.ACTIVE:
			_step()
		_step(5)
		var fakes := game.enemies.filter(func(e: Enemy) -> bool: return e is FoxTwin and not e.dead)
		_check(fakes.size() == 3 and fox.targetable, "여우 둔갑: 가짜 셋, 진짜는 맞는다")
		var shots := game.projectiles.size()
		_hit(fox if real else fakes[0], 80.0)
		_step(20)
		if real:
			_check(fox.stun > 2.0 and fakes.all(func(e: Enemy) -> bool: return e.dead), "진짜를 때리면 비틀거리고 모두 사라짐 (%.1f)" % fox.stun)
		else:
			_check(fakes[0].dead and not fakes[1].dead and fox.stun <= 0.0 and game.projectiles.size() >= shots + 6, "가짜를 때리면 꽃잎이 됨")


## 육등분 회전 폭발: 가만히 있으면 맞고, 알려 주는 자리로 걸으면 다치지 않는다
func _sextants() -> void:
	for wild: bool in [false, true]:
		for walk: bool in [true, false]:
			await _lab()
			var boss := game.spawn_enemy("light_source", Vector3(0, 0, -1)) as Boss
			if wild:
				boss.enrage()
			game.lisha.position = Vector3(0, 0, 4)
			boss.start_attack(boss.attacks[17])
			for i in 60 * 14:
				game.lisha.invuln = 0.0
				if walk:
					var out := boss.refuge(game.lisha.position)
					if out != Vector3.INF:
						game.lisha.position = game.lisha.position.move_toward(out, Balance.MOVE_SPEED * DELTA)
				_step()
				if boss.attack in [Enemy.Attack.RECOVER, Enemy.Attack.NONE]:
					break
			_check((game.lisha.hp >= game.lisha.max_hp()) == walk, "육등분%s: %s (%.0f)" % [" 광폭화" if wild else "", "걸어서 피함" if walk else "서 있으면 맞음", game.lisha.hp])


## 빛의 제단. fallen이면 네 모서리가 이미 무너졌다
func _altar(fallen: bool) -> void:
	await _lab()
	var layout := {"half": Vector2(18, 15), "pillars": [], "patches": [], "floor": RoomFloor.make(Rooms.BOSSES["outer"][0])}
	layout["half"] = (layout["floor"] as RoomFloor).half
	RunDirector.lay_channels(layout)
	game.load_room(layout)
	game.phase = Game.Phase.FIGHT
	if fallen:
		for piece in Arena.floor.crumbles.duplicate():
			game.terrain.crumble(piece)


## 거대한 행성: 떨어진 자리 바로 곁에서 0.5초 늦게 걷기 시작해도 반대쪽 끝까지 가면 살고, 가만히 있으면 맞는다
func _t_planet() -> void:
	var ways := {}
	for fallen: bool in [false, true]:
		for turn in 12:
			for walk: bool in ([true, false] if turn == 0 else [true]):
				await _altar(fallen)
				game.fight_rng.seed = 300 + turn
				var boss := game.spawn_enemy("light_source", Vector3(0, 0, -5)) as Boss
				var planet := boss.attacks[27]
				planet.spec = planet.spec.merged({"with": []}, true)
				boss.start_attack(planet)
				var at: Vector3 = planet.get("_at")
				ways[roundi(rad_to_deg(atan2(at.x, at.z)) / 45.0) % 8] = true
				game.lisha.position = Shapes.clamp_room(at.move_toward(Vector3.ZERO, 5.0), 0.5)
				var clock := 0.0
				for i in 60 * 16:
					game.lisha.invuln = 0.0
					clock += DELTA
					if walk and clock > 0.5:
						var out := boss.refuge(game.lisha.position)
						if out != Vector3.INF:
							game.lisha.position = game.lisha.position.move_toward(out, Balance.MOVE_SPEED * DELTA)
					_step()
					if boss.attack in [Enemy.Attack.RECOVER, Enemy.Attack.NONE]:
						break
				_check((game.lisha.hp >= game.lisha.max_hp()) == walk, "거대한 행성 %d%s: %s (체력 %.0f, %.1f초, %s → %s)" % [turn, " 무너진 뒤" if fallen else "", "걸어서 피함" if walk else "서 있으면 맞음", game.lisha.hp, clock, at, game.lisha.position])
	# 작은 행성: 첫 대기를 지키고, 거대한 행성이 박혀 있거나 각성하는 동안에는 떨어지지 않는다
	for busy: bool in [false, true]:
		await _altar(false)
		var boss := game.spawn_enemy("light_source", Vector3(0, 0, -5)) as Boss
		var rain := game.terrain.add_gimmick({"type": "planetfall", "first": 8.0, "quiet": 7.5, "count": 6, "radius": 1.7, "damage": 9.0})
		var first := -1.0
		var most := 0
		for i in 60 * 12:
			boss.cooldown = 1.0e6
			if busy:
				boss.awaken = 5.0
				boss._awake_spec = {"awaken": 99.0}
				boss._awake_from = boss.position
			game.lisha.invuln = 1.0
			_step()
			most = maxi(most, (rain.get("_shells") as Array).size() if Look.can_draw() else game.zones.size())
			if first < 0.0 and not game.zones.is_empty():
				first = i * DELTA
		_check(most == 0 if busy else first > 7.8 and first < 8.3 and most >= 2, "떨어지는 행성: %s (%.1f초, %d)" % ["각성하는 동안에는 쉼" if busy else "8초 뒤부터 잇달아", first, most])
	_check(ways.size() >= 6, "거대한 행성: 여러 방향에 떨어짐 (%d)" % ways.size())


## 대표 공격(signs): 싸운 지 30초에 처음, 그 뒤로 1분마다 나온다. 그 전에 쓰러뜨리면 나오지 않고, 다른 때에는 쓰지 않는다
func _t_signs() -> void:
	for kind: String in ["forest_stag", "oni_boss", "void_god"]:
		for quick: bool in [false, true]:
			await _lab()
			var boss := game.spawn_enemy(kind, Vector3(0, 0, -5)) as Boss
			var signs: Dictionary = boss.data["signs"]
			for spec: Dictionary in boss.bars:
				for list: Array in [spec["open"]] + spec["phases"].map(func(p: Dictionary) -> Array: return p.get("attacks", [])):
					_check(not list.any(func(n: int) -> bool: return n in signs["order"]), "%s 대표 공격: 평소에는 쓰지 않음 %s" % [kind, str(list)])
			var at: Array[float] = []
			var which: Array[int] = []
			var fought := 0.0
			var last := -1
			while is_instance_valid(boss) and not boss.dead and fought < (25.0 if quick else 170.0):
				if boss.shifting <= 0.0:
					fought += DELTA
				game.lisha.invuln = 1.0
				game.lisha.hp = game.lisha.max_hp()
				game.lisha.position = Shapes.clamp_room(boss.position + Vector3(sin(fought) * 3.0, 0, 3.0), 0.5)
				if quick and roundi(fought * 60.0) % 6 == 0 and boss.targetable:
					_hit(boss, boss.max_hp * 0.2)
				elif not quick:
					boss.hp = maxf(boss.hp, boss.max_hp * 0.9)
				_step()
				if not is_instance_valid(boss):
					break
				var now := boss.attacks.find(boss.current) if boss.attack != Enemy.Attack.NONE else -1
				if now != last and now in signs["order"]:
					at.append(fought)
					which.append(now)
				last = now
			if quick:
				_check(at.is_empty(), "%s 대표 공격: 빨리 쓰러뜨리면 나오지 않음 %s" % [kind, str(at)])
				continue
			_check(at.size() == 3 and at[0] >= 30.0 and at[0] < 42.0 and at[1] - at[0] >= 60.0 and at[1] - at[0] < 72.0 and at[2] - at[1] >= 60.0 and at[2] - at[1] < 72.0, "%s 대표 공격: 30초, 그 뒤 1분마다 %s" % [kind, str(at)])
			_check(which == [signs["order"][0], signs["order"][1], signs["order"][2 % signs["order"].size()]], "%s 대표 공격: 차례로 돌아가며 나옴 %s" % [kind, str(which)])
	# 빈틈: 보이악크는 대표 공격을 마치면 멈춰 서고 더 아프게 맞는다
	await _lab()
	var god := game.spawn_enemy("void_god", Vector3(0, 0, -5)) as Boss
	god._tear()
	var was := god.hp
	_hit(god, 100.0)
	_near_value(was - god.hp, 100.0 * Boss.GASH_HURT, "빈틈: 더 아프게 맞음")
	_step(60)
	_check(god.gash > 0.0 and god.attack == Enemy.Attack.NONE, "빈틈: 공격하지 않음")
	_step(roundi(float(god.data["gash"]) * 60.0))
	_check(god.gash <= 0.0, "빈틈: 닫힘")


## 뱀파이어: 체력을 함께 쓰고, 단계마다 협공을 보여 주기 전에는 넘어가지 않고, 함께 되살아나고 함께 쓰러진다
func _vampires() -> void:
	await _lab()
	var lady := game.spawn_enemy("vamp_lady", Vector3(-2, 0, -4)) as VampMate
	var lord := game.spawn_enemy("vamp_lord", Vector3(2, 0, -4)) as VampMate
	_step(5)
	_hit(lord, 200.0)
	_check(is_equal_approx(lady.hp, lord.hp) and lady.hp < lady.max_hp, "뱀파이어: 체력을 함께 씀 (%.0f, %.0f)" % [lady.hp, lord.hp])
	var acts: Array[String] = []
	var last_act := ""
	var revived := false
	var home := true
	for i in 60 * 400:
		if lady.dead and lord.dead:
			break
		game.lisha.invuln = 1.0
		var act := lady.ball().now
		if act != "" and act != last_act:
			acts.append(act)
		last_act = act
		if i % 40 == 0:
			_hit(lady if i % 80 == 0 else lord, 400.0)
		_step()
		if lady.awaken > 0.0 and lady.awaken < 0.5 and not revived:
			revived = lord.awaken > 0.0 and lady.hp == lady.max_hp and lord.hp == lord.max_hp and lady.data.get("sheet", "") == "vamp_lady_beast" and lord.data.get("sheet", "") == "vamp_lord_beast"
			home = Shapes.flat_distance(lady.position, lord.position) > 1.5
		if not lady.dead and not is_equal_approx(lady.hp, lord.hp):
			_check(false, "뱀파이어: 체력이 어긋남 (%.0f, %.0f)" % [lady.hp, lord.hp])
			break
	_check(revived and home, "뱀파이어: 체력을 모두 채우고 나란히 되살아남")
	_check(lady.dead and lord.dead, "뱀파이어: 함께 쓰러짐")
	_check(acts.count("dark") >= 2 and acts.count("dance") >= 2, "뱀파이어: 큰 협공을 막대마다 보여 줌 %s" % str(acts))


## 여우 무녀: 여우불을 모두 되돌려 보내기 전에는 다치지 않고, 결계가 깨지면 비틀거린다
func _fox() -> void:
	await _lab()
	var fox := game.spawn_enemy("fox_miko", Vector3(0, 0, -4)) as Miko
	_step(5)
	_hit(fox, 1.0e6)
	_check(fox.hp > fox.max_hp * 0.7 and fox.card.is_empty(), "여우 무녀: 첫 단계는 무적 없이 넘어감")
	_step(40)
	_check(fox.targetable and fox.current == fox.attacks[13], "여우 무녀: 방울춤부터 보여 줌")
	game.lisha.invuln = 1.0
	_hit(fox, 1.0e6)
	_step(80)
	var wisps := game.enemies.filter(func(e: Enemy) -> bool: return e is FoxFire)
	_check(not fox.card.is_empty() and wisps.size() == 3 and not fox.targetable, "여우 무녀: 영부를 펼치면 다치지 않음")
	_check(wisps.all(func(e: Enemy) -> bool: return not e.targetable and not e.visible), "여우불: 처음에는 결계 안에 숨어 있음")
	var acts := 0
	_check(not fox.targetable, "여우 무녀: 여우불이 남은 동안 무적")
	for k in 3:
		for i in 400:
			if wisps[k].targetable:
				break
			game.lisha.invuln = 1.0
			_step()
			acts += int(fox.attack == Enemy.Attack.ACTIVE)
		_check(wisps[k].targetable and wisps[k].visible and acts > 0, "여우불 %d: 탄막이 나온 뒤에 나옴 (%d)" % [k + 1, acts])
		_hit(wisps[k], 1.0e6)
		_check(not wisps[k].dead and (wisps[k] as FoxFire).flung, "여우불: 쓰러지는 대신 결계로 날아감")
		for i in 50:
			game.lisha.invuln = 1.0
			_step()
			acts += int(fox.attack == Enemy.Attack.ACTIVE)
		_check(wisps[k].dead and fox.card.is_empty() == (k == 2), "여우불: 부딪혀 사라짐 (%d)" % (k + 1))
	_check(fox.stun > 1.5 and fox.targetable, "여우 무녀: 결계가 깨지면 비틀거림 (%.1f)" % fox.stun)


func _purple_case(kind: String, spec: Dictionary, distance: float, pace: float, dodge: bool) -> void:
	await _lab()
	var tag := "%s %s 거리 %.0f 속도 %.1f" % [kind, spec["type"], distance, pace]
	var foe := Foe.new()
	game.add_child(foe)
	foe.position = Vector3(0, 0, -distance)
	foe.setup(game, {"hp": 500.0, "radius": 0.9, "speed": 0.0, "attacks": [spec.merged({"interval": 99.0, "pool": {"radius": 0.1, "time": 0.0, "damage": 0.0}, "with": []}, true)], "steady": true})
	foe.pace = pace
	game.enemies.append(foe)
	game.input.cursor_override = Vector3(0, 0, -distance)
	foe.start_attack(foe.attacks[0])
	var struck := -1
	var longest := 0.0
	var press := -1
	var was := false
	var hurt := 0.0
	var spot := game.lisha.position
	for i in 420:
		if i == press:
			# 광선과 돌진은 옆으로, 나머지는 바깥으로
			var side: bool = spec["type"] in ["charge", "beam", "lanes"]
			game.input.held[&"move_right" if side else &"move_down"] = true
			game.input.pressed[&"dash"] = true
		elif i == press + 12:
			game.input.held.clear()
			if spec["type"] in ["ring", "tide", "logs"]:
				game.lisha.position = spot
		_step()
		var on: bool = foe.attacks[0]._cued
		for ring in game.rings:
			on = on or ring._mesh.material_overlay != null
		for zone in game.zones:
			on = on or zone._fill.material_overlay != null
			longest = maxf(longest, zone.delay)
		if dodge and on and not was:
			press = i + 15
		was = on
		if struck < 0 and foe.attack != Enemy.Attack.WINDUP:
			struck = i
		if not dodge or spec["type"] != "beam" or struck < 0 or i < struck + 24:
			hurt = maxf(hurt, 100.0 - game.lisha.hp)
		game.lisha.hp = 100.0
	var seen: float = longest if spec["type"] in ["bomb", "pull", "mine"] else struck / 60.0
	_check(seen >= 1.08, tag + ": 예고 %.2f초" % seen)
	if dodge:
		_check(press > 0, tag + ": 신호가 켜짐")
		_check(hurt <= 0.0, tag + ": 신호를 보고 피함 (피해 %.0f)" % hurt)
	elif spec["type"] != "ring" or distance <= spec.get("limit", 20.0):
		_check(hurt > 0.0 or distance > spec.get("range", 99.0), tag + ": 가만히 있으면 맞음")


func _step(count: int = 1) -> void:
	for i in count:
		game._physics_process(DELTA)


func _hit(enemy: Enemy, amount: float, kind: String = "slash", tags: Array[String] = ["attack"]) -> void:
	game.combat.apply(enemy, amount, kind, game.lisha.position, null, tags)


## 거리를 골라 그 공격을 바로 시작한다. 다른 공격은 일어나지 않는다
func _ready_attack(kind: String, index: int, mid: bool) -> Foe:
	var data := Foes.find(kind, mid)
	var spec: Dictionary = data["attacks"][index]
	var distance := 2.5
	match spec["type"]:
		"leap", "vanish", "bomb", "blink", "shelter", "summon", "raise", "burrow", "pull", "mine", "safe", "split", "rally", "lanes", "logs", "verdict", "cage", "tide", "snake":
			distance = 5.0 if spec["type"] == "raise" else 4.0
		"charge", "shot", "beam", "link", "whirl", "ricochet", "censer":
			distance = 3.5
		"explode":
			distance = 1.4
		"ring":
			distance = 3.0
	var foe := game.spawn_enemy(kind + ("*" if mid else ""), Vector3(0, 0, -distance)) as Foe
	foe.cooldown = 1.0e6
	for item in foe.attacks:
		item.enabled = false
	if spec["type"] == "link":
		# 짝이 모험가를 사이에 두고 선다
		var mate := game.spawn_enemy(spec.get("kind", kind), Vector3(0, 0, distance))
		mate.stun = 1.0e6
	if spec["type"] == "gaze":
		game.input.cursor_override = Vector3(0, 0, -9)
	foe.start_attack(foe.attacks[index])
	return foe


## 첫 피해가 들어온 틱(없으면 -1). dash_at 틱에 옆으로 대쉬, guard면 처음부터 막는다
func _attack_run(kind: String, index: int, mid: bool, guard: bool, dash_at: int) -> Dictionary:
	await _lab()
	game.fight_rng.seed = 7
	if guard:
		game.input.cursor_override = Vector3(0, 0, -9)
		_step(20)
	var foe := _ready_attack(kind, index, mid)
	var spec: Dictionary = foe.attacks[index].spec
	if spec.get("chained", false) or spec.has("then") or spec.has("with"):
		# 이어지는 공격은 따로 시험하므로 여기서는 끊는다
		foe.current.spec = spec.duplicate()
		foe.current.spec.erase("then")
		foe.current.spec.erase("with")
	var out := {"first": -1, "evaded": true, "marked": false, "done": false, "ally": null}
	for i in 900:
		if i == dash_at:
			game.input.held.erase(&"guard")
			game.input.pressed[&"dash"] = true
		# 예고가 길어 처음부터 막고 있으면 팔이 풀린다. 닿기 조금 전에 든다
		if guard and i != dash_at and (dash_at < 0 or i < dash_at) and (foe.dead or foe.attack != Enemy.Attack.WINDUP or foe.current.windup() / foe.rush() - foe.attack_time / foe.rush() < 0.4):
			game.input.held[&"guard"] = true
		var before := game.lisha.hp + game.lisha.over
		_step()
		game.input.pressed.clear()
		if not foe.dead and foe.attack == Enemy.Attack.WINDUP:
			out["marked"] = out["marked"] or foe.current.marks.any(func(m: MeshInstance3D) -> bool: return m.visible)
		if game.lisha.hp + game.lisha.over < before - 0.01 and out["first"] < 0 and (not guard or game.lisha.hp < 100.0):
			out["first"] = i
		if game.lisha.hp < 30.0:
			game.lisha.hp = 100.0
		if dash_at >= 0 and i == out.get("expect", -1):
			break
		if not is_instance_valid(foe) or foe.dead or (foe.attack == Enemy.Attack.NONE and game.terrain.gimmicks.is_empty() and game.zones.is_empty() and game.rings.is_empty() and game.projectiles.is_empty()):
			out["done"] = true
			break
	return out


func _every_attack(kind: String, mid: bool) -> void:
	var data := Foes.find(kind, mid)
	for index in data["attacks"].size():
		var spec: Dictionary = data["attacks"][index]
		var label := "%s%s 공격 %d(%s)" % [kind, "*" if mid else "", index, spec["type"]]
		var type: String = spec["type"]
		var harmless := type in ["blink", "shelter", "summon", "split", "rally", "penance", "carouse"]
		_check(spec.get("windup", 0.6) >= 0.4, label + ": 예고 0.4초 이상")
		if type == "bomb":
			_check(spec.get("fuse", 0.8) >= 0.4, label + ": 폭탄 예고")
		if type == "ring":
			_check(spec.get("unblockable", false), label + ": 고리는 보라")
		if type == "rally":
			await _lab()
			var friend := game.spawn_enemy("katana", Vector3(3, 0, -4))
			friend.stun = 1.0e6
			var drummer := _ready_attack(kind, index, mid)
			_step(70)
			_check(friend.hype > 0.0 and drummer.hype <= 0.0, label + ": 다른 적만 빨라짐")
			continue
		if type == "split":
			await _split_check(kind, index, label)
			continue
		if type == "shelter":
			await _lab()
			var ally := game.spawn_enemy("robot", Vector3(3, 0, -4))
			ally.stun = 1.0e6
			var seeker := _ready_attack(kind, index, mid)
			_step(60)
			_check(ally.barrier == 20.0 and seeker.barrier == 0.0, label + ": 다른 적에게만 보호막")
			_hit(ally, 15.0)
			_check(ally.hp == ally.max_hp and ally.barrier == 5.0, label + ": 보호막이 먼저 깎임")
			continue
		var plain: Dictionary = await _attack_run(kind, index, mid, false, -1)
		_check(plain["marked"], label + ": 예고 표시가 보임")
		_check(plain["done"], label + ": 공격이 끝남")
		if harmless:
			continue
		_check(plain["first"] >= 0, label + ": 서 있으면 맞음")
		if plain["first"] < 0:
			continue
		var guarded: Dictionary = await _attack_run(kind, index, mid, true, -1)
		var unblockable: bool = spec.get("unblockable", type == "bomb")
		if unblockable:
			_check(guarded["first"] >= 0, label + ": 막을 수 없음")
		else:
			# 유도탄과 여러 발은 첫 틱만 본다. 상태 이상은 막으면 걸리지 않아야 한다
			# 여러 번 때리는 공격은 첫 타격까지, 되돌아오는 탄은 앞에서 오는 것까지 막으면 된다
			_check(guarded["first"] < 0 or guarded["first"] > plain["first"] + 20, label + ": 막을 수 있음(%d틱에 맞음)" % guarded["first"])
		await _dodge_check(kind, index, mid, plain["first"], label)


## 분신: 둘이 함께 나타나고, 진짜를 때리면 사라진다
func _split_check(kind: String, index: int, label: String) -> void:
	await _lab()
	var real := _ready_attack(kind, index, false)
	var many: int = real.attacks[index].spec["count"]
	_step(75)
	var shades := game.enemies.filter(func(e: Enemy) -> bool: return e.kind == real.attacks[index].spec["kind"])
	_check(shades.size() == many and shades.all(func(e: Enemy) -> bool: return e.caller == real), label + ": 분신이 나타남")
	_check(not real.attacks[index].usable(), label + ": 분신이 있는 동안 다시 쓰지 않음")
	real.targetable = true
	_hit(real, 5.0)
	_step(3)
	_check(game.enemies.size() == 1, label + ": 진짜를 때리면 분신이 사라짐")


## 맞을 시각 직전에 대쉬하면 그 타격을 피한다
func _dodge_check(kind: String, index: int, mid: bool, first: int, label: String) -> void:
	await _lab()
	game.fight_rng.seed = 7
	var foe := _ready_attack(kind, index, mid)
	foe.current.spec = foe.current.spec.duplicate()
	foe.current.spec.erase("then")
	foe.current.spec.erase("with")
	for i in first + 3:
		if i == maxi(first - 5, 0):
			game.input.pressed[&"dash"] = true
		_step()
		game.input.pressed.clear()
	_check(game.lisha.hp == 100.0, "%s: 대쉬로 피함 (체력 %.0f)" % [label, game.lisha.hp])


func _enemy_basics(kind: String) -> void:
	await _lab()
	game.waves.begin([[{kind: 1}]], 0.1, 3)
	game.phase = Game.Phase.FIGHT
	_step(70)
	_check(game.enemies.size() == 1, kind + ": 등장")
	if game.enemies.is_empty():
		return
	var foe := game.enemies[0] as Foe
	foe.position = Vector3(0, 0, -9)
	foe.cooldown = 1.0e6
	var from := foe.position
	_step(60)
	var moved := Shapes.flat_distance(from, foe.position)
	_check(moved > 0.5 if foe.speed > 0.0 else moved < 0.01, "%s: 이동 %.2f" % [kind, moved])
	foe.position = Vector3(0, 0, -3)
	foe.start_attack(foe.attacks[0])
	foe.body.rotation.y = 0.0
	_hit(foe, 1.0, "heavy")
	var steady: bool = foe.data.get("steady", false)
	_check(steady or (foe.stagger > 0.0 and foe.attack == Enemy.Attack.NONE), kind + ": 강한 타격에 경직")
	foe.stagger = 0.0
	_hit(foe, 1.0, "slash")
	_check((foe.stagger > 0.0) == foe.data.get("light", false), kind + ": 약한 타격의 경직")
	_hit(foe, 1.0e6)
	_check(foe.dead, kind + ": 처치")
	_step(2)
	if foe.data.has("ghost"):
		var ghost: String = foe.data["ghost"]
		_check(game.enemies.size() == 1 and game.enemies[0].kind == ghost, kind + ": 쓰러지면 " + ghost)
		_step(int(Foes.ALL[ghost]["life"] * 60.0) + 5)
		_check(game.enemies.size() == 1 and game.enemies[0].kind == kind and game.enemies[0].hp == Foes.ALL[kind]["hp"] * 0.5, kind + ": 절반 체력으로 되살아남")
		_hit(game.enemies[0], 1.0e6)
		_step(20)
		_check(game.enemies.is_empty(), kind + ": 두 번은 안 됨")
		game.phase = Game.Phase.READY
		foe = game.spawn_enemy(kind, Vector3(0, 0, 3)) as Foe
		_hit(foe, 1.0e6)
		_step(20)
		_hit(game.enemies[0], 1.0e6)
		_step(20)
		_check(game.enemies.is_empty(), kind + ": 남긴 것을 잡으면 끝")
	_step(30)
	_check(game.phase != Game.Phase.FIGHT, kind + ": 처치하면 전투가 끝남")


# --- 시험 ---

func _t_foes() -> void:
	for kind: String in Foes.ALL:
		# 여우불은 여우 무녀가 있어야 산다(_fox에서 본다)
		if Foes.ALL[kind].has("builtin") or Foes.ALL[kind]["attacks"].is_empty() or Foes.ALL[kind].has("shade") or kind == "fox_fire":
			continue
		await _enemy_basics(kind)
		await _every_attack(kind, false)
	# 정면 방어
	for kind: String in ["crab", "guard", "merc_spear"]:
		await _lab()
		var foe := game.spawn_enemy(kind, Vector3(0, 0, -3)) as Foe
		foe.body.rotation.y = 0.0
		var hp := foe.hp
		_hit(foe, 10.0)
		var front := hp - foe.hp
		foe.body.rotation.y = PI
		hp = foe.hp
		_hit(foe, 10.0)
		_check(front < 9.0 and is_equal_approx(hp - foe.hp, 10.0), "%s: 정면 %.1f, 뒤 %.1f" % [kind, front, hp - foe.hp])
		foe.body.rotation.y = 0.0
		hp = foe.hp
		_hit(foe, 10.0, "shock", ["e"])
		_check(is_equal_approx(hp - foe.hp, 10.0), kind + ": 충격파는 못 막음")


func _t_mids() -> void:
	for region in Regions.ALL.size():
		var mids: Array = Regions.ALL[region]["mids"]
		_check(not mids.is_empty(), "지역 %d 중간 보스" % (region + 1))
		for item: Variant in mids:
			if item is Array:
				await _mid_pair(item)
				continue
			var kind: String = item
			await _lab()
			var base: Dictionary = Foes.ALL[kind]
			var foe := game.spawn_enemy(kind + "*", Vector3(0, 0, -4)) as Foe
			_check(is_equal_approx(foe.max_hp, Mids.ALL[kind]["hp"]) and foe.max_hp > base["hp"] * 6.0 and foe.attacks.size() > base["attacks"].size() + 1, kind + "*: 체력과 공격 추가")
			foe.start_attack(foe.attacks[0])
			_hit(foe, 1.0, "heavy")
			_check(foe.stagger == 0.0 and foe.attack == Enemy.Attack.WINDUP, kind + "*: 경직 없음")
			await _mid_gates(foe as MidBoss)
			await _every_attack(kind, true)


## 둘이 함께 나오는 중간 보스: 보스로 치지 않고, 협공을 보여 주기 전에는 쓰러지지 않는다
func _mid_pair(kinds: Array) -> void:
	await _lab()
	var both: Array[PackMate] = []
	for i in 2:
		both.append(game.spawn_enemy(kinds[i] + "*", Vector3(-2 + 4 * i, 0, -4)) as PackMate)
	_check(both.all(func(e: PackMate) -> bool: return not e.is_boss and e.data["mid_boss"] and e.partner() != null), "%s: 짝을 이룬 중간 보스" % [kinds])
	var ticks := 0
	while both[0].duet.shown.is_empty() and ticks < 1200:
		# 쉬지 않고 때리면 멈칫하는 연출 때문에 시간이 흐르지 않는다
		for one in both:
			if ticks % 30 == 0:
				_hit(one, 1.0e6)
			if one.dead:
				ticks = 9999
		game.lisha.invuln = 1.0
		_step()
		ticks += 1
	_check(ticks < 1200, "%s: 협공이 나올 때까지 버팀 (%d틱)" % [kinds, ticks])
	for one in both:
		for i in 400:
			if i % 30 == 0:
				_hit(one, 1.0e6)
			game.lisha.invuln = 1.0
			_step()
			if one.dead:
				break
		_check(one.dead, one.kind + ": 처치")


## 한 번에 아무리 큰 피해를 받아도 두 번의 큰 공격을 모두 보여 준 뒤에 쓰러진다
func _mid_gates(foe: MidBoss) -> void:
	for i in 2:
		_hit(foe, 1.0e6)
		_check(not foe.dead and foe.due == i, foe.kind + "*: %d번째 큰 공격을 건너뛰지 않음" % (i + 1))
		_hit(foe, 1.0e6)
		_check(not foe.dead, foe.kind + "*: 준비하는 동안 쓰러지지 않음")
		var ticks := 0
		while foe.shown <= i and ticks < 600:
			game.lisha.invuln = 1.0
			_step()
			ticks += 1
		_check(foe.shown == i + 1, foe.kind + "*: 큰 공격 '%s'" % foe.data["signs"][i][0])
		_check(foe.attacks[foe.data["heads"][i]].enabled, foe.kind + "*: 다시 쓸 수 있음")
	_hit(foe, 1.0e6)
	_check(foe.dead, foe.kind + "*: 처치")


## 경직이나 기절이 끝난 적은 다시 공격한다. 남은 시간의 소수점 오차 때문에 영영 멈춘 적이 있었다
func _recovers(kind: String, what: String, time: float) -> void:
	await _lab()
	var foe := game.spawn_enemy(kind, Vector3(0, 0, -4))
	foe.set(what, time)
	var began := false
	for i in 900:
		game.lisha.invuln = 1.0
		_step()
		began = began or foe.attack == Enemy.Attack.WINDUP
		if began:
			break
	_check(began, "%s: %s %.1f초 뒤 다시 공격" % [kind, what, time])


## 규칙: 화면 밖, 이어지는 공격, 예고 하한, 고리를 낸 적이 죽은 뒤
func _t_rules() -> void:
	for kind: String in Foes.ALL:
		# 이을 짝이 있어야 공격하는 것은 뺀다
		if Foes.ALL[kind].has("builtin") or not Foes.ALL[kind]["attacks"].is_empty() and not Foes.ALL[kind].has("shade") and not kind in ["satellite", "fox_fire"]:
			await _recovers(kind, "stagger", Balance.STAGGER)
			await _recovers(kind, "stun", Balance.E_STUN)
	for kind: String in ["sniper", "katana", "raider_blue", "light_source"]:
		await _lab()
		var foe := game.spawn_enemy(kind, Vector3(0, 0, -3)) as Foe
		foe.speed = 0.0
		foe.position = Vector3(13, 0, 0)
		game.lisha.position = Vector3(-13, 0, 0)
		game.camera_rig.reset(game.lisha.position)
		foe.cooldown = 0.0
		for i in 120:
			_step()
			if foe.attack != Enemy.Attack.NONE:
				break
		_check(foe.attack == Enemy.Attack.NONE, kind + ": 화면 밖에서는 시작하지 않음")
	await _lab()
	var katana := game.spawn_enemy("katana", Vector3(0, 0, -3)) as Foe
	katana.start_attack(katana.attacks[0])
	var second := false
	for i in 200:
		_step()
		second = second or katana.current == katana.attacks[1]
		game.lisha.hp = 100.0
	_check(second, "카타나: 두 번째 베기")
	await _lab()
	var fast := game.spawn_enemy("vampire", Vector3(0, 0, -2)) as Foe
	fast.pace = 2.0
	_check(fast.attacks[0].windup() / fast.pace >= FoeAttack.RED_MIN - Balance.EPS, "빨라져도 예고 %.2f초" % FoeAttack.RED_MIN)
	_check(fast.attacks[0].aim_lock() / fast.pace >= 0.5 - Balance.EPS, "빨라져도 방향은 0.5초 전에 굳음")
	await _lab()
	var seeker := game.spawn_enemy("seeker", Vector3(0, 0, -5)) as Foe
	seeker.start_attack(seeker.attacks[1])
	_step(100)
	_check(not game.rings.is_empty(), "고리가 나옴")
	_hit(seeker, 1.0e6)
	_step(60)
	_check(game.lisha.hp < 100.0, "낸 적이 죽어도 고리는 남아 맞힌다")
	# 모서리에서도 도는 광선과 고리 연속을 대쉬로 넘길 수 있게 간격이 대쉬 대기보다 길다
	for kind: String in Bosses.ALL.keys() + Challengers.ALL.keys():
		for spec: Dictionary in Bosses.find(kind)["attacks"]:
			if spec["type"] == "ring":
				_check(spec["active"] / spec.get("count", 1) >= Balance.DASH_COOLDOWN or spec.get("count", 1) == 1, kind + ": 고리 간격")


func _t_bosses(region: int) -> void:
	for group: Array in Regions.ALL[region]["bosses"]:
		for kind: String in group:
			_check(Bosses.ALL.has(kind), kind + ": 보스 데이터 있음")
			await _every_attack(kind, false)
		for first in group.size():
			await _boss_fight(group, {}, first)
	if region == 1:
		await _every_attack("serpent_head", false)
		await _every_attack("leviathan_tail", false)
	if region == 4:
		for kind: String in ["light_blade", "light_eye", "light_core"]:
			await _every_attack(kind, false)


## 챌린지 보스: challengers면 다섯 모두, challenger:2면 두 번째만
func _challenger(kind: String) -> void:
	_check(Bosses.known(kind) and BossMusic.of(kind) != "", kind + ": 자료와 곡이 있음")
	await _every_attack(kind, false)
	await _boss_fight([kind])


func _t_challengers() -> void:
	for kind: String in Challengers.OF:
		await _challenger(kind)


## 새 바닥 무늬들: 알려 주는 자리로 걸으면 다치지 않고, 서 있으면 맞는다. 술판은 때리면 깨진다
func _t_patterns(only: Array = Challengers.OF) -> void:
	for kind: String in only:
		for wild: bool in [false, true]:
			var many: int = Challengers.ALL[kind]["attacks"].size()
			for number in many:
				var spec: Dictionary = Challengers.ALL[kind]["attacks"][number]
				if not spec["type"] in ["beats", "sortie", "zigzag", "moonlit", "logs", "trine", "airs", "antler"]:
					continue
				for walk: bool in [true, false]:
					var hurt := 0
					var why := ""
					for turn in 4:
						await _lab()
						game.fight_rng.seed = 70 + turn
						var boss := game.spawn_enemy(kind, Vector3(0, 0, -4)) as Challenger
						if wild:
							boss.enrage()
						boss._storm_left = 1.0e6
						boss._use([])
						game.lisha.position = Vector3(3 - turn, 0, 1.5 + turn)
						boss.attacks[number].spec = boss.attacks[number].spec.merged({"with": []}, true)
						boss.start_attack(boss.attacks[number])
						for i in 60 * 18:
							game.lisha.invuln = 0.0
							if walk:
								var out := boss.refuge(game.lisha.position)
								# 발밑에 떨어지는 포탄부터 비켜선다
								for zone in game.zones:
									if zone.delay > 0.0 and zone.delay < 1.15 and Shapes.flat_distance(zone.position, game.lisha.position) < zone.radius + 0.7:
										var safe := boss.current.clear_spot(game.lisha.position, func(at: Vector3) -> bool: return Shapes.flat_distance(zone.position, at) < zone.radius + 0.5 or boss.current.has_method("_danger") and boss.current.call("_danger", at)) if boss.current != null else Vector3.INF
										out = safe if safe != Vector3.INF else out
								# 먼저 닿을 것부터 피한다
								var near: ShockRing = null
								for ring in game.rings:
									var gap := ring.ahead(game.lisha.position, 0.0)
									if not ring.passed and gap > -1.8 and (near == null or gap / ring.speed < near.ahead(game.lisha.position, 0.0) / near.speed):
										near = ring
								if near != null:
									out = near.refuge(game.lisha.position)
								if out != Vector3.INF:
									game.lisha.position = game.lisha.position.move_toward(out, Balance.MOVE_SPEED * DELTA)
							_step()
							if game.lisha.hp < game.lisha.max_hp() and why == "":
								why = "%d번째 %.1f초 %s" % [turn, i * DELTA, str([game.lisha.position, boss.position, boss.refuge(game.lisha.position), Arena.pillars])]
							if boss.attack in [Enemy.Attack.RECOVER, Enemy.Attack.NONE] and game.rings.is_empty():
								break
						hurt += int(game.lisha.hp < game.lisha.max_hp())
					_check(hurt == 0 if walk else hurt >= 3, "%s %s%s: %s (%d/4) %s" % [kind, spec["way"], " 광폭화" if wild else "", "걸어서 피함" if walk else "서 있으면 맞음", hurt, why])
	for wild: bool in ([false, true] if "void_god" in only else []):
		await _lab()
		var god := game.spawn_enemy("void_god", Vector3(0, 0, -4)) as Challenger
		if wild:
			god.enrage()
		god._use([])
		god._storm_left = 1.0e6
		game.input.cursor_override = Vector3(0, 0, 9)
		god.attacks[11].spec = god.attacks[11].spec.merged({"with": []}, true)
		god.start_attack(god.attacks[11])
		for i in 60 * 7:
			game.lisha.invuln = 0.0
			_step()
		_check(game.lisha.hp >= game.lisha.max_hp(), "공허의 응시: 등지면 다치지 않음 (%.0f)" % game.lisha.hp)
	for beaten: bool in ([false, true] if "oni_boss" in only else []):
		await _lab()
		var oni := game.spawn_enemy("oni_boss", Vector3(0, 0, -4)) as Challenger
		oni._use([])
		oni.hp = oni.max_hp * 0.8
		var was := oni.hp
		oni.start_attack(oni.attacks[4])
		while oni.attack != Enemy.Attack.ACTIVE:
			_step()
		for i in 60 * 4:
			if beaten and i % 20 == 0 and oni.attack == Enemy.Attack.ACTIVE:
				_hit(oni, oni.max_hp * 0.008)
			_step()
		if beaten:
			_check(oni.hp < was and oni.attacks[4].ready_in > 0.0, "술판: 때리면 깨짐")
		else:
			_near_value(oni.hp - was, oni.max_hp * 0.07, "술판: 두면 회복")


func _near_value(value: float, goal: float, what: String) -> void:
	_check(absf(value - goal) <= maxf(absf(goal) * 0.05, 0.01), "%s (%.1f, 기대 %.1f)" % [what, value, goal])


## 협공의 자세한 규칙, 사방에서 오는 통나무, 넓어지는 독, 꼬리
func _t_fury() -> void:
	# 방패: 앞에서는 거의 안 들고 뒤에서는 그대로
	await _lab()
	var spear := game.spawn_enemy("merc_spear", Vector3(0, 0, -4)) as PackMate
	var axe := game.spawn_enemy("merc_axe", Vector3(3, 0, -4)) as PackMate
	game.lisha.position = Vector3(0, 0, 4)
	game.lisha.invuln = 1.0e6
	spear.duet.rest = 1.0e6
	spear.cooldown = 1.0e6
	axe.guard_mate(3.0)
	_step(30)
	_check(axe.position.z > spear.position.z + 1.0, "방패: 짝의 앞을 막아섬")
	var was := axe.hp
	_hit(axe, 100.0, "slash")
	var front := was - axe.hp
	was = axe.hp
	game.lisha.position = Vector3(axe.position.x, 0, axe.position.z - 6)
	_hit(axe, 100.0, "slash")
	_check(front < 20.0 and was - axe.hp > 80.0, "방패: 앞은 막고 뒤는 막지 못함 (%.0f, %.0f)" % [front, was - axe.hp])
	# 사슬: 멀리 가지 못하고, 돌진이 묶은 쪽을 치면 둘 다 넘어진다
	await _lab()
	spear = game.spawn_enemy("merc_spear", Vector3(0, 0, -2)) as PackMate
	axe = game.spawn_enemy("merc_axe", Vector3(0, 0, -7)) as PackMate
	game.lisha.position = Vector3(0, 0, 4)
	spear.duet._bag.assign(["leash"])
	spear.duet.rest = 0.0
	var caught := false
	var far := 0.0
	var both := false
	for i in 60 * 9:
		game.lisha.hp = game.lisha.max_hp()
		_step()
		if game.lisha.statuses.has("leash"):
			if caught:
				far = maxf(far, Shapes.flat_distance(game.lisha.position, spear.position) if i % 60 > 40 else 0.0)
			caught = true
			game.lisha.position = Shapes.clamp_room(spear.position + Vector3(0, 0, 3.5), 0.4)
		both = both or spear.stun > 0.0 and axe.stun > 0.0
	_check(caught and far <= 4.2, "사슬: 묶이면 원 밖으로 나가지 못함 (%.1f)" % far)
	_check(both, "사슬: 돌진이 묶은 쪽을 치면 둘 다 넘어짐")
	_check(not game.lisha.statuses.has("leash"), "사슬: 끝나면 풀림")
	# 도끼잡이의 돌진: 기둥을 한 번에 부수고 그 대신 기절한다
	await _lab()
	axe = game.spawn_enemy("merc_axe", Vector3(0, 0, -6)) as PackMate
	game.lisha.position = Vector3(0, 0, 5)
	game.lisha.invuln = 1.0e6
	game.terrain.raise(Vector3(0, 0, 0), 1.0)
	axe.start_attack(axe.attacks[0])
	var dizzy := 0.0
	for i in 200:
		_step()
		dizzy = maxf(dizzy, axe.stun)
	_check(Arena.pillars.is_empty() and dizzy > 2.0, "돌진: 기둥을 부수고 기절함 (%d, %.1f)" % [Arena.pillars.size(), dizzy])
	# 망치: 튕긴 기둥도 부서진다
	await _lab()
	axe = game.spawn_enemy("merc_axe", Vector3(0, 0, -6)) as PackMate
	game.lisha.position = Vector3(0, 0, 5)
	game.lisha.invuln = 1.0e6
	game.terrain.raise(Vector3(0, 0, 0), 1.0)
	axe.start_attack(axe.attacks[3])
	_step(200)
	_check(Arena.pillars.is_empty(), "도끼: 튕긴 기둥이 부서짐")
	# 탄막: 빠른 탄과 느린 탄이 번갈아 나온다
	await _lab()
	spear = game.spawn_enemy("merc_spear", Vector3(0, 0, -4)) as PackMate
	game.lisha.position = Vector3(0, 0, 5)
	game.lisha.invuln = 1.0e6
	spear.start_attack(spear.skill("barrage"))
	var paces := {}
	for i in 160:
		_step()
		for shot in game.projectiles:
			if shot is FoeShot:
				paces[(shot as FoeShot).spec["speed"]] = true
	_check(paces.size() == 2 and paces.has(9.0), "탄막: 두 빠르기 %s" % str(paces.keys()))
	# 통나무: 벽이 바뀌고, 언제나 설 자리가 있다
	await _lab()
	var tree := game.spawn_enemy("elder_treant", Vector3(0, 0, -6)) as Boss
	var logs := tree.attacks[5]
	game.lisha.invuln = 1.0e6
	game.lisha.position = Vector3(0, 0, 2)
	tree.cooldown = 0.0
	tree.start_attack(logs)
	var walls := {}
	var crossed := {}
	for i in 60 * 14:
		if tree.attack == Enemy.Attack.NONE:
			tree.cooldown = 1.0
		_step()
		for ring in game.rings:
			walls[str((ring as RollingWall).dir)] = true
			crossed[ring.get_instance_id()] = true
	_check(walls.size() >= 2 and crossed.size() == 5, "통나무: 여러 벽에서 다섯 개 (%d방향, %d개)" % [walls.size(), crossed.size()])
	# 독꽃: 가운데로 가고, 고인 독이 넓어진다
	await _lab()
	tree = game.spawn_enemy("elder_treant", Vector3(5, 0, -5)) as Boss
	game.lisha.position = Vector3(-4, 0, 3)
	game.lisha.invuln = 1.0e6
	tree.start_attack(tree.attacks[8])
	var small := 0.0
	var wide := 0.0
	var home := 9.0
	for i in 60 * 12:
		if tree.attack == Enemy.Attack.NONE:
			tree.cooldown = 1.0
		_step()
		if tree.current == tree.attacks[8] and tree.attack == Enemy.Attack.ACTIVE:
			home = Shapes.flat_distance(tree.position, Vector3.ZERO)
		for zone: Zone in game.zones:
			if zone.spec.has("wide") and zone.left > 0.0:
				small = zone.radius if small == 0.0 else small
				wide = maxf(wide, zone.radius)
	_check(home < 0.6 and small < 1.6 and absf(wide - 3.3) < 0.1, "독꽃: 가운데에서 피우고 독이 넓어짐 (%.1f, %.1f~%.1f)" % [home, small, wide])
	# 나무 기둥: 길에 서 있으면 맞고, 비켜서면 맞지 않는다
	for aside: bool in [false, true]:
		await _lab()
		tree = game.spawn_enemy("elder_treant", Vector3(0, 0, -6)) as Boss
		tree.cooldown = 1.0e6
		game.lisha.position = Vector3(0, 0, 2)
		tree.attacks[10].burst()
		var trunk := game.rings[0] as TrunkSpear
		if aside:
			game.lisha.position = trunk.refuge(game.lisha.position)
		_step(60 * 2)
		_check((game.lisha.hp < game.lisha.max_hp()) != aside, "나무 기둥: %s" % ("비켜서면 맞지 않음" if aside else "서 있으면 맞음"))
	# 해룡: 꼬리와 머리는 서로 다른 쪽에 있고 따로 부서진다
	await _lab()
	var snake := game.spawn_enemy("leviathan", Vector3(0, 0, -8)) as Leviathan
	game.lisha.invuln = 1.0e6
	await process_frame
	_step(30)
	await process_frame
	_step(60 * 3)
	var parts := game.enemies.filter(func(e: Enemy) -> bool: return e is Leviathan)
	var spots := {}
	for part: Leviathan in parts:
		spots[str(part.anchor.round())] = true
	_check(parts.size() == 3 and spots.size() == 3, "해룡: 머리와 꼬리 둘이 서로 다른 쪽에 (%d, %d)" % [parts.size(), spots.size()])
	snake.hp = 0.0
	snake.dead = true
	_step(10)
	_check(game.enemies.filter(func(e: Enemy) -> bool: return e is LeviathanTail and not e.dead).size() == 2, "해룡: 머리가 쓰러져도 꼬리는 남음")


## 보스마다 자기 방에서 싸운다. 좌우로 뒤집은 방까지
func _t_bossrooms(region: int) -> void:
	var data: Dictionary = Regions.ALL[region]
	for i in data["bosses"].size():
		for mirror: bool in [false, true]:
			var floor := RoomFloor.make(Rooms.BOSSES[data["id"]][i], mirror)
			var layout := {"floor": floor, "half": floor.half, "cut": 0.0, "start": floor.start, "pillars": [], "traps": [], "patches": []}
			var rng := RandomNumberGenerator.new()
			rng.seed = 7 + i
			TerrainMaker.fill(layout, data["terrain"], true, rng)
			RunDirector.lay_channels(layout)
			await _boss_fight(data["bosses"][i], layout, int(mirror) % data["bosses"][i].size())


## 스스로 싸우게 두고(리샤는 무적) 조금씩 깎아 쓰러뜨린다. 모든 단계와 공격이 나와야 한다
## first: 여럿이면 먼저 쓰러뜨릴 보스. 남은 보스가 성났을 때의 공격까지 본다
func _boss_fight(group: Array, layout: Dictionary = {}, first: int = 0, luck: int = 11) -> void:
	var label := "+".join(PackedStringArray(group))
	var seen := {}
	var phases := {}
	var bosses: Array[Boss] = []
	var support := -1
	await _lab()
	if not layout.is_empty():
		label += " (보스방)"
		game.load_room(layout)
	game.fight_rng.seed = luck
	for i in group.size():
		bosses.append(game.spawn_enemy(group[i], Shapes.clamp_room(Vector3(i * 4.0 - 2.0, 0, -5), 1.2)) as Boss)
	var expected := {}
	var furious := {}
	var duets := {}
	var tails := 0
	for boss in bosses:
		var bars: Array = boss.data.get("bars", [boss.data])
		for b in bars.size():
			for p in bars[b].get("phases", []).size():
				expected["%s:%d:%d" % [boss.kind, b, p + 1]] = false
		for i in boss.attacks.size():
			seen["%s:%d" % [boss.kind, i]] = false
	var ticks := 0
	var warded_time := 0
	var longest_ward := 0
	var max_wards := 0
	while not game.enemies.is_empty() and ticks < 60 * 600:
		ticks += 1
		var turn := ticks * 0.008
		game.lisha.position = Shapes.clamp_room(Vector3(sin(turn) * 5.0, 0, cos(turn * 1.3) * 4.0), 0.4)
		# 5초마다 첫 보스에게 붙었다가 떨어진다
		if (ticks / 300) % 2 == 1 and is_instance_valid(bosses[0]) and not bosses[0].dead:
			var near := bosses[0].position
			game.lisha.position = Shapes.clamp_room(near + Shapes.flat_dir(near, Vector3.ZERO, Vector3.BACK) * 2.2, 0.4)
		game.camera_rig.reset(game.lisha.position)
		# 고인 독처럼 무적을 뚫고 깎는 것에 쓰러져 싸움이 멈추지 않게 한다
		game.lisha.invuln = 1.0
		game.lisha.hp = game.lisha.max_hp()
		_step()
		var warded := false
		for boss in bosses:
			if not is_instance_valid(boss) or boss.dead:
				continue
			if boss.attack != Enemy.Attack.NONE:
				seen["%s:%d" % [boss.kind, boss.attacks.find(boss.current)]] = true
			# 다른 공격에 곁들이기만 하는 것은 그때 나온 것으로 센다
			if boss.current != null:
				for i in boss.current._joined:
					seen["%s:%d" % [boss.kind, boss.current.spec["with"][i][1]]] = true
			for p in boss.next_phase:
				phases["%s:%d:%d" % [boss.kind, boss.bar, p + 1]] = true
			for i in boss.attacks.size():
				# 광폭화한 뒤 다른 공격 사이에 섞이는 것
				if boss.attacks[i].has_meta("used"):
					seen["%s:%d" % [boss.kind, i]] = true
			furious[boss.kind] = furious.get(boss.kind, false) or boss.furious
			if boss is PackMate and (boss as PackMate).duet != null:
				duets.merge((boss as PackMate).duet.shown)
			tails = maxi(tails, game.enemies.filter(func(e: Enemy) -> bool: return e is LeviathanTail).size())
			if boss.get("support") != null and boss.get("support") >= 0:
				support = boss.get("support")
			warded = warded or boss.is_warded()
			max_wards = maxi(max_wards, boss.wards.size())
		warded_time = warded_time + 1 if warded else 0
		longest_ward = maxi(longest_ward, warded_time)
		# 무적인 동안에도 잠시 싸우게 두었다가 부른 적을 깎는다
		if ticks % 45 == 0:
			var tag: Array[String] = ["attack" if group.size() == 1 else "effect"]
			for enemy: Enemy in game.enemies.duplicate():
				if not enemy.dead:
					var share := 0.009 if group.size() == 1 else (0.006 if enemy == bosses[first] else 0.0028)
					# 창잡이의 방패가 순서를 바꾸지 않게 방패가 막지 못하는 피해로 깎는다
					_hit(enemy, enemy.max_hp * (share if enemy.is_boss else 0.12), "slash" if group.size() == 1 else "effect", tag)
		for enemy: Enemy in game.enemies:
			# 각성할 때는 떠올라 장애물 위를 지난다
			if not (enemy is Boss and (enemy as Boss).awaken > 0.0):
				_check_inside(enemy, label)
	_check(game.enemies.is_empty(), "%s: 처치할 수 있음 (%.0f초, 남은 적 %d)" % [label, ticks * DELTA, game.enemies.size()])
	# 가까이 있어야 나오거나 앞의 공격에 이어지는 것, 대표 공격에 시간을 내준 것은 안 나올 수 있다. 다른 운으로 세 번까지 더 싸워 본다
	if luck < 14 and seen.keys().any(func(k: String) -> bool:
			var spec: Dictionary = Bosses.find(k.get_slice(":", 0))["attacks"][int(k.get_slice(":", 1))]
			return not seen[k] and (Bosses.find(k.get_slice(":", 0)).has("signs") or spec.get("chained", false) or spec.get("start", 3.0) <= 5.0)):
		await _boss_fight(group, layout, first, luck + 1)
		return
	for key: String in expected:
		_check(phases.has(key), "%s: 단계 %s" % [label, key])
	for key: String in seen:
		var index := int(key.get_slice(":", 1))
		var choices: Array = Bosses.find(key.get_slice(":", 0)).get("support", [])
		# 창잡이의 지원은 셋 중 하나만 열린다
		if choices.has(index) and index != support:
			continue
		# 칙령을 어긴 벌은 둘 중 하나가 번갈아 나온다. 한 번만 어겼으면 하나만 보인다
		if Bosses.find(key.get_slice(":", 0))["attacks"][index].get("id", "").begins_with("penance_"):
			_check(seen["grand_inquisitor:14"] or seen["grand_inquisitor:15"], "%s: 칙령을 어기면 벌이 나옴" % label)
			continue
		# 먼저 쓰러진 쪽은 성나지 않는다
		if Bosses.find(key.get_slice(":", 0)).get("alone", []).has(index) and key.get_slice(":", 0) == group[first]:
			_check(not seen[key], "%s: 짝이 있을 때는 %s을 쓰지 않음" % [label, key])
			continue
		_check(seen[key], "%s: 공격 %s이 저절로 나옴" % [label, key])
	for kind: String in group:
		_check(furious[kind], "%s: %s 체력 절반에서 광폭화" % [label, kind])
	if group.has("merc_axe"):
		_check(duets.size() == Duet.ALL.size(), "%s: 협공 다섯 가지가 모두 나옴 %s" % [label, str(duets.keys())])
	if group.has("vamp_lady"):
		_check(duets.size() == Ball.MOVES.size(), "%s: 협공 다섯 가지가 모두 나옴 %s" % [label, str(duets.keys())])
	if group.has("leviathan"):
		_check(tails == 2, "%s: 꼬리 둘 (%d)" % [label, tails])
	if group.has("serpent_mystic"):
		_check(max_wards == 6, "신비술사: 머리 6개 (%d)" % max_wards)
	print("  %s: %.0f초, 가장 긴 무적 %.0f초" % [label, ticks * DELTA, longest_ward * DELTA])


## 보스의 장치: 위성과 사슬을 끊기, 기둥으로 이끌기, 밝은 원, 지뢰, 되돌아오는 탄, 작살
func _t_gimmicks() -> void:
	await _lab()
	var one := game.spawn_enemy("satellite", Vector3(-6, 0, 0)) as Foe
	var two := game.spawn_enemy("satellite", Vector3(6, 0, 0)) as Foe
	game.lisha.position = Vector3(0, 0, 3)
	one.start_attack(one.attacks[0])
	_check(not two.attacks[0].usable(), "선은 한 번에 한 묶음")
	_step(roundi(one.attacks[0].windup() * 60.0) + 8)
	_check(one.attack == Enemy.Attack.ACTIVE, "위성: 이어짐")
	_hit(two, 1.0e6)
	_step(3)
	_check(one.attack != Enemy.Attack.ACTIVE and not one.attacks[0].marks[0].visible, "위성: 하나가 부서지면 끊어짐")
	# 붉은 기체의 두 번째 돌진
	await _lab()
	var red := game.spawn_enemy("raider_red", Vector3(0, 0, -3)) as Foe
	game.lisha.position = Vector3(0, 0, -7)
	red.start_attack(red.attacks[3])
	_step(140)
	_check(red.stun > 0.0 or red.attack == Enemy.Attack.NONE and red.cooldown > 0.0, "붉은 기체: 벽에 부딪히면 멈춤")
	await _lab()
	red = game.spawn_enemy("raider_red", Vector3(0, 0, -5)) as Foe
	red.start_attack(red.attacks[3])
	_step(60)
	_check(not game.zones.is_empty(), "붉은 기체: 돌진한 자리에 불길")
	# 돌며 베기는 끝나면 어지럽다
	for kind: String in ["raider_red"]:
		await _lab()
		var spinner := game.spawn_enemy(kind, Vector3(0, 0, -5)) as Foe
		for item in spinner.attacks:
			item.enabled = false
			if item.spec["type"] == "whirl":
				spinner.start_attack(item)
		var dizzy := false
		for i in 300:
			game.lisha.invuln = 1.0
			_step()
			dizzy = dizzy or spinner.stun > 1.0
		_check(dizzy, kind + ": 돌고 나면 어지러움")
	# 해룡이 기둥을 들이받으면 더 오래 엎드린다
	var lengths: Array[float] = []
	for pillar: bool in [false, true]:
		await _lab()
		game.load_room({"half": Vector2(14, 10), "pillars": [Vector3(3.2, 0.8, 0)] if pillar else []})
		var snake := game.spawn_enemy("leviathan", Vector3(0, 0, -8)) as Leviathan
		snake._settle(Vector3(0, 0, -8))
		if pillar:
			game.lisha.position = Vector3(2.6, 0, 0)
		snake.start_attack(snake.attacks[0])
		var lying := 0
		for i in 600:
			game.lisha.invuln = 1.0
			_step()
			lying += int(snake.attack == Enemy.Attack.RECOVER)
			if lying > 0 and snake.attack != Enemy.Attack.RECOVER:
				break
		lengths.append(lying / 60.0)
	_check(is_equal_approx(snappedf(lengths[1] - lengths[0], 0.1), 1.8), "해룡: 기둥을 들이받으면 1.8초 더 (%s)" % str(lengths))
	# 밝은 원: 걸어서 닿을 수 있고, 안에 서면 다치지 않는다
	for n in 12:
		await _lab()
		game.fight_rng.seed = n
		game.lisha.position = Vector3(n - 6, 0, 5 - n)
		var mystic := game.spawn_enemy("serpent_mystic", Vector3(0, 0, -6)) as Foe
		for item in mystic.attacks:
			item.enabled = false
		mystic.start_attack(mystic.attacks[4])
		var way := mystic.attacks[4].refuge(game.lisha.position)
		var far := Shapes.flat_distance(way, game.lisha.position) - 1.9
		_check(way != Vector3.INF and far / Balance.MOVE_SPEED + 0.5 < mystic.attacks[4].windup(), "밝은 원 %d: 걸어서 닿음 (%.1fm)" % [n, far])
		game.lisha.position = Shapes.clamp_room(way, 0.4)
		_step(200)
		_check(game.lisha.hp == 100.0, "밝은 원 %d: 안에서는 다치지 않음" % n)
	# 줄 사이에 서면 다치지 않고, 다음 줄은 비어 있던 곳에 떨어진다
	await _lab()
	var green := game.spawn_enemy("raider_green", Vector3(0, 0, -6)) as Foe
	for item in green.attacks:
		item.enabled = false
	green.start_attack(green.attacks[5])
	_step(30)
	for i in 400:
		var out := green.attacks[5].refuge(game.lisha.position)
		if out != Vector3.INF:
			game.lisha.position = out
		_step()
	_check(game.lisha.hp == 100.0, "융단 포격: 줄 사이로 옮겨 다니면 다치지 않음 (%.0f)" % game.lisha.hp)
	# 지뢰: 다가가지 않으면 터지지 않고 저절로 꺼진다
	await _lab()
	var mine := {"radius": 1.5, "damage": 10.0, "delay": 1.2, "near": 0.9, "life": 3.0, "lisha": true, "tags": ["bomb", "unblockable"]}
	game.add_zone(Vector3(3, 0, 0), mine)
	_step(120)
	_check(game.zones.size() == 1 and game.lisha.hp == 100.0, "지뢰: 멀면 그대로")
	_step(70)
	_check(game.zones.is_empty(), "지뢰: 저절로 꺼짐")
	game.add_zone(Vector3(0.6, 0, 0), mine)
	_step(100)
	_check(game.lisha.hp < 100.0, "지뢰: 다가가면 터짐")
	# 되돌아오는 고리칼: 옆에 서 있다가 돌아오는 길에 들어서면 맞는다
	await _lab()
	var dancer := game.spawn_enemy("chakram", Vector3(0, 0, -5)) as Foe
	dancer.speed = 0.0
	dancer.start_attack(dancer.attacks[0])
	var turned := false
	for i in 200:
		_step()
		turned = turned or game.projectiles.any(func(p: Node) -> bool: return (p as FoeShot)._turned)
	_check(turned and game.projectiles.is_empty(), "고리칼: 되돌아온 뒤 사라짐")
	# 작살: 맞으면 끌려가고, 막으면 끌려가지 않는다
	for guard: bool in [false, true]:
		await _lab()
		var pirate := game.spawn_enemy("harpooner", Vector3(0, 0, -6)) as Foe
		pirate.start_attack(pirate.attacks[0])
		if guard:
			game.input.cursor_override = Vector3(0, 0, -9)
			game.input.held[&"guard"] = true
		_step(120)
		game.input.held.clear()
		_check((game.lisha.position.z < -2.0) != guard, "작살: %s (%.1f)" % ["막으면 제자리" if guard else "맞으면 끌려감", game.lisha.position.z])
	# 자귀뿌리: 쓰러진 자리에서 소리낭이 터져 다른 적이 기절한다. 물러난 모험가는 다치지 않는다
	await _lab()
	game.lisha.position = Vector3(6, 0, 6)
	game.phase = Game.Phase.FIGHT
	var root_foe := game.spawn_enemy("mandrake", Vector3(-3, 0, 0))
	var other := game.spawn_enemy("guard", Vector3(-4.5, 0, 0))
	other.speed = 0.0
	other.cooldown = 99.0
	game.combat.apply(root_foe, 999.0, "slash", Vector3.ZERO, null, [] as Array[String])
	_check(root_foe.dead and game.zones.size() == 1, "자귀뿌리: 소리낭이 부풀음 (%d, %d)" % [game.zones.size(), game.phase])
	_step(75)
	_check(other.stun > 0.5 and other.hp < other.max_hp and game.lisha.hp == 100.0, "자귀뿌리: 곁의 적이 기절함")
	# 묘목: 다 자라면 파수목이 회복하고, 베면 회복하지 않는다. 지나간 단계로 돌아가지 않는다
	for cut: bool in [false, true]:
		await _lab()
		var tree := game.spawn_enemy("elder_treant", Vector3(0, 0, -6)) as Boss
		tree.cooldown = 999.0
		tree.speed = 0.0
		tree.hp = tree.max_hp * 0.8
		tree.call_in({"sapling": 1})
		var young := game.enemies[-1]
		_check(young.kind == "sapling", "묘목이 심어짐")
		_step(200)
		if cut:
			game.combat.apply(young, 9999.0, "slash", Vector3.ZERO, null, [] as Array[String])
		for i in 400:
			game.lisha.invuln = 1.0
			_step()
		_check((tree.hp > tree.max_hp * (0.8 + float(Foes.ALL["sapling"]["heal"]) * 0.8)) != cut and game.enemies.size() == 1, "묘목: %s (%.2f)" % ["베면 그대로" if cut else "자라면 회복", tree.hp / tree.max_hp])
	# 낙인: 굳은 뒤 알려 준 자리로 비켜서면 다치지 않는다
	await _lab()
	var judge := game.spawn_enemy("grand_inquisitor", Vector3(0, 0, -7)) as Foe
	for item in judge.attacks:
		item.enabled = false
	judge.speed = 0.0
	judge.start_attack(judge.attacks[0])
	for i in 200:
		var out := judge.attacks[0].refuge(game.lisha.position)
		if out != Vector3.INF:
			game.lisha.position = game.lisha.position.move_toward(out, Balance.MOVE_SPEED / 60.0)
		_step()
	_check(game.lisha.hp == 100.0, "낙인: 굳은 뒤 걸어서 피함 (%.0f)" % game.lisha.hp)
	await _edicts()
	await _pyres()


const PENANCE := preload("res://scripts/foes/attacks/penance.gd")


## 그 명만 내린 대심문관. 다른 공격은 하지 않는다
func _decreed(rule: String) -> Judge:
	await _lab()
	var judge := game.spawn_enemy("grand_inquisitor", Vector3(0, 0, -2 if rule == "hush" else 0)) as Judge
	judge.speed = 0.0
	for item in judge.attacks:
		item.enabled = false
	judge.attacks[9]._bag.assign([rule])
	game.lisha.position = Vector3(0, 0, 3)
	game.lisha.invuln = 1.0e6
	judge.start_attack(judge.attacks[9])
	return judge


## 칙령: 지키면 때가 되어 거두고, 어기면 그 자리에서 끝나며 발밑의 빛, 예고, 외침, 어려운 공격이 이어진다. 명마다 다른 공격이 함께 온다
func _edicts() -> void:
	for rule: String in ["hush", "near", "far"]:
		for obey: bool in [true, false]:
			var judge := await _decreed(rule)
			game.lisha.position = Vector3(0, 0, 3.0 if rule == "hush" else (1.2 if (rule == "near") == obey else 6.6))
			_check(judge.decree != null and not judge.decree.live and judge.decree.rule == rule, "칙령 %s: 먼저 알림" % rule)
			var seen := {}
			var shots := {}
			var free := false
			var lived := 0
			for i in 700:
				if judge.decree == null:
					break
				if judge.decree.live:
					lived += 1
				# 공격하지 말라는 명에도 막기는 해도 된다
				if judge.decree.live and rule == "hush" and lived % 90 == 0:
					game.input.pressed[&"guard" if obey else &"attack"] = true
				free = free or judge.decree.live and judge.attack == Enemy.Attack.NONE
				_step()
				for zone in game.zones:
					seen[zone.get_instance_id()] = true
				for shot in game.projectiles:
					shots[shot.get_instance_id()] = true
			_check(judge.decree == null, "칙령 %s: 끝남" % rule)
			_check(free == (rule == "hush"), "칙령 %s: 명이 살아 있는 동안 %s" % [rule, "여느 공격을 이어 감" if free else "서서 다스림"])
			if obey:
				_check(seen.is_empty() and lived >= 295 and not judge.current is PENANCE, "칙령 %s: 지키면 벌이 없음 (%d틱)" % [rule, lived])
				_check(shots.size() == 0 if rule == "hush" else shots.size() >= 30, "칙령 %s: 함께 오는 탄 %d" % [rule, shots.size()])
				continue
			_check(seen.size() == 1 and lived < 120, "칙령 %s: 어기면 바로 발밑에 빛 (%d, %d틱)" % [rule, seen.size(), lived])
			_check(judge.current is PENANCE and judge.attack == Enemy.Attack.WINDUP, "칙령 %s: 어기면 벌을 예고함" % rule)
			var told := 0
			while judge.current is PENANCE and told < 300:
				told += 1
				_step()
			_check(told >= 90 and told <= 130 and judge.current in [judge.attacks[14], judge.attacks[15]] and judge.attack == Enemy.Attack.WINDUP, "칙령 %s: %.1f초 뒤 어려운 공격" % [rule, told / 60.0])
	# 자리를 지키는 명은 잠깐 벗어났다가 돌아오면 봐준다
	var kind := await _decreed("near")
	for i in 700:
		if kind.decree == null:
			break
		game.lisha.position = Vector3(0, 0, 6.6 if i % 60 < 24 else 1.2)
		_step()
	_check(not kind.current is PENANCE, "칙령 near: 잠깐 벗어난 것은 봐줌")
	# 벌은 번갈아 나오고, 둘 다 걸어서 모두 피할 수 있다
	for number in 2:
		var judge := await _decreed("hush")
		game.lisha.invuln = 0.0
		var hard := judge.attacks[14 + number]
		judge.end_decree()
		judge.cancel_attack(0.0)
		judge.start_attack(hard)
		var bursts := 0
		for i in 900:
			if judge.attack == Enemy.Attack.NONE:
				break
			game.projectiles.clear()
			var out := judge.refuge(game.lisha.position)
			if out != Vector3.INF:
				game.lisha.position = Arena.clamp_point(game.lisha.position.move_toward(out, Balance.MOVE_SPEED / 60.0), 0.5)
			_step()
			bursts = maxi(bursts, int(hard.get("_fallen" if number == 0 else "fallen")))
		_check(game.lisha.hp == 100.0 and bursts == [5, 6][number], "벌 %d: 걸어서 모두 피함 (체력 %.0f, %d번)" % [number, game.lisha.hp, bursts])
	var twice := await _decreed("hush")
	var kinds: Array[FoeAttack] = []
	for i in 2:
		twice.end_decree()
		twice.start_attack(twice.attacks[13])
		twice.current.fire()
		kinds.append(twice.current)
		twice.cancel_attack(0.0)
	_check(kinds[0] != kinds[1], "벌은 번갈아 나옴")
	# 정화: 멈춰 있으면 빛줄기에 타고, 쉬지 않고 달리면 따라잡히지 않는다
	for run: bool in [true, false]:
		await _lab()
		var judge := game.spawn_enemy("grand_inquisitor", Vector3(0, 0, 0)) as Judge
		judge.speed = 0.0
		for item in judge.attacks:
			item.enabled = false
		judge.attacks[9]._bag.assign(["purge"])
		game.lisha.position = Vector3(0, 0, 5)
		judge.start_attack(judge.attacks[9])
		for i in 700:
			if judge.decree == null:
				break
			if run and judge.decree.live:
				var way := Shapes.yaw(game.lisha.position) + Balance.MOVE_SPEED / 6.0 / 60.0
				game.lisha.position = Vector3(sin(way), 0, cos(way)) * 6.0
			_step()
		_check((game.lisha.hp == 100.0) == run, "정화: %s (%.0f)" % ["달리면 피함" if run else "멈춰 있으면 탐", game.lisha.hp])
	# 쓰러지면 살아 있던 명도 사라진다
	await _lab()
	var last := game.spawn_enemy("grand_inquisitor", Vector3(0, 0, 0)) as Judge
	last.attacks[9]._bag.assign(["near"])
	last.start_attack(last.attacks[9])
	_step(5)
	last.dead = true
	_step(2)
	_check(last.decree == null, "쓰러지면 명도 끝남")


## 화형대: 대심문관 쪽으로 쓰러뜨리면 다치고 멈추며, 두면 불의 고리가 번진다
func _pyres() -> void:
	for toward: bool in [true, false]:
		await _lab()
		var judge := game.spawn_enemy("grand_inquisitor", Vector3(0, 0, -4)) as Foe
		judge.speed = 0.0
		judge.cooldown = 1.0e6
		var pyre := game.spawn_enemy("pyre", Vector3(0, 0, 0)) as Foe
		_step(5)
		var was := judge.hp
		game.combat.apply(pyre, 9999.0, "slash", Vector3(0, 0, 2 if toward else -2), null, [] as Array[String])
		_check(pyre.dead and (judge.stun > 1.5 and judge.hp < was) == toward, "화형대: %s (%.1f, %.0f)" % ["그의 쪽으로 쓰러지면 깔림" if toward else "반대로 쓰러지면 그대로", judge.stun, was - judge.hp])
	await _lab()
	var alone := game.spawn_enemy("pyre", Vector3(0, 0, -6)) as Foe
	game.lisha.position = Vector3(0, 0, 6)
	game.lisha.invuln = 1.0e6
	var rings := 0
	for i in 60 * 13:
		_step()
		rings = maxi(rings, game.rings.size())
	_check(rings == 1 and not game.enemies.has(alone), "화형대: 두면 불의 고리가 한 번 번짐 (%d)" % rings)


func _check_inside(enemy: Enemy, label: String) -> void:
	# 벽 밖이나 기둥 속
	# 제멋대로 세운 두 기둥의 틈이 몸보다 좁으면 그 사이에서 조금 겹친다
	var squeezed := Arena.pillars.filter(func(pillar: Vector3) -> bool: return Vector2(enemy.position.x - pillar.x, enemy.position.z - pillar.z).length() < pillar.y + enemy.radius + 0.3).size() > 1
	var inside := Shapes.flat_distance(enemy.position, Shapes.clamp_room(enemy.position, enemy.radius)) <= (0.3 if squeezed else 0.05)
	# 도약 중에는 기둥 위를 넘는다
	if enemy.body.position.y > 0.0:
		return
	# 해룡의 머리는 언제나 바닥에서 1m 넘게 떠 있어, 뻗었다가 돌아갈 때 기둥 위를 넘는다(몸은 화면을 그릴 때만 움직인다)
	if enemy is Leviathan and Shapes.flat_distance(enemy.position, (enemy as Leviathan).anchor) > 0.2:
		return
	if not inside or not enemy.position.is_finite():
		checks += 1
		failures += 1
		printerr("실패 [%s] %s: 방 밖 %s %s" % [section, label, enemy.kind, str(enemy.position) + " 되돌림 " + str(Shapes.clamp_room(enemy.position, enemy.radius)) + " 상태 " + str([enemy.attack, (enemy as Foe).current.spec.get("type", "") if enemy is Foe and (enemy as Foe).current != null else "", enemy.stun, enemy.stagger]) + " r " + str(enemy.radius) + " 방 " + str([Arena.half, Arena.cut, Arena.pillars])])


## 지역의 무작위 편성과 방 모양으로 싸운다. 리샤는 무적이고 천천히 돌며 4분의 1초마다 하나를 때린다
func _t_soak(region: int, from: int = 0, to: int = SOAK_RUNS) -> void:
	await _new_game()
	var save := Save.new("user://foe_test_%d.json" % OS.get_process_id())
	var run := RunDirector.new(Loadout.new_run(save, region + 1), save, null)
	run.game = game
	run.state.region = region
	var rooms: int = Regions.ALL[region]["rooms"]
	var rng := RandomNumberGenerator.new()
	var unfinished := 0
	var stuck := {}
	var kinds := {}
	for n in range(from, to):
		rng.seed = region * 1000 + n
		game.fight_rng.seed = rng.seed
		var layout := run._layout("fight")
		game.load_room(layout)
		game.lisha.reset()
		for item: Dictionary in layout["traps"]:
			game.add_zone(item["at"], TerrainMaker.trap(item))
		var index := rng.randi_range(1, (rooms if rooms > 0 else 12) - 1)
		var plan := EncounterBuilder.build(region, index, 1.35 if n % 4 == 0 else 1.0, 1 if n % 4 == 0 else 0, rng)
		if n % 10 == 9:
			plan = EncounterBuilder.mid(region, rng)
		game.waves.begin(plan, 0.2, int(rng.seed))
		game.phase = Game.Phase.FIGHT
		var still := {}
		var roamed := {}
		var ticks := 0
		while game.phase == Game.Phase.FIGHT and ticks < 60 * 180:
			ticks += 1
			var turn := ticks * 0.01 + n
			game.lisha.position = Shapes.clamp_room(Vector3(sin(turn) * Arena.half.x * 0.6, 0, cos(turn) * Arena.half.y * 0.6), 0.4)
			game.lisha.invuln = 1.0
			game.camera_rig.reset(game.lisha.position)
			_step()
			if ticks % 15 == 0 and not game.enemies.is_empty():
				var target := game.enemies[rng.randi_range(0, game.enemies.size() - 1)]
				if target.targetable:
					_hit(target, 30.0 if ticks < 60 * 60 else 1.0e6)
			for enemy: Enemy in game.enemies:
				if enemy is Pod:
					continue
				kinds[enemy.kind if enemy.kind != "" else (enemy.get_script() as Script).get_global_name()] = true
				_check_inside(enemy, "편성 %d" % n)
				# 4초 동안 한 번도 자리를 떠나지 않았는데 멀리서 다가가야 하면 끼인 것
				var who := enemy.get_instance_id()
				if still.has(who):
					roamed[who] = maxf(roamed.get(who, 0.0), Shapes.flat_distance(still[who], enemy.position))
				if ticks % 240 == 0:
					var foe := enemy as Foe
					var keep: float = foe.data.get("keep", 1.5) if foe != null else 7.5
					if enemy.speed > 0.0 and enemy.attack == Enemy.Attack.NONE and enemy.stun <= 0.0 and Shapes.flat_distance(enemy.position, game.lisha.position) > keep + 2.0:
						var id := enemy.get_instance_id()
						if still.has(id) and roamed.get(id, 0.0) < 0.3:
							var title: String = enemy.kind if enemy.kind != "" else (enemy.get_script() as Script).get_global_name()
							stuck[title] = stuck.get(title, 0) + 1
						still[id] = enemy.position
						roamed[id] = 0.0
		if game.phase == Game.Phase.FIGHT:
			unfinished += 1
	_check(unfinished == 0, "지역 %d: 끝나지 않은 전투 %d" % [region + 1, unfinished])
	_check(stuck.is_empty(), "지역 %d: 끼인 적 %s" % [region + 1, str(stuck)])
	print("  지역 %d: 편성 %d번, 나온 종류 %s" % [region + 1, to - from, str(kinds.keys())])
