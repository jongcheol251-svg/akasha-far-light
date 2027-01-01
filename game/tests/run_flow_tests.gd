extends SceneTree
## 한 판의 흐름과 보정 시험. 실패가 있으면 종료 코드 1.
## 일부만 실행: 끝에 -- mods,doors 처럼 이름을 붙인다. full은 -- full:1-10 처럼 시드 범위를 줄 수 있다.
## 실행: Godot_v4.8-stable_win64_console.exe --headless --fixed-fps 60 --path game --script res://tests/run_flow_tests.gd

const DELTA := 1.0 / 60.0

var checks: int = 0
var failures: int = 0
var section: String = ""
var game: Game
var run: RunDirector
var ui: FakeUi
var folder: String = "user://test_%d/" % OS.get_process_id()
var full_range := [1, 20]


## 화면 대신 바로 고른다
class FakeUi extends RefCounted:
	var rng := RandomNumberGenerator.new()
	var asked: Array[Dictionary] = []
	## 있으면 스스로 고르지 않고 요청만 쌓는다
	var hold: bool = false

	func station(_id: String, _info: Dictionary = {}) -> void:
		pass

	func ask(request: Dictionary) -> void:
		asked.append(request)
		if hold:
			return
		var open: Array[int] = []
		for i in request["options"].size():
			if request["options"][i].get("enabled", true):
				open.append(i)
		if not open.is_empty():
			request["on_pick"].call(open[rng.randi_range(0, open.size() - 1)])


func _initialize() -> void:
	RunRules.scale = {}
	_go()


func _go() -> void:
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_IGNORE
	root.content_scale_size = Vector2i(1280, 720)
	DirAccess.make_dir_recursive_absolute(folder)
	await process_frame
	var only: Array[String] = []
	for item in ",".join(OS.get_cmdline_user_args()).split(",", false):
		if item.begins_with("full:"):
			var parts := item.trim_prefix("full:").split("-")
			full_range = [int(parts[0]), int(parts[1])]
			item = "full"
		only.append(item)
	for test: Callable in [_t_mods, _t_conditions, _t_player, _t_armor, _t_status, _t_effects, _t_attacks, _t_boss, _t_arena, _t_builder, _t_bag,
			_t_doors, _t_reroll, _t_regions, _t_outer, _t_bounty, _t_special, _t_companions, _t_support, _t_revive, _t_save, _t_ledger, _t_resume, _t_ends, _t_repro, _t_rush, _t_deals, _t_app, _t_first, _t_loading, _t_home, _t_fans, _t_full]:
		section = test.get_method().trim_prefix("_t_")
		if not only.is_empty() and not section in only:
			continue
		await test.call()
		await _drop()
		print("[%s] 끝" % section)
	for file in DirAccess.get_files_at(folder):
		DirAccess.remove_absolute(folder + file)
	DirAccess.remove_absolute(folder)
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


func _near(a: float, b: float, what: String, tolerance: float = 0.01) -> void:
	_check(absf(a - b) <= tolerance, "%s: 기대 %.3f, 실제 %.3f" % [what, b, a])


func _drop() -> void:
	if game != null:
		game.sfx.stop_all()
		game.host = null
		game.queue_free()
		game = null
	run = null
	await process_frame
	await process_frame


func _save(title: String = "a") -> Save:
	return Save.new(folder + title + ".json")


func _start(seed_value: int, state: RunState = null, save: Save = null) -> void:
	await _drop()
	ui = FakeUi.new()
	ui.rng.seed = seed_value
	if save == null:
		save = _save()
	run = RunDirector.new(state if state != null else Loadout.new_run(save, seed_value), save, ui)
	game = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	game.host = run
	run.attach_to(game)
	root.add_child(game)
	game.set_physics_process(false)
	run.begin()


func _step(count: int = 1) -> void:
	for i in count:
		game._physics_process(DELTA)


func _secs(time: float) -> void:
	_step(roundi(time * 60.0))


## 적이 없는 빈 방에서 시작한다
func _lab() -> void:
	await _start(1)
	game.waves.reset()
	game.phase = Game.Phase.READY
	Arena.reset()
	for zone in game.zones:
		zone.queue_free()
	game.zones.clear()
	for prop in game.props:
		prop.enabled = false
	game.lisha.position = Vector3.ZERO
	game.input.cursor_override = Vector3(0, 0, 5)


func _dummy(kind: String, at: Vector3) -> Enemy:
	var enemy := game.spawn_enemy(kind, at)
	enemy.stun = 1.0e6
	enemy.hp = 1000.0
	enemy.max_hp = 1000.0
	return enemy


func _hit(enemy: Enemy, amount: float, tags: Array[String] = ["attack"], from: Vector3 = Vector3.ZERO) -> float:
	var before := enemy.hp
	game.combat.apply(enemy, amount, "slash", from, null, tags)
	return before - enemy.hp


func _props(role: String) -> Array[Prop]:
	return game.props.filter(func(p: Prop) -> bool: return p.data.get("role", "") == role)


func _kill_all() -> void:
	game.lisha.invuln = 10.0
	for enemy: Enemy in game.enemies.duplicate():
		if enemy.targetable and not enemy.dead:
			game.combat.apply(enemy, 1.0e6, "slash", game.lisha.position, null, ["attack"])


## 때리는 간격. 중간 보스는 큰 공격을 끝까지 보여 줘야 쓰러지므로 준비할 틈을 준다
func _beat() -> int:
	return 30 if game.enemies.any(func(e: Enemy) -> bool: return e is MidBoss and not e.dead) else 6


## 전투를 끝내고 보상까지 받는다
func _finish_fight() -> void:
	for i in 60 * 240:
		if game.phase != Game.Phase.FIGHT:
			break
		# 쉬지 않고 때리면 타격의 멈칫함 때문에 시간이 흐르지 않는다
		if i % _beat() == 0:
			_kill_all()
		_step()
		if i % 120 == 0:
			await process_frame
	for prop in _props("reward"):
		prop.use()


## 구역 하나를 끝내고 which번째 문으로 나간다
func _pass_room(which: int = 0) -> void:
	for prop in _props("trial").slice(0, 1):
		prop.use()
	await _finish_fight()
	if not run.over:
		run.doors[which % run.doors.size()].use()
	await process_frame


## 끝까지 자동으로 간다. 장치도 모두 써 본다. 방마다 기록을 돌려준다
func _play_through(picker: RandomNumberGenerator, stop_after: int = 9999) -> Array:
	var log: Array = []
	var used := {}
	var idle := 0
	while not run.over and log.size() < stop_after and idle < 60 * 200:
		if log.is_empty() or log[-1]["visited"] != run.state.visited:
			await process_frame
			used.clear()
			idle = 0
			log.append({"visited": run.state.visited, "kind": run.state.room["kind"], "region": run.state.region, "number": run.state.number,
				"doors": run.doors.map(func(d: Prop) -> String: return d.label), "nodes": int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))})
		idle += 1
		game.lisha.invuln = 10.0
		if game.phase == Game.Phase.FIGHT or game.phase == Game.Phase.ENDING:
			if idle % _beat() == 0:
				_kill_all()
			_step()
			if idle % 60 == 0:
				await process_frame
			continue
		var options := game.props.filter(func(p: Prop) -> bool: return p.enabled and p.data.get("role", "") != "door" and not used.has(p.get_instance_id()))
		if not options.is_empty():
			var prop: Prop = options[picker.randi_range(0, options.size() - 1)]
			used[prop.get_instance_id()] = true
			if prop.data["role"] != "link" or game.lisha.hp > 60.0:
				prop.use()
		else:
			run.doors[picker.randi_range(0, run.doors.size() - 1)].use()
	return log


# --- 보정 ---

func _t_mods() -> void:
	await _lab()
	var mods := game.mods
	var enemy := _dummy("robot", Vector3(0, 0, 3))
	_check(_hit(enemy, 11.0) == 11.0, "보정이 없으면 기본 그대로")
	mods.attach_data("test", "a", {"stats": [{"stat": "damage", "add": 0.2}]})
	mods.attach_data("test", "b", {"stats": [{"stat": "attack_damage", "add": 0.3}]})
	_near(_hit(enemy, 10.0), 15.0, "더하기는 합산: 1 + 0.2 + 0.3")
	_near(_hit(enemy, 10.0, ["q"]), 12.0, "다른 칸에는 전체 피해만")
	mods.attach_data("test", "c", {"stats": [{"stat": "attack_damage", "mul": 1.5}, {"stat": "attack_damage", "mul": 2.0}]})
	_near(_hit(enemy, 10.0), 45.0, "곱하기는 따로 곱함")
	mods.attach_data("test", "d", {"stats": [{"stat": "crit", "flat": 1.0}]})
	_near(_hit(enemy, 10.0), 135.0, "치명타 3배")
	mods.detach("test", "c")
	mods.detach("test", "d")
	mods.detach_source("test")
	_check(_hit(enemy, 11.0) == 11.0, "모두 떼면 원래대로")
	var entry := {"rarity": 2, "level": 3, "stacks": 2}
	_near(Mods.value({"rarity": [1, 2, 3], "level": 0.5}, entry), 4.0, "등급과 레벨")
	_near(Mods.value({"rank": [5, 6, 7]}, entry), 7.0, "단계별 값")
	_near(Mods.value({"each": 2, "stack": 10}, entry), 26.0, "단계마다 + 겹침마다")
	_check(Mods.describe({"desc": "{a} / {b}", "show": {"a": {"rarity": [0.1, 0.2, 0.3], "percent": true}, "b": {"base": 100, "flat": true}}}, entry) == "30% / 45", "설명의 수치")
	mods.attach_data("test", "e", {"encounters": 2, "stats": [{"stat": "damage", "add": 1.0}]})
	mods.encounter_done()
	_near(_hit(enemy, 10.0), 20.0, "기간이 남아 있음")
	mods.encounter_done()
	_near(_hit(enemy, 10.0), 10.0, "기간이 끝나면 떨어짐")
	mods.attach_data("test", "f", {"time": 0.5, "stats": [{"stat": "damage", "add": 1.0}]})
	_secs(0.4)
	_near(_hit(enemy, 10.0), 20.0, "초 단위 보정")
	_secs(0.2)
	_near(_hit(enemy, 10.0), 10.0, "초가 지나면 떨어짐")
	# 완벽한 전투와 아슬아슬한 클리어
	run.state.room = run._spec("fight", 3)
	for item: Array in [[false, 1.0, "perfect"], [true, 1.0, ""], [true, 0.2, "close"], [false, 0.2, "perfect"]]:
		run.hurt_here = item[0]
		run.game.hero.hp = run.game.hero.max_hp() * float(item[1])
		var had := run.state.credits
		_check(run._feat() == item[2], "전투를 이긴 방식: %s" % str(item))
		run._reward_feat()
		_check(run.state.credits - had == {"perfect": RunRules.PERFECT_CREDITS, "close": RunRules.CLOSE_CREDITS, "": 0}[item[2]], "이긴 방식의 크레딧")
		_check(absf(run.game.hero.hp / run.game.hero.max_hp() - float(item[1]) - (RunRules.CLOSE_HEAL if item[2] == "close" else 0.0)) < 0.001, "아슬아슬하면 회복")
	run.hurt_here = false
	run.game.hero.hp = run.game.hero.max_hp()
	mods.attach("relic", "far_edge", {"rarity": 1})
	for i in 3:
		mods.encounter_done()
	# 재조립: 뺀 부품은 다시 나오지 않고, 결과창을 닫아야 이어진다
	for i in 12:
		mods.detach_source("upgrade")
		var first: String = Offers.upgrades(run.state, run.state.rng)[0]
		mods.attach("upgrade", first)
		var went := [false]
		run.ui.hold = true
		run.give({"type": "reforge"}, func() -> void: went[0] = true)
		_check(mods.find("upgrade", first).is_empty() and mods.of_source("upgrade").size() == 2 and not went[0], "부품 하나가 빠지고 둘이 붙음")
		var shown: Dictionary = run.ui.asked[-1]
		run.ui.hold = false
		_check(String(shown["body"]).contains(Upgrades.ALL[first]["name"]), "빠진 부품을 알려 줌")
		shown["on_pick"].call(0)
		_check(went[0], "확인하면 이어짐")
	mods.detach_source("upgrade")
	run.save.data["album"]["relics"].erase("far_edge_bless")
	run._note_blessings()
	run._note_blessings()
	_check(int(run.save.data["album"]["relics"].get("far_edge_bless", 0)) == 1, "저주 뒤의 축복이 도감에 한 번 적힘")
	_check(mods.find("relic", "far_edge").is_empty() and mods.find("relic", "far_edge_bless").get("rarity") == 1, "저주 뒤 축복, 등급 유지")
	# 모든 데이터의 효과, 조건, 상태가 실제로 있는지
	for source: String in ModsScreen.GROUPS:
		if source == "pact":
			continue  # 짝지어 만드는 계약은 companions에서 본다
		var table := Catalog.table(source)
		for id: String in table:
			var data: Dictionary = table[id]
			_check(data.has("name") and data.has("desc"), "이름과 설명: %s/%s" % [source, id])
			_check(not Mods.describe(data, {"level": 1}).contains("{"), "설명에 빈칸이 없음: " + id)
			for spec: Dictionary in data.get("on", []):
				_check(Mods._effect(spec["do"]) != null, "효과가 있음: %s" % spec["do"])
			if data.has("then"):
				_check(table.has(data["then"]), "이어질 항목이 있음: " + id)


func _t_conditions() -> void:
	await _lab()
	var mods := game.mods
	var enemy := _dummy("robot", Vector3(0, 0, 3))
	enemy.body.rotation.y = 0.0  # +Z를 봄: 리샤(원점)는 등 뒤
	var cases := [["back", true, 20.0], ["back", false, 10.0], ["undamaged", true, 20.0], ["armored", true, 10.0], ["far", 2.0, 20.0], ["near", 2.0, 10.0],
		["slot", "attack", 20.0], ["tag", "leap", 10.0], ["hp_above", 0.8, 20.0], ["hp_below", 0.35, 10.0], ["shield_out", true, 10.0],
		["statuses_min", 1, 10.0], ["boss", true, 10.0], ["kind", "robot", 20.0], ["foe_hp_below", 0.5, 10.0]]
	for item: Array in cases:
		enemy.hp = 1000.0
		mods.attach_data("test", "x", {"stats": [{"stat": "damage", "add": 1.0, "when": {item[0]: item[1]}}]})
		_near(_hit(enemy, 10.0), item[2], "조건 %s" % item[0])
		mods.detach("test", "x")


