extends SceneTree
## 함께하는 탐사의 계산이 어느 컴퓨터에서나 똑같은지 시험한다. 자동 플레이로 한 판을 하며 묶음을 모두 적어 두고,
## 다른 사람의 자리에서, 다른 설정으로 같은 묶음을 다시 넣어 판의 모습이 한 틱도 다르지 않은지 본다.
## 실행: … --headless --fixed-fps 60 --path game --script res://tests/run_shared_tests.gd -- [시드] [모험가,모험가…] [틱 수] [시작하는 지역 0~4]

const BOT := preload("res://tests/online_bot.gd")
const EVERY := 20

var checks: int = 0
var failures: int = 0
var game: Game
var run: RunDirector
var shared: SharedRun
var first_region: int = 0


class Quiet extends RefCounted:
	func ask(_request: Dictionary) -> void:
		pass

	func open(_what: Object) -> void:
		pass

	func station(_id: String, _info: Dictionary = {}) -> void:
		pass


func _initialize() -> void:
	_go()


func _check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("실패 [%s] %s" % ["shared", what])


## 규칙 안에서 '화면 한 장이 끝날 때'를 기다리면, 밀린 틱을 한꺼번에 계산하는 컴퓨터만 판이 달라진다(해룡의 꼬리에서 실제로 있었다)
func _no_waiting() -> void:
	var files: Array[String] = ["main.gd", "combat.gd", "waves.gd", "zone.gd", "terrain.gd", "room_floor.gd", "rolling_wall.gd", "projectile.gd", "run/run_director.gd", "net/shared_run.gd"]
	for place: String in ["foes", "foes/attacks", "gimmicks", "heroes", "mods", "mods/effects"]:
		for one in DirAccess.get_files_at("res://scripts/" + place):
			if one.ends_with(".gd"):
				files.append(place + "/" + one)
	for one in files:
		var text := FileAccess.get_file_as_string("res://scripts/" + one)
		for word: String in [".call_deferred(", "set_deferred(", "CONNECT_DEFERRED", "create_timer(", "await "]:
			_check(not text.contains(word), "%s: 규칙이 화면을 기다리지 않음 (%s)" % [one, word])


func _go() -> void:
	_no_waiting()
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_IGNORE
	root.content_scale_size = Vector2i(1280, 720)
	await process_frame
	var args := OS.get_cmdline_user_args()
	var seed_value := int(args[0]) if args.size() > 0 else 5
	var heroes: PackedStringArray = args[1].split(",") if args.size() > 1 else PackedStringArray(["lisha", "robin", "boden"])
	var limit := int(args[2]) if args.size() > 2 else 60 * 60 * 6
	first_region = int(args[3]) if args.size() > 3 else 0
	var frames: Array = []
	var marks: Array = []
	var rooms: Array = []
	# 그때의 저장. 다시 만드는 사람은 하던 저장을 그대로 쓴다
	var books: Array = []
	# 처음: 자동 플레이로 하면서 적는다
	seed(1)
	_open(heroes, seed_value, 0)
	var orders: Array = []
	var bots: Array = []
	for i in heroes.size():
		bots.append(BOT.new(shared, i, "novice", seed_value, func(what: Array) -> void: orders.append([i] + what)))
	shared.wanted.connect(func(what: Array) -> void: orders.append([0] + what))
	var ready := {}
	while not run.over and frames.size() < limit:
		var inputs: Array = bots.map(func(bot: Object) -> PackedByteArray: return bot.tick())
		# 장면이 없는 자동 플레이는 곧바로 다 보았다고 알린다
		for index: int in shared.waiting:
			if not ready.has([run.state.visited, index]):
				ready[[run.state.visited, index]] = true
				orders.append([index, "ready"])
		if frames.size() == 60 * 40:
			orders.append([1, "slack", 3])
		var frame := {"inputs": inputs, "orders": orders.duplicate()}
		orders.clear()
		frames.append(frame)
		shared.advance(frame)
		if frames.size() % EVERY == 0:
			marks.append(shared.mark())
		if rooms.is_empty() or rooms[-1]["tick"] != shared.snapshot["tick"]:
			rooms.append(shared.snapshot)
			books.append(run.state.kits.map(func(k: Kit) -> Dictionary: return k.save.data.duplicate(true)))
		if frames.size() % 200 == 0:
			await process_frame
	var end := {"region": run.state.region, "number": run.state.number, "won": game.won, "over": run.over, "rooms": run.state.kits[0].record["rooms"],
		"credits": run.state.kits.map(func(k: Kit) -> int: return k.credits), "relics": run.state.kits.map(func(k: Kit) -> int: return k.mods.of_source("relic").size())}
	print("  적은 판: %d틱, %s" % [frames.size(), end])
	_check(end["rooms"] >= 3, "여러 구역을 지남")
	for bot: Object in bots:
		bot.brain.run = null
		bot.brain = null
	bots.clear()
	await _close()
	# 다시: 다른 자리, 다른 창 크기와 설정으로 같은 묶음을 넣는다
	for mine in range(1, heroes.size()):
		seed(mine * 77)
		root.content_scale_size = Vector2i(1920, 900) if mine % 2 == 1 else Vector2i(1280, 960)
		Hero.timing_scale = 1.5 if mine % 2 == 1 else 1.0
		Look.pitch = 60.0
		_open(heroes, seed_value, mine)
		var apart := -1
		for i in frames.size():
			shared.advance(frames[i])
			if (i + 1) % EVERY == 0 and shared.mark() != marks[(i + 1) / EVERY - 1]:
				apart = i
				break
			if i % 200 == 0:
				await process_frame
		_check(apart < 0, "%d번 자리에서 다시 계산해도 같음 (갈라진 틱 %d, 구역 %d %s, 단계 %d)" % [mine, apart, run.state.number, run.state.room["kind"], game.phase])
		_check(run.over == end["over"] and run.state.kits.map(func(k: Kit) -> int: return k.credits) == end["credits"], "끝도 같음")
		await _close()
	# 어긋난 사람이 하듯이, 구역에 들어선 순간의 판을 받아 거기서부터 다시 계산한다
	for share: float in [0.3, 0.6, 0.9]:
		var from: Dictionary = bytes_to_var(var_to_bytes(rooms[int(rooms.size() * share)]))
		_open(heroes, seed_value, 1, from, books[int(rooms.size() * share)])
		var apart := -1
		var tick: int = from["tick"]
		var stop := mini(tick + 60 * 90, frames.size())
		var where := "%s %d" % [run.state.room["kind"], run.state.number]
		while tick < stop:
			shared.advance(frames[tick])
			tick += 1
			if tick % EVERY == 0 and shared.mark() != marks[tick / EVERY - 1]:
				apart = tick
				break
			if tick % 200 == 0:
				await process_frame
		_check(apart < 0, "구역(%s)의 처음부터 다시 만들어도 같음 (시작 %d, 갈라진 틱 %d, 단계 %d)" % [where, from["tick"], apart, game.phase])
		await _close()
	print("검사 %d개, 실패 %d개" % [checks, failures])
	OS.delay_msec(200)
	await process_frame
	quit(1 if failures > 0 else 0)


