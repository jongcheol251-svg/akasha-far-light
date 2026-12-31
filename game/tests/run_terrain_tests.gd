extends "res://tests/run_foe_tests.gd"
## 지형 시험. 실행: ... --headless --fixed-fps 60 --path game --script res://tests/run_terrain_tests.gd [-- pillars,water,lava,gap,shift,rooms]


func _go() -> void:
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_IGNORE
	root.content_scale_size = Vector2i(1280, 720)
	await process_frame
	var args := ",".join(OS.get_cmdline_user_args()).split(",", false)
	if args.is_empty():
		args = ["pillars", "water", "lava", "gap", "shift", "devices", "perils", "affixes", "rooms"]
	for item in args:
		section = item
		await call("_t_" + item)
		print("[%s] 끝" % section)
	await _drop()
	print("검사 %d개, 실패 %d개" % [checks, failures])
	OS.delay_msec(200)
	await process_frame
	quit(1 if failures > 0 else 0)


func _field(layout: Dictionary) -> void:
	await _lab()
	var full := {"half": Vector2(14, 10)}
	full.merge(layout, true)
	game.load_room(full)
	game.lisha.reset()
	game.phase = Game.Phase.FIGHT
	game.host = null
	game.waves.reset()


## 전투 판정이 끝나지 않게 지형과 고리만 진행한다
func _run_world(ticks: int, dash_dir: Vector3 = Vector3.ZERO) -> void:
	for i in ticks:
		game.lisha.tick(DELTA)
		for enemy: Enemy in game.enemies.duplicate():
			enemy.tick(DELTA)
		for ring: ShockRing in game.rings.duplicate():
			ring.tick(DELTA)
			if ring.done:
				game.rings.erase(ring)
				ring.queue_free()
		game.terrain.tick(DELTA)
		Status.tick(game.lisha, DELTA, game)
		game._prune()


func _dummy(at: Vector3, hp: float = 100.0, kind: String = "robot") -> Enemy:
	var enemy := game.spawn_enemy(kind, at)
	enemy.max_hp = hp
	enemy.hp = hp
	enemy.cooldown = 1.0e6
	enemy.speed = 0.0
	return enemy


func _t_pillars() -> void:
	var wall := {"pillars": [Vector3(0, 1.0, -3)]}
	await _field(wall)
	game.lisha.position = Vector3(0, 0, 0)
	game.add_ring(Vector3(0, 0, -6))
	_run_world(180)
	_check(game.lisha.hp == game.lisha.max_hp(), "기둥 뒤에서는 충격파를 맞지 않음")
	await _field(wall)
	game.lisha.position = Vector3(3, 0, -3)
	game.add_ring(Vector3(0, 0, -6))
	_run_world(180)
	_check(game.lisha.hp < game.lisha.max_hp(), "기둥 옆에서는 맞음")
	await _field(wall)
	game.lisha.position = Vector3(0, 0, -4.6)
	game.add_ring(Vector3(0, 0, -6.5))
	_run_world(180)
	_check(game.lisha.hp < game.lisha.max_hp(), "기둥 앞에서는 맞음")
	# 세 번 막으면 무너지며 주위 적이 다친다
	await _field(wall)
	game.lisha.position = Vector3(0, 0, 0)
	var near := _dummy(Vector3(2.2, 0, -3))
	var far := _dummy(Vector3(8, 0, -3))
	for i in 3:
		_check(Arena.pillars.size() == 1, "무너지기 전 %d" % i)
		game.add_ring(Vector3(0, 0, -6))
		_run_world(150)
	_check(Arena.pillars.is_empty(), "세 번 막으면 무너짐")
	_check(near.hp < 100.0 and far.hp == 100.0, "무너질 때 가까운 적만 다침")
	game.add_ring(Vector3(0, 0, -6))
	_run_world(180)
	_check(game.lisha.hp < game.lisha.max_hp(), "무너진 뒤에는 막아 주지 않음")
	# 광선
	_check(is_equal_approx(Arena.ray_length(Vector3.ZERO, Vector3.RIGHT, 9.0), 9.0), "기둥이 없으면 광선 길이 그대로")
	Arena.use({"pillars": [Vector3(4, 1, 0)]})
	_check(is_equal_approx(Arena.ray_length(Vector3.ZERO, Vector3.RIGHT, 9.0), 3.0), "광선은 기둥 앞에서 끊김")
	_check(is_equal_approx(Arena.ray_length(Vector3.ZERO, Vector3.LEFT, 9.0), 9.0), "반대쪽 광선은 그대로")
	# 돌진하는 적
	for kind: String in Foes.ALL:
		var list: Array = Foes.ALL[kind].get("attacks", [])
		for index in list.size():
			if list[index]["type"] != "charge" or Foes.ALL[kind].has("script"):
				continue
			await _field({"pillars": [Vector3(0, 1.0, 0)]})
			var foe := _ready_attack(kind, index, false)
			foe.position = Vector3(0, 0, -3.0 - foe.radius)
			game.lisha.position = Vector3(0, 0, 3)
			game.lisha.invuln = 100.0
			var stunned := false
			for i in 180:
				_run_world(1)
				stunned = stunned or foe.stun > 0.5
			_check(stunned, "%s: 기둥에 돌진하면 기절" % kind)


