extends SceneTree
## 함께하는 탐사를 서로 다른 프로그램 여러 개로 실제로 이어 시험한다. 이 프로그램이 방장이 되고, 손님 프로그램을 더 띄운다.
## 저마다 자동 플레이로 제 입력만 보내고, 끝난 뒤 1초마다 적어 둔 판의 모습이 모두 같은지 본다.
## 실행(--fixed-fps를 붙이지 않는다): … --headless --path game --script res://tests/run_online_tests.gd -- 이름 [틱] [시드]

const BOT := preload("res://tests/online_bot.gd")
## heroes: 방장부터, lag: 한쪽으로 가는 데 걸리는 틱, loss: 잃는 비율, speed: 1초에 몇 틱
const CASES := {
	"plain": {"heroes": ["lisha", "robin"], "lag": 1, "loss": 0.0},
	"rough": {"heroes": ["boden", "bryn", "louis"], "lag": 5, "loss": 0.08},
	"four": {"heroes": ["florain", "sirius", "baekha", "rubelia"], "lag": 3, "loss": 0.02, "speed": 240},
	"apart": {"heroes": ["lisha", "bryn"], "lag": 2, "loss": 0.02, "break": 1000},
	"drop": {"heroes": ["robin", "baekha"], "lag": 2, "loss": 0.0, "drop": 1500, "speed": 120},
	"gone": {"heroes": ["sirius", "florain", "lisha"], "lag": 2, "loss": 0.0, "quit": 1200, "speed": 240},
	"close": {"heroes": ["rubelia", "boden"], "lag": 2, "loss": 0.0, "close": 1500},
	"whole": {"heroes": ["lisha", "louis"], "lag": 3, "loss": 0.03},
	# 반응이 35~40ms로 보이는 두 집. 게임과 같은 빠르기로 돌리고, 손님이 누른 것이 돌아올 때까지의 틱을 잰다. near_old는 늘 한 묶음을 남겨 두던 예전 방식
	"near": {"heroes": ["lisha", "robin"], "lag": 1, "loss": 0.0, "speed": 60, "shake": 0.004},
	"near_old": {"heroes": ["lisha", "robin"], "lag": 1, "loss": 0.0, "speed": 60, "shake": 0.004, "old": true},
	# 모두 리샤만 있는 새 저장
	"fresh": {"heroes": ["lisha", "lisha", "lisha", "lisha"], "lag": 2, "loss": 0.02, "speed": 240, "fresh": true},
	# 마지막 사람은 탐사 도중에 들어와, 밀린 보상을 고르고 다음 구역에서 합류한다
	"late": {"heroes": ["lisha", "robin", "sirius"], "lag": 2, "loss": 0.02, "late": 1500, "speed": 240},
	"solo": {"heroes": ["louis", "bryn"], "lag": 2, "loss": 0.0, "late": 1200, "speed": 120},
	# 도중에 들어왔다가 보상을 고르는 사이에 그만둔다. 남은 사람들의 판은 그대로 이어진다
	"flee": {"heroes": ["lisha", "robin", "sirius"], "lag": 2, "loss": 0.0, "late": 900, "flee": true, "speed": 240},
	"end": {"heroes": ["lisha", "robin", "sirius"], "lag": 3, "loss": 0.03, "idle": true},
}

var checks: int = 0
var failures: int = 0
var app: App
var name_now: String
var what: Dictionary
var seat: int = 0
var folder: String
var limit: int = 6000
var seed_value: int = 7
var kids: Array[int] = []
var bot: Object = null
var bot_for: SharedRun = null
var most_wait: int = 0
var told: Array = []
var joined_at: int = 0
var clean: bool = false


func _initialize() -> void:
	_go()