func _open(heroes: PackedStringArray, seed_value: int, mine: int, from: Dictionary = {}, book: Array = []) -> void:
	var state: RunState = null
	for i in heroes.size():
		var save := MetaRules.standard_progress("user://shared_%d_%d.json" % [OS.get_process_id(), i], heroes[i])
		save.locked = true
		# 화면과 소리의 설정은 판을 바꾸지 않아야 한다
		if i == mine and mine > 0:
			save.data["settings"].merge({"skip_vs": true, "chat": false, "lesson": false, "fx": false, "mate_fx": false, "name": "나"}, true)
		_vary(save, i)
		var made := Loadout.new_run(save, seed_value)
		made.kit.name = "친구%d" % i
		if state == null:
			state = made
			# 봉쇄 구역이 나오는 위험도. 방장만 관문을 지었다
			state.heat = 15
		else:
			state.add(made.kit)
	if not from.is_empty():
		var saves := state.kits.map(func(k: Kit) -> Save: return k.save)
		state = RunState.from_dict(from["state"])
		for i in state.kits.size():
			state.kits[i].save = saves[i]
			saves[i].data = book[i].duplicate(true)
	run = RunDirector.new(state, state.kits[0].save, Quiet.new())
	shared = SharedRun.new(run, mine, from)
	game = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	game.host = run
	run.attach_to(game)
	root.add_child(game)
	# 뒤쪽 지역부터 시작하기
	if first_region > 0 and from.is_empty():
		run.as_lead(run._open_region.bind(first_region))
		state.room = run._spec("fight", 1, {"node": 0})
		state.room["reward"] = Rewards.draw(state, state.rng, [], true)
		run.all_seats(func() -> void: run.state.hp = run.state.mods.stat("max_hp", Balance.HP_MAX))
	run.begin()


## 사람마다 지은 것과 호감도가 다르다. 방의 일은 방장의 것만 따라야 한다
func _vary(save: Save, i: int) -> void:
	if i == 0:
		save.data["works"].merge({"desk": true, "sealed": true}, true)
		return
	save.data["works"] = {"desk": true, "sealed": true} if i == 2 else {}
	for who: String in save.data["helped"]:
		save.data["helped"][who] = 0 if i == 1 else 40
	save.data["recorder"] = {"field_aid": i, "lucky_find": 10 * i}


func _close() -> void:
	game.sfx.stop_all()
	game.net = null
	game.host = null
	game.queue_free()
	run.net = null
	run = null
	shared = null
	game = null
	await process_frame
	await process_frame
