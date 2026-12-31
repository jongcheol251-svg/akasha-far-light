extends SceneTree
## 직사각형이 아닌 방(RoomFloor와 Rooms)의 시험. 실패가 있으면 종료 코드 1.
## 실행: Godot_v4.8-stable_win64_console.exe --headless --fixed-fps 60 --path game --script res://tests/run_room_tests.gd

const DELTA := 1.0 / 60.0

var checks: int = 0
var failures: int = 0
var game: Game


func _initialize() -> void:
	_go()


func _check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("실패 " + what)


func _go() -> void:
	await process_frame
	game = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	# 지역 이름을 주면 그 지역만, 번호를 붙이면 그 모양만: -- ohsone outer:0,3
	var only := OS.get_cmdline_user_args()
	# extra는 물 위로 나는 것과 물길의 시험
	for item: String in Rooms.ALL if only.is_empty() else only:
		if item == "extra":
			continue
		var region := item.get_slice(":", 0)
		# 보스방은 일반 방의 번호 뒤에 이어진다(starfall은 6~8, 나머지는 6)
		var shapes: Array = Rooms.ALL[region] + Rooms.BOSSES[region]
		for number in shapes.size():
			if item.contains(":") and not str(number) in item.get_slice(":", 1).split(","):
				continue
			var shape: Dictionary = shapes[number]
			for mirror: bool in [false, true]:
				var floor := RoomFloor.make(shape, mirror)
				var title := "%s%s" % [shape["name"], " 뒤집음" if mirror else ""]
				_shape(floor, title)
				_routes(floor, title)
				_bodies(floor, title)
			if shape.has("rifts"):
				_rifts(shape)
			if shape.has("drifts"):
				_drifts(shape)
	if only.is_empty() or only.has("ohsone") or only.has("extra"):
		_flight()
		_channels()
	game.sfx.stop_all()
	game.queue_free()
	Arena.reset()
	print("검사 %d개, 실패 %d개" % [checks, failures])
	OS.delay_msec(200)
	await process_frame
	quit(1 if failures > 0 else 0)


func _shape(floor: RoomFloor, title: String) -> void:
	_check(floor.area >= 648.0 and floor.area <= 1080.0, "%s: 넓이 %.0f (예전 보통 방 432의 1.5~2.5배)" % [title, floor.area])
	var low := Vector2(INF, INF)
	for p in floor.outer:
		low = low.min(p)
	_check((low + floor.half).length() < 0.01, title + ": 가운데가 (0, 0)")
	# 덩치 큰 적(반지름 1.5)과 강습 포드(벽에서 2)도 어디서나 이어진 길이 있다
	for inset: float in [0.4, 1.0, 1.5, 2.0]:
		_check(floor._inset(inset)[0].size() == 1, "%s: 반지름 %.1f에 끊기지 않음" % [title, inset])
		# 갈라진 틈이 있어도 걸어서 어디든 간다(강습 포드는 걷지 않는다)
		if inset < 2.0 and not floor.rifts.is_empty():
			var spots := floor.grid().filter(func(p: Vector3) -> bool: return floor.contains(p, inset))
			var cut_off := spots.filter(func(p: Vector3) -> bool:
				var goal: Vector3 = floor.route(p, floor.start, inset)["goal"]
				return not floor._open(RoomFloor._flat(p), RoomFloor._flat(goal), inset))
			_check(cut_off.is_empty(), "%s: 반지름 %.1f이 걸어서 못 가는 곳 %d/%d" % [title, inset, cut_off.size(), spots.size()])
	_check(floor.contains(floor.start, 2.0) and floor.contains(floor.center, 1.5), title + ": 시작과 보상 자리")
	_check(Shapes.flat_distance(floor.start, floor.center) > 4.0, title + ": 시작과 보상이 떨어짐")
	_check(floor.doors.size() == 3, title + ": 문 자리 3개")
	for i in 3:
		var door := floor.doors[i]
		var inward := floor.inward(door)
		_check(RoomFloor._nearest(door, [floor.outer]).distance_to(door) < 0.01, "%s: 문 %d이 테두리 위" % [title, i])
		_check(floor.contains(RoomFloor._up(door + inward * 1.5), 1.0), "%s: 문 %d 앞이 비어 있음" % [title, i])
		_check(absf(inward.x) < 0.01 or absf(inward.y) < 0.01, "%s: 문 %d이 곧은 벽에 있음" % [title, i])
		if i > 0:
			_check(door.x > floor.doors[i - 1].x and door.distance_to(floor.doors[i - 1]) >= 7.0, "%s: 문이 왼쪽부터 차례로 떨어져 있음" % title)
	# 그린 바닥의 넓이가 실제와 같다
	var sum := 0.0
	var verts: PackedVector3Array = floor.mesh().surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	for i in range(0, verts.size(), 3):
		sum += (verts[i + 1] - verts[i]).cross(verts[i + 2] - verts[i]).length() * 0.5
	_check(absf(sum - floor.area) < 0.5, "%s: 그린 넓이 %.1f = %.1f" % [title, sum, floor.area])