func _check(ok: bool, text: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("실패 [online %s] %s" % [name_now, text])


func _go() -> void:
	var args := OS.get_cmdline_user_args()
	name_now = args[0]
	what = CASES[name_now]
	if args.size() > 1:
		limit = int(args[1])
	if args.size() > 2:
		seed_value = int(args[2])
	if args.size() > 4:
		seat = int(args[3])
		folder = args[4]
	else:
		folder = "user://online_%d" % OS.get_process_id()
		DirAccess.make_dir_recursive_absolute(folder)
		# 예전에 멈춘 시험이 같은 번호로 남긴 파일을 이번 결과로 읽지 않게 비운다
		for file in DirAccess.get_files_at(folder):
			DirAccess.remove_absolute(folder.path_join(file))
	Engine.max_fps = 400
	Engine.physics_ticks_per_second = what.get("speed", 400)
	var second := float(Engine.physics_ticks_per_second)
	Link.servers = []
	Link.lag = what["lag"] / second
	Link.loss = what["loss"]
	Link.shake = what.get("shake", 0.0)
	Online.lean = not what.has("old")
	Online.pilot = _play
	if seat == 1 and what.has("break"):
		Online.break_at = what["break"]
	await process_frame
	app = App.new()
	app.save_path = "%s/save_%d.json" % [folder, seat]
	var made := Save.new(app.save_path) if what.has("fresh") else MetaRules.standard_progress(app.save_path, what["heroes"][seat])
	made.write()
	root.add_child(app)
	app.go_harbor()
	app.link.told.connect(func(text: String) -> void: told.append(text))
	if seat == 0:
		await _host()
	else:
		await _guest()
	await _clean()
	print("검사 %d개, 실패 %d개" % [checks, failures])
	app.link.stop()
	await create_timer(0.1).timeout
	quit(1 if failures > 0 else 0)


func _clean() -> void:
	Online.pilot = Callable()
	if seat != 0:
		return
	for pid in kids:
		if OS.is_process_running(pid):
			OS.kill(pid)
	await create_timer(0.2).timeout
	for file in DirAccess.get_files_at(folder):
		DirAccess.remove_absolute(folder.path_join(file))
	DirAccess.remove_absolute(folder)


# --- 입력 ---

func _play() -> PackedByteArray:
	var shared := app.online.shared
	if bot_for != shared:
		bot_for = shared
		bot = BOT.new(shared, shared.mine, "novice", seed_value + seat * 31, app.online._order)
	if what.get("idle", false) and shared.count > 1500 and shared.game.phase == Game.Phase.FIGHT and shared.game.enemies.size() > 2:
		# 싸우는 동안 그냥 서 있으면 모두 쓰러져 판이 끝난다. 약한 적 하나만 남으면 너무 오래 걸리므로 그때는 싸운다
		return PlayerInput.new().pack()
	return bot.tick()


# --- 기다리기 ---

func _until(test: Callable, seconds: float) -> bool:
	var end := Time.get_ticks_msec() + int(seconds * 1000.0)
	while not test.call():
		if Time.get_ticks_msec() > end:
			return false
		await process_frame
	return true


func _leave_file(file: String, value: Variant) -> void:
	var out := FileAccess.open(folder.path_join(file + ".part"), FileAccess.WRITE)
	out.store_var(value)
	out.close()
	DirAccess.rename_absolute(folder.path_join(file + ".part"), folder.path_join(file))


func _take(file: String) -> Variant:
	# 막 옮긴 파일은 잠깐 열리지 않을 때가 있다
	for i in 20:
		var from := FileAccess.open(folder.path_join(file), FileAccess.READ)
		if from != null:
			return from.get_var()
		OS.delay_msec(50)
	return null


func _there(file: String) -> bool:
	return FileAccess.file_exists(folder.path_join(file))


func _result() -> Dictionary:
	var shared := bot_for
	return {"ticks": shared.count, "marks": app.online._marks.duplicate(), "over": shared.run.over, "won": shared.run.game.won if is_instance_valid(shared.run.game) else false,
		"credits": shared.run.state.kits.map(func(k: Kit) -> int: return k.credits), "rooms": shared.run.state.kits[0].record["rooms"], "number": shared.run.state.number,
		"from": joined_at, "shard": app.save.data["money"]["shard"], "wait": most_wait, "told": told, "hero": app.save.data["hero"], "crew": app.save.data["crew"].duplicate(), "played": shared.run.state.kits.map(func(k: Kit) -> String: return k.hero),
		"open": MetaRules.heroes(app.save), "slack": shared.game.me.slack if is_instance_valid(shared.game) else -1.0}


# --- 방장 ---

func _host() -> void:
	var many: int = what["heroes"].size()
	app.link.open_room("방장", what["heroes"][0])
	_check(await _until(func() -> bool: return app.link.mode == Link.Mode.OPEN, 10.0), "방이 열림")
	_leave_file("room", app.link.code)
	for i in range(1, many):
		kids.append(OS.create_process(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--log-file", ProjectSettings.globalize_path(folder.path_join("log_%d.txt" % i)),
			"--script", "res://tests/run_online_tests.gd", "--", name_now, str(limit), str(seed_value), str(i), folder]))
	var first := many - 1 if what.has("late") else many
	for i in range(1, first):
		if await _until(_there.bind("reply_%d" % i), 30.0):
			app.link.let_in(_take("reply_%d" % i))
	_check(await _until(func() -> bool: return app.link.party.members.size() == first, 30.0), "모두 들어옴 (%d명)" % app.link.party.members.size())
	app.link.set_ready(true)
	if not await _until(func() -> bool: return app.link.party.can_start(), 15.0):
		_check(false, "모두 준비함")
		return
	Online.stop_at = limit
	app.online.begin()
	_check(await _until(func() -> bool: return app.online.step == Online.Step.RUNNING, 40.0), "함께 출발함")
	var online := app.online
	var shared := online.shared
	if what.has("close"):
		await _until(func() -> bool: return shared.count >= what["close"], 60.0)
		_leave_file("closing", shared.count)
		app.show_title()
		_check(app.link.mode == Link.Mode.OFF and online.step == Online.Step.IDLE, "방장이 그만두면 방도 닫힘")
		_check(await _until(_there.bind("result_1"), 20.0), "손님은 얻은 것을 가지고 돌아옴")
		var got: Dictionary = _take("result_1")
		_check(got["over"] and got["shard"] == got["kept"], "손님의 기록이 저장됨 %s" % [[got["over"], got["shard"], got["kept"]]])
		return
	var last := [0, Time.get_ticks_msec()]
	# 방장에게 쌓인 손님의 입력 [합, 잰 틱]
	var piled := [0, 0]
	var frame_at := 0
	var called := false
	while shared.count < limit and not shared.run.over:
		if what.has("late") and not called and shared.count >= what["late"]:
			called = true
			_leave_file("come", 1)
			if await _until(_there.bind("reply_%d" % (many - 1)), 30.0):
				app.link.let_in(_take("reply_%d" % (many - 1)))
		if Engine.get_physics_frames() != frame_at and shared.count > 900:
			frame_at = Engine.get_physics_frames()
			for id: int in online._guests:
				piled[0] += online._guests[id]["queue"].size()
				piled[1] += 1
		if shared.count != last[0]:
			last = [shared.count, Time.get_ticks_msec()]
		most_wait = maxi(most_wait, Time.get_ticks_msec() - last[1])
		if Time.get_ticks_msec() - last[1] > 40000:
			_check(false, "멈춰 있음: %s, %d틱, 구역 %s, 단계 %d, 질문 %s, 문 %s" % [online.notice, shared.count, shared.run.state.room.get("kind"), shared.game.phase, shared.asks.keys(), shared.votes.keys()])
			break
		await process_frame
	var mine := _result()
	print("  %s: %d틱, %d번 구역, 끝 %s, 맞는 순간을 미뤄 준 시간 %s, 가장 오래 멈춘 시간 %dms" % [name_now, mine["ticks"], mine["number"], mine["over"],
		shared.game.seats.map(func(who: Seat) -> float: return snappedf(who.slack, 0.001)), most_wait])
	print("  방장에게 쌓인 입력 평균 %.2f" % (float(piled[0]) / maxi(piled[1], 1)))
	if what.get("idle", false) and not mine["over"]:
		for enemy: Enemy in shared.game.enemies:
			print("  남은 적 %s, 자리 %s, 단계 %d, 체력 %.0f, 모험가 %s" % [(enemy as Foe).data["name"] if enemy is Foe else enemy.kind, enemy.position, enemy.attack, enemy.hp, shared.game.seats.map(func(who: Seat) -> Vector3: return who.hero.position)])
	_check(mine["rooms"] >= (1 if what.get("idle", false) else 2), "여러 구역을 지남 (%d)" % mine["rooms"])
	if what.has("flee"):
		_check(shared.game.seats.size() == many - 1 and app.link.party.members.size() == many - 1 and app.online.late.people.is_empty(), "그만둔 사람의 자리는 생기지 않음 (%d명)" % shared.game.seats.size())
	elif what.has("late"):
		_check(shared.game.seats.size() == many and shared.run.people().size() == many, "늦게 온 사람까지 함께 싸움 (%d명)" % shared.game.seats.size())
		var kits := shared.run.state.kits
		print("  보상 %d개, 유물 %s, 개조 %s, 크레딧 %s, 구역 %s" % [shared.run.state.gains.size(), kits.map(func(k: Kit) -> int: return k.mods.of_source("relic").size()), kits.map(func(k: Kit) -> int: return k.mods.of_source("upgrade").size()), kits.map(func(k: Kit) -> int: return int(k.record.get("earned", 0))), kits.map(func(k: Kit) -> int: return k.record["rooms"])])
		var relics: Array = shared.run.state.gains.filter(func(g: Dictionary) -> bool: return g["type"] in ["relic", "swift"])
		_check(kits[-1].mods.of_source("relic").size() + kits[-1].mods.of_source("upgrade").size() > 0 or relics.is_empty(), "밀린 보상을 받음")
		_check(kits[-1].record["rooms"] < kits[0].record["rooms"], "도중에 합류함")
	for i in range(1, many):
		if i == 1 and what.has("quit"):
			_check(not app.link.party.members.any(func(m: Dictionary) -> bool: return m["name"] == "손님 1"), "나간 사람은 일행에서 빠짐")
			_check(shared.game.seats.size() == many - 1, "나간 사람의 자리를 치움 (%d)" % shared.game.seats.size())
			continue
		if not await _until(_there.bind("result_%d" % i), 30.0):
			_check(false, "손님 %d의 결과가 없음" % i)
			var log_file := FileAccess.get_file_as_string(folder.path_join("log_%d.txt" % i))
			print(log_file.right(3000))
			continue
		var got: Dictionary = _take("result_%d" % i)
		if got.has("fled"):
			_check(got["fled"] == true, "그만두면 탐사선으로 돌아감")
			continue
		if got.has("clean"):
			_check(got["clean"], "늦게 온 사람의 원두와 부품은 그대로")
		var apart: Array = []
		for tick: int in mine["marks"]:
			if tick < got["from"]:
				continue
			if got["marks"].get(tick) != mine["marks"][tick]:
				apart.append(tick)
		if what.has("break"):
			_check(not apart.is_empty() and apart[0] >= what["break"], "일부러 어긋나게 함 (%s)" % [apart.slice(0, 3)])
			_check(got["told"].any(func(text: String) -> bool: return text.begins_with("판이 어긋나")), "방장의 판에 다시 맞춤")
			_check(not apart.is_empty() and apart[-1] < limit - 600, "다시 맞춘 뒤로는 같음 (마지막으로 어긋난 틱 %s)" % [apart.slice(-1)])
		else:
			_check(apart.is_empty(), "손님 %d의 판이 같음 (다른 틱 %s, 모두 %d번 비교)" % [i, apart.slice(0, 5), mine["marks"].size()])
		_check(got["ticks"] == mine["ticks"] and got["over"] == mine["over"] and got["credits"] == mine["credits"], "손님 %d의 끝도 같음 %s %s" % [i, [got["ticks"], got["over"], got["credits"]], [mine["ticks"], mine["over"], mine["credits"]]])
		if what.has("drop"):
			_check(got["told"].any(func(text: String) -> bool: return text.contains("다시 연결")) and told.any(func(text: String) -> bool: return text.contains("다시 이어졌습니다")), "끊겼다가 다시 이어짐 %s" % [told])
		print("  손님 %d: 가장 오래 멈춘 시간 %dms, 누른 것이 돌아오기까지 [평균 틱, 99%%, 쉰 틱, 잰 틱, 손님이 쌓아 둔 묶음] %s" % [i, got["wait"], got.get("echo")])
		if name_now == "near":
			_check(got["echo"][0] < 5.0, "반응이 좋은 연결에서는 다섯 틱 안에 돌아옴 %s" % [got["echo"]])
	if what.has("fresh"):
		var used := {}
		for id: String in mine["played"]:
			used[id] = true
		_check(used.size() == many and mine["played"][0] == "lisha", "모두 리샤로 들어와도 저마다 다른 모험가 %s" % [mine["played"]])
		for i in many:
			var one: Dictionary = mine if i == 0 else _take("result_%d" % i)
			_check(one["hero"] == "lisha" and one["open"] == ["lisha"] and one["played"] == mine["played"], "%d번 자리: 혼자 하는 저장은 리샤 그대로 %s" % [i, one["open"]])
	if what.get("idle", false):
		_check(mine["over"], "모두 쓰러져 판이 끝남")
	if mine["over"]:
		_check(await _until(func() -> bool: return online.step == Online.Step.IDLE, 20.0), "끝나면 정리됨")
		_check(app.link.together() and not app.link.party.can_start(), "방은 그대로이고 준비는 풀림")