func _t_water() -> void:
	await _field({"patches": [{"type": "water", "at": Vector3(5, 0, 0), "radius": 2.0}]})
	var wet := _dummy(Vector3(5, 0, 0))
	var dry := _dummy(Vector3(-5, 0, 0))
	game.lisha.position = Vector3(5, 0, 1.2)
	_run_world(2)
	_check(wet.statuses.has("wet") and not dry.statuses.has("wet") and game.lisha.statuses.has("wet"), "물에 들어가면 젖음")
	_check(Status.factor(game.lisha, "speed") < 1.0, "젖으면 느려짐")
	var bolt: Array[String] = ["effect", "lightning"]
	for enemy: Enemy in [wet, dry]:
		game.combat.apply(enemy, 10.0, "effect", Vector3.ZERO, null, bolt)
		Status.add(game, enemy, "chill", 1.0)
	_check(is_equal_approx(100.0 - wet.hp, 13.0) and is_equal_approx(100.0 - dry.hp, 10.0), "젖은 적은 번개 피해 +30%")
	_check(wet.statuses["chill"]["stacks"] == 2 and dry.statuses["chill"]["stacks"] == 1, "젖은 적은 서리가 더 쌓임")
	game.lisha.position = Vector3(0, 0, 0)
	_run_world(130)
	_check(not game.lisha.statuses.has("wet"), "나오면 마름")


func _t_lava() -> void:
	var pool := {"patches": [{"type": "lava", "at": Vector3(5, 0, 0), "radius": 1.5}]}
	await _field(pool)
	game.lisha.position = Vector3(5, 0, 0)
	_run_world(24)
	var burnt: float = game.lisha.max_hp() - game.lisha.hp
	_check(is_equal_approx(burnt, 5.0), "쇳물은 0.4초마다 5: %s" % burnt)
	game.lisha.hp = game.lisha.max_hp()
	Status.soak(game.lisha)
	_run_world(24)
	_check(is_equal_approx(game.lisha.max_hp() - game.lisha.hp, 2.5), "젖으면 절반")
	game.phase = Game.Phase.READY
	game.lisha.hp = game.lisha.max_hp()
	_run_world(60)
	_check(game.lisha.hp == game.lisha.max_hp(), "전투가 아니면 식어 있음")
	# 모험가에게는 너그럽다
	await _field(pool)
	game.lisha.position = Vector3(5, 0, 0)
	_run_world(int(Terrain.STAND * 60.0) - 2)
	_check(game.lisha.hp == game.lisha.max_hp(), "막 밟았을 때는 발이 뜨겁기만 하고 다치지 않음")
	game.lisha.position = Vector3(1, 0, 0)
	_run_world(60)
	_check(game.lisha.hp == game.lisha.max_hp(), "벗어나면 식음")
	game.lisha.position = Vector3(5.0 + 1.5 - Terrain.TOE + 0.12, 0, 0)
	_run_world(90)
	_check(game.lisha.hp == game.lisha.max_hp(), "가장자리에 발만 걸치면 다치지 않음")
	# 적: 돌아가고, 밀어 넣으면 다치고, 스스로 나온다
	await _field(pool)
	var walker := game.spawn_enemy("robot", Vector3(9.5, 0, 0))
	walker.cooldown = 1.0e6
	game.lisha.position = Vector3(0, 0, 0)
	game.lisha.invuln = 100.0
	_run_world(420)
	_check(walker.hp == walker.max_hp and Shapes.flat_distance(walker.position, game.lisha.position) < 3.0, "적은 쇳물을 돌아서 옴: %s" % walker.position)
	await _field(pool)
	var shoved := _dummy(Vector3(5, 0, 0))
	shoved.position = Vector3(5, 0, 0.3)
	shoved.speed = 3.0
	_run_world(90)
	_check(shoved.hp < 100.0, "밀려 들어간 적은 다침")
	_check(not game.terrain.inside(game.terrain.patches[0], shoved.position), "스스로 나옴")