## 어느 두 점 사이도 모퉁이를 따라 끝까지 갈 수 있고, 지름길보다 짧다고 하지 않는다
func _routes(floor: RoomFloor, title: String) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var points := floor.grid()
	var lost := 0
	var worst := 0.0
	for n in 200:
		var from := points[rng.randi_range(0, points.size() - 1)]
		var to := points[rng.randi_range(0, points.size() - 1)]
		var length: float = floor.route(from, to, 0.6)["length"]
		var at := from
		var walked := 0.0
		for i in 900:
			if Shapes.flat_distance(at, to) < 0.15:
				break
			var next := floor.clamp_point(at + Shapes.flat_dir(at, floor.route(at, to, 0.6)["goal"], Vector3.BACK) * 0.1, 0.6, true)
			walked += Shapes.flat_distance(at, next)
			at = next
		lost += 0 if Shapes.flat_distance(at, to) < 0.15 else 1
		worst = maxf(worst, walked - length)
	_check(lost == 0, "%s: 길을 잃은 경우 %d" % [title, lost])
	_check(worst < 1.0, "%s: 잰 거리와 걸은 거리의 차이 %.2f" % [title, worst])


## 리샤, 적, 등장 자리, 물건 자리
func _bodies(floor: RoomFloor, title: String) -> void:
	game.load_room({"floor": floor, "half": floor.half, "start": floor.start})
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	for n in 300:
		var far := Vector3(rng.randf_range(-40, 40), 0, rng.randf_range(-40, 40))
		var kept := Shapes.clamp_room(far, 0.6)
		_check(floor.contains(kept, 0.57, true), "%s: 바닥 안으로 되돌림 %s → %s" % [title, far, kept])
		_check(Shapes.flat_distance(kept, Shapes.clamp_room(kept, 0.6)) < 0.001, title + ": 되돌린 자리는 그대로")
	for at in floor.grid():
		var spots := floor.spawn_points(at, Balance.SPAWN_MIN_DISTANCE, RunRules.SPAWN_REACH, rng)
		_check(spots.size() >= 6, "%s: 등장 자리 %d개" % [title, spots.size()])
		_check(spots.all(func(p: Vector3) -> bool: return Shapes.flat_distance(p, at) >= Balance.SPAWN_MIN_DISTANCE), title + ": 너무 가까이 나오지 않음")
	var taken: Array[Vector3] = [floor.center]
	for door in floor.doors:
		taken.append(RoomFloor._up(door))
	for at in floor.nooks(5, taken):
		_check(taken.all(func(p: Vector3) -> bool: return Shapes.flat_distance(p, at) > 3.0), title + ": 물건이 겹치지 않음")
		taken.append(at)
	# 대쉬를 되풀이해도 바닥을 벗어나지 않는다
	for n in 12:
		game.lisha.position = floor.grid()[rng.randi_range(0, floor.grid().size() - 1)]
		game.input.held.clear()
		game.input.held[[&"move_left", &"move_right", &"move_up", &"move_down"][n % 4]] = true
		for i in 120:
			if i % 60 == 0:
				game.input.pressed[&"dash"] = true
			game._physics_process(DELTA)
			_check(floor.contains(game.lisha.position, 0.3, true), title + ": 대쉬해도 안에 있음")
	game.input.held.clear()