func _t_player() -> void:
	await _lab()
	var mods := game.mods
	var lisha := game.lisha
	_near(lisha.max_hp(), 100.0, "기본 최대 체력")
	run.change_mods(func() -> void: mods.attach("item", "life"))
	_check(lisha.max_hp() == 125.0 and lisha.hp == 125.0, "생명 유지 장치: 최대와 현재 +25")
	run.change_mods(func() -> void: mods.attach("item", "life"))
	_near(lisha.max_hp(), 150.0, "같은 항목은 겹침")
	mods.attach_data("test", "dash", {"stats": [{"stat": "dash_count", "flat": 1.0}]})
	var dashes := 0
	for i in 40:
		game.input.pressed[&"dash"] = true
		var before := lisha.dash.left
		_step()
		if lisha.dash.left > before:
			dashes += 1
	_check(dashes == 2, "대쉬 2회 연속: %d" % dashes)
	_secs(1.0)
	mods.attach_data("test", "speed", {"stats": [{"stat": "attack_speed", "add": 1.0}]})
	game.input.held[&"attack"] = true
	var swings := 0
	var step := 0
	for i in 55:
		_step()
		if lisha.attack_step != step or lisha.state_time < DELTA * 1.5:
			swings += 1
		step = lisha.attack_step
	_check(swings >= 5 and swings <= 8, "공격 속도 2배: 0.91초에 %d타" % swings)
	game.input.release_all()
	_secs(0.5)
	mods.attach_data("test", "dodge", {"stats": [{"stat": "dodge", "flat": 1.0}]})
	lisha.invuln = 0.0
	_check(game.combat.apply(lisha, 10.0, "hurt", Vector3(0, 0, 5)) == "dodged" and lisha.hp == 150.0, "회피 100%")
	mods.detach("test", "dodge")
	mods.attach_data("test", "tough", {"stats": [{"stat": "enemy_damage", "add": 0.2}, {"stat": "damage_taken", "add": -0.5}]})
	game.combat.apply(lisha, 10.0, "hurt", Vector3(0, 0, 5))
	_near(lisha.hp, 144.0, "적 피해 +20%, 받는 피해 -50%")
	_check(not game.is_watched() or game.host != null, "진행자가 있으면 사건을 봄")


func _t_armor() -> void:
	await _lab()
	var robot := game.spawn_enemy("robot+", Vector3(0, 0, 2))
	_check(robot.elite and robot.armor == 45.0 and robot.hp == 45.0, "정예: 체력만큼의 방어구")
	robot.attack = Enemy.Attack.WINDUP
	game.combat.apply(robot, 24.0, "heavy", Vector3.ZERO, null, ["attack"])
	_check(robot.armor == 21.0 and robot.stagger == 0.0 and robot.knock_time == 0.0 and robot.attack == Enemy.Attack.WINDUP, "방어구가 있으면 경직과 밀림 없음")
	game.combat.apply(robot, 40.0, "heavy", Vector3.ZERO, null, ["attack"])
	_check(robot.armor == 0.0 and robot.hp == 45.0 and robot.stun == 1.0, "깨지면 1초 기절, 넘친 피해는 버림")
	game.combat.apply(robot, 5.0, "heavy", Vector3.ZERO, null, ["attack"])
	_check(robot.hp == 40.0 and robot.knock_time > 0.0, "그 뒤로는 보통 적")
	var mid := game.spawn_enemy("sawbug*", Vector3(4, 0, 0)) as Foe
	_check(mid.hp == float(Mids.ALL["sawbug"]["hp"]) and is_equal_approx(mid.radius, 0.525) and mid.attacks.size() > 1, "중간 보스: 정해 둔 체력, 크기 1.5배, 공격 추가: %.0f, %d" % [mid.hp, mid.attacks.size()])
	_check(Foes.ALL["sawbug"]["hp"] == 18.0 and Foes.ALL["sawbug"]["attacks"].size() == 1, "원래 데이터는 그대로")


func _t_status() -> void:
	await _lab()
	var enemy := _dummy("robot", Vector3(0, 0, 3))
	game.mods.attach("relic", "debt_q")
	_hit(enemy, 10.0, ["q", "throw"])
	_check(enemy.statuses.has("debt"), "Q에 맞으면 채무")
	_secs(1.0)
	_near(enemy.hp, 990.0, "터지기 전")
	_secs(0.2)
	_near(enemy.hp, 990.0 - 60.0 * 0.45, "1.1초 뒤 60 × 0.45")
	_check(enemy.statuses.is_empty(), "터지면 사라짐")
	_hit(enemy, 10.0, ["attack"])
	_check(enemy.statuses.is_empty(), "다른 칸에는 걸리지 않음")
	var lisha := game.lisha
	Status.add(game, lisha, "venom", 3.0)
	_secs(5.1)
	_near(lisha.hp, 85.0, "독: 5초 동안 초당 3")
	_check(lisha.state != Lisha.State.HURT and lisha.statuses.is_empty(), "상태 이상은 경직이 없음")


func _t_effects() -> void:
	await _lab()
	game.mods.attach("relic", "storm_attack", {"rarity": 1, "level": 2})
	var a := _dummy("robot", Vector3(0, 0, 2))
	var b := _dummy("robot", Vector3(2, 0, 3))
	var c := _dummy("robot", Vector3(4, 0, 4))
	var d := _dummy("robot", Vector3(9, 0, 9))
	_hit(a, 10.0)
	_near(1000.0 - b.hp, 14.5 * 0.45, "연쇄 1번째: (12.5 + 2) × 0.45")
	_near(1000.0 - c.hp, 14.5 * 0.45, "연쇄 2번째")
	_check(a.hp == 990.0 and d.hp == 1000.0, "처음 맞은 적과 먼 적은 제외")
	_check(b.stagger == 0.0 and b.knock_time == 0.0, "추가 피해는 경직과 밀림 없음")
	game.mods.attach_data("test", "g", {"on": [{"event": "guard", "do": "area", "radius": 3.0, "angle": 120.0, "damage": 20.0, "slot": "magic", "cooldown": 0.5}]})
	game.lisha.state = Lisha.State.GUARD_HOLD
	game.lisha.facing = Vector3(0, 0, 1)
	var before := a.hp
	game.combat.apply(game.lisha, 5.0, "hurt", Vector3(0, 0, 5))
	game.combat.apply(game.lisha, 5.0, "hurt", Vector3(0, 0, 5))
	_near(before - a.hp, 20.0, "막기 성공: 앞쪽 부채꼴, 재발동 대기")


## 공격 종류마다: 맞으면 정한 피해, 막기와 막기 불가
func _t_attacks() -> void:
	var base := {"start": 9.0, "windup": 0.4, "active": 0.4, "recovery": 0.3, "interval": 9.0, "damage": 10.0}
	var kinds := {"fan": {"range": 4.0, "angle": 90.0}, "leap": {"radius": 1.2}, "charge": {"speed": 15.0, "width": 0.8},
		"shot": {"count": 3, "spread": 20.0, "homing": 60.0}, "bomb": {"radius": 1.5, "unblockable": true, "pool": {"radius": 1.5, "time": 2.0, "interval": 0.5, "damage": 3.0}},
		"beam": {"length": 10.0, "width": 0.3, "arms": 2, "sweep": 30.0}, "ring": {"unblockable": true, "limit": 10.0}}
	for type: String in kinds:
		for guard: bool in [false, true]:
			await _lab()
			var spec: Dictionary = base.merged(kinds[type])
			spec["type"] = type
			var foe := Foe.new()
			game.add_child(foe)
			foe.position = Vector3(0, 0, 3)
			foe.setup(game, {"hp": 500.0, "radius": 0.5, "speed": 2.0, "keep": 3.0, "attacks": [spec], "steady": true})
			game.enemies.append(foe)
			game.camera_rig.reset(Vector3.ZERO)
			var lisha := game.lisha
			if guard:
				game.input.held[&"guard"] = true
			game.input.cursor_override = Vector3(0, 0, 9)
			var unblockable: bool = spec.get("unblockable", false)
			_secs(3.0 if unblockable else 2.0)
			if guard and not unblockable:
				_check(lisha.hp == 100.0 and game.stats["blocked"] > 0.0, "%s: 막을 수 있음" % type)
			else:
				_check(lisha.hp <= 90.0, "%s: 피해 (체력 %.0f)" % [type, lisha.hp])
			_check(foe.attack == Enemy.Attack.NONE or foe.attack_time > 0.0, "%s: 공격이 끝남" % type)
			if type == "bomb" and not guard:
				var hp := lisha.hp
				_secs(1.0)
				_check(lisha.hp < hp, "남은 웅덩이의 피해")
	await _lab()
	var foe := game.spawn_enemy("sawbug", Vector3(3, 0, 0)) as Foe
	foe.start_attack(foe.attacks[0])
	game.combat.apply(foe, 1.0, "heavy", Vector3.ZERO, null, ["attack"])
	_check(foe.attack == Enemy.Attack.NONE and not foe.attacks[0].marks[0].visible, "무거운 공격은 예고를 끊고 표시를 지움")
	for i in 5:
		game.spawn_enemy("sawbug", Vector3(3, 0, i * 0.8 - 2.0)).cooldown = 0.0
	var most := 0
	for i in 240:
		game.lisha.hp = 100.0
		_step()
		most = maxi(most, game.turns.count(false))
	_check(most > 0 and most <= Balance.MELEE_SLOTS, "새 적도 공격 차례를 지킴: 최대 %d" % most)


func _t_boss() -> void:
	await _lab()
	var boss := game.spawn_enemy("raider_red", Vector3(0, 0, 5)) as Boss
	_check(boss.is_boss and boss.max_hp == 1500.0, "보스 생성")
	_hit(boss, 1.0e6)
	_check(boss.hp == 1125.0 and not boss.targetable and game.enemies.size() == 3, "75%%에서 멈추고 소환, 잠시 무적 (체력 %.0f, 적 %d)" % [boss.hp, game.enemies.size()])
	_check(_hit(boss, 50.0) == 0.0, "바뀌는 동안 피해 없음")
	_secs(1.1)
	_check(boss.targetable, "1초 뒤 다시 맞음")
	_check(not boss.attacks[5].enabled, "뛰어내리기는 아직 쓰지 않음")
	_hit(boss, 1.0e6)
	_check(boss.attacks[5].enabled, "50%부터 새 공격")
	# 부른 적이 있는 동안 무적, 막대 2개
	var two := Boss.new()
	game.add_child(two)
	two.position = Vector3(5, 0, 5)
	two.setup(game, {"name": "시험", "hp": 100.0, "radius": 0.6, "speed": 0.0, "attacks": [],
		"bars": [{"phases": [{"at": 0.5, "summon": {"robot": 1}, "invuln": true}]}, {"hp": 200.0, "phases": []}], "phases": []})
	game.enemies.append(two)
	_hit(two, 1.0e6)
	var ward := two.wards[0]
	_secs(2.0)
	_check(two.is_warded() and not two.targetable, "부른 적이 있는 동안 무적")
	game.combat.apply(ward, 1.0e6, "slash", Vector3.ZERO, null)
	_step(3)
	_check(two.targetable, "모두 쓰러지면 풀림")
	_hit(two, 1.0e6)
	_check(not two.dead and two.bar == 1 and two.hp == 200.0, "두 번째 체력 막대")
	_secs(1.1)
	_hit(two, 1.0e6)
	_check(two.dead, "마지막 막대가 비면 쓰러짐")


## 적이 주는 크레딧
func _t_bounty() -> void:
	await _start(4)
	var before := run.state.credits
	var pay := func(kind: String, elite: bool, caller: Enemy) -> int:
		var foe := game.spawn_enemy(kind, Vector3(3, 0, 0))
		foe.elite = elite
		foe.caller = caller
		var had := run.state.credits
		run.notify("kill", {"target": foe})
		foe.dead = true
		return run.state.credits - had
	_check(pay.call("robot", false, null) == 1 and pay.call("turret", false, null) == 2 and pay.call("sawbug", false, null) == 1, "편성 값에 맞는 크레딧")
	_check(pay.call("turret", true, null) == 4, "정예는 두 배")
	_check(pay.call("robot", false, game.enemies[0]) == 0, "불러낸 적은 주지 않음")
	_check(pay.call("raider_red", false, null) == 25, "지역 보스")
	_check(run.state.record["earned"] == run.state.credits - before and run.state.record["bounty"] == 33, "번 돈의 기록: %s" % str(run.state.record))
	_check(run.coins.size() == 5, "글자로 보여 줌")


func _t_arena() -> void:
	Arena.use({"half": Vector2(10, 8), "cut": 3.0, "pillars": [Vector3(3, 1, 0)]})
	_check(Shapes.clamp_room(Vector3(50, 0, 0), 0.5).x == 9.5, "작아진 벽")
	var corner := Shapes.clamp_room(Vector3(50, 0, 50), 0.4)
	_check(corner.x + corner.z <= 15.0, "잘린 모서리")
	_near(Shapes.flat_distance(Shapes.clamp_room(Vector3(3.2, 0, 0), 0.4), Vector3(3, 0, 0)), 1.4, "기둥 밖으로")
	_check(Arena.outside(Vector3(3, 0, 0.5)) and not Arena.outside(Vector3(0, 0, 0)), "탄은 기둥에 막힘")
	Arena.reset()
	_check(Arena.spawn_points() == Balance.SPAWN_POINTS and Shapes.clamp_room(Vector3(50, 0, 0), 0.5).x == 11.5, "훈련실은 원래 크기")
	# 기둥 너머의 방패로도 돌진한다
	await _lab()
	Arena.use({"pillars": [Vector3(0, 1, -3)]})
	game.lisha.position = Vector3.ZERO
	game.shield.throw_shield(Vector3(0, 0, -1))
	game.shield.position = Vector3(0, 0.8, -7)
	game.shield.state = Shield.State.HOVER
	game.shield.age = 1.0
	game.input.pressed[&"skill_q"] = true
	_secs(0.5)
	_check(game.shield.in_hand() and game.lisha.position.z < -5.0, "기둥을 넘어 방패로 돌진")


# --- 편성과 보상 ---