func _t_gap() -> void:
	var hole := {"patches": [{"type": "gap", "at": Vector3(5, 0, 0), "size": Vector2(1.5, 1.0), "axis": Vector3.RIGHT, "travel": 0.0, "period": 7.0, "offset": 0.0}]}
	await _field(hole)
	game.lisha.position = Vector3(2, 0, 0)
	_run_world(2)
	game.lisha.position = Vector3(3.7, 0, 0)
	_run_world(40)
	_check(game.lisha.hp == game.lisha.max_hp(), "가장자리에 발만 걸치면 떨어지지 않음")
	game.lisha.position = Vector3(5, 0, 0)
	_run_world(12)
	_check(game.lisha.hp == game.lisha.max_hp(), "빠져나올 틈이 있음")
	_run_world(10)
	_check(is_equal_approx(game.lisha.max_hp() - game.lisha.hp, 12.0), "떨어지면 피해 12")
	_check(Shapes.flat_distance(game.lisha.position, Vector3(2, 0, 0)) < 0.5, "안전했던 자리로 돌아옴")
	_run_world(60)
	_check(is_equal_approx(game.lisha.max_hp() - game.lisha.hp, 12.0), "되풀이해 떨어지지 않음")
	# 틈 쪽을 계속 누르고 있어도 돌아온 뒤 잠깐은 다시 떨어지지도, 맞지도 않는다
	await _field(hole)
	game.lisha.position = Vector3(2.6, 0, 0)
	game.input.held[&"move_right"] = true
	var falls := 0
	var hp := game.lisha.hp
	for i in 240:
		_run_world(1)
		if game.lisha.hp < hp:
			falls += 1
			hp = game.lisha.hp
			game.combat.apply(game.lisha, 9.0, "hurt", Vector3.ZERO, null, ["melee"] as Array[String])
			_check(game.lisha.hp == hp, "떨어진 직후에는 맞지 않음")
	game.input.release_all()
	_check(falls in [1, 2], "4초 동안 누르고 있어도 되풀이해 떨어지지 않음: %d" % falls)
	# 대쉬로 건너뜀
	await _field(hole)
	game.lisha.position = Vector3(3.3, 0, 0)
	game.input.held[&"move_right"] = true
	game.input.pressed[&"dash"] = true
	_run_world(1)
	game.input.end_tick()
	_run_world(14)
	game.input.release_all()
	_check(game.lisha.hp == game.lisha.max_hp() and game.lisha.position.x > 6.0, "대쉬로 건너뜀: %s" % game.lisha.position)
	# 적
	await _field(hole)
	var foe := _dummy(Vector3(2.9, 0, 0))
	foe.push(Vector3.RIGHT, 1.5)
	_run_world(30)
	_check(is_equal_approx(foe.hp, 40.0) and foe.stun > 0.0, "밀쳐진 적은 떨어져 60%% 피해: %s" % foe.hp)
	_check(not game.terrain.inside(game.terrain.patches[0], foe.position), "틈 밖으로 돌아옴: %s" % foe.position)
	await _field(hole)
	var elite := _dummy(Vector3(2.9, 0, 0))
	elite.make_elite()
	elite.push(Vector3.RIGHT, 1.5)
	_run_world(30)
	_check(elite.hp == 100.0, "방어구가 있는 정예는 떨어지지 않음")
	# 움직이는 틈이 서 있는 적을 떨어뜨리지 않고 밀고 간다
	hole["patches"][0]["travel"] = 4.0
	await _field(hole)
	var stander := _dummy(Vector3(8, 0, 0))
	_run_world(420)
	_check(stander.hp == 100.0, "틈이 다가와도 적은 비켜섬")


