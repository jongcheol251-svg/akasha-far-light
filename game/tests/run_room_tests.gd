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
	for region: String in Rooms.ALL:
		for shape: Dictionary in Rooms.ALL[region]:
			for mirror: bool in [false, true]:
				var floor := RoomFloor.make(shape, mirror)
				var title := "%s%s" % [shape["name"], " 뒤집음" if mirror else ""]
				_shape(floor, title)
				_routes(floor, title)
				_bodies(floor, title)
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
			var next := floor.clamp_point(at + Shapes.flat_dir(at, floor.route(at, to, 0.6)["goal"], Vector3.BACK) * 0.1, 0.6)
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
		_check(floor.contains(kept, 0.57), "%s: 바닥 안으로 되돌림 %s → %s" % [title, far, kept])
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
			_check(floor.contains(game.lisha.position, 0.3), title + ": 대쉬해도 안에 있음")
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