## 얕은 물길: 섬은 말라 있고, 물길을 건너면 젖고, 새로 놓는 지형은 물길을 피한다
func _channels() -> void:
	var save := Save.new("user://room_test_%d.json" % OS.get_process_id())
	var run := RunDirector.new(Loadout.new_run(save, 3), save, null)
	run.game = game
	run.state.region = 1
	var names := {}
	for n in 60:
		game.fight_rng.seed = n
		run.state.visited = n
		var layout := run._layout("fight")
		var floor: RoomFloor = layout["floor"]
		var wet: Array = layout["patches"].filter(func(p: Dictionary) -> bool: return p.has("poly"))
		names[floor.outer.size() * 100 + int(floor.area)] = true
		_check(layout["sea"] and wet.size() == floor.shallows.size() and not wet.is_empty(), "오숀: 물길이 지형으로 들어감")
		_check(not floor.is_wet(floor.start, 1.0) and not floor.is_wet(floor.center, 0.5), "시작과 보상 자리는 마름")
		var damp := floor.grid().filter(func(p: Vector3) -> bool: return floor.is_wet(p)).size() / float(floor.grid().size())
		_check(damp > 0.08 and damp < 0.5, "물길은 바닥의 일부: %.2f" % damp)
		for trap: Dictionary in layout["traps"]:
			_check(trap["type"] == "geyser" or not floor.is_wet(trap["at"], 1.0), "화염구는 마른 곳에(물기둥은 물에서도 솟는다)")
		for pillar: Vector3 in layout["pillars"]:
			_check(not floor.is_wet(Vector3(pillar.x, 0, pillar.z), pillar.y - 0.01), "기둥은 마른 곳에")
		if n < 12:
			game.load_room(layout)
			for loop: Dictionary in wet:
				var inside: Vector3 = floor.grid().filter(func(p: Vector3) -> bool: return RoomFloor.depth(loop["poly"], p) > 0.6)[0]
				game.lisha.statuses.clear()
				game.lisha.position = inside
				game._physics_process(DELTA)
				_check(game.lisha.statuses.has("wet"), "물길에 들어가면 젖음")
			game.lisha.statuses.clear()
			game.lisha.position = floor.start
			game._physics_process(DELTA)
			_check(not game.lisha.statuses.has("wet"), "섬 위는 마름")
	_check(names.size() == 6, "여섯 모양이 모두 나옴: %d" % names.size())