## 자리를 옮기는 웅덩이와 떠도는 화염구
func _t_shift() -> void:
	var pool: Array = []
	var parts := TerrainMaker.pool_parts(Vector3(-8, 0, -4), 1.2, 0.0)
	for i in 2:
		pool.append({"type": "lava", "at": parts[i], "radius": 1.2 * (1.0 if i == 0 else 0.75), "pool": 0, "size": 1.2, "shift": 8.0})
	for new_seed in 12:
		await _field({"patches": pool, "terrain_seed": new_seed, "pillars": [Vector3(4, 1, 0)]})
		game.lisha.position = Vector3(12, 0, 8)
		game.lisha.invuln = 1000.0
		var old: Vector3 = game.terrain.patches[0]["at"]
		_run_world(60 * 6)
		_check(game.terrain._pools[0]["marks"].is_empty() and game.terrain.patches[0]["at"] == old, "옮기기 전")
		_run_world(60)
		_check(game.terrain._pools[0]["marks"].size() == 2 and game.terrain.patches[0]["at"] == old, "새 자리를 먼저 보여 줌")
		var next: Array = game.terrain._pools[0]["next"].duplicate()
		_run_world(70)
		_check(game.terrain.patches[0]["at"] == next[0] and game.terrain.patches[1]["at"] == next[1] and next[0] != old, "보여 준 자리로 옮김")
		_check(not game.terrain.inside(game.terrain.patches[0], Vector3(4, 0, 0), 1.0), "기둥을 피함")
	await _field({"terrain_seed": 3, "pillars": [Vector3(4, 1, 0)]})
	game.lisha.position = Vector3(12, 0, 8)
	game.lisha.invuln = 1000.0
	var zone := game.add_zone(Vector3(-5, 0, 0), TerrainMaker.trap({"type": "vents", "at": Vector3.ZERO, "delay": 1.0, "roam": true}))
	var places := {}
	var steady := true
	var last := zone.position
	for i in 60 * 13:
		zone.tick(DELTA)
		places[zone.position] = true
		if zone.delay > Balance.EPS and zone.delay < 2.6:
			steady = steady and zone.position == last
		last = zone.position
	_check(steady, "터지기 2.6초 전부터는 자리를 바꾸지 않음")
	_check(places.size() == 5, "터질 때마다 자리를 옮김: %d" % places.size())
	_check(places.keys().all(func(p: Vector3) -> bool: return Shapes.flat_distance(p, Vector3(4, 0, 0)) > 2.2), "함정도 기둥을 피함")