# --- 손님 ---

func _guest() -> void:
	var late: bool = what.has("late") and seat == what["heroes"].size() - 1
	if late:
		await _until(_there.bind("come"), 200.0)
	app.link.join_room(_take("room"), "손님 %d" % seat, what["heroes"][seat])
	await _until(func() -> bool: return app.link.code != "", 10.0)
	_leave_file("reply_%d" % seat, app.link.code)
	if not await _until(func() -> bool: return app.link.mode == Link.Mode.IN, 40.0):
		print("들어가지 못함: ", app.link.problem)
		return
	var online := app.online
	if late:
		await _pick_late()
		if what.has("flee"):
			_leave_file("result_%d" % seat, {"fled": online.step == Online.Step.IDLE and online.catching == null and app.game.host is Home and app.link.mode == Link.Mode.OFF})
			await create_timer(20.0).timeout
			return
		joined_at = (online.shared.count / 60 + 1) * 60 if online.shared != null else 0
	else:
		app.link.set_ready(true)
		await _until(func() -> bool: return app.online.step == Online.Step.RUNNING, 60.0)
	var last := [0, Time.get_ticks_msec()]
	var dropped := false
	var waits: Array[int] = []
	var stalls := 0
	var spare := 0
	var frame_at := Engine.get_physics_frames()
	while online.shared != null and online.shared.count < limit and not online.shared.run.over:
		var shared := online.shared
		if Engine.get_physics_frames() != frame_at:
			frame_at = Engine.get_physics_frames()
			if shared.count > 900:
				waits.append(shared.sight.waits())
				spare += online._top - shared.count
				stalls += int(shared.count == last[0])
		if shared.count != last[0]:
			last = [shared.count, Time.get_ticks_msec()]
		if last[0] > 60:
			most_wait = maxi(most_wait, Time.get_ticks_msec() - last[1])
		if seat == 1 and what.has("quit") and shared.count >= what["quit"]:
			OS.kill(OS.get_process_id())
		if seat == 1 and what.has("drop") and not dropped and shared.count >= what["drop"]:
			dropped = true
			var peer := app.link._host_peer
			peer.reset()
			app.link._lost(peer, 0)
		if Time.get_ticks_msec() - last[1] > 60000:
			print("멈춤 ", online.notice, " ", shared.count)
			break
		await process_frame
	var out := _result()
	if late:
		out["clean"] = clean
	if not waits.is_empty():
		var total := 0
		for value in waits:
			total += value
		waits.sort()
		out["echo"] = [snappedf(float(total) / waits.size(), 0.01), waits[waits.size() * 99 / 100], stalls, waits.size(), snappedf(float(spare) / waits.size(), 0.01)]
	if what.has("close"):
		var kept := Save.new(app.save_path)
		kept.read()
		out["kept"] = kept.data["money"]["shard"]
	_leave_file("result_%d" % seat, out)
	await create_timer(40.0).timeout


## 늦게 온 사람: 밀린 보상을 맨 앞의 것으로 고르며 기다린다
func _pick_late() -> void:
	var online := app.online
	var money: Dictionary = app.save.data["money"].duplicate()
	if not app.link.party.running:
		print("탐사 중인 방인 줄 모름")
	online.join_late()
	var end := Time.get_ticks_msec() + 150000
	while online.step == Online.Step.WAITING and Time.get_ticks_msec() < end:
		var now := app.screens.current
		if what.has("flee") and online.catching != null:
			app.game.on_quit.call()
			break
		if now != null and online.catching != null:
			for button in now.buttons:
				if not button.disabled:
					button.pressed.emit()
					break
			for i in 6:
				await process_frame
		await process_frame
	print("  늦은 사람: 단계 %d, 알림 '%s'" % [online.step, online.notice])
	clean = app.save.data["money"] == money
