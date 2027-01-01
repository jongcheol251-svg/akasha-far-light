extends "res://tests/run_shared_tests.gd"
## 손님의 조작을 먼저 보여 주기(net/foresight.gd)를 시험한다. 자동 플레이로 한 판을 적어 두고, 손님의 자리에서 입력이 몇 틱 늦게 돌아오는 것처럼 다시 넣는다.
## 판이 한 틱도 달라지지 않는지, 보여 준 자리가 몇 틱 뒤의 진짜 자리와 얼마나 가까운지, 누른 것이 몇 틱 만에 보이는지 잰다.
## 실행: … --headless --fixed-fps 60 --path game --script res://tests/run_sight_tests.gd -- [시드] [손님의 모험가] [늦는 틱] [틱 수]

## 몇 틱마다 화면을 그릴까(갈무리할 때 줄인다)
var draw_every: int = 200


func _go() -> void:
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_IGNORE
	root.content_scale_size = Vector2i(1280, 720)
	await process_frame
	var args := OS.get_cmdline_user_args()
	var seed_value := int(args[0]) if args.size() > 0 else 5
	var who := args[1] if args.size() > 1 else "robin"
	var late := int(args[2]) if args.size() > 2 else 4
	var limit := int(args[3]) if args.size() > 3 else 60 * 90
	var heroes := PackedStringArray(["lisha" if who != "lisha" else "robin", who])
	var frames: Array = []
	var marks: Array = []
	# 진짜 자리와 동작 [자리, 상태, 방]
	var real: Array = []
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
		for index: int in shared.waiting:
			if not ready.has([run.state.visited, index]):
				ready[[run.state.visited, index]] = true
				orders.append([index, "ready"])
		var frame := {"inputs": inputs, "orders": orders.duplicate()}
		orders.clear()
		frames.append(frame)
		shared.advance(frame)
		real.append(_seen(1))
		if frames.size() % EVERY == 0:
			marks.append(shared.mark())
		if frames.size() % 200 == 0:
			await process_frame
	for bot: Object in bots:
		bot.brain.run = null
		bot.brain = null
	bots.clear()
	await _close()
	seed(77)
	_open(heroes, seed_value, 1)
	var apart := -1
	var off: Array[float] = []
	var plain: Array[float] = []
	var jumps: Array[float] = []
	var same := 0
	var same_plain := 0
	var was: Array = []
	for i in frames.size():
		if i == 0:
			for k in late:
				shared.sight.push(k, frames[mini(k, frames.size() - 1)]["inputs"][1])
		if i + late < frames.size():
			shared.sight.push(i + late, frames[i + late]["inputs"][1])
		shared.sight.taken(i & 255)
		shared.advance(frames[i])
		if (i + 1) % EVERY == 0 and shared.mark() != marks[(i + 1) / EVERY - 1]:
			apart = i
			break
		if run.over:
			break
		shared.sight.show()
		var now := _seen(1)
		# 싸우거나 걷는 동안만 잰다. 방이 바뀌는 앞뒤는 뺀다
		if i + late < frames.size() and real[i][2] == real[i + late][2] and shared.sight.lead == late:
			off.append(Shapes.flat_distance(now[0], real[i + late][0]))
			plain.append(Shapes.flat_distance(real[i][0], real[i + late][0]))
			same += int(now[1] == real[i + late][1])
			same_plain += int(real[i][1] == real[i + late][1])
			if not was.is_empty() and was[2] == now[2]:
				jumps.append(Shapes.flat_distance(was[0], now[0]))
		was = now
		if i % draw_every == 0:
			await process_frame
	_check(apart < 0, "먼저 보여 주어도 판은 그대로 (갈라진 틱 %d)" % apart)
	off.sort()
	plain.sort()
	jumps.sort()
	var n := off.size()
	_check(n > 600, "잰 틱 %d" % n)
	if n > 0:
		print("  %s, %d틱 늦음: 진짜와의 거리 가운데 %.3f, 90%% %.3f, 99%% %.3f, 최대 %.2f (끄면 %.3f, %.3f, %.3f, %.2f) / 같은 동작 %.1f%% (끄면 %.1f%%) / 한 틱에 움직인 거리 99.9%% %.2f" % [who, late,
			off[n / 2], off[n * 9 / 10], off[n * 99 / 100], off[-1], plain[n / 2], plain[n * 9 / 10], plain[n * 99 / 100], plain[-1], 100.0 * same / n, 100.0 * same_plain / n, jumps[jumps.size() * 999 / 1000]])
		# 시리우스는 움직이는 적을 가로지르며 쉬지 않고 달려, 적이 움직인 만큼 자리가 더 어긋난다
		var near := 0.35 if game.me.hero is Sirius else 0.25
		_check(off[n * 9 / 10] < near and off[n * 9 / 10] <= plain[n * 9 / 10], "열에 아홉은 진짜 자리와 %dcm 안쪽" % roundi(near * 100.0))
		# 루이는 차이가 작아 씨앗에 따라 1%p 안에서 뒤집히기도 한다(5번 -0.5, 9번 +0.3)
		_check(same > same_plain - (n * 0.01 if game.me.hero is Louis else 0.0), "누른 동작이 더 일찍 보임")
	await _close()
	print("검사 %d개, 실패 %d개" % [checks, failures])
	OS.delay_msec(200)
	await process_frame
	quit(1 if failures > 0 else 0)


func _seen(index: int) -> Array:
	var hero: Hero = game.seats[index].hero if index < game.seats.size() else game.me.hero
	return [hero.position, hero.state, run.state.visited]