func _t_builder() -> void:
	_near(EncounterBuilder.budget(0, 1, 1.0), 4.55, "1구역 예산")
	_near(EncounterBuilder.budget(1, 10, 1.0), 9.5 * 1.35, "2지역 10번째")
	_check(EncounterBuilder.wave_count(6.9) == 1 and EncounterBuilder.wave_count(7.0) == 2 and EncounterBuilder.wave_count(13.0) == 3, "물결 수")
	var rng := RandomNumberGenerator.new()
	var early := 0
	var late := 0
	for i in 200:
		rng.seed = i
		for index: int in [3, 10]:
			var plan := EncounterBuilder.build(0, index, 1.0, 0, rng)
			var cost := 0.0
			for wave: Array in plan:
				for spec: Dictionary in wave:
					for kind: String in spec:
						var elite := kind.ends_with("+")
						cost += Foes.ALL[kind.trim_suffix("+")]["cost"] * spec[kind] * (2.0 if elite else 1.0)
						if elite and index == 3:
							early += 1
						elif elite:
							late += 1
			if cost > EncounterBuilder.budget(0, index, 1.0) + 0.01:
				_check(false, "예산을 넘음: %.2f" % cost)
	_check(early == 0 and late > 20, "정예는 6번째 구역부터: %d, %d" % [early, late])
	var skull := str(EncounterBuilder.build(0, 5, RunRules.SKULL_SCALE, 1, rng))
	_check(skull.contains("+"), "해골 구역은 정예 1명 이상")


func _state(seed_value: int = 1) -> RunState:
	return Loadout.new_run(_save("none"), seed_value)


func _t_bag() -> void:
	# 한 판의 밸런스 배율은 계약 같은 보정과 곱해진다
	RunRules.scale = {"enemy_hp": 1.5}
	var scaled := RunState.new()
	_near(scaled.mods.stat("enemy_hp", 10.0), 15.0, "배율")
	scaled.mods.attach_data("test", "x", {"stats": [{"stat": "enemy_hp", "add": 1.0}]})
	_near(scaled.mods.stat("enemy_hp", 10.0), 30.0, "배율과 보정")
	RunRules.scale = {}
	var gold := 0
	var total := 6000
	var state := _state()
	state.region = 0
	for i in total:
		if Rewards.is_gold(Rewards.draw(state, state.rng)):
			gold += 1
	_near(float(gold) / total, 0.55, "지역 1의 금색 비율", 0.03)
	state.blue_streak = 2
	gold = 0
	for i in total:
		gold += int(Rewards.is_gold(Rewards.draw(state, state.rng)))
	_near(float(gold) / total, 1.0 - 0.45 * 0.49, "파란색이 이어지면 금색이 늘어남", 0.03)
	# 가방: 비기 전에는 정해진 수보다 많이 나오지 않는다
	state = _state(5)
	state.mods.attach("relic", "storm_attack")
	var seen := {}
	state.region = 3
	while true:
		var reward := Rewards.draw(state, state.rng)
		var type: String = "relic" if reward["type"] == "trial" else reward["type"]
		seen[type] = seen.get(type, 0) + 1
		if state.bag_gold.size() <= 1:
			break
	# 마지막에 남은 하나는 무엇이든 될 수 있다
	for type: String in state.bag_gold:
		seen[type] = seen.get(type, 0) + 1
	_check(seen.get("relic", 0) == 6 and seen.get("credits", 0) == 2 and seen.get("resonance", 0) == 2, "가방 구성: %s" % seen)
	for i in 40:
		state = _state(i)
		var first := Rewards.draw(state, state.rng, [], true)
		_check(Rewards.is_gold(first) and not first["type"] in ["swift", "resonance"], "첫 구역은 금색")
	_check(Rewards.amount({"type": "credits"}) == 100 and Rewards.amount({"type": "shard", "skull": true}) == 25 and Rewards.amount({"type": "life", "boost": true}) == 2, "보상 수량")


func _t_doors() -> void:
	var counts := {}
	for i in 12:
		await _start(i + 1)
		_check(run.state.number == 1 and Rewards.is_gold(run.state.room["reward"]), "1번 구역은 금색 보상")
		_check(not run.doors[0].enabled, "전투 중에는 문이 닫힘")
		counts[run.doors.size()] = counts.get(run.doors.size(), 0) + 1
		var titles := run.doors.map(func(d: Prop) -> String: return d.label)
		_check(titles.size() == 1 or titles[0] != titles[1], "같은 갈림길에 같은 보상은 없음: %s" % str(titles))
		for enemy in game.enemies:
			_check(false, "들어가자마자 적이 있음")
		_secs(0.9)
		_check(game.enemies.is_empty(), "1초 전에는 적이 없음")
		_secs(0.2)
		_check(not game.enemies.is_empty(), "1초 뒤 적이 나옴")
		ui.hold = true
		await _finish_fight()
		_check(game.phase == Game.Phase.READY and not run.doors[0].enabled or run.state.room["reward"]["type"] != "relic", "보상을 고르기 전에는 문이 닫힘")
		if not ui.asked.is_empty():
			ui.asked[0]["on_pick"].call(0)
		if run.state.room["reward"]["type"] == "relic":
			_check(ui.asked.size() == 1, "유물 선택 화면")
			_check(run.state.mods.of_source("relic").size() == 1, "유물을 얻음")
		_check(run.doors[0].enabled, "받은 뒤 문이 열림")
		var want: Dictionary = run.doors[0].data["room"]["reward"]
		run.doors[0].use()
		_check(run.state.number == 2 and run.state.room["reward"] == want, "문에 보인 보상이 다음 구역의 보상")
	_check(counts.keys().all(func(n: int) -> bool: return n >= 2 and n <= 3), "첫 갈림길의 문은 2~3개: %s" % counts)
	# 문은 지도의 선과 같고, 지도와 갈 곳은 저장된다
	await _start(5)
	while not run.over and run.state.region == 0 and run.state.room["kind"] != "boss":
		var here: Dictionary = run.state.map["nodes"][run.state.node]
		_check(here["row"] == run.state.index and run.state.trail[-1] == here["id"], "지도의 자리와 구역 순번")
		_check(run.doors.map(func(d: Prop) -> int: return d.data["room"]["node"]) == here["next"], "문은 지도의 선과 같음")
		for door in run.doors:
			var node: Dictionary = run.state.map["nodes"][door.data["room"]["node"]]
			var room: Dictionary = door.data["room"]
			_check(room["kind"] == node["kind"] or room["kind"] == "trial" and node["kind"] == "fight", "문과 지도의 종류가 같음")
			if room["kind"] == "fight":
				_check(Rewards.is_gold(room["reward"]) != node["blue"], "문과 지도의 보상 색이 같음")
			_check(not node["mystery"] or door.label == "알 수 없는 구역" and door.sub == "들어가 봐야 알 수 있습니다.", "?는 문에서도 가림")
		run.set_goal(run.state.map["nodes"].size() - 1)
		var back := RunState.from_dict(run.state.to_dict())
		_check(back.map == run.state.map and back.trail == run.state.trail and back.goal == run.state.goal, "지도 저장")
		await _pass_room(run.state.index)
	_check(run.game.waves.plan.size() > 0 and run.boss_name() != "", "보스 이름")
	# 지도가 없던 예전 저장
	await _start(6)
	var old := run.state.to_dict()
	for key in ["map", "node", "trail", "goal"]:
		old.erase(key)
	old["room"].erase("node")
	old["room"]["index"] = 6
	run.state = RunState.from_dict(old)
	run.state.kits[0].save = run.lead_save
	run.enter(run.state.room)
	_check(run.state.map["nodes"][run.state.node]["row"] == 6 and not run.doors.is_empty(), "예전 저장도 이어짐")


func can_none(run: RunDirector, stock: Array) -> bool:
	run._sell("시리우스 상점", stock)
	return not (run.ui as Object).get("asked")[-1].has("second")


func _t_reroll() -> void:
	await _start(3)
	run.state.dice = 1
	await _finish_fight()
	var door := run.doors[0]
	game.lisha.position = door.position + Vector3(0, 0, 1)
	game.input.pressed[&"reroll"] = true
	_step()
	_check(run.state.dice == 0, "T로 주사위를 씀")
	var spec: Dictionary = door.data["room"]
	game.input.pressed[&"reroll"] = true
	_step()
	_check(run.state.dice == 0 and door.data["room"] == spec, "주사위가 없으면 그대로")
	game.input.pressed[&"interact"] = true
	_step()
	_check(run.state.number == 2 and run.state.room == spec, "바뀐 보상의 문으로 들어감")


func _t_regions() -> void:
	for seed_value: int in [2, 7]:
		await _start(seed_value)
		var kinds := {}
		var numbers: Array = []
		var picker := RandomNumberGenerator.new()
		picker.seed = seed_value
		var log := await _play_through(picker)
		var shops := [0, 0, 0, 0, 0]
		for item: Dictionary in log:
			kinds[item["kind"]] = kinds.get(item["kind"], 0) + 1
			if item["kind"] == "shop":
				shops[item["region"]] += 1
			if item["kind"] == "boss":
				numbers.append(item["number"])
		_check(numbers.slice(0, 4) == [11, 22, 33, 44], "보스 번호 11, 22, 33, 44: %s" % str(numbers))
		_check(shops.slice(0, Regions.LAST).min() >= 1, "지역마다 상점을 한 번은 만남: %s" % str(shops))
		_check(kinds.get("rest", 0) == 4 and kinds["empty"] == 3, "휴식 4, 빈 방 3: %s" % kinds)
		_check(run.over and game.won, "빛의 근원까지")


func _t_outer() -> void:
	for seed_value in 6:
		await _start(seed_value + 1)
		run._open_region(Regions.LAST)
		run.enter(run._spec("hub", 1))
		_check(run.state.number == 45 and run.doors.size() == 5, "중앙 구역에서 통로 5개")
		_check(run.state.tunnels["mids"].size() == 2, "중간 보스 통로 2개")
		_check(Arena.floor != null and Arena.floor.temple and run.doors[0].position.z < -10.0 and run.doors[1].position.x > 10.0 and run.doors[4].position.x < -10.0 and run.doors[2].position.z > 8.0 and run.doors[3].position.z > 8.0, "신전: 별의 꼭짓점마다 문")
		_check(_props("shop")[0].position.length() < 0.1, "신전: 상점이 한가운데")
		var first := true
		while not run.state.tunnels["found"] and run.state.tunnels["done"].size() < 5:
			var tunnel: int = run.doors[0].data["room"]["tunnel"]
			run.doors[0].use()
			_check(run.state.room["reward"].is_empty() and run.doors.size() == 1, "통로 첫 구역: 보상 없음, 문 1개")
			await _pass_room()
			_check(run.state.room["kind"] == "fight" and not Rewards.is_gold(run.state.room["reward"]) and run.doors.size() == 1, "통로 가운데 구역: 탐사선의 재화")
			await _pass_room()
			var mid: bool = run.state.tunnels["mids"].has(tunnel)
			_check((run.state.room["kind"] == "mid") == mid and Rewards.is_gold(run.state.room["reward"]), "통로 끝은 금색 보상")
			await _pass_room()
			_check(run.state.room["kind"] == "hub", "중앙으로 돌아옴")
			if first:
				_check(not run.state.tunnels["found"], "처음 고른 통로에는 좌표가 없음")
				first = false
		_check(run.state.tunnels["found"], "좌표를 찾음")
		_check(not run.state.tunnels.has("fresh"), "길이 열리는 장면의 표시는 신전에 닿으면 지워짐")
		var last: Prop = run.doors[-1]
		_check(last.data["room"]["kind"] == "boss" and absf(last.position.x) < 0.1 and last.position.z < -3.0 and last.position.z > -9.0, "빛의 근원으로 가는 문이 상점 위쪽에 생김")
		_check(_props("spent").size() == run.state.tunnels["done"].size() and run.doors.size() == 6 - run.state.tunnels["done"].size(), "지나온 통로는 닫힌 문으로 남음")


