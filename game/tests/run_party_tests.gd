extends SceneTree
## 여러 명을 다루는 전투의 시험. 실패가 있으면 종료 코드 1.
## 실행: Godot_v4.8-stable_win64_console.exe --headless --fixed-fps 60 --path game --script res://tests/run_party_tests.gd

const DELTA := 1.0 / 60.0

var checks: int = 0
var failures: int = 0
var section: String = ""
var game: Game
var run: RunDirector
var ui: Asker


## 고르지 않고 요청만 쌓는다
class Asker extends RefCounted:
	var asked: Array[Dictionary] = []

	func station(_id: String, _info: Dictionary = {}) -> void:
		pass

	func ask(request: Dictionary) -> void:
		asked.append(request)


func _initialize() -> void:
	RunRules.scale = {}
	_go()


func _go() -> void:
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_IGNORE
	root.content_scale_size = Vector2i(1280, 720)
	await process_frame
	for test: Callable in [_t_alone, _t_own, _t_prey, _t_strikes, _t_statuses, _t_world, _t_crowd, _t_down, _t_harm, _t_eyes, _t_mates, _t_rewards, _t_shared_rewards, _t_sealed, _t_tales, _t_doors, _t_save, _t_pact, _t_parts, _t_gifts, _t_veil, _t_home]:
		section = test.get_method().trim_prefix("_t_")
		if not OS.get_cmdline_user_args().is_empty() and not section in OS.get_cmdline_user_args():
			continue
		await test.call()
		await _drop()
		print("[%s] 끝" % section)
	print("검사 %d개, 실패 %d개" % [checks, failures])
	OS.delay_msec(200)
	await process_frame
	quit(1 if failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("실패 [%s] %s" % [section, what])


func _drop() -> void:
	if game != null:
		game.queue_free()
		game = null
		run = null
	await process_frame


## heroes의 사람들로 전투 구역을 연다
func _start(heroes: Array, kind: String = "fight", index: int = 3) -> void:
	await _drop()
	var state := _party(heroes)
	ui = Asker.new()
	run = RunDirector.new(state, state.kits[0].save, ui)
	game = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	game.host = run
	run.attach_to(game)
	root.add_child(game)
	game.set_physics_process(false)
	run.enter(run._spec(kind, index))
	for enemy in game.enemies:
		enemy.queue_free()
	game.enemies.clear()


func _party(heroes: Array) -> RunState:
	var state: RunState = null
	for i in heroes.size():
		var save := Save.new("user://party_%d_%d.json" % [OS.get_process_id(), i])
		save.locked = true
		save.data["hero"] = heroes[i]
		var made := Loadout.new_run(save, 7)
		made.kit.hero = heroes[i]
		if state == null:
			state = made
		else:
			made.kit.name = "친구%d" % i
			state.add(made.kit)
	return state


func _as(i: int, work: Callable) -> void:
	run.as_seat(game.seats[i], work)


func _step(count: int = 1) -> void:
	for i in count:
		game._tick(DELTA)
		for who in game.seats:
			who.input.end_tick()


func _place(spots: Array) -> void:
	for i in spots.size():
		game.seats[i].hero.position = spots[i]
		game.seats[i].hero.invuln = 0.0


func _hero(i: int) -> Hero:
	return game.seats[i].hero


# --- 시험 ---

func _t_alone() -> void:
	await _start(["lisha"])
	_check(game.seats.size() == 1 and game.seat == game.me and game.hero is Lisha, "혼자면 자리가 하나")
	_check(game.mods == run.state.mods and run.state.mods == run.state.kits[0].mods, "유물 묶음은 하나를 함께 본다")
	_check(game.crowd("hp") == 1.0 and game.crowd("count") == 1.0, "혼자면 적이 그대로")
	_check(run.ui == ui, "선택 화면을 감싸지 않음")
	_check(game.standing().size() == 1, "서 있는 사람 한 명")


func _t_own() -> void:
	await _start(["lisha", "robin"])
	_check(_hero(0) is Lisha and _hero(1).id == "robin", "사람마다 고른 모험가")
	_check(game.seats[0].shield.visible and not game.seats[1].shield.visible, "방패는 리샤만")
	var before := game.seats[1].mods.stat("damage", 10.0)
	_as(0, func() -> void:
		run.state.credits += 50
		run.change_mods(func() -> void: run.state.mods.attach_data("test", "strong", {"name": "시험", "stats": [{"stat": "damage", "add": 1.0}]})))
	_check(run.state.kits[0].credits == run.state.kits[1].credits + 50, "크레딧은 따로")
	_check(is_equal_approx(game.seats[1].mods.stat("damage", 10.0), before) and game.seats[0].mods.stat("damage", 10.0) > 10.0, "유물은 얻은 사람만 세진다")
	_as(1, func() -> void: _check(game.hero.id == "robin" and run.state.hero == "robin", "차례를 바꾸면 그 사람의 것"))
	_check(game.seat == game.me and run.state.kit == run.state.kits[0], "차례가 되돌아옴")
	# 각자의 입력으로 따로 움직인다
	_place([Vector3(-3, 0, 0), Vector3(3, 0, 0)])
	game.seats[1].input.held[&"move_right"] = true
	_step(20)
	_check(_hero(1).position.x > 3.5 and absf(_hero(0).position.x + 3.0) < 0.01, "누른 사람만 움직임")
	_check(run.state.kits[0].record["time"] == run.state.kits[1].record["time"], "전투 시간은 함께 흐름")


func _t_prey() -> void:
	await _start(["lisha", "robin", "louis"])
	_place([Vector3(-6, 0, 0), Vector3(6, 0, 0), Vector3(0, 0, 7)])
	var near := game.spawn_enemy("robot", Vector3(-3, 0, 0))
	var far := game.spawn_enemy("robot", Vector3(3, 0, 0))
	near.targetable = true
	far.targetable = true
	_step()
	_check(near.prey == game.seats[0] and far.prey == game.seats[1], "가까운 사람을 노림")
	# 몰리면 다른 사람에게도 간다
	var crowd: Array[Enemy] = []
	for i in 6:
		crowd.append(game.spawn_enemy("robot", Vector3(-2, 0, -2.0 + i * 0.7)))
	_step()
	_check(crowd.any(func(e: Enemy) -> bool: return e.prey != game.seats[0]), "한 사람에게만 몰리지 않음")
	game.take(game.seats[1])
	game.taunt(30.0, 3.0)
	game.take(game.me)
	_step()
	_check(near.prey == game.seats[1], "도발한 사람을 봄")
	near.taunt = 0.0
	_hero(1).dead = true
	_step()
	_check(game.enemies.all(func(e: Enemy) -> bool: return e.prey != game.seats[1]), "쓰러진 사람은 노리지 않음")


func _t_strikes() -> void:
	await _start(["boden", "robin"])
	_place([Vector3(-1, 0, 0), Vector3(1, 0, 0)])
	var hp := [_hero(0).hp, _hero(1).hp]
	# 넓은 공격은 모두에게, 한 사람에게 한 번씩
	game.add_zone(Vector3.ZERO, {"radius": 3.0, "damage": 5.0, "lisha": true})
	_step(2)
	_check(_hero(0).hp < hp[0] and _hero(1).hp < hp[1], "장판이 둘 다 때림")
	_place([Vector3(-1, 0, 0), Vector3(1, 0, 0)])
	hp = [_hero(0).hp, _hero(1).hp]
	var ring := game.add_ring(Vector3(0, 0, -0.1))
	for i in 60:
		_step()
	_check(_hero(0).hp < hp[0] and _hero(1).hp < hp[1], "고리가 둘 다 때림")
	game.take(game.seats[1])
	_check(not is_instance_valid(ring) or ring.passed, "고리는 사람마다 따로 지남")
	game.take(game.me)
	# 탄은 먼저 닿은 사람에게서 사라진다
	for one in game.rings.duplicate():
		one.queue_free()
	game.rings.clear()
	_place([Vector3(0, 0, 0), Vector3(0, 0, 3)])
	hp = [_hero(0).hp, _hero(1).hp]
	var shot := Projectile.new()
	game.add_child(shot)
	shot.setup(game, Vector3(0, 0, -4), Vector3.BACK)
	game.projectiles.append(shot)
	_step(60)
	_check(_hero(0).hp < hp[0] and _hero(1).hp == hp[1], "탄은 앞사람이 막음")


func _t_statuses() -> void:
	await _start(["lisha", "robin"])
	_place([Vector3(-8, 0, 0), Vector3(8, 0, 0)])
	var enemy := game.spawn_enemy("robot", Vector3.ZERO)
	enemy.targetable = true
	enemy.max_hp = 9999.0
	enemy.hp = 9999.0
	_as(1, func() -> void: Status.add(game, enemy, "chill", 10.0))
	_check(enemy.statuses["chill"]["by"] == game.seats[1], "상태 이상을 건 사람을 기억")
	var dealt: float = run.state.kits[1].record["dealt"]
	_as(1, func() -> void: game.combat.apply(enemy, 40.0, "slash", _hero(1).position, _hero(1), ["attack"]))
	_check(run.state.kits[1].record["dealt"] > dealt and run.state.kits[0].record["dealt"] == 0.0, "입힌 피해는 때린 사람의 기록")
	_check(enemy.striker == game.seats[1], "마지막으로 때린 사람")
	var zone: Zone
	game.take(game.seats[1])
	zone = game.add_zone(Vector3.ZERO, {"radius": 2.0, "damage": 7.0, "foes": true, "tags": []})
	game.take(game.me)
	dealt = run.state.kits[1].record["dealt"]
	_step(2)
	_check(zone.by == game.seats[1] and run.state.kits[1].record["dealt"] > dealt, "장판의 피해도 깐 사람의 것")


func _t_world() -> void:
	await _start(["lisha"])
	var one := game.spawn_enemy("robot", Vector3(5, 0, 0)).max_hp
	for count: int in [2, 3, 4]:
		await _start(["lisha", "robin", "louis", "bryn"].slice(0, count))
		var enemy := game.spawn_enemy("robot", Vector3(5, 0, 0))
		_check(is_equal_approx(enemy.max_hp, one * float(Party.SCALE[count]["hp"])), "%d명이면 적의 체력이 늘어남" % count)
	# 방장의 계약: 적을 바꾸는 것은 한 번만, 받는 피해는 저마다
	var state := _party(["lisha", "robin"])
	var data := {"name": "시험", "stats": [{"stat": "enemy_hp", "mul": 2.0}, {"stat": "damage_taken", "mul": 1.5}]}
	state.kits[0].mods.attach_data("contract", "test", data)
	var other := state.kits[1].mods
	var taken := other.stat("damage_taken", 10.0)
	state.kits[1].follow(state.kits[0])
	_check(is_equal_approx(other.stat("enemy_hp", 10.0), 10.0) and is_equal_approx(other.stat("damage_taken", 10.0), taken * 1.5), "계약은 한 번만 적을 바꾸고 모두가 더 아프다")


## 여럿일 때의 싸움: 한꺼번에 나오는 수, 정예, 멈칫하는 시간, 보스가 부르는 부하
func _t_crowd() -> void:
	var most := func(plan: Array) -> Array:
		var out := [0, 0, 0]
		for wave: Array in plan:
			for group: Dictionary in wave:
				var here := 0
				for kind: String in group:
					here += group[kind]
					if kind.ends_with("+"):
						out[1] += group[kind]
				out[0] = maxi(out[0], here)
				out[2] += here
		return out
	var sums := {1: [0, 0, 0], 4: [0, 0, 0]}
	for people: int in sums:
		var spec: Dictionary = Party.SCALE[people]
		for seed_value in 40:
			var rng := RandomNumberGenerator.new()
			rng.seed = seed_value
			var got: Array = most.call(EncounterBuilder.build(seed_value % 4, 7, spec["count"], 0, rng, spec["group"], spec["elite"]))
			for i in 3:
				sums[people][i] += got[i]
	_check(sums[4][0] > sums[1][0] * 1.5, "네 명이면 한꺼번에 더 많이 %s" % [sums])
	_check(sums[4][1] > sums[1][1] * 1.3 and sums[4][2] > sums[1][2] * 1.5, "정예도 전체 수도 더 많이")
	# 기절은 사람이 많을수록 빨리 풀린다
	var stuns := []
	for heroes: Array in [["lisha"], ["lisha", "robin", "louis", "bryn"]]:
		await _start(heroes)
		var enemy := game.spawn_enemy("robot", Vector3(12, 0, 8))
		enemy.stun = 1.0
		var ticks := 0
		while enemy.stun > 0.0 and ticks < 100:
			_step()
			ticks += 1
		stuns.append(ticks)
	_check(absi(stuns[0] - 60) <= 1 and absi(stuns[1] - ceili(60.0 / Party.SCALE[4]["poise"])) <= 1, "기절하는 시간 %s" % [stuns])
	# 보스의 부하
	for count: int in [1, 4]:
		for region in Regions.ALL.size():
			await _start(["lisha", "robin", "louis", "bryn"].slice(0, count), "boss", 9)
			run.state.region = region
			for who in game.seats:
				who.hero.invuln = 9999.0
			var boss := game.spawn_enemy(Regions.ALL[region]["bosses"][0][0], Vector3.ZERO) as Boss
			boss.cooldown = 999.0
			boss.shifting = 0.0
			boss.wards.clear()
			boss._help_left = 0.1
			_step(12)
			_check(boss._helpers() == (2 if count == 4 else 0), "%d명 지역 %d: 부하 %d" % [count, region, boss._helpers()])
			boss._help_left = 0.1
			_step(12)
			_check(boss._helpers() <= 2, "앞서 부른 부하가 있으면 부르지 않음")
	# 적이 주는 피해
	var hurts := []
	for heroes: Array in [["lisha"], ["lisha", "robin"], ["lisha", "robin", "louis", "bryn"]]:
		await _start(heroes)
		var foe := game.spawn_enemy("robot", Vector3(3, 0, 0))
		_place([Vector3.ZERO])
		var before := _hero(0).hp
		_as(0, func() -> void: game.combat.apply(_hero(0), 20.0, "hurt", foe.position, foe, ["melee"]))
		hurts.append(before - _hero(0).hp)
	_check(hurts[0] > 0.0 and is_equal_approx(hurts[1], hurts[0] * 1.2) and is_equal_approx(hurts[2], hurts[0] * 1.2), "여럿이면 1.2배로 아픔 %s" % [hurts])
	# 떠난 사람은 세지 않는다
	await _start(["lisha", "robin", "louis"])
	var three := game.crowd("hp")
	game.seats[2].away = true
	_check(three == Party.SCALE[3]["hp"] and game.crowd("hp") == Party.SCALE[2]["hp"], "떠난 사람은 빼고 센다")


func _t_down() -> void:
	await _start(["boden", "robin"])
	# 체력만 견주도록 적은 멈춰 둔다
	game.spawn_enemy("robot", Vector3(12, 0, 8)).stun = 999.0
	_place([Vector3.ZERO, Vector3(1.2, 0, 0)])
	run.state.kits[1].revives = 0
	_hero(1).hp = 0.0
	game.take(game.seats[1])
	_hero(1)._check_death()
	game.take(game.me)
	_step()
	_check(_hero(1).dead and game.phase == Game.Phase.FIGHT, "한 사람이 쓰러져도 이어짐")
	game.seats[0].input.held[&"interact"] = true
	_step(60)
	_check(game.seats[1].raised > 0.9 and _hero(1).dead, "일으키는 중")
	game.seats[0].input.held.clear()
	var half := game.seats[1].raised
	_step(20)
	_check(game.seats[1].raised < half, "손을 떼면 되돌아감")
	game.seats[0].input.held[&"interact"] = true
	_hero(0).hp = 60.0
	_hero(0).invuln = 9.0
	_step(60 * 3)
	_check(not _hero(1).dead and is_equal_approx(_hero(1).hp, 30.0) and is_equal_approx(_hero(0).hp, 30.0), "3초면 일으킨 사람의 체력 절반이 건너감 (%.0f, %.0f)" % [_hero(0).hp, _hero(1).hp])
	_check(is_equal_approx(RunDirector.raise_gift(game.seats[0], game.seats[1]), 15.0), "체력이 적으면 건네는 것도 적다")
	game.seats[0].input.held.clear()
	# 긴급 소생은 그 사람 것을 쓴다
	run.state.kits[0].revives = 0
	run.state.kits[1].revives = 1
	_hero(1).hp = 0.0
	game.take(game.seats[1])
	_hero(1)._check_death()
	game.take(game.me)
	_check(not _hero(1).dead and run.state.kits[1].revives == 0, "제 긴급 소생으로 일어섬")
	# 이기면 모두 일어난다
	_hero(1).hp = 0.0
	_hero(1).dead = true
	run.as_lead(run._won_here)
	run.as_seat(game.seats[1], run._won_here)
	_check(not _hero(1).dead and _hero(1).hp > 0.0, "이기면 모두 일어남")
	var ended := [0]
	run.run_over.connect(func(_won: bool) -> void: ended[0] += 1)
	for who in game.seats:
		who.hero.dead = true
	_step()
	_check(game.phase != Game.Phase.FIGHT, "모두 쓰러지면 끝")
	_step(60 * 6)
	_check(ended[0] == 1 and run.state.kits.all(func(k: Kit) -> bool: return k.save.data["stats"]["runs"] == 1), "사람마다 자기 기록에 남음")


## 쓰러진 까닭의 장부: 누구의 어느 공격이 얼마나
func _t_harm() -> void:
	await _start(["lisha", "robin"])
	var hero := _hero(1)
	var harm := game.seats[1].harm
	var most := hero.max_hp()
	_place([Vector3.ZERO, Vector3(8, 0, 0)])
	var robot := game.spawn_enemy("robot", Vector3(12, 0, 8))
	var foe := game.spawn_enemy("katana", Vector3(-12, 0, 8)) as Foe
	robot.stun = 999.0
	foe.stun = 999.0
	foe.current = foe.attacks[0]
	run.state.kits[1].revives = 0
	run.state.kits[1].mods.entries.clear()
	hero.hp = most
	harm.sync(hero.hp, most)
	var hit := func(from: Object, amount: float, tags: Array[String], cause: Variant = []) -> void:
		hero.invuln = 0.0
		hero._enter(Hero.State.FREE)
		game.cause = cause
		game.combat.apply(hero, amount, "hurt", hero.position + Vector3.RIGHT, from, tags)
		game.cause = []
	hit.call(robot, 10.0, ["melee"] as Array[String])
	var first := most - hero.hp
	_check(first > 0.0 and is_equal_approx(harm.parts.get("로봇\n내려치기", 0.0), first), "맞은 만큼 때린 적의 몫 %s" % [harm.parts])
	hero.hp += first * 0.5
	hit.call(foe, 10.0, ["melee"] as Array[String], foe)
	_check(harm.parts.has("카타나 조직원\n" + Harm.way_of(foe)) and Harm.way_of(foe) != "" and is_equal_approx(harm.parts["로봇\n내려치기"], first * 0.5), "회복하면 앞의 몫이 줄고 공격의 이름이 남음 %s" % [harm.parts])
	hero.hp -= 5.0
	hit.call(null, 4.0, ["status", "trap", "fall"] as Array[String])
	_check(is_equal_approx(harm.parts.get(Harm.OWN + "\n", 0.0), 5.0) and harm.parts.has("추락\n"), "스스로 쓴 체력과 추락 %s" % [harm.parts])
	_check(absf(harm.total() - (most - hero.hp)) < 0.2, "몫의 합은 비어 있는 체력 (%.1f, %.1f)" % [harm.total(), most - hero.hp])
	# 막으면서 회복한 것은 되살아난 것이 아니다
	var sum := harm.total()
	hero.hp += 3.0
	_check(not harm.struck(hero, ["로봇", ""], hero.hp - 3.0) and harm.ended.is_empty() and is_equal_approx(harm.total(), sum - 3.0), "맞으며 회복한 것 (%.1f, %.1f)" % [harm.total(), sum])
	# 상태 이상은 건 적의 것이다
	game.take(game.seats[1])
	game.cause = foe
	Status.add(game, hero, "venom", 6.0)
	game.cause = []
	game.take(game.me)
	hero.invuln = 99.0
	_step(70)
	hero.invuln = 0.0
	_check(harm.parts.has("카타나 조직원\n독"), "독은 건 적의 몫 %s" % [harm.parts])
	hero.statuses.clear()
	hit.call(foe, 9999.0, ["melee"] as Array[String], foe)
	var shares := 0.0
	for item: Array in harm.ended.get("parts", []):
		shares += item[2]
	_check(hero.dead and harm.ended["cause"][0] == "카타나 조직원" and absf(shares - most) < 0.5 and absf(harm.ended["all"] - most) < 0.5, "쓰러지면 마지막 공격과 몫을 남김 %s" % [harm.ended])
	_check(harm.top(3).size() <= 3 and harm.top(3)[-1][0] in ["그 밖", "로봇", "추락", "카타나 조직원"], "넘치면 그 밖으로 모음")
	_check(harm.ended["parts"].all(func(item: Array) -> bool: return Harm.words(item).begins_with(item[0])), "몫마다 적을 말이 있음")
	# 탄과 장판은 쏜 적이 사라져도 이름을 지닌다
	game.cause = foe
	var zone := game.add_zone(Vector3.ZERO, {"radius": 1.0, "damage": 1.0, "delay": 9.0, "lisha": true, "tags": ["melee"], "attacker": foe})
	var ring := game.add_ring(Vector3.ZERO)
	game.cause = []
	_check(zone.cause[0] == "카타나 조직원" and ring.cause == zone.cause, "장판과 고리가 이름을 이어받음 %s" % [zone.cause])
	# 화면에 적을 이름이 모두 있다
	var bare: Array[String] = []
	for book: Dictionary in [Foes.ALL, Bosses.ALL]:
		for kind: String in book:
			if not BodenLines.NAMES.has(kind) and not book[kind].has("name"):
				bare.append(kind)
			for spec: Dictionary in book[kind].get("attacks", []):
				if not Harm.WAYS.has(spec["type"]) and not spec["type"] in ["blink", "rally", "shelter", "summon"]:
					bare.append("%s:%s" % [kind, spec["type"]])
	_check(bare.is_empty(), "이름 없는 적이나 공격이 없음 %s" % [bare])
	# 되살아난 때에도 무엇에 쓰러졌는지 알린다
	hero.stand_up(30.0)
	hero.invuln = 0.0
	run.state.kits[1].revives = 1
	hit.call(robot, 9999.0, ["melee"] as Array[String])
	_check(not hero.dead and harm.ended["cause"][0] == "로봇" and absf(harm.total() - (most - hero.hp)) < 0.5, "되살아나도 장부가 맞음 %s" % [harm.parts])


## 쓰러진 동안 다른 사람의 화면 보기
## 동료가 공명이나 각성을 얻으면 그 사람의 초상화와 이름, 얻은 것의 내용이 함께 뜬다
func _t_mates() -> void:
	await _start(["lisha", "robin", "louis"])
	run.state.kits[1].name = "파수꾼"
	run.state.kits[2].name = ""
	game.spawn_enemy("robot", Vector3(12, 0, 8)).stun = 999.0
	var pair: Array = Links.RESONANCE["storm_bond"]["needs"].map(func(group: Array) -> String: return group[0])
	var arm := func(i: int, ids: Array) -> void:
		for id: String in ids:
			game.seats[i].mods.attach("relic", id)
	arm.call(1, pair)
	_step(3)
	_check(not game.hud.has_node("MateCard"), "화면이 없으면 뜨지 않음")
	_check(not game.seats[1].mods.of_source("resonance").is_empty(), "동료의 공명이 켜짐")
	LinkBanner.forced = true
	run.notice = ""
	arm.call(2, pair)
	_step(3)
	arm.call(1, Relics.ALL.keys().filter(func(r: String) -> bool: return Relics.ALL[r]["line"] == "frost" and not Relics.ALL[r].has("line2")).slice(0, Links.need_of("frost")))
	_step(3)
	var card := game.hud.get_node_or_null("MateCard") as MateCard
	_check(card != null and card.queue.size() >= 2, "알림판이 차례를 기다림")
	if card != null:
		var first: Dictionary = card.queue[0]
		_check(first["hero"] == "louis" and first["label"] == "루이" and first["kind"] == "공명" and first["name"] == Links.RESONANCE["storm_bond"]["name"], "이름을 정하지 않은 사람: %s" % [first])
		_check(card.queue.any(func(q: Dictionary) -> bool: return q["label"] == "로빈·파수꾼" and q["kind"] == "각성" and q["name"] == Links.AWAKEN["frost"]["name"]), "캐릭터와 사람의 이름, 각성: %s" % [card.queue.map(func(q: Dictionary) -> Array: return [q["label"], q["kind"], q["name"]])])
		_check(not run.notice.contains(first["name"]), "글로 겹쳐 알리지 않음")
	var mine := game.hud.get_node_or_null("LinkBanner")
	_check(mine == null, "남의 것은 내 연출로 뜨지 않음")
	arm.call(0, pair)
	_step(3)
	_check(game.hud.has_node("LinkBanner") and card != null and card.waiting(), "내 연출이 먼저, 동료의 알림판은 그 뒤에")
	LinkBanner.forced = false
	# 어느 것이든, 누구의 기술 이름으로 풀든 세 줄 안에 든다
	var before := Words.hero
	for table: Array in [["resonance", Links.RESONANCE], ["awaken", Links.AWAKEN], ["zenith", Steps.ZENITH]]:
		for id: String in table[1]:
			var most := 0
			for i in 3:
				var item := MateCard.item_of(game.seats[i], table[0], id)
				_check(item["text"] != "" and not item["text"].contains("{"), "내용: %s %s" % [id, item["text"]])
				most = maxi(most, MateCard.lines_of(item["text"], MateCard.WIDE - MateCard.FACE - 76.0, 11))
			_check(most <= 3, "%s의 내용이 세 줄을 넘음 %d" % [id, most])
	_check(Words.hero == before, "내 기술 이름은 그대로")


func _t_eyes() -> void:
	await _start(["lisha", "robin", "louis"])
	game.spawn_enemy("robot", Vector3(12, 0, 8)).stun = 999.0
	_place([Vector3(-10, 0, 0), Vector3(10, 0, 0), Vector3(0, 0, 6)])
	var key := func(code: Key) -> bool:
		var event := InputEventKey.new()
		event.physical_keycode = code
		event.pressed = true
		return game._look_over(event)
	_check(not key.call(KEY_1) and game.eye() == game.me, "서 있으면 내 화면만")
	game.me.hero.hp = 0.0
	game.me.hero.dead = true
	_step(30)
	var before := game.camera_rig.focus
	_check(key.call(KEY_1) and game.eye() == game.seats[1], "1번이 첫 동료")
	_step(90)
	_check(Shapes.flat_distance(game.camera_rig.focus, _hero(1).position) < 1.0 and Shapes.flat_distance(before, _hero(0).position) < 1.0, "카메라가 그 사람을 비춤 %s" % game.camera_rig.focus)
	_check(game.seat == game.me and game.hero == _hero(0), "차례는 그대로 나")
	_check(key.call(KEY_2) and game.eye() == game.seats[2], "2번이 다음 동료")
	_check(not key.call(KEY_3), "없는 번호는 넘긴다")
	_check(key.call(KEY_2) and game.eye() == game.me, "같은 번호를 다시 누르면 내 자리")
	var pad := InputEventJoypadButton.new()
	pad.pressed = true
	pad.button_index = JOY_BUTTON_RIGHT_SHOULDER
	var seen: Array = []
	for i in 3:
		game._look_over(pad)
		seen.append(game.eye().index)
	_check(seen == [1, 2, 0], "게임패드는 차례로 돈다 %s" % [seen])
	key.call(KEY_1)
	game.seats[1].away = true
	_step()
	_check(game.eye() == game.me and game.eyes == null, "떠난 사람의 화면에서는 돌아옴")
	game.seats[1].away = false
	key.call(KEY_2)
	game.me.hero.stand_up(40.0)
	_step(40)
	_check(game.eyes == null and Shapes.flat_distance(game.camera_rig.focus, _hero(0).position) < 1.0, "일어서면 내 화면")


func _t_rewards() -> void:
	await _start(["lisha", "robin"], "fountain")
	_hero(0).position = Vector3(0, 0, 40)
	_hero(1).position = Vector3(0, 0, 40)
	var done := [0, 0]
	run._lay_reward({"type": "relic", "line": "storm"}, func() -> void: done[0] += 1, func() -> void: done[1] += 1)
	var orb: Prop = game.props[-1]
	_step(5)
	_check(ui.asked.is_empty() and done == [0, 0], "아무도 줍지 않으면 고르는 화면이 뜨지 않음")
	_as(1, run._take_reward)
	_check(ui.asked.size() == 1 and done[0] == 1 and run.owes(game.seats[0]) and not run.owes(game.seats[1]), "주운 사람에게만 고르는 화면이 뜸")
	_check(orb in game.props and orb.done_by.has(1) and not orb.done_by.has(0), "다른 사람의 몫은 그대로 남음")
	_as(1, run._take_reward)
	_check(ui.asked.size() == 1, "한 사람이 두 번 줍지 못함")
	ui.asked[0]["on_pick"].call(0)
	_step(5)
	_check(done[1] == 0 and run.state.kits[1].mods.of_source("relic").size() == 1 and run.state.kits[0].mods.of_source("relic").is_empty(), "주운 사람만 받음")
	var index := run.state.index
	_as(0, func() -> void: run._leave(run._spec("fight", index + 1)))
	_check(run.state.index == index, "제 몫을 줍기 전에는 떠나지 못함")
	_as(0, run._take_reward)
	_check(ui.asked.size() == 2 and not orb in game.props, "모두 주우면 치워짐")
	_step(5)
	_check(done[1] == 0, "고르는 동안은 기다림")
	ui.asked[1]["on_pick"].call(0)
	_step(5)
	_check(done == [1, 1] and run.state.kits[0].mods.of_source("relic").size() == 1 and game.seat == game.me, "모두 고르면 이어짐")
	var before := [run.state.kits[0].credits, run.state.kits[1].credits]
	run._lay_reward({"type": "credits", "amount": 60})
	_as(0, run._take_reward)
	_check(run.state.kits[0].credits > before[0] and run.state.kits[1].credits == before[1], "크레딧도 주운 사람만 받음")
	_as(1, run._take_reward)
	_check(run.state.kits[0].credits - before[0] == run.state.kits[1].credits - before[1] and run.owing().is_empty(), "나중에 주워도 같은 만큼")
	# 상점: 같은 물건이 사람마다 한 벌
	ui.asked.clear()
	var stock: Array = [Shop.MERCHANT[2].duplicate(true)]
	for i in 2:
		run.state.kits[i].credits = 100
		_hero(i).hp = 30.0
		_as(i, func() -> void: run._sell("시험 상점", stock))
	ui.asked[1]["on_pick"].call(0)
	_check(run.state.kits[1].credits < 100 and run.state.kits[0].credits == 100 and _hero(1).hp > 30.0 and _hero(0).hp == 30.0, "산 사람만 값을 치르고 받음")
	ui.asked[0]["on_pick"].call(0)
	_check(run.state.kits[0].credits < 100 and _hero(0).hp > 30.0, "다른 사람도 같은 것을 살 수 있음")


## 인터넷으로 함께할 때: 저마다 줍고, 늦은 사람의 몫은 떠날 때 대신 주워 준다
func _t_shared_rewards() -> void:
	await _start(["lisha", "robin"], "fountain")
	var net := SharedRun.new(run, 0)
	game.net = net
	_place([Vector3(0, 0, 40), Vector3(3, 0, 40)])
	var still := {"inputs": [PackedByteArray(), PackedByteArray()], "orders": []}
	run._lay_reward({"type": "relic", "line": "storm"})
	_as(1, run._take_reward)
	_check(net.asks.has(1) and not net.asks.has(0), "주운 사람에게만 고를 것이 생김")
	var door := run.doors[0]
	_as(0, func() -> void: run._leave(door.data["room"]))
	_check(net.votes.is_empty() and run.owes(game.seats[0]), "제 몫을 줍기 전에는 갈 곳을 고르지 못함")
	net.advance({"inputs": still["inputs"], "orders": [[1, "answer", net.asks[1]["id"], "pick", 0]]})
	_check(run.state.kits[1].mods.of_source("relic").size() == 1 and run.state.kits[0].mods.of_source("relic").is_empty(), "다른 사람에게는 주지 않음")
	net.choose_door(game.seats[1], door)
	net.door_left = 0.001
	var index := run.state.number
	net.advance(still)
	_check(run.state.number != index and run.state.kits[0].mods.of_source("relic").size() == 1, "기다리는 시간이 끝나면 남은 몫을 대신 주워 떠남")
	# 갈림길의 시험: 모두 받고 고른 뒤에 시작한다
	run.enter(run._spec("trial", 5, {"reward": {"type": "trial", "lines": ["storm", "debt"]}}))
	_place([Vector3(0, 0, 40), Vector3(3, 0, 40)])
	_as(0, run._pick_trial.bind("storm", "debt"))
	_check(net.asks.has(0) and not net.asks.has(1) and run.owes(game.seats[1]), "시험: 고른 사람만 먼저 받음")
	net.advance({"inputs": still["inputs"], "orders": [[0, "answer", net.asks[0]["id"], "pick", 0]]})
	if net.asks.has(0):
		net.advance({"inputs": still["inputs"], "orders": [[0, "answer", net.asks[0]["id"], "pick", 1]]})
	_check(run.rival == null, "시험: 다른 사람을 기다림")
	run._claim_left = 0.001
	net.advance(still)
	_check(net.asks.has(1) and run.rival == null, "시험: 자리를 비운 사람의 몫을 대신 주움")
	net._settle(game.seats[1])
	net.advance(still)
	_check(run.rival != null and game.phase == Game.Phase.FIGHT, "시험: 모두 받으면 겨루기가 시작됨")
	run.net = null
	game.net = null


## 봉쇄 구역: 피해를 받은 사람만 보상을 놓친다
func _t_sealed() -> void:
	for hurt: Array in [[], [0], [1], [0, 1]]:
		await _start(["lisha", "robin"])
		run.enter(run._spec("sealed", 4, {"reward": {"type": "credits", "amount": 60, "boost": true}, "exits": [run._spec("fight", 5, {"reward": {"type": "credits"}})]}))
		_check(run._entry_words("sealed")[1].contains("피해를 받지 않고 이기면"), "들어설 때 조건을 알림: %s" % run._entry_words("sealed")[1])
		for i: int in hurt:
			_hero(i).invuln = 0.0
			_as(i, func() -> void: game.combat.apply(_hero(i), 5.0, "hurt", Vector3.ZERO))
		_check(run.state.kits.map(func(k: Kit) -> bool: return k.hurt_here) == [0 in hurt, 1 in hurt], "누가 다쳤는가")
		_place([Vector3(0, 0, 40), Vector3(3, 0, 40)])
		for i in 60 * 60:
			if game.phase != Game.Phase.FIGHT:
				break
			for enemy in game.enemies.duplicate():
				enemy.hp = 0.01
				enemy.armor = 0.0
				enemy.barrier = 0.0
				if enemy.targetable:
					_as(0, func() -> void: game.combat.apply(enemy, 50.0, "slash", enemy.position, _hero(0), ["attack"]))
			for who in game.seats:
				who.hero.invuln = 1.0
			_step()
		var all: bool = hurt.size() == 2
		_check(run.pending_reward.get("type", "") == ("heal" if all else "credits"), "%s 다침: 남은 보상 %s" % [hurt, run.pending_reward])
		var before := [run.state.kits[0].credits, run.state.kits[1].credits]
		for i in 2:
			_check(run.owes(game.seats[i]) == (all or not i in hurt), "%s 다침: %d번의 몫" % [hurt, i])
			_as(i, run._take_reward)
			_check((run.state.kits[i].credits > before[i]) == (not i in hurt), "%s 다침: %d번의 보상" % [hurt, i])
		_check(run.owing().is_empty() and run.doors[0].enabled, "%s 다침: 문이 열림" % [hurt])
	# 보상을 받을 사람이 떠나도 남은 사람이 갇히지 않는다
	await _start(["lisha", "robin"])
	run._lay_reward({"type": "credits", "amount": 60}, run._after_reward)
	run._missed[0] = true
	_step(2)
	_check(not run.pending_reward.is_empty() and not run.doors[0].enabled, "받을 사람을 기다림")
	game.seats[1].away = true
	_step(2)
	_check(run.pending_reward.is_empty() and run.doors[0].enabled, "받을 사람이 떠나면 문이 열림")


## 이야기를 보는 사람이 있으면 다 볼 때까지 모두 멈춘다
func _t_tales() -> void:
	await _start(["lisha", "robin"])
	var net := SharedRun.new(run, 0)
	game.net = net
	_place([Vector3(0, 0, 3), Vector3(3, 0, 3)])
	var foe := game.spawn_enemy("robot", Vector3(0, 0, -3))
	var none := [PackedByteArray(), PackedByteArray()]
	_check(Online._allowed(["tale"]) and Online._allowed(["ready"]) and not Online._allowed(["tale", 1]), "손님도 이야기를 보는 중이라고 알릴 수 있음")
	net.wait_for_all()
	net.advance({"inputs": none, "orders": [[0, "ready"], [1, "tale"]]})
	var from := foe.position
	var hp := _hero(0).hp
	# 1분마다 한 쪽씩, 5분 동안 읽는다
	for minute in 5:
		for i in 60 * 60:
			net.advance({"inputs": none, "orders": []})
		net.advance({"inputs": none, "orders": [[1, "tale"]]})
	_check(net.held() and foe.position == from and _hero(0).hp == hp, "5분을 읽어도 적이 움직이지 않음")
	net.advance({"inputs": none, "orders": [[1, "ready"]]})
	_check(not net.held(), "다 보면 이어짐")
	for i in 300:
		net.advance({"inputs": none, "orders": []})
	_check(foe.position != from, "그 뒤에는 적이 움직임")
	# 연결이 이상해 소식이 끊긴 사람을 끝없이 기다리지는 않는다. 화면은 그보다 먼저 저절로 닫힌다
	net.wait_for_all()
	net.advance({"inputs": none, "orders": [[0, "ready"], [1, "tale"]]})
	for i in int(SharedRun.TALE_TIME * 60) + 2:
		net.advance({"inputs": none, "orders": []})
	_check(not net.held() and SharedRun.TALE_REST + 45.0 < SharedRun.TALE_TIME, "소식이 끊기면 이어 감")
	var scene := TaleScreen.meet("lisha", "r0")
	scene.limit = SharedRun.TALE_REST
	var told := [0]
	scene.moved.connect(func() -> void: told[0] += 1)
	scene.next()
	_check(told[0] == 1, "쪽을 넘기면 알림")
	scene.free()
	run.net = null
	game.net = null


func _t_doors() -> void:
	await _start(["lisha", "robin"])
	_hero(0).hp = 70.0
	_hero(1).hp = 40.0
	var index := run.state.index
	run._go_on(run._spec("fight", index + 1))
	_check(run.state.index == index + 1 and is_equal_approx(_hero(0).hp, 70.0) and is_equal_approx(_hero(1).hp, 40.0), "다음 구역에 저마다의 체력으로 함께 감")
	_check(_hero(0).position.distance_to(_hero(1).position) > 1.0, "나란히 섬")
	_check(run.state.kits[0].record["rooms"] == run.state.kits[1].record["rooms"], "지난 구역 수도 함께")


func _t_save() -> void:
	var state := _party(["lisha", "robin"])
	state.kits[0].credits = 11
	state.kits[1].credits = 22
	state.kits[1].mods.attach("relic", "storm_attack")
	var data := state.to_dict()
	var again := RunState.from_dict(JSON.to_native(JSON.parse_string(JSON.stringify(JSON.from_native(data)))))
	_check(again.kits.size() == 2 and again.kits[0].credits == 11 and again.kits[1].credits == 22 and again.kits[1].hero == "robin" and again.kits[1].name == "친구1", "두 사람의 것을 그대로 불러옴")
	_check(again.kits[1].mods.of_source("relic").size() == 1 and again.kits[0].mods.of_source("relic").is_empty(), "유물도 저마다")
	var alone := _party(["lisha"]).to_dict()
	_check(not alone.has("others") and RunState.from_dict(alone).kits.size() == 1, "혼자의 저장은 예전 모양 그대로")


## 브린: 동료를 계약자로 삼으면 열매, 덩굴, 보호막이 그 사람에게 간다
func _t_pact() -> void:
	await _start(["bryn", "robin"])
	_place([Vector3(-5, 0, 0), Vector3(5, 0, 0)])
	var bryn := _hero(0) as Bryn
	var robin := _hero(1)
	game.seats[0].input.cursor_override = robin.position
	game.seats[0].input.cursor = robin.position
	game.seats[0].input.held[&"guard"] = true
	game.seats[0].input.pressed[&"guard"] = true
	_step(2)
	game.seats[0].input.held[&"guard"] = false
	_check(bryn.contractor() == robin, "커서로 가리킨 동료가 계약자")
	_step(60)
	robin.over = 0.0
	game.seats[0].input.held[&"guard"] = true
	game.seats[0].input.pressed[&"guard"] = true
	_step(2)
	game.seats[0].input.held[&"guard"] = false
	_check(robin.over > 8.0 and bryn.over > 8.0, "다시 누르면 둘에게 보호막: %.0f %.0f" % [bryn.over, robin.over])
	var before := game.seats[1].mods.stat("damage", 10.0)
	var mine := game.seats[0].mods.stat("damage", 10.0)
	_as(0, func() -> void:
		bryn.picked = "might"
		bryn._eat())
	_check(game.seats[1].mods.stat("damage", 10.0) > before + 1.0 and is_equal_approx(game.seats[0].mods.stat("damage", 10.0), mine), "열매의 힘은 계약자에게만")
	# 우대 조건은 동료의 낙인을 1.3배로, 중개 수수료는 그 절반을 브린에게. 무르익은 열매는 자신과 맺은 계약에만 듣는다
	var gift := func(parts: Array) -> Array:
		var got: Array = []
		_as(0, func() -> void:
			for id: String in parts:
				game.mods.attach("upgrade", id)
			bryn._apply_brands()
			got.append_array([game.seats[0].mods.stat("damage", 10.0) - mine, game.seats[1].mods.stat("damage", 10.0) - before])
			bryn.pact = -1
			bryn._apply_brands()
			got.append(game.seats[0].mods.stat("damage", 10.0) - mine)
			bryn.pact = 1
			for id: String in parts:
				game.mods.detach("upgrade", id)
			bryn._apply_brands())
		return got
	# 모험가마다 기본 피해의 배율이 달라 저마다의 낙인 하나로 견준다
	var plain: Array = gift.call([])
	var one := [plain[2], plain[1], plain[2]]
	for item: Array in [[[], 0.0, 1.0, 1.0], [["bryn_favor"], 0.0, 1.3, 1.0], [["bryn_fee"], 0.5, 1.0, 1.0], [["bryn_favor", "bryn_fee"], 0.65, 1.3, 1.0], [["bryn_ripe"], 0.0, 1.0, 1.3]]:
		var got: Array = gift.call(item[0])
		_check(range(3).all(func(i: int) -> bool: return absf(got[i] / one[i] - item[i + 1]) < 0.01), "낙인의 힘(브린, 동료, 자신과 맺을 때) %s: %s" % [item[0], range(3).map(func(i: int) -> String: return "%.2f" % (got[i] / one[i]))])
	var foe := game.spawn_enemy("robot", Vector3(7, 0, 0))
	foe.targetable = true
	foe.stun = 99.0
	_as(0, func() -> void: bryn._fire_q())
	_check(foe.hp < foe.max_hp, "덩굴은 계약자의 둘레에서 솟음")
	robin.dead = true
	# 때린 순간의 멈춤이 지나야 다시 움직인다
	_step(20)
	_check(bryn.contractor() == bryn and game.seats[0].mods.stat("damage", 10.0) > mine + 1.0, "동료가 쓰러지면 낙인이 브린에게 돌아옴")


## 함께할 때만 나오는 개조 부품은 혼자 하는 탐사에 나오지 않는다
func _t_parts() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var extra := Upgrades.ALL.keys().filter(func(id: String) -> bool: return Upgrades.ALL[id].get("party", false))
	_check(extra.size() == 2 * Heroes.ALL.size() and Heroes.ALL.keys().all(func(hero: String) -> bool: return extra.filter(func(id: String) -> bool: return Upgrades.ALL[id]["hero"] == hero).size() == 2), "함께할 때만 나오는 부품은 모험가마다 둘: %d" % extra.size())
	extra = extra.filter(func(id: String) -> bool: return Upgrades.ALL[id]["hero"] == "bryn")
	for heroes: Array in [["bryn"], ["bryn", "robin"], ["robin", "bryn"]]:
		var state := _party(heroes)
		state.kit = state.kits[heroes.find("bryn")]
		var seen := {}
		for i in 200:
			for id in Offers.upgrades(state, rng):
				seen[id] = true
		_check(seen.size() == (12 if heroes.size() == 1 else 14) and extra.all(func(id: String) -> bool: return seen.has(id) == (heroes.size() > 1)), "%s에게 나온 부품 %d가지" % [heroes, seen.size()])
		_check(Rewards._upgrades_left(state).size() == seen.size(), "남은 부품의 수도 같음")
	var other := _party(["robin", "bryn"])
	_check(Offers.upgrades(other, rng).all(func(id: String) -> bool: return Upgrades.ALL[id]["hero"] == "robin"), "다른 모험가에게는 나오지 않음")


## 함께할 때만 나오는 부품: 저마다 동료에게 정말 닿고, 나에게는 붙지 않는다
func _t_gifts() -> void:
	var cases := {
		"lisha_shelter": func(_me: Hero, _foe: Enemy) -> void: game.event("guard", {}),
		"lisha_relay": func(_me: Hero, _foe: Enemy) -> void: game.event("catch", {}),
		"boden_cheer": func(me: Hero, _foe: Enemy) -> void: me._fire_e(),
		"sirius_dividend": func(me: Hero, foe: Enemy) -> void:
			me.raid = {"foe": foe, "left": 0, "paid": true}
			me._raid_over(true),
		"baekha_lend": func(me: Hero, _foe: Enemy) -> void:
			me._plant(Vector3(2, 0, 0))
			me._tick_lend(1.0),
		"baekha_back": func(_me: Hero, _foe: Enemy) -> void: game.event("guard", {}),
		"rubelia_errand": func(me: Hero, _foe: Enemy) -> void:
			game.phase = Game.Phase.FIGHT
			me.spirit = "pebbles"
			me._fire_q(),
		"rubelia_share": func(_me: Hero, _foe: Enemy) -> void: game.event("e_start", {}),
		"louis_supply": func(_me: Hero, _foe: Enemy) -> void: game.event("e_start", {}),
		"robin_trail": func(_me: Hero, _foe: Enemy) -> void: game.event("throw", {}),
		"florain_table": func(_me: Hero, _foe: Enemy) -> void: game.event("e_start", {}),
		"cheshire_vanish": func(_me: Hero, _foe: Enemy) -> void: game.event("throw", {}),
		"cheshire_deal": func(me: Hero, _foe: Enemy) -> void: me._shuffle_deck(true),
		"iskazena_share": func(me: Hero, _foe: Enemy) -> void:
			me.imbued = 3.0
			me._tick_company(1.0),
		"iskazena_vigil": func(me: Hero, _foe: Enemy) -> void:
			me.souls = 9
			game.seats[1].hero.hp = 10.0
			me._tick_company(1.0),
	}
	var look := func(who: Hero) -> Array:
		return [who.over, who.veil_time, who.q_cooldown, who.e_cooldown, game.seat_of(who).mods.of_source("temp").map(func(e: Dictionary) -> String: return e["id"])]
	for id: String in cases:
		var hero: String = Upgrades.ALL[id]["hero"]
		var seen := {}
		for with: bool in [false, true]:
			await _start([hero, "lisha" if hero != "lisha" else "robin"])
			_place([Vector3.ZERO, Vector3(3, 0, 0)])
			var mate: Hero = game.seats[1].hero
			mate.q_cooldown = 9.0
			mate.e_cooldown = 9.0
			var foe := game.spawn_enemy("robot", Vector3(0, 0, 2))
			foe.targetable = true
			foe.stun = 99.0
			_as(0, func() -> void:
				if with:
					game.mods.attach("upgrade", id)
				cases[id].call(game.hero, foe))
			seen[with] = look.call(mate)
		_check(seen[true] != seen[false], "%s: 동료에게 닿음 %s" % [id, seen[true]])
		_check(game.seat == game.seats[0], "%s: 차례가 제자리로 돌아옴" % id)
	# 동료의 타격을 듣는 것
	for item: Array in [["boden_joint", func(me: Hero, foe: Enemy) -> void: me.add_doubt(foe), func(me: Hero, foe: Enemy) -> float: return me.doubts(foe)],
			["sirius_joint", func(_me: Hero, _foe: Enemy) -> void: pass, func(me: Hero, foe: Enemy) -> float: return me.debt_of(foe)],
			["robin_kindle", func(me: Hero, foe: Enemy) -> void: me._mark(foe, "ember", {"time": 5.0, "beat": 1.0}, Color.RED), func(_me: Hero, foe: Enemy) -> float: return -foe.hp]]:
		var got := {}
		for with: bool in [false, true]:
			await _start([Upgrades.ALL[item[0]]["hero"], "lisha"])
			_place([Vector3.ZERO, Vector3(3, 0, 0)])
			var foe := game.spawn_enemy("robot", Vector3(0, 0, 2))
			foe.targetable = true
			foe.stun = 99.0
			foe.max_hp = 1000.0
			foe.hp = 1000.0
			var me: Hero = game.seats[0].hero
			_as(0, func() -> void:
				if with:
					game.mods.attach("upgrade", item[0])
				item[1].call(me, foe))
			_as(1, func() -> void:
				for i in 12:
					game.combat.apply(foe, 10.0, "slash", Vector3.ZERO, game.hero, ["attack"]))
			got[with] = item[2].call(me, foe)
		_check(got[true] > got[false], "%s: 동료가 때리면 %.1f → %.1f" % [item[0], got[false], got[true]])
	# 배달 요리: 동료의 발밑에 한 그릇 더
	var bowls := []
	for with: bool in [false, true]:
		await _start(["florain", "lisha"])
		_place([Vector3.ZERO, Vector3(7, 0, 0)])
		_as(0, func() -> void:
			if with:
				game.mods.attach("upgrade", "florain_deliver")
			game.hero.notes.assign(["sweet", "sweet", "sweet"])
			game.hero._fire_e())
		bowls.append(game.seats[0].hero.treats.size())
	_check(bowls[1] == bowls[0] + 1, "배달 요리 %s" % [bowls])
	# 공동 배선: 루이와 동료 사이에 선 적이 지져진다
	var left := []
	for with: bool in [false, true]:
		await _start(["louis", "lisha"])
		_place([Vector3.ZERO, Vector3(8, 0, 0)])
		var foe := game.spawn_enemy("robot", Vector3(4, 0, 0))
		foe.targetable = true
		foe.stun = 99.0
		_as(0, func() -> void:
			if with:
				game.mods.attach("upgrade", "louis_wire")
			game.hero.volt_out = true
			game.hero.volt_time = 5.0
			game.hero._volt.global_position = Vector3(0, 0, -5)
			game.hero._arc_beat = 0.0
			game.hero._tick_props(0.05))
		left.append(foe.hp)
	_check(left[1] < left[0], "공동 배선 %s" % [left])


## 함께할 때의 귀환: 모두가 동의해야 하고, 거둘 수 있고, 나간 사람은 기다리지 않는다
func _t_home() -> void:
	for leaves: bool in [false, true]:
		await _start(["lisha", "robin", "bryn"])
		var shared := SharedRun.new(run, 0)
		var turn := func(orders: Array, count: int = 1) -> void:
			for i in count:
				shared.advance({"inputs": [], "orders": orders if i == 0 else []})
		game.phase = Game.Phase.FIGHT
		turn.call([[0, "home", true], [1, "home", true]])
		_check(not run.returning and shared.homes.size() == 2, "둘만 동의하면 남음")
		turn.call([[1, "home", false]], 5)
		_check(shared.homes.keys() == [0], "동의를 거둠")
		turn.call([[1, "home", true]])
		shared.ask(game.seats[2], {"options": [{"title": "가"}], "on_pick": func(_i: int) -> void: pass})
		turn.call([[2, "gone"]] if leaves else [[2, "home", true]])
		_check(run.returning and shared.asks.is_empty() and game.phase == Game.Phase.ENDING, "남은 일행이 모두 동의하면 돌아감")
		turn.call([], 100)
		_check(run.over and not game.won and run.state.kits.slice(0, 2).all(func(k: Kit) -> bool: return k.save.data["stats"]["last"]["returned"]), "저마다의 기록에 귀환으로 적힘")
	_check(Online._allowed(["home", true]) and not Online._allowed(["home"]) and not Online._allowed(["home", 1]), "손님이 보낼 수 있는 귀환 명령")


func _t_veil() -> void:
	await _start(["lisha", "robin"])
	var settings: Dictionary = Save.defaults()["settings"]
	_check(settings["fx"] and settings["mate_fx"] and settings["fx_dim"] == 0.0, "처음에는 모두 보임")
	Veil.apply(settings)
	_check(Veil.of(game.seats[0], game) == 1.0 and Veil.of(game.seats[1], game) < 1.0 and Veil.of(game.seats[1], game) > 0.0 and Veil.of(null, game) == 1.0, "동료의 것만 조금 옅음")
	var feedback := game.feedback
	feedback.reset()
	settings["fx"] = false
	settings["mate_fx_dim"] = 0.9
	Veil.apply(settings)
	feedback.owned(game.seats[0], feedback.area.bind(Vector3.ZERO, 2.0, Color.WHITE))
	_check(feedback._effects.is_empty(), "내 이펙트를 끄면 그리지 않음")
	feedback.owned(game.seats[1], feedback.area.bind(Vector3.ZERO, 2.0, Color.WHITE))
	_check(feedback._effects.size() == 1 and (feedback._effects[0]["node"] as GeometryInstance3D).transparency > 0.9, "동료의 것은 흐리게")
	feedback.area(Vector3.ZERO, 2.0, Color.WHITE)
	_check((feedback._effects[1]["node"] as GeometryInstance3D).transparency == 0.0, "적의 것은 그대로")
	# 모험가의 차례에 적이 터져도 적의 이펙트다
	feedback.reset()
	settings["mate_fx"] = false
	Veil.apply(settings)
	var enemy := game.spawn_enemy("robot", Vector3(2, 0, 0))
	enemy.targetable = true
	feedback.owned(game.seats[0], game.combat.apply.bind(enemy, 9999.0, "slash", Vector3.ZERO, _hero(0), ["attack"] as Array[String]))
	_check(enemy.dead and feedback._effects.size() >= 1, "적이 터지는 것은 꺼도 보임")
	Veil.apply(Save.defaults()["settings"])
	_check(Veil.own == 1.0, "되돌림")