func _t_devices() -> void:
	# 밀물: 알리고, 들어오고, 적시고, 나가고, 다음에는 다른 쪽
	await _field({"gimmicks": [{"type": "flood", "side": Vector3.RIGHT, "reach": 8.0, "first": 1.0}], "terrain_seed": 4})
	var flood := game.terrain.gimmicks[0]
	game.lisha.position = Vector3(11, 0, 0)
	var foe := _dummy(Vector3(11, 0, 4))
	var dry := _dummy(Vector3(-8, 0, 4))
	_run_world(60 * 2)
	_check(not game.lisha.statuses.has("wet") and flood.call("level") == 0.0, "밀물: 알리는 동안은 마름")
	_run_world(60 * 2)
	_check(game.lisha.statuses.has("wet") and foe.statuses.has("wet") and not dry.statuses.has("wet"), "밀물: 잠긴 쪽만 젖음")
	_check(game.lisha.position.x < 11.0 and game.lisha.hp == game.lisha.max_hp(), "밀물: 안쪽으로 떠밀릴 뿐 다치지 않음 (%.1f)" % game.lisha.position.x)
	_run_world(60 * 9)
	_check(flood.call("level") == 0.0, "밀물: 물이 빠짐")
	_run_world(60 * 6)
	_check(flood.get("side") != Vector3.RIGHT, "밀물: 다음에는 다른 쪽에서")
	# 운반대
	await _field({"gimmicks": [{"type": "belt", "at": Vector3(0, 0, 0), "size": Vector2(5, 1.2), "dir": Vector3.RIGHT, "flip": 2.0}]})
	game.lisha.position = Vector3(-3, 0, 0)
	foe = _dummy(Vector3(-3, 0, 6))
	_run_world(60)
	_check(absf(game.lisha.position.x + 0.4) < 0.3, "운반대가 1초에 2.6m 나름 (%.2f)" % game.lisha.position.x)
	_check(is_equal_approx(foe.position.x, -3.0), "운반대 밖은 그대로")
	_run_world(120)
	_check(game.lisha.position.x < 0.5, "운반대가 거꾸로 움직임")
	# 중력 우물
	await _field({"gimmicks": [{"type": "well", "at": Vector3(0, 0, 0), "first": 0.0}], "terrain_seed": 4})
	game.lisha.position = Vector3(4, 0, 0)
	foe = _dummy(Vector3(-3.5, 0, 0), 100.0)
	foe.speed = 0.01
	_run_world(100)
	_check(game.lisha.position.x < 2.6 and foe.position.x > -2.4, "우물이 모험가와 적을 끌어당김 (%.1f, %.1f)" % [game.lisha.position.x, foe.position.x])
	for i in 120:
		_run_world(1)
		for zone: Zone in game.zones.duplicate():
			zone.tick(DELTA)
			if zone.done:
				game.zones.erase(zone)
				zone.queue_free()
	_check(foe.hp < 100.0 or foe.dead, "우물이 터지면 적도 다침")
	_check(game.terrain.gimmicks[0].position != Vector3.ZERO, "우물은 터진 뒤 자리를 옮김")
	# 비명꽃: 적이 다가가도 비명을 지르고, 멀리 있으면 조용하다
	await _field({"gimmicks": [{"type": "bloom", "at": Vector3(0, 0, 0), "first": 0.0}], "terrain_seed": 4})
	game.lisha.position = Vector3(9, 0, 6)
	foe = _dummy(Vector3(4.5, 0, 0), 100.0)
	_run_world(240)
	_check(game.zones.is_empty() and foe.hp == 100.0, "비명꽃: 아무도 없으면 조용함")
	foe.position = Vector3(1.0, 0, 0)
	_run_world(2)
	_check(game.zones.size() == 1, "비명꽃: 적이 다가가면 움츠림")
	_ripen(90)
	_check(foe.hp < 100.0 and foe.stun > 0.5 and game.lisha.hp == game.lisha.max_hp(), "비명꽃: 둘레의 적만 다치고 기절함")
	_run_world(120)
	_check(game.zones.is_empty(), "비명꽃: 지른 뒤에는 한동안 오므림")
	# 뿌리: 금이 간 줄에 선 적과 모험가가 다치고, 다음에는 다른 줄에서 솟는다
	await _field({"gimmicks": [{"type": "root", "at": Vector3(0, 0, 0), "first": 0.5}], "terrain_seed": 4})
	game.lisha.position = Vector3(0.3, 0, 0)
	foe = _dummy(Vector3(-0.4, 0, 0), 100.0)
	_run_world(40)
	_check(game.zones.size() >= 4, "뿌리: 줄지어 예고함 (%d)" % game.zones.size())
	var line := game.zones.map(func(z: Zone) -> Vector3: return z.position)
	_ripen(170)
	_check(foe.hp < 100.0 and game.lisha.hp < game.lisha.max_hp(), "뿌리: 적과 모험가가 함께 다침")
	_run_world(330)
	_check(not game.zones.is_empty() and game.zones[0].position != line[0], "뿌리: 다음에는 다른 줄")
	await _field({})
	game.terrain.add_gimmick({"type": "well", "at": Vector3(8, 0, 0), "first": 0.0, "once": true})
	_run_world(60 * 4)
	_check(game.terrain.gimmicks.is_empty(), "적이 던진 별은 한 번만")