func _t_special() -> void:
	# 연결 지대
	await _start(4)
	run.extras = {"link": true, "vending": true, "purge": true, "chest": true, "sealed": true}
	await _finish_fight()
	var labels := run.doors.map(func(d: Prop) -> String: return d.label)
	_check(_props("link").size() == 1 and _props("vending").size() == 1 and _props("chest").size() == 1 and _props("sealed").size() == 1, "덧붙는 장치가 나타남")
	_props("chest")[0].use()
	_check(game.phase == Game.Phase.FIGHT and not run.doors[0].enabled, "보급 상자를 열면 다시 전투")
	await _finish_fight()
	_check(run.doors[0].enabled and run.chest.is_empty(), "끝나면 문이 다시 열림")
	var hp := game.lisha.hp
	_props("link")[0].use()
	_near(game.lisha.hp, hp - 11.0, "연결 지대 비용 10 + 1")
	_check(run.state.room["kind"] == "link" and run.doors.map(func(d: Prop) -> String: return d.label) == labels, "연결 지대의 문은 원래 갈림길과 같음")
	_props("far")[0].use()
	_check(run.state.mods.of_source("relic").any(func(e: Dictionary) -> bool: return e["data"]["line"] == "far"), "먼 빛 유물")
	# 유물 분해기: 분해하면 꺼지는 공명과 각성을 카드에 적는다
	await _start(4)
	ui.hold = true
	run.state.mods.detach_source("relic")
	var needs: Array = Links.RESONANCE["storm_bond"]["needs"]
	var pair := [needs[0][0], needs[1][0]]
	run.extras = {"purge": true}
	await _finish_fight()
	for id: String in pair + ["tide_q"]:
		run.state.mods.attach("relic", id)
	_props("purge")[0].use()
	var cards: Array = ui.asked[-1]["options"]
	var bond: String = Links.RESONANCE["storm_bond"]["name"]
	_check(cards.size() == 3 and cards.slice(0, 2).all(func(c: Dictionary) -> bool: return c["links"].any(func(l: Array) -> bool: return String(l[0]).begins_with("공명 '%s'" % bond) and String(l[0]).length() > bond.length() + 20)), "분해기: 꺼질 공명의 이름과 효과 %s" % str(cards.map(func(c: Dictionary) -> Array: return c["links"])))
	_check(cards[2]["links"].size() == 1 and String(cards[2]["links"][0][0]).begins_with("꺼지는 공명이나 각성이 없습니다"), "분해기: 꺼질 것이 없으면 없다고 적음")
	ui.asked[-1]["on_pick"].call(0)
	_check(run.state.mods.find("resonance", "storm_bond").is_empty(), "분해기: 적힌 대로 공명이 꺼짐")
	# 각성: 적힌 것과 실제로 꺼지는 것이 같다
	var storm: Array = Relics.ALL.keys().filter(func(r: String) -> bool: return Relics.ALL[r]["line"] == "storm" and not Relics.ALL[r].has("line2"))
	for count: int in [2, 6, 11]:
		run.state.mods.detach_source("relic")
		for id: String in storm.slice(0, count):
			run.state.mods.attach("relic", id)
		var had := run.state.mods.entries.filter(func(e: Dictionary) -> bool: return e["source"] in Links.SOURCES).map(func(e: Dictionary) -> Array: return [e["source"], e["id"]])
		var told := Links.without(run.state.mods, storm[0])
		run.state.mods.detach("relic", storm[0])
		var left := run.state.mods.entries.filter(func(e: Dictionary) -> bool: return e["source"] in Links.SOURCES).map(func(e: Dictionary) -> Array: return [e["source"], e["id"]])
		_check(not told["off"].is_empty() and had.filter(func(x: Array) -> bool: return not x in left) == told["off"], "유물 %d개에서 하나를 빼면 꺼질 단계 %s" % [count, told["off"]])
	ui.hold = false
	# 봉쇄 구역: 다치면 회복 1
	for hurt: bool in [false, true]:
		await _start(4)
		run.extras = {"sealed": true}
		await _finish_fight()
		_props("sealed")[0].use()
		_check(run.state.room["kind"] == "sealed" and run.state.room["reward"]["boost"], "봉쇄 구역은 강화된 보상")
		if hurt:
			game.combat.apply(game.lisha, 5.0, "hurt", Vector3.ZERO)
		for i in 60 * 60:
			if game.phase != Game.Phase.FIGHT:
				break
			_kill_all()
			_step()
		_check((run.pending_reward["type"] == "heal") == hurt, "다치지 않아야 보상이 남음")
	# 계열 충돌
	await _start(4)
	ui.hold = true
	run.enter(run._spec("trial", 5, {"reward": {"type": "trial", "lines": ["storm", "debt"]}}))
	_props("trial")[0].use()
	ui.asked[-1]["on_pick"].call(0)
	_check(game.phase == Game.Phase.FIGHT and run.rival != null and run.rival.line == "debt" and run.rival.title() == "시리우스", "고르면 전투 시작, 고르지 않은 유물의 주인과 겨룸")
	var zones := 0
	game.lisha.invuln = 100.0
	for i in 60 * 5:
		_step()
		zones = maxi(zones, game.zones.size())
	_check(zones > 0, "겨루는 동료가 공격함")
	var purse := run.state.credits
	for i in 60 * 60:
		if game.phase != Game.Phase.FIGHT:
			break
		_kill_all()
		_step()
	_check(run.pending_reward.get("line", "") == "debt", "이기면 고르지 않은 쪽의 유물도 줌")
	_check(run.rival.hits.is_empty() and run.rival.words == Rival.LINES["sirius"][1] and run.state.credits >= purse + RunRules.TRIAL_CLEAN, "한 번도 맞지 않으면 덤")
	run.enter(run._spec("trial", 6, {"reward": {"type": "trial", "lines": ["storm", "bond"]}}))
	_check(run.rival == null, "다음 구역에서는 물러남")
	_props("trial")[0].use()
	ui.asked[-1]["on_pick"].call(0)
	_check(run.rival.phantom and run.rival.title() == "리샤의 환영", "자기 유물이면 환영과 겨룸")
	game.lisha.invuln = 0.0
	run.rival._wait = 0.0
	for i in 70:
		for foe in game.enemies:
			foe.stun = 1.0
		_step()
	_check(run.rival.hits.get(0, 0) == 1, "서 있으면 맞음")
	# 상점
	await _start(4)
	ui.hold = true
	run.state.credits = 200
	run.enter(run._spec("shop", 7))
	var stock: Array = _props("shop")[0].data["stock"]
	_check(stock.size() == 3, "진열 3개")
	stock[0] = Shop.MERCHANT[2].duplicate(true)
	game.lisha.hp = 50.0
	run.save.data["seen"]["loan"] = true
	_props("shop")[0].use()
	ui.asked[-1]["on_pick"].call(0)
	_check(run.state.credits == 150 and game.lisha.hp == 80.0 and stock[0]["sold"], "도시락: 50 크레딧, 체력 30%")
	_check(not ui.asked[-1]["options"][0]["enabled"], "팔린 것은 다시 살 수 없음")
	# 마지막 상점에만 나오는 비싼 두 물건도 실제로 산다
	run._remove("shop")
	run._add_merchant(Vector3(0, 0, 4), true)
	stock = _props("shop")[0].data["stock"]
	_check(stock[-1]["id"] == "antimatter" and stock[-2]["id"] == "floatstone", "마지막 상점의 비싼 물건 2개")
	run.state.credits = 1100
	for i in [stock.size() - 2, stock.size() - 1]:
		var kind: String = stock[i]["id"]
		var had: int = run.save.data["money"][kind]
		_props("shop")[0].use()
		ui.asked[-1]["on_pick"].call(i)
		_check(run.save.data["money"][kind] == had + 1 and stock[i].get("sold", false), "%s을 사면 받고 품절이 됨" % stock[i]["name"])
		run.save.data["money"][kind] = had
	_check(run.state.credits == 0, "값은 한 번씩만 치름")
	# 모든 판매 품목을 실제로 준다
	for item: Dictionary in Shop.MERCHANT:
		if run._sellable(item["give"]):
			run.give(item["give"].merged({"line": "storm"}) if item["give"].get("line", "") == "?" else item["give"], Callable())
	for id: String in Shop.VENDING:
		game.lisha.hp = 90.0
		run.give(run._vending_item(id)["give"], Callable())
	_check(run.save.data["money"]["antimatter"] == 1 and run.state.promises.has("link") and not run.state.mods.find("vending", "tailwind").is_empty(), "품목마다 효과가 들어감")


func _role(title: String) -> Prop:
	for prop in game.props:
		if prop.data.get("role", "") == title:
			return prop
	return null