## 갈라진 틈: 대쉬로 건너고, 밟으면 떨어지고, 적은 돌아온다
func _rifts(shape: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	if true:
		var floor := RoomFloor.make(shape)
		var title: String = shape["name"]
		var patches: Array = floor.rifts.map(func(loop: PackedVector2Array) -> Dictionary: return {"type": "gap", "at": Vector3.ZERO, "poly": loop})
		var layout := {"floor": floor, "half": floor.half, "start": floor.start, "patches": patches}
		game.load_room(layout)
		game.host = null
		game.phase = Game.Phase.FIGHT
		for k in patches.size():
			var loop: PackedVector2Array = floor.rifts[k]
			var crossed := 0
			var tried := 0
			var fell := 0
			for i in loop.size():
				var a := loop[i]
				var b := loop[(i + 1) % loop.size()]
				if a.distance_to(b) < 2.0:
					continue
				var out := (b - a).orthogonal().normalized()
				if RoomFloor.holds((a + b) * 0.5 + out * 0.05, loop):
					out = -out
				var from := RoomFloor._up((a + b) * 0.5 + out * 0.45)
				var to := from - RoomFloor._up(out) * 4.0
				if not floor.contains(from, 0.4) or not floor.contains(to, 0.4):
					continue
				tried += 1
				_ready_lisha(from)
				game.lisha.dash.start(from, -RoomFloor._up(out), game.mods)
				game.lisha._enter(Lisha.State.DASH)
				for n in 40:
					game.lisha.tick(DELTA)
					game.terrain.tick(DELTA)
				if game.lisha.hp == game.lisha.max_hp() and RoomFloor.depth(loop, game.lisha.position) < 0.0 and Shapes.flat_distance(game.lisha.position, from) > 2.0:
					crossed += 1
				else:
					printerr("  못 건넘 %s → %s, 끝난 자리 %s 체력 %.0f" % [from, to, game.lisha.position, game.lisha.hp])
				# 가운데에 서 있으면 떨어지고 바닥으로 돌아온다
				_ready_lisha(from)
				game.terrain.tick(DELTA)
				game.lisha.position = from - RoomFloor._up(out) * 1.5
				if game.terrain.inside(patches[k], game.lisha.position, -0.25):
					for n in 60:
						game.lisha.tick(DELTA)
						game.terrain.tick(DELTA)
					fell += 1
					_check(is_equal_approx(game.lisha.max_hp() - game.lisha.hp, Terrain.FALL_DAMAGE) and floor.contains(game.lisha.position, 0.3), "%s: 틈 %d에 떨어져 한 번 다치고 바닥으로 돌아옴 %.0f %s" % [title, k, game.lisha.hp, game.lisha.position])
			_check(tried > 0 and crossed == tried, "%s: 틈 %d을 대쉬로 건넘 %d/%d" % [title, k, crossed, tried])
			_check(fell > 0, "%s: 틈 %d에 떨어져 봄" % [title, k])
		# 적은 틈을 밟지 않고 걸어서 다가온다
		for kind: String in ["robot", "guard", "priest"]:
			for n in 6:
				game.load_room(layout)
				game.phase = Game.Phase.FIGHT
				_ready_lisha(floor.grid()[rng.randi_range(0, floor.grid().size() - 1)])
				game.lisha.invuln = 1000.0
				var enemy := game.spawn_enemy(kind, floor.grid()[rng.randi_range(0, floor.grid().size() - 1)])
				enemy.cooldown = 1.0e6
				var near := INF
				var dropped := false
				for i in 60 * 25:
					enemy.tick(DELTA)
					game.terrain.tick(DELTA)
					dropped = dropped or enemy.hp < enemy.max_hp or patches.any(func(p: Dictionary) -> bool: return game.terrain.inside(p, enemy.position, -0.05))
					near = minf(near, Shapes.flat_distance(enemy.position, game.lisha.position))
					if near < 6.5 and floor.route(enemy.position, game.lisha.position, enemy.radius)["length"] < 6.5:
						break
				_check(near < 6.6, "%s: %s가 돌아서 다가옴 %.1f" % [title, kind, near])
				_check(not dropped, "%s: %s가 틈을 밟지 않음" % [title, kind])
	game.phase = Game.Phase.READY


## 떠도는 조각: 위에 선 사람을 싣고 떠났다가 돌아와 붙고, 벌어진 틈은 대쉬로 건너며, 적은 돌아서 온다
func _drifts(shape: Dictionary) -> void:
	for mirror: bool in [false, true]:
		var floor := RoomFloor.make(shape, mirror)
		var title := "%s%s" % [shape["name"], " 뒤집음" if mirror else ""]
		_check(floor.drifts.size() >= 2 and not floor.adrift(floor.center, 1.0) and not floor.adrift(floor.start, 1.0), title + ": 보상과 시작 자리는 움직이지 않음")
		for i in floor.drifts.size():
			var drift: Dictionary = floor.drifts[i]
			_check(RoomFloor._size(drift["piece"]) > 24.0, "%s: 조각 %d의 넓이 %.0f" % [title, i, RoomFloor._size(drift["piece"])])
			for rift in floor.rifts:
				_check(Geometry2D.intersect_polygons(rift, drift["piece"]).is_empty(), "%s: 조각 %d이 틈에 걸치지 않음" % [title, i])
			for hole in floor.holes:
				_check(Geometry2D.intersect_polygons(hole, drift["piece"]).is_empty(), "%s: 조각 %d이 뚫린 곳에 걸치지 않음" % [title, i])
			for rest in Geometry2D.clip_polygons(floor.outer, drift["piece"]):
				var hit := 0.0
				for part in Geometry2D.intersect_polygons(rest, RoomFloor.moved(drift["piece"], drift["go"])):
					hit += RoomFloor._size(part)
				_check(hit < 0.05, "%s: 조각 %d이 떠나며 다른 바닥과 겹치지 않음 %.2f" % [title, i, hit])
			for other in i:
				_check(Geometry2D.intersect_polygons(floor.drifts[other]["piece"], drift["piece"]).is_empty(), "%s: 조각 %d과 %d은 따로" % [title, other, i])
		# 하나가 떠나도, 모두 떠나도 남은 바닥은 이어져 있다
		var spots := floor.grid().duplicate()
		var home := floor.outer.duplicate()
		var wide: Array[Vector2] = []
		wide.assign(floor.drifts.map(func(d: Dictionary) -> Vector2: return d["go"]))
		floor.shift(wide)
		for inset: float in [0.4, 1.0]:
			var cut_off := spots.filter(func(p: Vector3) -> bool:
				if not floor.contains(p, inset):
					return false
				var goal: Vector3 = floor.route(p, floor.start, inset)["goal"]
				return not floor._open(RoomFloor._flat(p), RoomFloor._flat(goal), inset))
			_check(cut_off.is_empty(), "%s: 모두 떠나도 걸어서 이어짐 %.1f %s" % [title, inset, cut_off.slice(0, 4)])
		var none: Array[Vector2] = []
		none.assign(floor.drifts.map(func(_d: Dictionary) -> Vector2: return Vector2.ZERO))
		floor.shift(none)
		_check(floor.outer == home and floor.rifts.size() == shape.get("rifts", []).size(), title + ": 돌아오면 원래의 바닥")
		# 실제로 움직여 본다
		var layout := {"floor": floor, "half": floor.half, "start": floor.start, "patches": [], "gimmicks": [{"type": "drift", "first": 1.0}]}
		game.load_room(layout)
		game.host = null
		game.phase = Game.Phase.FIGHT
		var device: Gimmick = game.terrain.gimmicks[0]
		for i in floor.drifts.size():
			var drift: Dictionary = floor.drifts[i]
			var middle := Vector2.ZERO
			for p: Vector2 in drift["piece"]:
				middle += p / drift["piece"].size()
			for n in 60 * 20:
				if float(device.get("_out")[i]) > 0.0:
					break
				game.terrain.tick(DELTA)
			var on := RoomFloor._up(middle)
			_ready_lisha(on)
			var foe := game.spawn_enemy("guard", on + Vector3(0.6, 0, 0))
			foe.cooldown = 1.0e6
			for n in 60 * 2:
				game.terrain.tick(DELTA)
			var gone: Vector2 = drift["go"]
			_check(Shapes.flat_distance(game.lisha.position, on + RoomFloor._up(gone)) < 0.1 and Shapes.flat_distance(foe.position, on + Vector3(0.6, 0, 0) + RoomFloor._up(gone)) < 0.8, "%s: 조각 %d이 사람과 적을 싣고 감 %s %s" % [title, i, game.lisha.position - on, foe.position - on])
			foe.position = floor.start
			# 틈을 건너 돌아온다. 가운데에 서면 떨어진다
			var gaps: Array = device.get("_patches")
			_check(not gaps.is_empty(), "%s: 조각 %d이 떠나 틈이 생김" % [title, i])
			var away := -RoomFloor._up(gone).normalized()
			if gone.x != 0.0 and gone.y != 0.0:
				away = Vector3(-signf(gone.x), 0, 0)
			var from := on + RoomFloor._up(gone)
			for n in 80:
				if game.terrain.patches.any(func(p: Dictionary) -> bool: return game.terrain.inside(p, from + away * 0.5, 0.0)):
					break
				from += away * 0.1
			_ready_lisha(from)
			game.terrain.tick(DELTA)
			game.lisha.dash.start(from, away, game.mods)
			game.lisha._enter(Lisha.State.DASH)
			for n in 40:
				game.lisha.tick(DELTA)
				game.terrain.tick(DELTA)
			_check(game.lisha.hp == game.lisha.max_hp() and floor.rider(game.lisha.position) != i and floor.contains(game.lisha.position, 0.2), "%s: 조각 %d에서 대쉬로 건너옴 %s → %s" % [title, i, from, game.lisha.position])
			_ready_lisha(from)
			game.terrain.tick(DELTA)
			game.lisha.position = from + away * 1.5
			for n in 40:
				game.terrain.tick(DELTA)
			_check(is_equal_approx(game.lisha.max_hp() - game.lisha.hp, Terrain.FALL_DAMAGE) and floor.contains(game.lisha.position, 0.2), "%s: 조각 %d의 틈에 떨어져 봄 %.0f %s" % [title, i, game.lisha.hp, game.lisha.position])
			game.enemies.erase(foe)
			foe.queue_free()
		# 적은 틈을 밟지 않고 다가온다
		var rng := RandomNumberGenerator.new()
		rng.seed = 5
		for kind: String in ["robot", "guard"]:
			_ready_lisha(spots[rng.randi_range(0, spots.size() - 1)])
			game.lisha.invuln = 1000.0
			var enemy := game.spawn_enemy(kind, spots[rng.randi_range(0, spots.size() - 1)])
			enemy.cooldown = 1.0e6
			var near := INF
			for n in 60 * 25:
				enemy.tick(DELTA)
				game.terrain.tick(DELTA)
				near = minf(near, Shapes.flat_distance(enemy.position, game.lisha.position))
				if near < 6.5:
					break
			_check(near < 6.6 and enemy.hp == enemy.max_hp, "%s: %s가 다가옴 %.1f" % [title, kind, near])
			game.enemies.erase(enemy)
			enemy.queue_free()
		# 싸움이 끝나면 다시 붙는다
		game.phase = Game.Phase.READY
		for n in 60 * 2:
			game.terrain.tick(DELTA)
		_check(floor.outer == home and (device.get("_patches") as Array).is_empty(), title + ": 싸움이 끝나면 붙어 있음")


func _ready_lisha(at: Vector3) -> void:
	game.input.release_all()
	game.lisha.reset()
	game.lisha.position = at


## 방패는 허공을 넘고, 던진 곳으로 뛰어들면 바닥에 내려선다. 탄도 난간을 넘는다
func _flight() -> void:
	var floor := RoomFloor.make(Rooms.ALL["starfall"][5])
	game.load_room({"floor": floor, "half": floor.half, "start": floor.start})
	game.lisha.position = Vector3(-7, 0, -6)
	game.shield.throw_shield(Vector3.RIGHT)
	for i in 60:
		game.shield.tick(DELTA)
		if game.shield.state == Shield.State.HOVER:
			break
	_check(game.shield.position.x > -4.0, "방패가 난간을 넘음: %.1f" % game.shield.position.x)
	_check(not Arena.outside(Vector3(0, 0, -6)) and Arena.outside(Vector3(0, 0, -17)), "탄은 허공을 넘지만 방 밖으로는 사라짐")
	game.lisha._start_leap()
	for i in 60:
		game._physics_process(DELTA)
	_check(floor.contains(game.lisha.position, 0.3), "뛰어든 뒤 바닥 위: %s" % game.lisha.position)