## 익사, 거대 기체, 폭격, 뒤쫓는 가시, 용암
func _t_perils() -> void:
	await _field({"patches": [{"type": "water", "at": Vector3(0, 0, 0), "radius": 3.0}]})
	game.lisha.position = Vector3.ZERO
	var foe := _dummy(Vector3(1.5, 0, 0), 500.0)
	_run_world(60 * 2)
	var slow: float = Status.factor(game.lisha, "speed")
	_run_world(60 * 3)
	_check(game.lisha.statuses["sunk"]["stacks"] in [3, 4] and Status.factor(game.lisha, "speed") < slow and game.lisha.hp == game.lisha.max_hp(), "물에 빠짐: 쌓일수록 느려지고 아직 다치지 않음")
	_run_world(60 * 5)
	_check(game.lisha.statuses["sunk"]["stacks"] == 5 and game.lisha.hp < game.lisha.max_hp() and foe.hp < 500.0, "익사: 모험가도 적도 계속 다침 (%.0f)" % game.lisha.hp)
	_check(Status.summary(game.lisha).contains("익사"), "익사라고 적힘")
	game.lisha.position = Vector3(8, 0, 0)
	var left := game.lisha.hp
	_run_world(90)
	_check(game.lisha.hp == left and not game.lisha.statuses.has("sunk"), "익사: 물에서 나오면 바로 그침")
	await _field({"patches": [{"type": "water", "at": Vector3(0, 0, 0), "radius": 3.0}]})
	game.lisha.position = Vector3(9, 0, 0)
	var crab := game.spawn_enemy("crab", Vector3.ZERO) as Foe
	crab.speed = 0.0
	_run_world(60 * 6)
	_check(crab.hp == crab.max_hp and not crab.statuses.has("sunk"), "물에 사는 적은 익사하지 않음")
	for item: Array in [["giant", 1], ["bombing", 6], ["wrath", 5], ["eruption", 2]]:
		await _field({"gimmicks": [{"type": item[0], "first": 0.2}], "terrain_seed": 4})
		game.lisha.position = Vector3(0, 0, 1)
		foe = _dummy(Vector3(0.5, 0, 1), 1000.0)
		var seen := {}
		var hurt := 0
		for i in 60 * 7:
			game.lisha.hp = game.lisha.max_hp()
			game.lisha.invuln = 0.0
			_ripen(1)
			for zone: Zone in game.zones:
				seen[zone.get_instance_id()] = true
			if game.lisha.hp < game.lisha.max_hp():
				hurt += 1
		_check(seen.size() >= item[1] and hurt > 0 and foe.hp < 1000.0, "%s: 예고하고 사람과 적을 때림 (%d곳, %d번)" % [item[0], seen.size(), hurt])
		if item[0] == "eruption":
			_check(foe.statuses.has("mire") or hurt >= 3, "용암: 고여 있는 동안 계속 다침")
	# 뒤쫓는 가시는 계속 걸으면 거의 맞지 않는다
	await _field({"gimmicks": [{"type": "wrath", "first": 0.2}], "terrain_seed": 4})
	var struck := 0
	for i in 60 * 7:
		game.lisha.position = Vector3(sin(i / 60.0 * 1.1) * 5.0, 0, cos(i / 60.0 * 1.1) * 5.0)
		game.lisha.hp = game.lisha.max_hp()
		_ripen(1)
		if game.lisha.hp < game.lisha.max_hp():
			struck += 1
	_check(struck <= 1, "가시: 계속 움직이면 비켜 감 (%d)" % struck)
	# 외우주는 다른 지역의 장치를 그곳의 빛깔로 섞는다
	var kinds := {}
	for i in 80:
		var out := {"half": Vector2(16, 12), "cut": 0.0, "start": Vector3.ZERO, "pillars": [], "patches": [], "traps": []}
		var dice := RandomNumberGenerator.new()
		dice.seed = i
		TerrainMaker.fill(out, {"pillars": [0, 0], "sets": [["echo", "echo"]]}, false, dice)
		var here := {}
		for spec: Dictionary in out.get("gimmicks", []):
			here[spec["type"]] = true
			kinds[spec["type"]] = spec.has("tone")
		_check(here.size() >= 1, "외우주: 장치가 놓임") if here.is_empty() else null
	_check(kinds.size() == 8 and kinds.values().all(func(v: bool) -> bool: return v), "외우주: 여덟 가지가 모두 그곳의 빛깔로 나옴 (%d)" % kinds.size())


## 지형과 장판을 함께 진행한다
func _ripen(ticks: int) -> void:
	for i in ticks:
		_run_world(1)
		for zone: Zone in game.zones.duplicate():
			zone.tick(DELTA)
			if zone.done:
				game.zones.erase(zone)
				zone.queue_free()