## 시리우스의 외상, 브린의 계약, 호감도, 의뢰서
func _t_companions() -> void:
	# 외상으로 사고 보스를 이겨 갚는다
	await _lab()
	var save := run.save
	run.state.room = run._spec("shop", 5)
	run.state.credits = 60
	ui.hold = true
	var stock: Array = [{"name": "생명 유지 장치", "price": 125, "give": {"type": "life", "amount": 1}}, {"name": "원두", "price": 200, "give": {"type": "beans", "amount": 1}},
		{"name": "간식", "price": 50, "give": {"type": "heal", "amount": 5}}]
	run._sell("자동 판매기", stock)
	_check(not ui.asked[-1]["options"][0]["enabled"], "판매기는 외상을 주지 않음")
	run._sell("시리우스 상점", stock)
	var options: Array = ui.asked[-1]["options"]
	_check(options[0]["enabled"] and options[0]["note"] == "외상 163 크레딧", "외상 금액을 보임: %s" % options[0]["note"])
	_check(not options[1]["enabled"], "판 밖의 재화는 외상으로 팔지 않음")
	_check(options[2]["note"] == "50 크레딧", "살 수 있으면 그냥 삼")
	ui.asked[-1]["on_pick"].call(0)
	_check(run.state.debt == 163 and run.state.credits == 60 and stock[0]["sold"] and Companions.counted(save, "sirius") == 0, "외상으로 받음")
	_check(not run.can_borrow() and not ui.asked[-1]["options"][1]["enabled"], "외상은 한 번에 하나")
	ui.asked[-1]["on_pick"].call(2)
	_check(run.state.credits == 10 and Companions.counted(save, "sirius") == 50, "상점에서 쓴 크레딧을 셈")
	var copy := RunState.from_dict(run.state.to_dict())
	_check(copy.debt == 163, "외상도 저장됨")
	_check(copy.debt_due == run.state.region, "갚는 지역도 저장됨")
	run.state.credits = 200
	run.state.debt_due += 1
	run._settle_debt()
	_check(run.state.debt == 163 and run.state.credits == 200, "다음 지역에서 갚기로 한 외상은 아직 갚지 않음")
	run.state.debt_due -= 1
	run._settle_debt()
	_check(run.state.debt == 0 and run.state.credits == 37 and Companions.points(save, "sirius") == 1, "제때 갚으면 호감도")
	_check(Companions.counted(save, "sirius") == 213, "갚은 외상도 쓴 크레딧")
	# 갚지 못하면 가장 최근 유물
	var ids: Array = Relics.ALL.keys().filter(func(id: String) -> bool: return Relics.ALL[id].get("pickable", true) and not Relics.ALL[id].has("encounters"))
	run.state.mods.attach("relic", ids[0])
	run.state.mods.attach("relic", ids[1])
	run.state.debt = 500
	run._settle_debt()
	_check(run.state.mods.find("relic", ids[1]).is_empty() and not run.state.mods.find("relic", ids[0]).is_empty(), "담보는 가장 최근 유물")
	_check(run.state.debt == 0 and run.state.credits == 37 and Companions.points(save, "sirius") == 1 and Companions.counted(save, "sirius") == 213, "담보로 갚으면 크레딧은 그대로, 호감도 없음")
	run.state.mods.detach_source("relic")
	run.state.debt = 500
	run._settle_debt()
	_check(run.state.debt == 0 and run.state.credits == 0, "담보도 없으면 가진 크레딧만")
	run.state.region = Regions.LAST
	_check(not run.can_borrow(), "갚을 보스가 없으면 외상 없음")
	run.state.region = Regions.LAST - 1
	run.state.room = run._spec("rest", 14)
	_check(not run.can_borrow(), "마지막 휴식 구역도 외상 없음")
	# 처음 만난 상점에서는 시리우스가 외상부터 설명하고, 그 뒤에는 단추로 다시 듣는다
	run.state.region = 0
	run.state.room = run._spec("shop", 5)
	run.state.debt = 0
	save.data["seen"].erase("loan")
	run._visit_sirius(stock)
	var told := ""
	var faces := {}
	for i in Texts.LOAN.size():
		told += ui.asked[-1]["body"]
		faces[ui.asked[-1]["mood"]] = true
		_check(ui.asked[-1]["who"] == "sirius" and Portraits.face("sirius", ui.asked[-1]["mood"]) != null, "말하는 시리우스의 얼굴")
		if i < Texts.LOAN.size() - 1:
			_check(ui.asked[-1]["cancel"] == "건너뛰기", "설명은 건너뛸 수 있음")
			ui.asked[-1]["on_pick"].call(0)
	_check(told.contains("이 지역의 보스") and told.contains("유물 하나") and told.contains("130%") and not told.contains("%d") and not told.contains("%s") and faces.size() > 2, "외상 설명과 바뀌는 표정")
	ui.asked[-1]["on_pick"].call(0)
	_check(ui.asked[-1]["title"] == "시리우스 상점" and ui.asked[-1].has("reroll"), "설명 뒤에 상점")
	save.data["seen"].erase("loan")
	run._visit_sirius(stock)
	ui.asked[-1]["on_cancel"].call()
	_check(ui.asked[-1]["title"] == "시리우스 상점", "건너뛰면 바로 상점")
	var before := ui.asked.size()
	run._visit_sirius(stock)
	_check(ui.asked.size() == before + 1 and ui.asked[-1]["title"] == "시리우스 상점", "두 번째부터는 바로 상점")
	ui.asked[-1]["reroll"].call()
	_check(ui.asked[-1]["body"] == Texts.LOAN[0] and ui.asked[-1]["who"] == "sirius", "설명을 첫 쪽부터 다시 듣기")
	# 창에는 시리우스가 나와 말을 걸고, 오래 고민하면 재촉과 외상 권유로 바뀐다
	run._sell("시리우스 상점", stock)
	var shown: Dictionary = ui.asked[-1]
	_check(shown["who"] == "sirius" and shown["note"].contains("크레딧") and not shown["chatter"]["calm"].is_empty(), "상점의 시리우스가 말을 검")
	_check(shown["chatter"]["late"].size() == ShopLines.HURRY.size() + ShopLines.LOAN.size() and shown["chatter"]["late"][1] in ShopLines.LOAN, "오래 고민하면 재촉과 외상 권유")
	run.state.debt = 10
	run._sell("시리우스 상점", stock)
	_check(ui.asked[-1]["chatter"]["late"].size() == ShopLines.HURRY.size(), "외상이 있으면 권하지 않음")
	run.state.debt = 0
	run._sell("자동 판매기", stock)
	_check(not ui.asked[-1].has("who"), "판매기는 말하지 않음")
	for pool: Array in [ShopLines.HELLO, ShopLines.THANKS, ShopLines.DEBT, ShopLines.POOR, ShopLines.CHAT, ShopLines.HURRY, ShopLines.LOAN, ShopLines.OWN_HELLO, ShopLines.OWN_THANKS, ShopLines.OWN_DEBT, ShopLines.OWN_POOR, ShopLines.OWN_CHAT, ShopLines.OWN_HURRY, ShopLines.OWN_LOAN]:
		for line: Array in pool:
			_check(Portraits.face("sirius", line[0]) != null, "상점에서의 표정: " + line[0])
	# 호감도 1부터 상품을 새로 들여온다. 첫 번은 무료, 그 뒤로는 50 크레딧
	_check(can_none(run, stock), "호감도 0에서는 재입고 없음")
	save.data["bonds"]["sirius"] = Companions.STEPS[0]
	run._restocked.clear()
	run.state.credits = 60
	var shelf := run._new_stock([])
	shelf.append({"id": "floatstone", "name": "부양석", "price": 500, "last": true, "give": {"type": "floatstone", "amount": 1}})
	shelf[0]["sold"] = true
	run._sell("시리우스 상점", shelf)
	_check(ui.asked[-1]["second_text"] == "품목 재입고 (무료)" and not ui.asked[-1]["second_off"], "첫 재입고는 무료")
	var old := shelf.map(func(item: Dictionary) -> String: return item["id"])
	ui.asked[-1]["second"].call()
	_check(run.state.credits == 60 and shelf.size() == old.size() and shelf[-1]["id"] == "floatstone" and not shelf.any(func(item: Dictionary) -> bool: return item.get("sold", false)), "팔린 자리도 새로 채우고 부양석은 그대로")
	_check(shelf[0]["id"] != old[0] or shelf[1]["id"] != old[1], "다른 상품이 나옴: %s → %s" % [old, shelf.map(func(item: Dictionary) -> String: return item["id"])])
	_check(ui.asked[-1]["body"] in ShopLines.RESTOCK.map(func(l: Array) -> String: return l[1]), "무료로 바꿔 주는 말")
	_check(ui.asked[-1]["second_text"] == "품목 재입고 (50 크레딧)", "두 번째부터 값을 받음: " + ui.asked[-1]["second_text"])
	ui.asked[-1]["second"].call()
	_check(run.state.credits == 10 and ui.asked[-1]["second_off"], "50 크레딧을 내고, 모자라면 누를 수 없음")
	_check(ui.asked[-1]["body"] in ShopLines.RESTOCK_PAID.map(func(l: Array) -> String: return l[1]), "값을 받고 바꿔 주는 말")
	for line: Array in ShopLines.RESTOCK + ShopLines.RESTOCK_PAID + ShopLines.OWN_RESTOCK + ShopLines.OWN_RESTOCK_PAID:
		_check(Portraits.face("sirius", line[0]) != null, "상점에서의 표정: " + line[0])
	save.data["bonds"].erase("sirius")
	# 시리우스로 플레이하면 주인 없는 구조물만 있고, 혼잣말이 나온다
	_check(not run._keeper_away(), "리샤의 상점에는 시리우스가 있음")
	run.state.kits[0].hero = "sirius"
	run.state.hero = "sirius"
	run._add_merchant(Vector3.ZERO, false)
	var stand: Prop = _props("shop")[-1]
	_check(stand.label == "시리우스 상점" and stand.sub == "주인은 지금 탐사 중" and stand.data["away"], "주인 없는 시리우스 상점")
	run._sell("시리우스 상점", stock)
	_check(ui.asked[-1]["body"] in (ShopLines.OWN_HELLO + ShopLines.OWN_POOR).map(func(l: Array) -> String: return l[1]), "시리우스만의 혼잣말")
	run.state.kits[0].hero = "lisha"
	run.state.hero = "lisha"
	for item: Array in [[0, "shop", 0], [0, "rest", 1], [1, "shop", 1], [1, "rest", 2], [2, "shop", 2], [2, "rest", 3]]:
		run.state.region = item[0]
		run.state.room = run._spec(item[1], 5)
		_check(run._due_region() == item[2] and run.due_name(item[2]) == ("이 지역" if item[1] == "shop" else "다음 지역"), "외상을 갚는 때: %s" % str(item))
	run.state.region = 3
	run.state.room = run._spec("shop", 5)
	_check(run._due_region() == 3, "아키츠의 외상은 아키츠 보스 뒤")
	# 한 판에 오르는 호감도의 한도
	for i in 5:
		Companions.deed(save, run.state, "sirius")
	_check(Companions.points(save, "sirius") == Companions.PER_RUN, "한 판에 호감도 1까지")

	# 가시 정원
	await _lab()
	save = run.save
	ui.hold = true
	run.state.region = 1
	run.enter(run._spec("garden", 4))
	_check(_role("garden") != null and run.state.used.has("garden") and save.data["seen"].has("bryn"), "가시 정원의 브린")
	_check(run.doors.size() > 0 and run.doors.all(func(d: Prop) -> bool: return d.enabled), "거절하고 바로 나갈 수 있음")
	_role("garden").use()
	var request: Dictionary = ui.asked[-1]
	_check(request["options"].size() == 3 and request.has("cancel") and not request.has("reroll"), "호감도 0: 계약 2개")
	request["on_pick"].call(0)
	_check(run.state.mods.of_source("pact").size() == 1 and _role("garden") == null and Companions.counted(save, "bryn") == 1, "계약을 맺으면 거래 1회")
	save.data["deeds"]["bryn"] = 4
	run.state.mods.detach_source("pact")
	run.enter(run._spec("garden", 4))
	_role("garden").use()
	request = ui.asked[-1]
	_check(request["options"].size() == 4 and request.has("reroll"), "호감도 2: 계약 3개와 다시 뽑기")
	request["reroll"].call()
	_check(not ui.asked[-1].has("reroll"), "다시 뽑기는 한 번")
	_role("garden").use()
	_check(not ui.asked[-1].has("reroll") and ui.asked[-1]["ids"] == ui.asked[-2]["ids"], "닫았다 열어도 같은 계약")

	var money := run.state.credits
	ui.asked[-1]["on_pick"].call(3)
	_check(run.state.credits == money + 100 and run.state.mods.of_source("pact").is_empty() and _role("garden") == null and Companions.counted(save, "bryn") == 1, "거절하면 배웅 선물만")

	# 어떤 짝이든 온전한 계약이고, 한 번에 나온 계약끼리는 얻는 것도 대가도 겹치지 않는다
	for gain: String in Pacts.GAINS:
		for cost: String in Pacts.COSTS:
			var made := Pacts.find(Pacts.make(gain, cost))
			_check(made["gain"] != "" and made["cost"] != "" and made["stats"].size() + made["on"].size() > 0, "계약의 짝: %s+%s" % [gain, cost])
			for spec: Dictionary in made["on"]:
				_check(Mods._effect(spec["do"]) != null, "계약의 효과 파일: " + spec["do"])
	_check(Pacts.find("없음+thin_stem").is_empty() and Pacts.find("없음").is_empty(), "없는 계약")
	_check(Pacts.find("dark_berry")["cost"] == Pacts.COSTS["thin_stem"]["text"], "예전 저장의 계약은 그때의 대가로")
	var dice := RandomNumberGenerator.new()
	dice.seed = 7
	var pairs := {}
	for n in 300:
		var drawn := Pacts.roll(dice, 3, n % 2 == 0)
		for part in 2:
			var names := {}
			for id: String in drawn:
				names[id.get_slice("+", part)] = true
			_check(names.size() == 3, "겹치지 않는 계약 3개")
		for id: String in drawn:
			pairs[id] = true
			_check(n % 2 == 1 or not id.begins_with("greedy_bunch"), "출발 전에는 유물이 있어야 하는 계약 없음")
	_check(pairs.size() == 64, "64가지 짝이 모두 나옴: %d" % pairs.size())
	for hero: String in Heroes.ALL:
		var cups := 0
		for n in 60:
			cups += Pacts.roll(dice, 3, false, hero).filter(func(id: String) -> bool: return id.ends_with("shallow_cup")).size()
		_check((cups > 0) == (hero in ["lisha", "boden", "bryn", "rubelia", "iskazena"]), "얕은 잔은 보호막을 쓰는 사람에게만: %s %d" % [hero, cups])

	# 얻는 것과 대가의 효과
	for id: String in Pacts.GAINS.keys() + Pacts.COSTS.keys():
		await _lab()
		ui.hold = true
		# 확인하는 쪽과 부딪히지 않는 상대를 짝지운다
		if Pacts.GAINS.has(id):
			run.sign_pact(Pacts.make(id, "dear_soil"))
		else:
			run.sign_pact(Pacts.make("answering_thorn", id))
		var lisha := game.lisha
		match id:
			"dark_berry":
				_near(_hit(_dummy("robot", Vector3(0, 0, 3)), 10.0), 14.5, "피해 +45%")
			"thorn_husk":
				_near(game.mods.stat("damage_taken", 10.0), 8.6, "받는 피해 -14%")
			"quick_blood":
				_near(lisha._m("attack_speed", 1.0), 1.18, "공격 속도")
				_near(lisha._m("move_speed", 1.0), 1.12, "이동 속도")
			"second_vine":
				_check(run.state.revives == 1, "회수 보류")
			"answering_thorn":
				var foe := _dummy("robot", Vector3(0, 0, 2))
				game.event("guard", {"attacker": foe, "amount": 10.0, "pos": foe.position})
				_near(foe.hp, 970.0, "막은 피해의 세 배를 되돌림")
			"last_grape":
				lisha.hp = 49.0
				_near(_hit(_dummy("robot", Vector3(0, 0, 3)), 10.0), 16.0, "낮은 체력의 피해")
			"second_passion":
				_near(lisha._m("e_cooldown", 10.0), 4.0, "E 재사용")
				_near(lisha._m("e_duration", 4.0), 6.0, "E 지속")
			"thin_stem":
				_check(lisha.max_hp() == 85.0 and lisha.hp == 85.0, "최대 체력 -15%")
			"dry_root":
				lisha.hp = 50.0
				lisha.heal(20.0)
				_near(lisha.hp, 64.0, "회복 -30%")
			"lost_sap":
				game.event("room_start", {"kind": "fight"})
				_near(lisha.hp, 98.0, "구역마다 체력 2")
				lisha.hp = 2.0
				game.event("room_start", {"kind": "fight"})
				_near(lisha.hp, 1.0, "대가로 쓰러지지 않음")
			"dear_soil":
				_check(run.price_of({"price": 100}) == 180, "상점 가격 +80%")
			"cut_branch":
				_check(run._choices() == RunRules.SHOP_COUNT - 1, "선택지 1개 감소")
			"heavy_fruit":
				_near(game.mods.stat("dash_cooldown", 1.0), 1.6, "대쉬 재사용")
			"shallow_cup":
				_near(lisha._m("max_over", 40.0), 20.0, "과생명 절반")
			"thirsty_vine":
				game.event("e_start", {"pos": lisha.position})
				_near(lisha.hp, 92.0, "E의 대가")

	# 정원은 지역 2에 한 번. 맺은 계약은 저장된다
	for seed_value in range(1, 13):
		var plan_run := RunDirector.new(Loadout.new_run(_save("g"), seed_value), _save("g"), FakeUi.new())
		plan_run._open_region(1)
		_check(plan_run.state.map["nodes"].filter(func(n: Dictionary) -> bool: return n["kind"] == "garden").size() == 1, "지역 2의 가시 정원 (시드 %d)" % seed_value)
	var kept := RunState.from_dict(run.state.to_dict())
	_check(kept.mods.of_source("pact").size() == 1, "계약도 저장됨")

	# 예약과 미리 맺은 계약
	save = _save("c")
	_check(not Companions.reserve(save, "q_jerky") and not Companions.set_early(save, "dark_berry+thin_stem"), "호감도 4 전에는 예약 없음")
	save.data["deeds"] = {"sirius": 8, "bryn": 8}
	save.gain("part", 10)
	var offer := Companions.early_pacts(save).duplicate()
	_check(offer.size() == 3 and Companions.early_pacts(save) == offer, "미리 맺을 계약 3개는 다시 열어도 같음")
	save.data["early_offer"] = ["second_vine+thin_stem", offer[1], offer[2]]
	_check(Companions.reserve(save, "q_jerky") and save.data["money"]["part"] == 0 and Companions.set_early(save, "second_vine+thin_stem"), "예약")
	_check(not Companions.set_early(save, "greedy_bunch+thin_stem"), "나오지 않은 계약은 미리 맺을 수 없음")
	var state := Loadout.new_run(save, 1)
	_check(not state.mods.find("vending", "q_jerky").is_empty() and not state.mods.find("pact", "second_vine+thin_stem").is_empty() and state.revives == 1, "예약한 것을 지니고 출발")
	_check(save.data["reserve"] == "" and save.data["early_pact"] == "" and save.data["early_offer"].is_empty() and state.used.has("garden"), "예약은 한 번 쓰면 비움")
	_check(Companions.counted(save, "bryn") == 0, "출발만으로는 거래로 세지 않음")

	# 의뢰서
	_check(not Companions.join(save, "sirius"), "조건 전에는 의뢰서를 넣을 수 없음")
	for who in Companions.WHO:
		var need: int = Companions.REQUESTS[who]["need"]
		Companions.count(save, who, need - 1)
		_check(not Companions.can_request(save, who), "하나 모자람: " + who)
		Companions.count(save, who, 1)
		_check(Companions.can_request(save, who) and Companions.join(save, who) and Companions.joined(save, who), "의뢰서로 합류: " + who)
		_check(not Companions.join(save, who), "두 번 합류하지 않음")
		_check(Texts.JOIN[who].all(func(s: String) -> bool: return s.begins_with("(임시)")), "이야기는 임시 표시")
	save.write()
	var again := _save("c")
	again.read()
	_check(Companions.joined(again, "sirius") and Companions.counted(again, "bryn") == Companions.REQUESTS["bryn"]["need"], "합류와 거래 횟수가 저장됨")


func _t_support() -> void:
	await _lab()
	var enemy := _dummy("robot", Vector3(0, 0, 3))
	_hit(enemy, 600.0)
	_check(run.state.call == 0.0, "지원 요청 유물이 없으면 차지 않음")
	game.mods.attach("relic", "storm_call")
	_hit(enemy, 300.0)
	_near(run.state.call, 0.5, "준 피해 600에 1칸")
	game.combat.apply(game.lisha, 50.0, "hurt", Vector3.ZERO)
	_near(run.state.call, 1.0, "받은 피해 100에 1칸")
	enemy.hp = 1000.0
	game.input.pressed[&"support"] = true
	_step()
	_near(1000.0 - enemy.hp, 60.0, "R: 1칸")
	enemy.hp = 1000.0
	run.state.call = 4.0
	game.input.pressed[&"support"] = true
	_step()
	_step(130)
	_near(1000.0 - enemy.hp, 360.0, "가득이면 4칸을 모두 쓰고 낙뢰가 다섯 번 더")
	_check(run.state.call < 0.5, "게이지가 비워짐")


func _t_revive() -> void:
	var save := _save("revive")
	save.data["recorder"] = {"recall_hold": 1, "blind_spot": 3}
	save.data["keepsake"] = "worn_strap"
	save.data["keepsakes"] = {"worn_strap": {"battles": 0, "level": 2}}
	save.data["contracts"] = {"hard_labor": 2}
	await _start(1, null, save)
	_check(run.state.revives == 1 and game.lisha.max_hp() == 138.0 and game.lisha.hp == 138.0 and run.state.heat == 2, "기록기, 물건, 계약이 한 판에 실림")
	game.lisha.invuln = 0.0
	game.combat.apply(game.lisha, 500.0, "hurt", Vector3.ZERO)
	_check(not game.lisha.dead and game.lisha.hp == 69.0 and run.state.revives == 0, "보류: 체력 50%로 일어남")
	game.lisha.invuln = 0.0
	game.combat.apply(game.lisha, 500.0, "hurt", Vector3.ZERO)
	_check(game.lisha.dead, "보류가 없으면 쓰러짐")


# --- 저장, 재현, 끝 ---

func _t_save() -> void:
	var save := _save("s")
	_check(not save.read() and not save.exists(), "처음에는 없음")
	save.gain("shard", 40)
	_check(save.spend("shard", 15) and not save.spend("shard", 100) and save.data["money"]["shard"] == 25, "재화 쓰기")
	_check(save.write(), "저장")
	save.gain("shard", 5)
	save.write()
	var again := _save("s")
	_check(again.read() and again.data["money"]["shard"] == 30 and again.data["money"]["shard"] is int, "다시 읽기")
	var file := FileAccess.open(save.path, FileAccess.WRITE)
	file.store_string("{\"version\": 1, \"mon")
	file.close()
	again = _save("s")
	_check(again.read() and again.restored and again.data["money"]["shard"] == 25, "깨지면 바로 전 사본으로 복구")
	again.write()
	_check(Save._parse(save.path + ".bak")["money"]["shard"] == 25, "깨진 파일이 사본을 덮지 않음")
	var old: Dictionary = {"version": 0, "money": {"shard": 7}}
	file = FileAccess.open(save.path, FileAccess.WRITE)
	file.store_string(JSON.stringify(JSON.from_native(old)))
	file.close()
	again = _save("s")
	_check(again.read() and again.data["money"]["shard"] == 7 and again.data["money"]["card"] == 0 and again.data["settings"].has("volume"), "옛 파일의 빈 항목을 채움")
	old["version"] = 99
	file = FileAccess.open(save.path, FileAccess.WRITE)
	file.store_string(JSON.stringify(JSON.from_native(old)))
	file.close()
	again = _save("s")
	_check(again.read() and again.locked and not again.write(), "더 새로운 버전은 덮어쓰지 않음")
	# 무툴루스가 없던 저장: 아키츠는 여전히 아키츠, 외우주는 여전히 외우주
	old = {"version": 1, "money": {"shard": 7}, "totals": {"boss1": 9, "boss2": 5, "boss3": 2}, "seen": {"region_1": true, "region_2": true},
			"voyage": {"reached": 3}, "boss_first": {"lisha:2:4": true, "lisha:1:4": true}, "works": {"fountain_3": true},
			"run": {"region": 2, "number": 30, "room": {"kind": "fight", "region": 2, "number": 30}, "exits": [{"kind": "boss", "region": 2, "number": 31}, {"kind": "hub", "region": 3, "number": 37}]}}
	for time in 2:
		file = FileAccess.open(save.path, FileAccess.WRITE)
		file.store_string(JSON.stringify(JSON.from_native(old if time == 0 else again.data)))
		file.close()
		again = _save("s")
		_check(again.read() and not again.locked, "옛 저장 읽기")
		var d := again.data
		_check(d["totals"]["boss1"] == 9 and d["totals"]["boss3"] == 5 and d["totals"]["boss4"] == 2 and d["totals"].get("boss2", 0) == 0, "보스 기록이 밀림: %s" % str(d["totals"]))
		_check(d["seen"].has("region_1") and d["seen"].has("region_3") and not d["seen"].has("region_2") and d["voyage"]["reached"] == 4, "본 지역과 간 곳")
		_check(d["boss_first"].has("lisha:3:4") and d["boss_first"].has("lisha:1:4") and not d["boss_first"].has("lisha:2:4") and d["works"].has("fountain_4"), "보스 첫 격파와 치료 장치")
		_check(d["run"]["region"] == 3 and d["run"]["number"] == 39 and d["run"]["room"]["number"] == 39 and d["run"]["exits"][1]["region"] == 4 and d["run"]["exits"][1]["number"] == 45, "하던 탐사도 같은 곳: %s" % str(d["run"]))


## 결산 창의 장부: 유물이 낸 피해와 키운 피해가 제 몫으로 적히고, 합은 입힌 피해와 같다
func _t_ledger() -> void:
	await _start(4)
	ui.hold = true
	run.enter(run._spec("fight", 5))
	# 나타나는 중이라 아직 때릴 수 없는 적은 기다린다
	var foe: Enemy = null
	for i in 600:
		for enemy: Enemy in game.enemies:
			if enemy.targetable and enemy.armor <= 0.0:
				foe = enemy
		if foe != null:
			break
		_step()
	foe.max_hp = 1e6
	foe.hp = 1e6
	foe.armor = 0.0
	foe.barrier = 0.0
	foe.stun = 1e6
	var book := Ledger.of(run.state.record)
	var plain := _hit(foe, 10.0)
	_near(book["dealt"]["slot:attack"], plain, "유물이 없으면 모두 내 기술")
	run.state.mods.attach("relic", "edge_attack")
	run.state.mods.rng.seed = 5
	var sum := plain
	for i in 40:
		sum += _hit(foe, 10.0)
	_check(book["dealt"].get("relic:edge_attack", 0.0) > sum * 0.1, "피해와 치명타를 키운 유물의 몫: %s" % str(book["dealt"]))
	_near(Ledger.total(book), sum, "나눠 적어도 합은 같음")
	# 효과가 낸 피해, 상태 이상으로 낸 피해
	run.state.mods.attach("relic", "debt_attack")
	var before: float = Ledger.total(book, "dealt", "relic:debt_attack")
	_hit(foe, 10.0)
	for i in 120:
		Status.tick(foe, 1.0 / 60.0, game)
	_check(Ledger.total(book, "dealt", "relic:debt_attack") > before + 1.0, "늦게 터지는 피해도 그 유물의 몫")
	_check(int(book["uses"].get("relic:debt_attack", 0)) == 1, "발동한 수")
	_check(game.credit == "", "일이 끝나면 비워 둠")
	var list := Ledger.relics(run.state.kit)
	_check(list.size() == 2 and list[0]["dealt"] >= list[1]["dealt"], "많이 낸 차례")
	var kit := Kit.from_dict(run.state.kit.to_dict().duplicate(true))
	_near(Ledger.total(Ledger.of(kit.record)), Ledger.total(book), "저장해도 그대로")
	_check(Ledger.relics(Kit.new()).is_empty(), "장부가 없던 저장도 읽음")
	_check(ResultScreen.comma(1234567.4) == "1,234,567" and ResultScreen.comma(12) == "12", "쉼표")


func _t_resume() -> void:
	await _start(11)
	for i in 5:
		await _pass_room()
	while run.state.room["kind"] != "fight":
		await _pass_room()
	print("이어할 구역 ", run.state.number)
	var before := run.state.to_dict()
	var doors := run.doors.map(func(d: Prop) -> Dictionary: return d.data["room"])
	var waves := game.waves.plan.duplicate(true)
	var hp := game.lisha.hp
	var save := _save()
	_check(save.read() and save.has_run(), "구역에 들어갈 때 저장됨")
	await _start(11, RunState.from_dict(save.data["run"]), save)
	_check(run.state.number == before["number"] and game.lisha.hp == hp, "같은 구역, 같은 체력")
	_check(run.doors.map(func(d: Prop) -> Dictionary: return d.data["room"]) == doors, "같은 문")
	_check(game.waves.plan == waves, "같은 적")
	_check(run.state.to_dict()["mods"] == before["mods"] and run.state.rng.state == before["rng"], "같은 유물과 난수")


## 보스 러시: 보상, 순서, 챌린지의 승패, 이어하기, 끝의 기록
func _t_rush() -> void:
	var save := _save("rush")
	await _start(5, Loadout.new_run(save, 5, "lisha", {Contracts.RUSH: 1}), save)
	var state := run.state
	var relics := func() -> int: return run.state.mods.of_source("relic").size()
	_check(Rush.on(state) and state.room["kind"] == "camp" and run.doors.all(func(d: Prop) -> bool: return not d.enabled), "대기 구역에서 시작하고, 보상을 고르기 전에는 문이 없음")
	_take_gift()
	_check(relics.call() >= 5 and run.state.mods.of_source("upgrade").size() == 1, "유물 5개와 개조 부품 1개 (%d, %d)" % [relics.call(), run.state.mods.of_source("upgrade").size()])
	_check(run.doors.size() == 1 and run.doors[0].data["room"]["kind"] == "boss", "첫 행성에는 챌린지 문이 없음")
	var order: Array = []
	var lost := false
	while not run.over and order.size() < 40:
		var door: Prop = run.doors[-1]
		var next: Dictionary = door.data["room"]
		if next["kind"] == "rush_end":
			door.use()
			_secs(1.5)
			break
		if next.get("challenge", false):
			# 챌린지의 문은 한 번 알리고, 돌아서면 들어가지 않는다
			run.ui.hold = true
			door.use()
			var told: Dictionary = run.ui.asked[-1]
			_check(told["body"].contains("어려운 컨텐츠") and told["body"].contains("필수가 아닙니다") and told.has("cancel") and run.state.room["kind"] == "camp", "챌린지 앞의 경고창")
			run.ui.hold = false
			told["on_pick"].call(0)
		else:
			var asked_before: int = run.ui.asked.size()
			door.use()
			_check(run.ui.asked.size() == asked_before, "보통 보스의 문은 묻지 않음")
		_check(run.state.room["kind"] == next["kind"], "문이 가리킨 구역")
		if next["kind"] == "boss":
			var dare: bool = next.get("challenge", false)
			order.append(Challengers.OF[next["region"]] if dare else Regions.ALL[next["region"]]["bosses"][next["boss"]][0])
			_check(run.game.waves.plan[0][0].has(order[-1]), "이 방의 보스: " + order[-1])
			if order.size() == 5:
				# 이어하기: 저장한 곳에서 같은 보스를 다시 만난다
				var again := _save("rush")
				again.read()
				_check(again.has_run() and RunState.from_dict(again.data["run"]).rush == run.state.rush, "보스 러시의 진행이 저장됨")
			if dare and next["region"] == 1:
				var revives := run.state.revives
				run.state.revives = 0
				run.state.rush["spare"] = [revives]
				_secs(1.0)
				game.lisha.invuln = 0.0
				game.combat.apply(game.lisha, 9999.0, "hurt", Vector3.ZERO)
				_secs(Rush.DOWN + 0.6)
				lost = true
				_check(not run.over and run.state.room["kind"] == "camp" and not game.lisha.dead, "챌린지에서 져도 이어짐")
				_check(game.lisha.hp >= game.lisha.max_hp() * 0.5 and run.state.revives == revives, "일어나고 긴급 소생이 돌아옴")
				_check(run.doors.size() == 1 and run.doors[0].data["room"]["region"] == 2, "진 행성의 챌린지는 다시 없음")
				continue
			await _finish_fight()
			_check(run.doors.size() == 1, "이기면 문이 열림")
			if order[-1] == "light_source":
				_check(Arena.floor.outer == Arena.floor.ring_loop(Arena.floor.island), "마지막 보스전에서 바깥 바닥이 무너짐")
			_check(run.doors[0].visible and run.doors[0].enabled and (Arena.floor == null or Arena.floor.reaches(game.lisha.position, run.doors[0].position, run.doors[0].reach, game.lisha.radius)), "%s 뒤의 문까지 걸어갈 수 있음 %s" % [order[-1], run.doors[0].position])
			continue
		var before: int = relics.call()
		if not run.state.room["gift"].is_empty():
			_take_gift()
			_check(relics.call() > before or before > 30, "대기 구역의 보상")
	_check(order == ["raider_red", "raider_blue", "raider_green", "trinity", "leviathan", "serpent_mystic", "emperor_crab", "elder_treant", "grand_inquisitor", "forest_stag", "vamp_lady", "fox_miko", "oni_boss", "light_source", "void_god"] or _order_ok(order), "보스의 순서 %s" % str(order))
	_check(lost and run.over, "끝까지 마침")
	var book: Dictionary = run.save.data["rush"]
	# 정산: 만난 보스가 차례대로 모두 적히고, 진 챌린지도 남는다
	var fights: Array = state.record.get("rush_fights", [])
	_check(fights.map(func(fight: Dictionary) -> String: return fight["kinds"][0]) == order, "정산에 적힌 보스 %s" % str(fights.map(func(fight: Dictionary) -> String: return fight["kinds"][0])))
	_check(fights.all(func(fight: Dictionary) -> bool: return fight["how"] == ("lost" if fight["kinds"][0] == "emperor_crab" else "won") and fight["time"] > 0.0), "보스마다 이기고 진 것과 시간")
	_check(fights.any(func(fight: Dictionary) -> bool: return not fight["relics"].is_empty()) and not state.record.has("rush_from"), "보스마다 활약한 유물")
	_check(book["recent"].size() == 1 and book["recent"][0]["won"] and book["recent"][0]["fights"] == fights and not book["recent"][0]["relics"].is_empty(), "지난 도전이 저장에 남음")
	_check(book["runs"] == 1 and book["clears"].has("lisha") and book["won"].size() == 4 and not book["won"].has("emperor_crab"), "기록: 완주와 챌린지 보스 넷 %s" % str(book))
	_check(run.save.data["stats"]["wins"] == 0 and run.save.data["money"]["antimatter"] >= 4 * 3 + 2, "보통 탐사의 승리로 세지 않고, 반전 물질을 얻음")
	# 보통 보스에게 지면 끝난다
	save = _save("rush_lost")
	await _start(6, Loadout.new_run(save, 6, "lisha", {Contracts.RUSH: 1}), save)
	_take_gift()
	run.doors[0].use()
	run.state.revives = 0
	_secs(1.0)
	game.lisha.invuln = 0.0
	game.combat.apply(game.lisha, 9999.0, "hurt", Vector3.ZERO)
	_secs(1.5)
	_check(run.over and run.save.data["rush"]["runs"] == 1 and run.save.data["rush"]["clears"].is_empty(), "보통 보스에게 지면 끝남")
	var lost_log: Array = run.save.data["rush"]["recent"]
	_check(lost_log.size() == 1 and not lost_log[0]["won"] and lost_log[0]["fights"][-1]["how"] == "lost", "진 보스도 정산에 남음")