func _t_affixes() -> void:
	for region in Regions.ALL.size():
		var got := {}
		for i in 80:
			got[Affixes.roll(region, game.fight_rng)] = true
		_check(got.size() >= 2 and got.keys().all(func(id: String) -> bool: return region + 1 in Affixes.ALL[id]["regions"]), "지역 %d의 정예 특성: %s" % [region + 1, str(got.keys())])
	for id: String in Affixes.ALL:
		await _field({})
		game.lisha.position = Vector3(5, 0, 0)
		var foe := game.spawn_enemy("sniper", Vector3(0, 0, 0))
		foe.cooldown = 1.0e6
		var speed := foe.speed
		foe.affix = Affix.new(foe, id)
		_check(Affixes.ALL[id]["name"] != "" and Affixes.ALL[id]["say"] != "", id + ": 이름과 설명")
		match id:
			"swift":
				_check(foe.speed > speed and foe.pace > 1.0, "쾌속: 빨라짐")
			"mend":
				foe.hp = 20.0
				foe.affix.tick(DELTA)
				for i in 60 * 5:
					foe.affix.tick(DELTA)
				_check(foe.hp > 22.0 and foe.hp < 40.0, "재생: 맞지 않으면 회복 (%.0f)" % foe.hp)
			"spray":
				foe.attack = Enemy.Attack.ACTIVE
				foe.affix.tick(DELTA)
				_check(game.zones.size() == 5, "물보라: 물줄기 다섯")
			"ember":
				for i in 90:
					foe.position.x -= 0.05
					foe.affix.tick(DELTA)
				_check(game.zones.size() >= 2, "불씨: 지나간 자리가 탐")
			"lure":
				for i in 60:
					foe.affix.tick(DELTA)
				_check(game.lisha.position.x < 4.0, "인력: 끌려감")
			"flicker":
				foe.hp -= 5.0
				foe.affix.tick(DELTA)
				_check(foe.position.length() > 2.0, "점멸: 맞으면 옮겨 감")
			"blast", "split":
				foe.dead = true
				game._prune()
				_check(game.zones.size() == 1 if id == "blast" else game.enemies.size() == 2, id + ": 쓰러진 뒤")


func _t_rooms() -> void:
	var folder := "user://terrain_%d.json" % OS.get_process_id()
	var save := Save.new(folder)
	save.wipe()
	var run := RunDirector.new(Loadout.new_run(save, 3), save, null)
	await _new_game()
	run.game = game
	var seen := {}
	var spread := {}
	for region in Regions.ALL.size():
		spread[region] = []
		run.state.region = region
		for kind: String in ["fight", "mid", "boss", "shop"]:
			for n in 60:
				game.fight_rng.seed = region * 1000 + n
				var layout := run._layout(kind)
				_check(region == 0 or layout["traps"].all(func(t: Dictionary) -> bool: return t["type"] != "vents"), "불기둥은 스타폴에만")
				Arena.use(layout)
				var start: Vector3 = layout["start"]
				game._build_room(layout)
				for patch: Dictionary in layout["patches"]:
					seen[patch["type"]] = true
					if patch["type"] in ["lava", "gap"]:
						_check(not game.terrain.inside(patch, start, 0.8), "시작 자리가 안전함 %d %s %d" % [region, kind, n])
				for item: Dictionary in layout.get("gimmicks", []):
					seen[item["type"]] = true
				for trap: Dictionary in layout["traps"]:
					seen[trap["type"]] = true
					_check(Shapes.flat_distance(trap["at"], start) > 2.0, "시작 자리에 함정 없음")
				for pillar in Arena.pillars:
					var at := Vector3(pillar.x, 0, pillar.z)
					_check(Shapes.flat_distance(at, Arena.floor.center if Arena.floor != null else Vector3.ZERO) > pillar.y + 1.2 and Shapes.flat_distance(at, start) > pillar.y + 1.5 and absf(at.x) + pillar.y < Arena.half.x - 1.5, "보상과 시작 자리를 막지 않는 기둥")
					_check(layout["patches"].all(func(p: Dictionary) -> bool: return not game.terrain.inside(p, at, pillar.y)), "기둥과 겹치지 않는 지형")
				spread[region].append(layout["pillars"].size() * 100 + layout["patches"].size() * 10 + layout["traps"].size() + layout.get("gimmicks", []).size() * 1000)
				_check((kind != "boss" or Arena.pillars.size() == 2) and (kind != "shop" or layout["patches"].is_empty() and Arena.pillars.is_empty()), "%s의 기둥과 지형" % kind)
	for region in Regions.ALL.size():
		var kinds := {}
		for one: int in spread[region]:
			kinds[one] = true
		_check(kinds.size() >= 6, "지역 %d의 방 구성이 다양함: %d가지" % [region, kinds.size()])
	_check(seen.size() == 15, "지형 종류가 모두 나옴: %s" % str(seen.keys()))
	for tail: String in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(folder + tail):
			DirAccess.remove_absolute(folder + tail)