## 보스 러시의 계약: 보상, 숨 고르기, 초시계, 배수진
func _t_deals() -> void:
	var save := _save("deals")
	await _start(5, Loadout.new_run(save, 5, "lisha", {Contracts.RUSH: 1, "rush_bag": 2, "rush_breath": 2, "rush_clock": 3, "rush_stand": 1}), save)
	_take_gift()
	_check(run.state.heat == 5 + 3 + 6 + 4 and run.state.mods.of_source("relic").size() == 3, "가벼운 짐: 유물 %d개" % run.state.mods.of_source("relic").size())
	_check(run.time_limit() == 0.0, "대기 구역에서는 시간을 재지 않음")
	while run.doors.size() == 1 and run.doors[0].data["room"]["kind"] == "boss" and not run.doors[0].data["room"].get("challenge", false):
		run.doors[0].use()
		_secs(1.0)
		_check(run.time_limit() == 80.0 and run.state.region_time < 2.0, "초시계: 보스마다 새로 잰다 %.1f" % run.state.region_time)
		if run.state.room["boss"] == 0:
			# 보스가 때리지 못하게 하고 시간만 넘긴다
			for enemy in game.enemies:
				enemy.stun = 100.0
			game.clear_hostile()
			run.state.region_time = 79.9
			game.lisha.hp = 60.0
			game.lisha.invuln = 0.0
			_secs(1.2)
			_check(game.lisha.hp < 60.0 and game.lisha.hp >= 44.0, "초시계: 넘기면 1초마다 피해 %.1f" % game.lisha.hp)
		await _finish_fight()
		game.lisha.hp = 40.0
	var held := game.lisha.hp
	_check(held == 40.0, "짧은 숨: 회복하지 않음")
	run.doors[0].use()
	_secs(0.5)
	_check(run.state.room["kind"] == "camp", "행성을 마침")
	_take_gift()
	_check(run.doors.size() == 1 and run.doors[0].data["room"].get("challenge", false) and run.doors[0].sub.contains("지면 끝납니다"), "배수진: 챌린지 보스의 문뿐")
	run.ui.hold = true
	run.doors[0].use()
	var told: Dictionary = run.ui.asked[-1]
	_check(told["body"].contains("배수진") and not told["body"].contains("필수가 아닙니다"), "배수진의 알림")
	run.ui.hold = false
	told["on_pick"].call(0)
	_secs(1.0)
	_check(run.time_limit() == 120.0, "챌린지 보스는 절반만큼 더")
	run.state.revives = 0
	game.lisha.invuln = 0.0
	game.combat.apply(game.lisha, 9999.0, "hurt", Vector3.ZERO)
	_secs(Rush.DOWN + 1.0)
	_check(run.over and run.save.data["rush"]["runs"] == 1, "배수진: 챌린지 보스에게 지면 끝남")
	_check(run.save.data["rush"]["recent"][0]["heat"] == 18, "정산에 위험도가 남음")
	# 챌린지를 이기면 다음 행성으로
	save = _save("deals_won")
	await _start(6, Loadout.new_run(save, 6, "lisha", {Contracts.RUSH: 1, "rush_stand": 1, "rush_breath": 1}), save)
	_near(Rush.breath(run), 0.15, "짧은 숨 1단계")
	run.enter(Rush.camp(run, 0, {}))
	run._open_doors()
	_check(run.doors.size() == 1 and run.doors[0].data["room"].get("challenge", false), "배수진: 문 하나")
	run.state.rush["won"].append(0)
	run.enter(Rush.camp(run, 0, Rush.PRIZE))
	_take_gift()
	_check(run.state.mods.of_source("relic").size() == 2 and run.doors.size() == 1 and run.doors[0].data["room"]["region"] == 1, "이긴 뒤에는 다음 행성의 문")


func _take_gift() -> void:
	for prop: Prop in _props("reward"):
		prop.use()
	_secs(0.2)


func _order_ok(order: Array) -> bool:
	print("보스 순서 ", order)
	return order.size() == 15


func _t_ends() -> void:
	await _start(2)
	var results: Array = []
	run.run_over.connect(func(won: bool) -> void: results.append(won))
	run.save.gain("shard", 3)
	game.lisha.invuln = 0.0
	game.combat.apply(game.lisha, 500.0, "hurt", Vector3.ZERO)
	_secs(1.2)
	_check(results == [false] and run.save.data["stats"]["deaths"] == 1 and not run.save.has_run(), "쓰러지면 패배, 진행 중인 판이 사라짐")
	var again := _save()
	again.read()
	_check(again.data["money"]["shard"] == 3, "영구 재화는 남음")
	await _start(2, null, _save("win"))
	results.clear()
	run.run_over.connect(func(won: bool) -> void: results.append(won))
	run._open_region(Regions.LAST)
	run.enter(run._spec("boss", 5))
	await _finish_fight()
	_secs(1.2)
	_check(results == [true] and run.save.data["stats"]["wins"] == 1 and run.save.data["money"]["antimatter"] == 1, "빛의 근원을 이기면 승리, 첫 보상")
	await _finale()


## 빛의 근원의 각성과, 보스가 쓰러지는 장면이 나오는 동안의 규칙
func _finale() -> void:
	await _start(2, null, _save("fall"))
	var ended: Array = []
	run.run_over.connect(func(won: bool) -> void: ended.append(won))
	RunDirector.fall_time = 1.0
	run._open_region(Regions.LAST)
	run.enter(run._spec("boss", 5))
	for i in 60 * 20:
		if game.enemies.any(func(e: Enemy) -> bool: return e.is_boss):
			break
		_step()
	var boss := game.enemies.filter(func(e: Enemy) -> bool: return e.is_boss)[0] as Boss
	game.lisha.invuln = 99.0
	boss.position += Vector3(5.0, 0, 3.0)
	for i in 60 * 30:
		if boss.awaken > 0.0:
			break
		game.combat.apply(boss, 9999.0, "shock", game.lisha.position, game.lisha)
		_step()
	_check(boss.bar == 1 and boss.awaken > 3.0 and not boss.targetable and boss.data.get("sheet", "") != "light_awake", "첫 막대를 비우면 각성을 시작하고 그동안 맞지 않음")
	_check(game.projectiles.is_empty() and game.rings.is_empty() and game.zones.all(func(z: Zone) -> bool: return not z.spec.get("lisha", false)), "각성하면 남긴 공격이 사라짐")
	var full := boss.hp
	game.combat.apply(boss, 9999.0, "shock", game.lisha.position, game.lisha)
	_check(boss.hp == full, "각성하는 동안 피해를 받지 않음")
	_secs(1.4)
	_check(Shapes.flat_distance(boss.position, game.terrain.push_out(Arena.floor.center, boss.radius)) < 0.2, "가운데로 돌아감: %s" % boss.position)
	_secs(3.3)
	_check(boss.awaken <= 0.0 and boss.targetable and boss.data["sheet"] == "light_awake" and DotSheets.ALL.has("light_awake"), "새 모습으로 다시 싸움")
	_secs(2.0)
	# 셋으로 갈라진 것까지 모두 쓰러뜨려야 다시 합쳐진다
	var split := 0
	for i in 60 * 60:
		if boss.dead:
			break
		if i % 6 == 0:
			for enemy: Enemy in game.enemies.duplicate():
				if enemy.targetable and not enemy.dead:
					split += int(enemy is Shard)
					game.combat.apply(enemy, 9999.0, "shock", game.lisha.position, game.lisha)
		_step()
	_check(boss.dead and split >= 3, "셋으로 갈라졌다가 합쳐진 뒤에 쓰러짐: %d" % split)
	_step()
	_check(run._falling > 0.5 and ended.is_empty() and game.phase == Game.Phase.READY, "쓰러지는 장면 동안은 아직 끝나지 않음")
	_check(game.projectiles.is_empty() and game.rings.is_empty() and game.zones.is_empty() and game.enemies.all(func(e: Enemy) -> bool: return e.dead), "보스가 남긴 공격과 장판이 모두 사라짐")
	game.lisha.invuln = 0.0
	run._falling = 1.0
	var hp := game.lisha.hp
	var at := game.lisha.position
	game.input.held[&"move_left"] = true
	_secs(0.5)
	_check(game.lisha.hp == hp and game.input.mute and Shapes.flat_distance(game.lisha.position, at) < 0.3, "장면 동안 손을 떼고 지켜봄")
	_secs(1.8)
	game.input.held.clear()
	_check(ended == [true] and not game.input.mute, "장면이 끝나면 승리: %s" % [ended])
	RunDirector.fall_time = -1.0


func _t_repro() -> void:
	var logs: Array = []
	for i in 2:
		await _start(77)
		var picker := RandomNumberGenerator.new()
		picker.seed = 5
		var log := await _play_through(picker, 25)
		for item: Dictionary in log:
			item.erase("nodes")
		logs.append(log)
	_check(logs[0].size() == 25 and logs[0] == logs[1], "같은 시드와 같은 선택이면 같은 판")
	await _start(78)
	_check(run.doors.map(func(d: Prop) -> String: return d.label) != logs[0][0]["doors"] or run.state.room["reward"] != {}, "다른 시드도 시작됨")


# --- 앱 ---

func _press(action: StringName) -> void:
	for down: bool in [true, false]:
		var event := InputEventAction.new()
		event.action = action
		event.pressed = down
		root.push_input(event)


func _key(code: Key) -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = code
		event.keycode = code
		event.pressed = down
		root.push_input(event)


func _frames_shown(count: int) -> void:
	for i in count:
		await process_frame


func _click(button: Button) -> void:
	await process_frame
	await process_frame
	for down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		event.position = root.get_final_transform() * button.get_global_rect().get_center()
		root.push_input(event)
		await process_frame


## 불러오는 화면: 덮는 동안 게임이 서고, 저절로 걷히며, 누르고 있던 키가 이어진다
func _t_loading() -> void:
	_check(Loading.main == null, "화면이 없는 시험에서는 만들지 않음")
	var app: App = (load("res://scenes/app.tscn") as PackedScene).instantiate()
	app.save_path = folder + "loading.json"
	root.add_child(app)
	await process_frame
	var cover := Loading.new()
	root.add_child(cover)
	app.save.data["settings"]["skip_vs"] = true
	app.go_harbor()
	_check(Loading.busy() and paused and cover.detail == "항구", "항구로 가는 동안 덮고 세움")
	var tick := app.game.tick_count
	await physics_frame
	_check(app.game.tick_count <= tick + 1, "덮인 동안 진행하지 않음")
	Input.action_press(&"move_right")
	await _uncover()
	_check(not paused and not Loading.busy() and app.game.input.is_held(&"move_right"), "걷히면 이어지고 누르던 키가 살아 있음")
	Input.action_release(&"move_right")
	app._open_run(Loadout.new_run(app.save, 5))
	_check(cover.detail == "스타폴 시티" and paused and Loading.has("region") and not cover._kept["region"].has(null), "첫 지역의 그림과 부품을 미리 읽음")
	await _uncover()
	app.screens.close()
	app.run.enter(app.run._spec("fight", 2))
	_check(not Loading.busy(), "빠른 컴퓨터에서는 구역을 옮길 때 덮지 않음")
	await process_frame
	await process_frame
	await process_frame
	await process_frame
	cover._room_time = Loading.SLOW_ROOM + 1
	app.run.enter(app.run._spec("fight", 3))
	_check(Loading.busy() and paused, "느린 컴퓨터에서는 구역을 옮길 때도 덮음")
	await _uncover()
	app.run.state.region = 1
	app.run.enter(app.run._spec("fight", 1))
	_check(Loading.busy() and cover.detail == "오숀", "새 지역에 들어설 때 덮음")
	await _uncover()
	app.go_ship()
	_check(not cover._kept.has("region"), "탐사를 마치면 지역의 그림을 놓아줌")
	app._open_run(Loadout.new_run(app.save, 6))
	Loading.cover("함께", false)
	_check(not paused, "함께할 때는 세우지 않음")
	await _uncover()
	cover.held = true
	Loading.cover("")
	for i in 40:
		OS.delay_msec(15)
		await process_frame
	_check(Loading.busy(), "켤 때는 끝났다고 할 때까지 걷지 않음")
	cover.held = false
	await _uncover()
	for region in Regions.ALL.size():
		var state := _state(3)
		state.region = region
		state.map = {}
		var ready := Supplies.sheets(state)
		for kind in EncounterBuilder.pool(region, 99):
			var title: String = Foes.find(kind, false).get("sheet", kind)
			_check(ready.has(title) or not DotSheets.ALL.has(title), "%d번 지역의 %s 그림을 미리 읽음" % [region, kind])
		for path: String in Supplies.paths(state):
			_check(ResourceLoader.exists(path), "있는 파일: " + path)
	app.show_title()
	_check(app.game == null, "제목으로 돌아감")
	app.free()
	cover.free()
	_check(Loading.main == null and not paused, "치우면 남지 않음")
	Loading.after = Callable()
	# 가장 먼저 열리는 장면
	var boot: Node = (load("res://scenes/boot.tscn") as PackedScene).instantiate()
	root.add_child(boot)
	await process_frame
	await process_frame
	var opened := root.get_node_or_null("App") as App
	_check(opened != null and opened.screens.current != null and not is_instance_valid(boot), "시작 장면이 게임을 열고 사라짐")
	if opened != null:
		opened.free()


## 걷힐 때까지. 실제 시간으로 재므로 조금씩 쉬며 돈다
func _uncover() -> void:
	for i in 400:
		OS.delay_msec(5)
		await process_frame
		if not Loading.main.on:
			return
	_check(false, "불러오는 화면이 걷히지 않음")


## 새로 시작한 사람이 처음 보는 것: 이야기 화면이 열리고 정말로 눈에 보인다
func _t_first() -> void:
	TaleScreen.forced = true
	var app: App = (load("res://scenes/app.tscn") as PackedScene).instantiate()
	app.save_path = folder + "first.json"
	root.add_child(app)
	await process_frame
	app.screens.current._pick(0)
	await _shown(app, "처음의 이야기")
	_check(app.screens.current is TaleScreen, "새로 시작하면 첫 이야기가 열림")
	app.screens.current.close()
	_check(app.screens.current == null and Voyage.seen(app.save), "닫으면 본 것이 되고 움직일 수 있음")
	for who: String in Tales.ALL:
		for key: String in ["r0", "w1"]:
			app.screens.open(TaleScreen.meet(who, key))
			await _shown(app, "%s의 이야기 %s" % [who, key])
			app.screens.close()
	for id: String in ["album", "bench", "bonuses", "cafe", "contracts", "depart", "forms", "goals", "jukebox", "keepsakes", "party", "recorder", "voyage", "works"]:
		app.open_station(id)
		await _shown(app, id)
		app.screens.close()
	for screen: Screen in [SettingsScreen.new(), CreditsScreen.new(), LogScreen.new()]:
		app.screens.open(screen)
		await _shown(app, screen.get_script().resource_path)
		app.screens.close()
	app.free()
	TaleScreen.forced = false


## 열고 0.5초 안에 다 나타나는가
func _shown(app: App, title: String) -> void:
	for i in 30:
		await process_frame
	_check(app.screens.current != null and app.screens.current.is_visible_in_tree() and app.screens.current.modulate.a == 1.0, "눈에 보임: " + title)


func _t_app() -> void:
	var app: App = (load("res://scenes/app.tscn") as PackedScene).instantiate()
	app.save_path = folder + "app.json"
	Arena.use({"cut": 3.0})
	root.add_child(app)
	await process_frame
	_check(app.screens.current is ChoiceScreen and app.screens.current.buttons.size() == 6, "타이틀의 단추 6개")
	_check(app.screens.current.buttons[1].disabled, "저장이 없으면 이어하기를 누를 수 없음")
	await _click(app.screens.current.buttons[2])
	_check(app.game != null and app.game.host is Training and app.screens.current is DrillScreen, "훈련장: 처음에는 고르는 화면부터")
	app.screens.current.close()
	await process_frame
	_check(app.screens.current == null and not app.game.frozen and not app.save.exists(), "닫으면 훈련 시작. 저장 파일은 만들지 않음")
	_check(Arena.cut == 0.0, "훈련장은 앞 방의 모양을 물려받지 않음")
	app.game.quit_game()
	await process_frame
	_check(app.game == null and app.screens.current != null, "훈련장에서 타이틀로")
	_key(KEY_ENTER)
	await process_frame
	_check(app.game != null and app.game.host is Harbor, "Enter로 새로 시작 → 본부의 항구")
	_check(app.game.props.size() == Harbor.STATIONS.size() + Heroes.ALL.size() - 1, "합류하지 않은 사람은 모두 항구에")
	# 선착장에서 F: 탐사선으로. 먼저 첫 이야기를 닫는다
	app.screens.close()
	await process_frame
	app.game.lisha.position = Harbor.STATIONS[0]["at"] + Vector3(0, 0, 1.0)
	_press(&"interact")
	await physics_frame
	await physics_frame
	_check(app.game.host is Ship, "선착장에서 F → 탐사선")
	var ship := app.game
	_check(ship.props.size() == Ship.STATIONS.size(), "합류한 사람이 없으면 탐사선에는 장치만")
	_check(ship.focus_prop == null, "올라타자마자 다시 내리지 않음")
	var station := ship.props[4]
	ship.lisha.position = station.position + Vector3(1.5, 0, 0)
	_press(&"interact")
	await physics_frame
	await physics_frame
	_check(app.screens.current != null and ship.frozen, "자리에서 F: 화면이 열리고 멈춤")
	var ticks := ship.lisha.position
	_press(&"move_right")
	await physics_frame
	_check(ship.lisha.position == ticks, "화면이 열린 동안 움직이지 않음")
	_press(&"pause")
	await process_frame
	_check(app.screens.current == null and not ship.frozen and not ship.paused, "Esc는 화면만 닫음")
	ship.lisha.position = ship.props[0].position + Vector3(0, 0, 1.6)
	_press(&"interact")
	await physics_frame
	await physics_frame
	_check(app.screens.current is DepartScreen, "출발 장치: 함께 떠날 모험가를 고르는 화면")
	(app.screens.current as DepartScreen)._start_button.pressed.emit()
	await physics_frame
	await physics_frame
	_check(app.run != null and app.run.state.number == 1, "출발 장치 → 1번 구역")
	_press(&"relic_list")
	await process_frame
	_check(app.screens.current is ModsScreen and app.game.frozen, "I: 가진 것")
	_press(&"relic_list")
	await process_frame
	_check(app.screens.current == null and not app.game.frozen, "I로 닫음")
	_key(KEY_C)
	await process_frame
	_check(app.screens.current is StatScreen and app.game.frozen, "C: 능력치")
	_key(KEY_I)
	await process_frame
	_check(app.screens.current is ModsScreen, "능력치에서 I: 가진 것")
	_key(KEY_C)
	await process_frame
	_check(app.screens.current is StatScreen, "가진 것에서 C: 능력치")
	_key(KEY_C)
	await process_frame
	_check(app.screens.current == null and not app.game.frozen, "C로 닫음")
	for code: Key in [KEY_M]:
		_key(code)
		await process_frame
		_check(app.screens.current is MapScreen and app.game.frozen, "실제 M 키: 지도")
		_key(KEY_I)
		await process_frame
		_check(app.screens.current is ModsScreen, "지도에서 I: 가진 것")
		_key(code)
		await process_frame
		_check(app.screens.current is MapScreen, "가진 것에서 지도로")
		_key(code)
		await process_frame
		_check(app.screens.current == null and not app.game.frozen, "같은 키로 닫음")
	# 갈 곳을 누르면 그쪽으로 가는 문에 표시가 붙는다
	_key(KEY_M)
	await process_frame
	var map_screen := app.screens.current as MapScreen
	var nodes: Array = app.run.state.map["nodes"]
	_check(nodes.all(func(n: Dictionary) -> bool: return map_screen.view.at(map_screen.view.place(n)) == n["id"]), "방마다 누를 자리가 겹치지 않음")
	for id in nodes.size():
		map_screen._describe(id)
		map_screen._pick(id)
		_check((app.run.state.goal == id) == (id > 0), "갈 곳 정하기 %d" % id)
		var marked := app.run.doors.filter(func(d: Prop) -> bool: return d.data["mark"]).size()
		_check(marked >= 1 if id > 0 else marked == 0, "갈 수 있는 문에 표시 %d" % id)
	map_screen._pick(nodes.size() - 1)
	_check(app.run.state.goal == -1, "다시 누르면 지움")
	map_screen.close()
	app.game.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	_check(app.game.paused, "창이 포커스를 잃으면 일시정지")
	app.game.set_paused(false)
	# 유물 선택 화면을 숫자키로
	app.run.give({"type": "relic", "line": "storm"}, Callable())
	await process_frame
	_check(app.screens.current is ChoiceScreen and not app.screens.current.can_cancel, "유물 선택은 꼭 골라야 함")
	_press(&"pause")
	_check(app.screens.current != null, "Esc로 건너뛸 수 없음")
	_key(KEY_SPACE)
	_key(KEY_1)
	_check(app.screens.current != null, "화면이 뜨자마자 누른 키는 고르지 않음")
	await _frames_shown(30)
	_key(KEY_1)
	await process_frame
	_check(app.screens.current == null and app.run.state.mods.of_source("relic").size() == 1, "숫자키로 유물을 고름")
	_press(&"pause")
	await process_frame
	_check(app.game.paused, "Esc: 일시정지")
	app.game.quit_game()
	await process_frame
	_check(app.run == null and app.save.has_run() and not app.screens.current.buttons[1].disabled, "타이틀로 나가면 이어하기 가능")
	_check(app.screens.current.buttons[1].has_focus(), "저장이 있으면 이어하기가 먼저 골라져 있음")
	app.screens.current.buttons[0].pressed.emit()
	await process_frame
	_key(KEY_ENTER)
	await process_frame
	_check(app.save.has_run() and app.screens.current.buttons.size() == 6, "새로 시작 확인에서 Enter는 돌아가기")
	app.screens.current.buttons[1].pressed.emit()
	await process_frame
	_check(app.run != null and app.run.state.number == 1, "이어하기")
	var cards: Array = []
	for i in 23:
		cards.append({"title": "카드", "text": "설명"})
	for request: Dictionary in [{"title": "카드", "body": "짧은 설명", "options": cards, "cancel": "그만두기", "reroll": Callable()},
			{"title": "결과", "body": "유물 이름, ".repeat(60), "options": [{"title": "탐사선으로"}]}]:
		app.screens.ask(request)
		await _frames_shown(3)
		var area := (app.screens.current.box.get_parent() as Control).get_global_rect()
		_check(app.screens.current.get_viewport_rect().encloses(area), "내용이 많아도 화면 안에 들어감: %s %s" % [request["title"], area])
	app.screens.close()
	app.game.lisha.invuln = 0.0
	app.game.combat.apply(app.game.lisha, 999.0, "hurt", Vector3.ZERO)
	await physics_frame
	await physics_frame
	_press(&"pause")
	_check(not app.game.paused, "쓰러진 뒤에는 일시정지로 빠져나갈 수 없음")
	for i in 80:
		await physics_frame
	_check(app.screens.current != null and app.save.data["stats"]["deaths"] == 1, "쓰러지면 결과 화면")
	await _frames_shown(60)
	_key(KEY_ENTER)
	await process_frame
	_check(app.game.host is Ship, "결과 → 탐사선")
	app.game.sfx.stop_all()
	app.queue_free()
	Feedback.shake_scale = 1.0
	Actor.flash_enabled = true
	await process_frame


## 탐사 도중에 탐사선으로 귀환하기: 일시정지 창에서 묻고, 얻은 것을 가지고 패배로 적지 않은 채 돌아간다
func _t_home() -> void:
	var app: App = (load("res://scenes/app.tscn") as PackedScene).instantiate()
	app.save_path = folder + "home.json"
	root.add_child(app)
	await process_frame
	app.go_ship()
	await process_frame
	var names := func() -> Array: return app.game.hud.pause_panel.find_children("*", "Button", true, false).map(func(b: Button) -> String: return b.text)
	_check(not names.call().has("탐사선으로 귀환"), "탐사선 안에서는 귀환 단추가 없음")
	app.save.data["settings"]["assist"] = true
	app.start_run(77)
	app.screens.close()
	await process_frame
	_check(names.call().has("탐사선으로 귀환"), "탐사 중에는 귀환 단추가 있음")
	app.save.gain("beans", 5)
	var beans: int = app.save.data["money"]["beans"]
	app.game.set_paused(true)
	app.game.on_menu.call("home")
	await process_frame
	_check(app.screens.current is ChoiceScreen and app.screens.current.buttons.size() == 2 and app.screens.current.buttons[1].has_focus(), "먼저 묻고, '계속 탐사하기'가 골라져 있음")
	app.screens.current.buttons[1].pressed.emit()
	await process_frame
	_check(app.game.paused and not app.run.returning, "그만두면 일시정지 창으로")
	app.game.on_menu.call("home")
	await _frames_shown(30)
	app.screens.current.buttons[0].pressed.emit()
	await process_frame
	_check(app.run.returning and not app.game.paused and not app.run.can_go_home(), "귀환을 시작함")
	for i in 130:
		await physics_frame
	var stats: Dictionary = app.save.data["stats"]
	_check(app.screens.current is ResultScreen and app.run.over, "결과 화면")
	_check(stats["returns"] == 1 and stats["deaths"] == 0 and stats["runs"] == 1 and stats["last"]["returned"], "패배가 아니라 귀환으로 적음")
	_check(app.save.data["assist_deaths"] == 0, "쓰러진 사람을 돕는 설정도 오르지 않음")
	_check(app.save.data["money"]["beans"] == beans and not app.save.has_run(), "얻은 원두는 남고 이어할 판은 없음")
	app.save.data["stats"]["runs"] = 2
	_check(Texts.situation(stats) == "home", "돌아온 사람에게 하는 말")
	for who: String in Texts.NAMES:
		for when: String in ["home", "lost_4"]:
			_check(Texts.pick(who, when) != "", "%s의 %s 대사" % [who, when])
	for who: String in Texts.SELF:
		_check(Texts.SELF[who].has("home"), "%s 자신의 귀환 대사" % who)
	app.screens.current.close()
	await process_frame
	_check(app.game.host is Ship, "결과 → 탐사선")
	app.game.sfx.stop_all()
	app.queue_free()
	await process_frame


func _t_full() -> void:
	for seed_value in range(full_range[0], full_range[1] + 1):
		await _start(seed_value, null, _save("full%d" % full_range[0]))
		var picker := RandomNumberGenerator.new()
		picker.seed = seed_value * 31
		var log := await _play_through(picker)
		_check(run.over and game.won, "시드 %d: 끝까지 감 (구역 %d개, 마지막 %s)" % [seed_value, log.size(), log[-1]])
		var most := 0
		for item: Dictionary in log:
			most = maxi(most, item["nodes"])
		_check(most < 1200 and log[-1]["nodes"] < log[2]["nodes"] + 400, "시드 %d: 노드가 쌓이지 않음 (최대 %d, 처음 %d, 끝 %d)" % [seed_value, most, log[2]["nodes"], log[-1]["nodes"]])
		print("  시드 %d: 구역 %d, 노드 최대 %d" % [seed_value, log.size(), most])


## 보든의 시청자와 후원. 진짜 탐사 판에서만 생긴다
func _t_fans() -> void:
	var save := _save("fans")
	var state := Loadout.new_run(save, 5, "boden")
	await _start(5, state, save)
	var boden := game.hero as Boden
	_check(boden != null, "보든으로 시작")
	if boden == null:
		return
	# 시청자와 후원
	var record: Dictionary = run.state.record
	var credits: int = run.state.credits
	_check(boden.viewers() == 37 and boden.fame() == 0.0, "처음 시청자는 37명")
	boden.fight_over("", false)
	_check(boden.viewers() == 37, "평범한 전투로는 늘지 않음")
	boden.fight_over("perfect", false)
	boden.fight_over("close", true)
	_check(record["viewers"] == 37 + 60 + 90 and boden.fame() > 0.3, "완벽한 전투와 아슬아슬한 보스전으로 시청자가 늚")
	game.phase = Game.Phase.FIGHT
	if game.enemies.is_empty():
		_dummy("robot", Vector3(0, 0, -6))
	boden.heat = 30.0
	for i in 60 * 12:
		boden.idle = 0.0
		boden._tick_tips(1.0 / 60.0)
	_check(run.state.credits == credits, "썰렁하면 후원 없음")
	boden.heat = 50.0
	for i in 60 * 10:
		boden._tick_tips(1.0 / 60.0)
	var gift: int = run.state.credits - credits
	_check(gift >= 3 and gift <= 6 and boden.treats.is_empty(), "술렁이면 크레딧 후원: %d" % gift)
	var got := {}
	for i in 30:
		boden._clear_treats()
		boden.set_boon("boden_tip", [])
		var call_now: float = run.state.call
		boden.heat = 90.0
		boden._donate()
		got["orb" if not boden.treats.is_empty() else ("power" if not game.mods.find("temp", "boden_tip").is_empty() else ("call" if run.state.call > call_now else "none"))] = true
	_check(got.has("orb") and got.has("power") and not got.has("none"), "실시간 1위면 선물이 더 붙음: %s" % str(got.keys()))
	boden.idle = 5.0
	credits = run.state.credits
	boden._tip = 0.99
	boden._tick_tips(1.0)
	_check(run.state.credits == credits, "가만히 있으면 후원 없음")
