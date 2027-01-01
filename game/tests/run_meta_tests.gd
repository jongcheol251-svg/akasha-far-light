extends "res://tests/run_flow_tests.gd"
## 판 밖 성장 시험: 기록기, 물건, 형태, 계약, 공사의 항목마다 판에서의 효과를 확인한다. 저장은 user://test_프로세스번호/ 만 쓴다.
## 실행: Godot_v4.8-stable_win64_console.exe --headless --fixed-fps 60 --path game --script res://tests/run_meta_tests.gd
## 일부만: -- recorder,keepsakes

var _serial: int = 0


func _go() -> void:
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_IGNORE
	root.content_scale_size = Vector2i(1280, 720)
	DirAccess.make_dir_recursive_absolute(folder)
	await process_frame
	var only := ",".join(OS.get_cmdline_user_args()).split(",", false)
	for test: Callable in [_m_recorder, _m_keepsakes, _m_honors, _m_forms, _m_contracts, _m_deals, _m_works, _m_money, _m_save, _m_standard, _m_assist, _m_input, _m_pad, _m_lesson, _m_stories, _m_music, _m_sounds, _m_album, _m_voyage, _m_screens, _m_jump, _m_faces, _m_home, _m_party, _m_versus, _m_training, _m_pinned, _m_numbers]:
		section = test.get_method().trim_prefix("_m_")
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

func _fresh() -> Save:
	_serial += 1
	return _save("m%d" % _serial)


## 주어진 저장 상태로 새 판을 열고, 적이 없는 빈 방으로 만든다
func _room(save: Save, seed_value: int = 1) -> void:
	await _start(seed_value, null, save)
	game.waves.reset()
	game.phase = Game.Phase.READY
	Arena.reset()
	for zone in game.zones:
		zone.queue_free()
	game.zones.clear()
	for prop in game.props:
		prop.enabled = false
	game.lisha.position = Vector3.ZERO
	game.lisha.facing = Vector3(0, 0, 1)
	game.input.cursor_override = Vector3(0, 0, 5)


func _with(key: String, value: Variant) -> Save:
	var save := _fresh()
	save.data[key] = value
	return save


func _recorder(id: String, level: int) -> void:
	var save := _with("recorder", {id: level})
	save.data["recorder_side"][RecorderData.ALL[id]["row"]] = RecorderData.ALL[id]["side"]
	await _room(save)


func _keep(id: String, level: int = 1) -> void:
	var save := _with("keepsake", id)
	save.data["keepsakes"] = {id: {"battles": 0, "level": level}}
	await _room(save)


func _form(id: String, level: int) -> void:
	var save := _with("form", id)
	save.data["forms"] = {id: level}
	await _room(save)


func _contract(id: String, level: int) -> void:
	await _room(_with("contracts", {id: level}))


## 리샤를 보고 있는 시험용 적
func _foe(at: Vector3 = Vector3(0, 0, 3)) -> Enemy:
	var enemy := _dummy("robot", at)
	enemy.body.rotation.y = PI
	return enemy


func _hurt(amount: float, tags: Array[String] = [], from: Vector3 = Vector3(0, 0, 5)) -> float:
	game.lisha.invuln = 0.0
	var before := game.lisha.hp
	game.combat.apply(game.lisha, amount, "hurt", from, null, tags)
	return before - game.lisha.hp


func _room_start(kind: String = "fight") -> void:
	game.event("room_start", {"kind": kind})


func _room_end(hurt: bool = false) -> void:
	game.event("room_end", {"kind": "fight", "hurt": hurt})


func _relic_of(line: String) -> String:
	for id: String in Relics.ALL:
		if Relics.ALL[id]["line"] == line and Relics.ALL[id].get("pickable", true):
			return id
	return ""


func _share(wanted: Callable, count: int = 4000) -> float:
	var hits := 0
	for i in count:
		hits += int(wanted.call())
	return float(hits) / count


# --- 항해 기록기 24종 ---

func _m_recorder() -> void:
	_check(RecorderData.ALL.size() == 24, "기록기 24종: %d" % RecorderData.ALL.size())
	var sums := {"A": 0, "B": 0}
	for id: String in RecorderData.ALL:
		for cost: int in RecorderData.ALL[id]["costs"]:
			sums[RecorderData.ALL[id]["side"]] += cost
	_check(sums["A"] == 100 + 70 + 1530 + 50 + 250 + 100 + 525 + 625 + 550 + 2000 + 2000 + 11000, "A 비용 합: %d" % sums["A"])
	_check(sums["B"] == 100 + 90 + 600 + 70 + 300 + 180 + 270 + 750 + 200 + 1500 + 2500 + 10000, "B 비용 합: %d" % sums["B"])

	await _recorder("blind_spot", 3)
	var enemy := _foe()
	enemy.body.rotation.y = 0.0
	_near(_hit(enemy, 10.0), 13.0, "blind_spot: 등 뒤")
	await _recorder("first_contact", 2)
	enemy = _foe()
	_near(_hit(enemy, 10.0), 13.0, "first_contact: 다치지 않은 적")
	_near(_hit(enemy, 10.0), 10.0, "first_contact: 다친 뒤에는 없음")
	await _recorder("field_aid", 3)
	game.lisha.hp = 50.0
	run._leave(run.doors[0].data["room"])
	_near(run.state.hp, 53.0, "field_aid: 구역을 나갈 때")
	await _recorder("salvage_heal", 2)
	game.lisha.hp = 50.0
	run.give({"type": "shard", "amount": 10}, Callable())
	_near(game.lisha.hp, 56.0, "salvage_heal: 조각 10의 60%")
	run.give({"type": "part", "amount": 10}, Callable())
	_near(game.lisha.hp, 56.0, "salvage_heal: 다른 재화는 아님")
	await _recorder("recall_hold", 2)
	_check(run.state.revives == 2 and run.state.revives_max == 2, "recall_hold: 2회")
	_hurt(999.0)
	_check(not game.lisha.dead and game.lisha.hp == 50.0 and run.state.revives == 1, "recall_hold: 50%로 일어남")
	await _recorder("room_hold", 1)
	_hurt(999.0)
	_check(not game.lisha.dead and is_equal_approx(game.lisha.hp, 30.0), "room_hold: 30%%로 일어남 (%.1f)" % game.lisha.hp)
	_room_start()
	_hurt(999.0)
	_check(not game.lisha.dead, "room_hold: 새 구역에서는 다시")
	_hurt(999.0)
	_check(game.lisha.dead, "room_hold: 구역마다 한 번")
	for pair: Array in [["", true], ["extra_step", false]]:
		if pair[0] == "":
			await _room(_fresh())
		else:
			await _recorder(pair[0], 1)
		game.input.pressed[&"dash"] = true
		_step()
		_check((game.lisha.dash.cooldown > 0.0) == pair[1], "extra_step: 대쉬 한 번 뒤 대기 여부 %s" % pair[1])
	await _recorder("evade_rush", 1)
	enemy = _foe()
	game.lisha.dash.invuln = 0.2
	_hurt(10.0)
	_near(_hit(enemy, 10.0), 15.0, "evade_rush: 피한 뒤 피해 +50%")
	_near(game.mods.stat("dodge", 0.0), 0.5, "evade_rush: 회피 +50%")
	_secs(2.1)
	_near(_hit(enemy, 10.0), 10.0, "evade_rush: 2초 뒤 사라짐")
	await _recorder("tag_strike", 5)
	enemy = _foe()
	_near(_hit(enemy, 10.0), 10.0, "tag_strike: 표식 전")
	_hit(enemy, 10.0, ["q", "throw"])
	_near(_hit(enemy, 10.0), 15.0, "tag_strike: 표식 뒤 +50%")
	_secs(6.1)
	_near(_hit(enemy, 10.0), 10.0, "tag_strike: 6초 뒤 사라짐")
	await _recorder("tag_drain", 5)
	enemy = _foe()
	var speed := enemy.speed
	_hit(enemy, 10.0, ["q", "throw"])
	_hit(enemy, 10.0, ["q", "return"])
	_check(is_equal_approx(enemy.speed, speed * 0.7) and is_equal_approx(enemy.power, 0.7), "tag_drain: 속도와 피해 -30%, 한 번만")
	await _recorder("quick_hands", 2)
	game.input.pressed[&"skill_q"] = true
	_secs(0.15)
	_check(game.lisha.q_cooldown > 3.37 and game.lisha.q_cooldown <= 3.58, "quick_hands: 던지기 대기 3.57초 (%.2f)" % game.lisha.q_cooldown)
	await _recorder("bond_cycle", 2)
	game.lisha.e_time = DELTA
	_step(2)
	_check(game.lisha.e_cooldown > 22.6 and game.lisha.e_cooldown <= 22.73, "bond_cycle: E 대기 22.7초 (%.2f)" % game.lisha.e_cooldown)
	await _recorder("travel_fund", 10)
	_check(run.state.credits == 100, "travel_fund: 시작 크레딧 100")
	await _recorder("interest", 3)
	run.state.credits = 100
	run._boss_down()
	_check(run.state.credits == 115, "interest: 지역을 넘을 때 +15%%: %d" % run.state.credits)
	await _recorder("thick_suit", 10)
	_check(game.lisha.max_hp() == 150.0 and game.lisha.hp == 150.0, "thick_suit: 최대 체력 +50")
	await _recorder("composure", 5)
	enemy = _foe()
	_near(_hit(enemy, 10.0), 12.5, "composure: 체력이 많을 때")
	game.lisha.hp = 50.0
	_near(_hit(enemy, 10.0), 10.0, "composure: 80% 아래에서는 없음")
	await _recorder("overlap", 2)
	enemy = _foe()
	Status.add(game, enemy, "debt", 1.0)
	_near(_hit(enemy, 10.0), 10.0, "overlap: 상태 하나")
	enemy.statuses["venom"] = enemy.statuses["debt"].duplicate(true)
	var taken: float = Status.factor(enemy, "taken")
	_near(_hit(enemy, 10.0), 14.0 * taken, "overlap: 상태 둘 +40%")
	await _recorder("wide_ties", 2)
	_near(game.mods.stat("damage", 10.0), 10.0, "wide_ties: 유물이 없으면 없음")
	game.mods.attach("relic", _relic_of("storm"))
	var one := game.mods.stat("damage", 10.0)
	_room_start()
	_near(game.mods.stat("damage", 10.0) - one, 0.5, "wide_ties: 계열 1개 +5%")
	game.mods.attach("relic", _relic_of("debt"))
	game.event("relic", {"id": _relic_of("debt")})
	_near(game.mods.stat("damage", 10.0) - one, 1.0, "wide_ties: 계열 2개 +10%")

	await _room(_fresh())
	var rare := _share(func() -> bool: return Offers.roll_rarity(run.state, false, run.state.rng) == 1)
	var epic := _share(func() -> bool: return Offers.roll_rarity(run.state, false, run.state.rng) == 2)
	var gold := _share(func() -> bool: return Rewards.is_gold(Rewards.draw(run.state, run.state.rng)))
	await _recorder("lucky_find", 40)
	_near(_share(func() -> bool: return Offers.roll_rarity(run.state, false, run.state.rng) == 1), rare + 0.40, "lucky_find: 희귀 +40%p", 0.04)
	await _recorder("deep_find", 20)
	_near(_share(func() -> bool: return Offers.roll_rarity(run.state, false, run.state.rng) == 2), epic + 0.20, "deep_find: 영웅 +20%p", 0.03)
	await _recorder("gold_sense", 10)
	_near(_share(func() -> bool: return Rewards.is_gold(Rewards.draw(run.state, run.state.rng))), gold + 0.20, "gold_sense: 금색 +20%p", 0.04)
	await _recorder("legacy", 10)
	_near(game.mods.stat("legend_chance", 0.0), 0.10, "legacy: 전승 확률 보정")
	_check(FileAccess.get_file_as_string("res://scripts/mods/offers.gd").contains("legend_chance"), "legacy: 선택지 규칙(offers.gd)이 legend_chance를 읽음")
	await _recorder("reroute", 8)
	_check(run.state.dice == 8, "reroute: 문 주사위 8")
	await _recorder("second_look", 4)
	_check(run.state.pick_dice == 4, "second_look: 선택지 주사위 4")

	# 같은 줄은 켠 쪽만, 잠금과 B 조건, 초기화
	var save := _with("recorder", {"blind_spot": 1, "first_contact": 1})
	await _room(save)
	_check(run.state.mods.of_source("recorder").size() == 1 and not run.state.mods.find("recorder", "blind_spot").is_empty(), "같은 줄은 A만")
	save = _fresh()
	save.gain("shard", 100)
	_check(not MetaRules.buy_recorder(save, "first_contact"), "B는 조각 300을 모으기 전에는 잠김")
	_check(not MetaRules.buy_recorder(save, "tag_strike"), "5번 줄은 카드로 열어야 함")
	save.gain("shard", 200)
	_check(MetaRules.buy_recorder(save, "first_contact") and save.data["money"]["shard"] == 290, "B 구매")
	save.gain("card", 70)
	_check(not MetaRules.open_rows(save, 1), "줄 묶음은 차례로")
	_check(MetaRules.open_rows(save, 0) and MetaRules.open_rows(save, 1) and MetaRules.open_rows(save, 2) and MetaRules.open_rows(save, 3) and save.data["money"]["card"] == 5, "모두 여는 데 카드 65")
	_check(not MetaRules.open_rows(save, 3), "두 번 열 수 없음")
	_check(MetaRules.buy_recorder(save, "tag_strike"), "연 줄은 살 수 있음")
	_check(MetaRules.reset_recorder(save) and save.data["money"]["shard"] == 300 and save.data["money"]["card"] == 4 and save.data["recorder"].is_empty(), "초기화: 전액 환급")
	_check(save.data["totals"]["shard"] == 300 and not MetaRules.reset_recorder(save), "환급은 모은 양이 아니고, 비었으면 초기화 없음")


# --- 모험가의 물건 34개 ---

func _m_keepsakes() -> void:
	_check(Keepsakes.ALL.size() == 40, "물건 40개: %d" % Keepsakes.ALL.size())
	for id: String in Keepsakes.ALL:
		_check(Texts.THANKS.has(Keepsakes.ALL[id]["giver"]), "주는 이: " + id)
		var line := KeepsakeIcon.line_of(id)
		_check(Relics.LINES[line].get("who", "") == Keepsakes.ALL[id]["giver"] or Keepsakes.ALL[id]["giver"] == "trader", "준 사람의 원판: %s %s" % [id, line])
		_check(ResourceLoader.exists("res://assets/icons/disc/%s.png" % line) and ResourceLoader.exists(KeepsakeIcon.art_of(id)), "그림이 없어도 표시가 나옴: %s %s" % [id, KeepsakeIcon.art_of(id)])
	# 얼굴 그림: 표정 7장이 모두 있고, 대사에 적은 표정이 실제로 있다
	for who: String in Portraits.OWN:
		var moods := Portraits.MOODS + [Portraits.OWN[who]]
		for mood: String in moods:
			_check(ResourceLoader.exists(Portraits.FOLDER % [who, mood]), "그림: %s %s" % [who, mood])
		for line: Dictionary in Texts.LINES.filter(func(l: Dictionary) -> bool: return l["who"] == who):
			_check(line.get("mood", "") in moods, "대사의 표정: %s %s" % [who, line["when"]])
		_check(not Texts.THANKS.has(who) or Texts.THANKS_MOODS.get(who, "") in moods, "선물의 표정: " + who)
	for mood: String in Texts.LOAN_MOODS:
		_check(ResourceLoader.exists(Portraits.FOLDER % ["sirius", mood]), "시리우스의 표정: " + mood)
	for who: String in Texts.JOIN:
		_check(Texts.JOIN_MOODS[who].size() == Texts.JOIN[who].size(), "합류 이야기의 표정 수: " + who)
		for mood: String in Texts.JOIN_MOODS[who]:
			_check(ResourceLoader.exists(Portraits.FOLDER % [who, mood]), "합류 이야기의 표정: %s %s" % [who, mood])
	_check(Texts.LOAN_MOODS.size() == Texts.LOAN.size() and Portraits.OWN.size() == 11 and Portraits.face("trader") == null and Portraits.face("lisha", "없는 표정") != null, "그림이 없는 인물과 표정")

	await _keep("worn_strap")
	_check(game.lisha.max_hp() == 125.0, "worn_strap")
	await _keep("mirror_brace")
	_near(_hurt(10.0), 8.0, "mirror_brace: 앞 -20%")
	_near(_hurt(10.0, [], Vector3(0, 0, -5)), 11.0, "mirror_brace: 뒤 +10%")
	await _keep("night_scarf")
	var enemy := _foe()
	_near(_hit(enemy, 10.0), 11.0, "night_scarf: 다치지 않은 적")
	enemy.body.rotation.y = 0.0
	_near(_hit(enemy, 10.0), 11.0, "night_scarf: 등 뒤")
	await _keep("pinned_moth", 3)
	enemy = _foe()
	_room_start()
	_room_end(true)
	_near(_hit(enemy, 10.0), 10.0, "pinned_moth: 다친 전투는 세지 않음")
	for i in 3:
		_room_start()
		_room_end(false)
	_near(_hit(enemy, 10.0), 10.6, "pinned_moth: 3번 +6%")
	await _keep("sand_timer")
	run.give({"type": "mod", "id": "q_jerky"}, Callable())
	_check(run.state.mods.find("vending", "q_jerky")["left"] == 10, "sand_timer: 6 + 4")
	await _keep("coin_pouch")
	_check(run.state.credits == 100, "coin_pouch: 100")
	Loadout.put_keepsake(run.save, run.state)
	_check(run.state.credits == 100, "coin_pouch: 판마다 한 번")
	await _keep("skull_pin")
	enemy = _foe()
	_step()
	_near(_hurt(10.0), 10.0, "skull_pin: 체력이 많으면 그대로 다침")
	game.lisha.hp = 30.0
	_near(_hurt(10.0), 8.0, "skull_pin: 받는 피해 -20%")
	game.lisha.hp = 30.0
	_near(_hit(enemy, 10.0), 10.0, "skull_pin: 주는 피해는 그대로")
	await _keep("skull_pin", 3)
	_step()
	game.lisha.hp = 30.0
	_near(_hurt(10.0), 7.0, "skull_pin: 3단계 -30%")
	await _keep("old_tune")
	_near(_hit(_foe(Vector3(0, 0, 8)), 10.0), 11.0, "old_tune: 먼 적")
	_near(_hit(_foe(Vector3(2, 0, 0)), 10.0), 10.0, "old_tune: 가까운 적은 아님")
	await _keep("lens_brush", 3)
	enemy = _foe()
	_near(_share(func() -> bool:
		game.lisha.hp = 50.0
		game.event("kill", {"target": enemy, "pos": enemy.position})
		return game.lisha.hp == 55.0), 0.06, "lens_brush: 6%", 0.02)
	await _keep("lucky_cog")
	_hurt(999.0)
	_check(not game.lisha.dead and game.lisha.hp == 50.0, "lucky_cog: 50으로")
	Loadout.put_keepsake(run.save, run.state)
	_hurt(999.0)
	_check(game.lisha.dead, "lucky_cog: 다시 지녀도 판마다 한 번")
	# 원두의 최저 획득량
	for item: Array in [[2, [], 0, 0], [5, [], 0, 2], [5, [], 1, 1], [20, [1, 2], 1, 3], [20, [1], 9, 0]]:
		run.state.number = item[0]
		run.state.record["bosses"] = item[1]
		run.state.record["beans"] = item[2]
		var had: int = run.save.data["money"]["beans"]
		_check(MetaRules.fill_beans(run.save, run.state) == item[3] and run.save.data["money"]["beans"] == had + item[3], "원두 최저 획득량 %s" % [item])
	# 탐사 도중 놓은 소지품은 그 탐사에서 다시 지닐 수 없다
	await _keep("coin_pouch")
	run.save.data["keepsakes"]["lucky_cog"] = {"battles": 0, "level": 1}
	run.save.data["keepsake"] = "lucky_cog"
	Loadout.put_keepsake(run.save, run.state)
	_check(Loadout.left_behind(run.state, "coin_pouch") and not Loadout.left_behind(run.state, "lucky_cog"), "바꾸면 놓은 소지품만 막힘")
	Loadout.put_keepsake(run.save, run.state)
	_check(not Loadout.left_behind(run.state, "lucky_cog"), "그대로 지니면 막히지 않음")
	var again := RunState.from_dict(run.state.to_dict())
	_check(Loadout.left_behind(again, "coin_pouch"), "이어서 해도 막힘")

	for id: String in Keepsakes.ALL:
		var line: String = Keepsakes.ALL[id].get("line", "")
		if line == "":
			continue
		await _keep(id, 2)
		if not Offers.has_offer(run.state, line):
			_check(false, "%s: %s 계열의 유물이 아직 없어 효과 없음" % [id, line])
			continue
		_near(game.mods.stat("rare_chance", 0.15), 0.30, id + ": 희귀 +15%p")
		var ok := true
		for i in 60:
			var reward := Rewards.draw(run.state, run.state.rng, [], true)
			ok = ok and (reward["type"] != "relic" or reward["line"] == line) and reward["type"] != "trial"
		_check(ok, id + ": 유물 보상은 그 계열")
		game.event("relic", {"id": _relic_of(line)})
		_room_start()
		_near(game.mods.stat("rare_chance", 0.15), 0.15, id + ": 고른 뒤에는 끝")
		_check(MetaRules.gift_line(run.state) == "", id + ": 계열 지정도 끝")

	await _keep("swift_feather")
	_room_start()
	_secs(1.0)
	_room_end()
	_near(game.mods.stat("dodge", 0.0), 0.01, "swift_feather: 빠른 전투 회피 +1%")
	var walk := game.mods.stat("move_speed", 100.0)
	_near(walk, 101.0, "swift_feather: 이동 속도 +1%")
	_room_start()
	game.waves.spent = game.waves.par() + 0.5
	_room_end()
	_near(game.mods.stat("dodge", 0.0), 0.01, "swift_feather: 느린 전투는 세지 않음")
	game.waves.plan = [[{"robot": 2}, {"robot": 2}]]
	var long := game.waves.par()
	game.waves.plan = [[{"robot": 2}]]
	_check(long > game.waves.par(), "swift_feather: 증원이 많으면 기준 시간이 늘어남")
	await _keep("void_egg")
	_check(game.mods.has_flag("free_link"), "void_egg: 연결 지대 무료")
	run.extras = {"link": true}
	run._after_reward()
	var hp := game.lisha.hp
	_props("link")[0].use()
	_check(game.lisha.hp == hp and run.state.room["kind"] == "link", "void_egg: 대가 없이 들어감")
	_near(game.mods.stat("rare_chance", 0.15), 0.35, "void_egg: 연결 지대 안 희귀 +20%p")
	_room_start("fight")
	_near(game.mods.stat("rare_chance", 0.15), 0.15, "void_egg: 밖에서는 없음")
	await _keep("broken_chain")
	_near(_hit(_foe(), 10.0), 15.0, "broken_chain: 빈 공격 칸 +50%")
	_near(_hit(_foe(), 10.0, ["e"]), 10.0, "broken_chain: E는 아님")
	game.mods.attach("relic", _relic_of("storm"))
	game.mods.attach("relic", "storm_attack")
	game.event("relic", {"id": "storm_attack"})
	_near(game.mods.stat("attack_damage", 10.0), 10.0, "broken_chain: 칸이 차면 없음")
	_near(game.mods.stat("magic_damage", 10.0), 15.0, "broken_chain: 빈 마법 칸은 그대로")
	await _keep("evergreen_seed")
	run.state.room["kind"] = "boss"
	_room_start("boss")
	var lost := 0.0
	for i in 3:
		lost += _hurt(10.0)
	_check(lost == 0.0, "evergreen_seed: 처음 3번 무시")
	_near(_hurt(10.0), 10.0, "evergreen_seed: 4번째는 맞음")
	run.state.room["kind"] = "fight"
	_room_start("fight")
	_near(_hurt(10.0), 10.0, "evergreen_seed: 보스전이 아니면 없음")
	await _keep("split_tip")
	_hurt(10.0)
	_near(game.lisha.invuln, 1.0, "split_tip: 1초 무적")
	_hurt(10.0)
	_check(game.lisha.invuln < 1.0, "split_tip: 7초 안에는 다시 없음")
	await _keep("pressed_bloom")
	game.mods.attach("relic", "storm_attack")
	for i in 5:
		_room_end()
	_check(run.state.mods.find("relic", "storm_attack")["level"] == 1, "pressed_bloom: 5번까지는 그대로")
	_room_end()
	_check(run.state.mods.find("relic", "storm_attack")["level"] == 2, "pressed_bloom: 6번째에 +1")
	await _keep("silent_seal")
	_check(run.can_call() and run.state.call >= 0.4 - 0.001, "silent_seal: 게이지 켜짐, 시작 0.4칸")
	enemy = _foe()
	run.state.call = 1.0
	game.input.pressed[&"support"] = true
	_step()
	_near(1000.0 - enemy.hp, 40.0, "silent_seal: R")

	# 전투 수와 등급: 실제 전투를 끝내서 센다
	for pair: Array in [[24, 2], [74, 3]]:
		var save := _with("keepsake", "worn_strap")
		save.data["keepsakes"] = {"worn_strap": {"battles": pair[0], "level": 1}}
		await _start(1, null, save)
		await _finish_fight()
		_check(save.data["keepsakes"]["worn_strap"] == {"battles": pair[0] + 1, "level": pair[1]}, "전투 %d번째에 %d등급: %s" % [pair[0] + 1, pair[1], save.data["keepsakes"]])

	# 선물
	var save := _fresh()
	_check(not MetaRules.gift(save, "boden") and save.data["keepsakes"].is_empty(), "원두가 없으면 못 줌")
	save.gain("beans", 30)
	save.gain("beans", 200)
	var given := 0
	for who: String in Texts.THANKS:
		while MetaRules.next_keepsake(save, who) != "":
			given += int(MetaRules.gift(save, who))
	_check(given == Keepsakes.ALL.size() and save.data["keepsakes"].size() == given and save.data["money"]["beans"] == 230 - given, "원두 하나에 소지품 하나: %d" % given)
	for who: String in Texts.THANKS:
		_check(Keepsakes.ALL.values().filter(func(k: Dictionary) -> bool: return k["giver"] == who).size() >= 3, who + ": 주는 소지품이 세 개 이상")
	_check(not MetaRules.gift(save, "trader"), "상인은 다 준 뒤에는 받지 않음")
	while MetaRules.gift(save, "bryn"):
		pass
	_check(Companions.level(save, "bryn") == Companions.MAX_LEVEL and Companions.points(save, "bryn") == Companions.most(), "브린: 호감도 10까지")
	var kept: int = save.data["money"]["beans"]
	save.gain("fine_beans", 2)
	_check(not MetaRules.gift(save, "bryn", true) and not MetaRules.gift(save, "bryn") and save.data["money"]["beans"] == kept, "가득 차면 받지 않음")
	var before := Companions.points(save, "boden")
	_check(MetaRules.gift(save, "boden", true) and save.data["money"]["fine_beans"] == 1 and Companions.points(save, "boden") == before + MetaRules.FINE_GIFT, "특급 원두는 호감도 점수를 한꺼번에")


# --- 훈장, 호감도의 영구 지원, 카페 ---

func _m_honors() -> void:
	var save := _fresh()
	_check(Honors.next(save) == "trail_blue" and not Honors.wear(save, "trail", "trail_blue"), "아직 얻지 못한 꾸미기는 쓸 수 없음")
	await _room(save)
	run.state.heat = 9
	run._close_book(true)
	_check(run.state.record["honors"] == ["trail_blue", "purse", "lantern", "ring_compass", "spare_look"], "위험도 9로 이기면 훈장 다섯: %s" % [run.state.record["honors"]])
	_check(Honors.wear(save, "trail", "trail_blue") and not Honors.wear(save, "ring", "trail_blue") and Honors.worn(save, "trail")["name"] == "푸른 항적", "얻은 꾸미기만, 제 자리에만")
	await _room(_fresh())
	var base_hp := game.hero.max_hp()
	var plain := Loadout.new_run(_fresh(), 3)
	var made := Loadout.new_run(save, 3)
	_check(made.credits == plain.credits + 30 and made.pick_dice == plain.pick_dice + 1 and made.dice == plain.dice, "받은 강화만 듣는다")
	save.data["totals"]["heat"] = 32
	_check(Honors.next(save) == "" and Loadout.new_run(save, 3).dice == plain.dice + 1, "위험도 24의 강화")
	await _room(save)
	_near(game.hero.max_hp(), base_hp + 10.0, "단단한 채비: 최대 체력 10")
	# 이긴 위험도가 낮으면 새로 받는 것이 없다
	run.state.heat = 3
	run._close_book(true)
	_check(run.state.record["honors"].is_empty() and Honors.best(save) == 32, "기록은 내려가지 않음")

	# 호감도: 오를수록 커지고 10에서 멈춘다
	for who: String in Companions.AIDS:
		var last := 0.0
		for at in range(2, Companions.MAX_LEVEL + 1):
			var power := Companions.aid_power(who, at)
			_check(power > last or at == 3, "%s: 호감도 %d의 지원이 더 큼" % [who, at])
			last = power
			_check(not Companions.aid_text(who, at).contains("%s"), who + ": 글에 수가 들어감")
		var full := _fresh()
		full.data["helped"][who] = 9999
		_check(Companions.level(full, who) == Companions.MAX_LEVEL, who + ": 유물을 골라도 10을 넘지 않음")
		var state := Loadout.new_run(full, 5)
		MetaRules.attach_ship_mods(full, state)
		var aid: Dictionary = Companions.AIDS[who]
		var got := state.mods.stat(aid["stat"], 1.0) - Loadout.new_run(_fresh(), 5).mods.stat(aid["stat"], 1.0)
		_near(absf(got), last, who + ": 지원이 실제로 붙음", 0.001)
	_check(Companions.perk(_with("helped", {"sirius": 9999}), "sirius") == 4, "상점의 혜택은 4까지")

	# 카페: 탐사선에 지으면 플로레인이 찾아와 의뢰서를 넣을 수 있다
	var plot := _fresh()
	_check(not Works.owned(plot, "cafe") and not Companions.met(plot, "florain") and not Companions.can_request(plot, "florain"), "짓기 전에는 플로레인이 없음")
	plot.gain("part", 30)
	_check(Works.build(plot, "cafe") and Companions.met(plot, "florain") and Companions.can_request(plot, "florain"), "지으면 찾아와 의뢰서를 넣을 수 있음")
	_check(Companions.join(plot, "florain") and Companions.joined(plot, "florain"), "플로레인 합류")
	var old_crew := _fresh()
	old_crew.data["crew"]["florain"] = true
	_check(Works.owned(old_crew, "cafe"), "이미 합류한 저장에서는 카페가 있음")
	var words: Array = CafeScreen.MUTTER + CafeScreen.TASTE.values() + CafeScreen.SERVED.values() + [CafeScreen.PACKED, CafeScreen.TRADED, CafeScreen.POOR, CafeScreen.TAKEN]
	for lines: Array in CafeScreen.HELLO.values():
		words.append_array(lines)
	for line: Array in words:
		_check(Portraits.face("florain", line[0]) != null and line[1].length() < 60, "카페의 한마디: " + line[1])
	for id: String in Heroes.ALL:
		_check(CafeScreen.HELLO.has(id), "손님마다 인사: " + id)
	for id: String in Cafe.BREWS.keys() + Cafe.KITS.keys():
		_check(CafeScreen.TASTE.has(id) and (Cafe.KITS.has(id) or (CafeScreen.SERVED.has(id) and CafeScreen.Counter.COFFEE.has(id))), "메뉴마다 말과 빛깔: " + id)

	# 정비대: 부양석 2개로 들이고, 부품을 내고 하나를 붙인다
	var forge := _fresh()
	forge.gain("part", 1000)
	var pick: String = Bench.options("lisha")[0]
	_check(not Bench.order(forge, "lisha", pick), "정비대를 들이기 전에는 맡길 수 없음")
	forge.gain("floatstone", 1)
	_check(not Works.build(forge, "bench"), "부양석 1개로는 모자람")
	forge.gain("floatstone", 1)
	_check(Works.build(forge, "bench") and forge.data["money"]["floatstone"] == 0, "부양석 2개로 들임")
	_check(not Bench.order(forge, "lisha", Bench.options("robin")[0]), "다른 모험가의 부품은 붙일 수 없음")
	_check(Bench.order(forge, "lisha", pick) and not Bench.order(forge, "lisha", Bench.options("lisha")[1]) and forge.data["money"]["part"] == 1000 - Bench.PRICE["part"], "하나만, 값은 한 번")
	_check(Bench.order(forge, "robin", Bench.options("robin")[0]), "다른 모험가의 장비는 따로 맡김")
	var fitted := Loadout.new_run(forge, 5)
	_check(fitted.mods.of_source("upgrade").size() == 1 and not fitted.mods.find("upgrade", pick).is_empty(), "맡긴 개조 부품을 붙이고 떠남")
	_check(Bench.chosen(forge, "lisha") == "" and Bench.chosen(forge, "robin") != "" and Loadout.new_run(forge, 6).mods.of_source("upgrade").is_empty(), "한 번 쓰면 비고, 다른 모험가의 것은 남음")
	_check(not RunState.from_dict(fitted.to_dict()).mods.find("upgrade", pick).is_empty(), "이어하기에도 남음")
	for id: String in Heroes.ALL:
		_check(Bench.options(id).size() >= 8 and Bench.options(id).all(func(one: String) -> bool: return not Upgrades.ALL[one].get("party", false)), "%s: 고를 개조 부품 %d가지" % [id, Bench.options(id).size()])
		_check(WeaponDots.SHAPES.has(id) and BenchScreen.HELLO.has(id), "%s: 모루에 올릴 무기와 인사" % id)
	words = BenchScreen.MUTTER + BenchScreen.EYEING + BenchScreen.DONE + [BenchScreen.WORKING, BenchScreen.POOR, BenchScreen.TAKEN]
	for lines: Array in BenchScreen.HELLO.values():
		words.append_array(lines)
	for line: Array in words:
		_check(Portraits.face("louis", line[0]) != null and line[1].length() < 60, "루이의 한마디: " + line[1])

	# 주크박스: 들은 곡만 꽂히고, 탐사선의 곡을 바꿀 수 있다
	var box := _fresh()
	_check(Songs.lobby(box) == ["ship", 0] and not Songs.known(box, "akitsu_2"), "처음에는 탐사선의 곡 하나")
	Songs.set_lobby(box, "akitsu_2", 1)
	_check(Songs.lobby(box) == ["ship", 0], "찾지 못한 곡은 틀어 둘 수 없음")
	_check(Songs.hear(box, "akitsu_2") and not Songs.hear(box, "akitsu_2") and not Songs.hear(box, "없는 곡"), "처음 들은 때만 새 곡")
	Songs.set_lobby(box, "akitsu_2", 1)
	_check(Songs.lobby(box) == ["akitsu_2", 1], "찾은 곡의 전투 갈래를 틀어 둠")
	for title: String in Songs.ALL:
		_check(Music.stream_of(title) != null, "곡의 파일이 있음: " + title)
		_check(Songs.parts(title).size() == (2 if Songs.ALL[title]["kind"] == "field" else (0 if BossMusic.stages(title) == 1 else BossMusic.stages(title))), "갈래의 수: " + title)
	for region: String in Music.SONGS:
		for number in range(1, Music.SONGS[region] + 1):
			_check(Songs.ALL.has(region if number == 1 else "%s_%d" % [region, number]), "지역의 곡이 모두 주크박스에 있음")
	for title: String in BossMusic.ALL:
		_check(Songs.ALL.has(title), "보스의 곡이 주크박스에 있음: " + title)
	var past := Save.defaults()
	past["stats"]["runs"] = 4
	past["totals"]["boss0"] = 1
	past["album"]["foes"]["fox_miko"] = 1
	Songs.remember(past)
	_check(past["songs"].has("starfall_3") and past["songs"].has("ohsone") and not past["songs"].has("mutulus") and past["songs"].has("boss_v_fox") and not past["songs"].has("boss_v_final"), "예전 저장: 다녀온 곳과 만난 보스의 곡은 찾은 것으로")

	# 카페: 한 잔, 한 상자. 다음 탐사 한 번에만
	var cup := _fresh()
	_check(not Cafe.order(cup, "brew", "latte"), "원두가 없으면 못 내림")
	cup.gain("beans", 5)
	cup.gain("part", 200)
	_check(Cafe.order(cup, "brew", "latte") and not Cafe.order(cup, "brew", "mocha") and cup.data["money"]["beans"] == 3, "한 잔만")
	_check(Cafe.order(cup, "kit", "wallet") and cup.data["money"]["part"] == 150, "보급품 하나")
	await _room(cup)
	_near(game.hero.max_hp(), base_hp + 15.0, "라테: 최대 체력 15")
	_check(run.state.credits == plain.credits + 60 and cup.data["cafe"] == {"brew": "", "kit": ""}, "여비 봉투, 쓰고 나면 비움")
	var again := RunState.from_dict(run.state.to_dict())
	_check(not again.mods.of_source("brew").is_empty(), "이어하기에도 남음")
	for kind: String in ["brew", "kit"]:
		for id: String in Cafe.table(kind):
			var rich := _fresh()
			for money: String in Save.CURRENCIES:
				rich.gain(money, 999)
			_check(Cafe.order(rich, kind, id), "주문: " + id)
			var state := Loadout.new_run(rich, 5)
			_check(not state.mods.of_source(kind).is_empty(), "실림: " + id)
	# 재화 바꾸기: 어느 것이든 가치대로 바뀌고, 언제나 조금 손해다
	_check(Cafe.WORTH.keys().all(func(id: String) -> bool: return Save.CURRENCIES.has(id)) and Cafe.WORTH.size() == Save.CURRENCIES.size(), "모든 재화에 가치가 있음")
	for from: String in Cafe.WORTH:
		for to: String in Cafe.WORTH:
			var rich := _fresh()
			rich.gain(from, 20000)
			if from == to:
				_check(not Cafe.trade(rich, from, to, 1), "같은 재화로는 바꾸지 않음: " + from)
				continue
			for step: int in [1, 3, 10]:
				var item := Cafe.deal(from, to, step)
				var out: float = item[0] * Cafe.WORTH[from]
				var back: float = item[1] * Cafe.WORTH[to]
				_check(item[1] > 0 and back <= out * Cafe.KEEP + 0.01, "바꿀 때마다 손해: %s %s %s" % [from, to, item])
				_check(back + Cafe.WORTH[to] + Cafe.WORTH[from] > out * Cafe.KEEP, "약속한 것보다 더 떼지 않음: %s %s %s" % [from, to, item])
			var had: int = rich.data["money"][from]
			var item := Cafe.deal(from, to, 2)
			_check(Cafe.trade(rich, from, to, 2) and rich.data["money"][from] == had - item[0] and rich.data["money"][to] == item[1], "바뀜: %s에서 %s" % [from, to])
			var poor := _fresh()
			_check(Cafe.deals(poor, from, to) == 0 and not Cafe.trade(poor, from, to, 1) and poor.data["money"][to] == 0, "없으면 바꾸지 못함")
			poor.gain(from, Cafe.deal(from, to, 1)[0])
			_check(Cafe.deals(poor, from, to) >= 1 and Cafe.trade(poor, from, to, Cafe.deals(poor, from, to)) and poor.data["money"][from] >= 0, "딱 맞게 가지면 바뀜: %s에서 %s" % [from, to])
	_check(Cafe.deal("part", "beans", 1) == [56, 1] and Cafe.deal("floatstone", "part", 1) == [1, 153], "부품과 원두, 부양석과 부품")

	# 새 소지품이 실제로 듣는가
	await _keep("dried_grape", 1)
	game.hero.hp = 30.0
	_room_start()
	_near(game.hero.hp, 35.0, "말린 포도알: 다친 채 들어서면 회복")
	game.hero.hp = 90.0
	_room_start()
	_near(game.hero.hp, 90.0, "말린 포도알: 멀쩡하면 그대로")
	await _keep("thorn_ring", 1)
	var foe := _foe(Vector3(0, 0, 2))
	var hp := foe.hp
	_hurt(5.0)
	_near(hp - foe.hp, 24.0, "가시 반지: 주변에 피해", 3.0)
	await _keep("warden_whistle", 3)
	_near(_hurt(20.0, ["trap"]), 4.0, "숲지기의 호각: 함정 피해", 1.0)
	await _keep("wind_vane", 1)
	var calm := game.mods.stat("damage", 100.0)
	game.event("dash_end", {"pos": Vector3.ZERO, "from": Vector3.ZERO})
	_near(game.mods.stat("damage", 100.0) - calm, 10.0, "작은 바람개비: 대쉬 뒤에 세짐")
	await _keep("loose_fletching", 1)
	_check(game.mods.stat("move_speed", 1.0) > 1.04 and game.mods.stat("dodge", 0.0) >= 0.04, "빠진 화살깃")
	await _keep("herb_sachet", 1)
	_near(game.mods.stat("fountain_heal", 1.0), 1.25, "향초 주머니")
	await _keep("honey_drop", 1)
	_near(game.mods.stat("room_heal", 0.0), 1.5, "꿀 사탕")


# --- 장비 형태 4종 ---

func _m_forms() -> void:
	_check(Heroes.FORMS.size() == 4 * Heroes.ALL.size(), "모험가마다 형태 4종")
	await _form("lisha_basic", 1)
	_near(_hit(_foe(), 10.0), 10.0, "기본 0단계는 보정 없음")
	await _form("lisha_basic", 6)
	_near(_hit(_foe(), 10.0), 11.5, "기본: 공격 +15%")
	_near(_hit(_foe(), 10.0, ["q", "leap"]), 11.5, "기본: 방패 돌진 +15%")
	_near(_hit(_foe(), 10.0, ["q", "throw"]), 10.0, "기본: 던지기는 아님")
	_near(game.mods.stat("damage_taken", 1.0), 0.9, "기본: 받는 피해 -10%", 0.001)
	# 처음 형태는 강화할 때마다 두 가지가 커지고, 강화하기 전에는 아무것도 바꾸지 않는다
	for hero_id: String in Heroes.ALL:
		var data: Dictionary = Heroes.FORMS[Heroes.ALL[hero_id]["forms"][0]]
		_check(data["show"].size() == 2, hero_id + ": 기본 장비의 효과 두 가지")
		for spec: Dictionary in data["stats"]:
			var key := "flat" if spec.has("flat") else "add"
			for level in range(1, 6):
				_check(absf(Mods.value(spec[key], {"level": level + 1})) > absf(Mods.value(spec[key], {"level": level})), "%s: %s가 단계마다 커짐" % [hero_id, spec["stat"]])
			_check(is_zero_approx(Mods.value(spec[key], {"level": 1})), hero_id + ": 강화하기 전에는 효과 없음")
		var forms := load("res://scripts/ui/meta/forms.gd")
		_check(String(forms.told(data, 1, true)).contains("강화하면: ") and String(forms.told(data, 2, true)).contains(" → ") and not String(forms.told(data, 6, false)).contains(" → "), hero_id + ": 강화하면 무엇이 달라지는지 보임")
	await _form("lisha_rush", 5)
	_near(_hit(_foe(), 10.0, ["q", "leap"]), 20.0, "맹돌진 5단계: +100%")
	await _form("lisha_multi", 5)
	var side := _foe(Vector3(sin(deg_to_rad(14.0)) * 6.0, 0, cos(deg_to_rad(14.0)) * 6.0))
	var other := _foe(Vector3(-sin(deg_to_rad(28.0)) * 6.0, 0, cos(deg_to_rad(28.0)) * 6.0))
	game.input.pressed[&"skill_q"] = true
	_secs(0.15)
	_check(game.get_children().filter(func(n: Node) -> bool: return n.is_in_group(&"extra_shield")).size() == 5, "겹방패: 작은 방패 5개")
	_secs(0.6)
	_check(side.hp < 1000.0 and other.hp < 1000.0, "겹방패: 옆의 적도 맞음 (%.0f, %.0f)" % [side.hp, other.hp])
	await process_frame
	_check(run.state.mods.find("form", "lisha_multi")["memory"]["discs"].is_empty(), "겹방패: 끝까지 날면 사라짐")
	await _form("lisha_storm", 1)
	game.input.pressed[&"skill_q"] = true
	for i in 120:
		_step()
		if game.shield.state == Shield.State.HOVER:
			break
	var near := _foe(Vector3(game.shield.position.x + 1.9, 0, game.shield.position.z))
	_secs(1.0)
	var dealt := 1000.0 - near.hp
	_check(dealt >= 8.0 * 0.45 * 3 and is_equal_approx(fmod(dealt + 0.001, 3.6) < 0.01, true), "번개 원반: 타당 3.6씩 여러 번 (%.2f)" % dealt)

	var save := _fresh()
	_check(not MetaRules.equip_form(save, "lisha_rush"), "열지 않은 형태는 못 씀")
	save.gain("antimatter", 100)
	for id: String in Heroes.ALL["lisha"]["forms"]:
		var before: int = save.data["money"]["antimatter"]
		var count := 0
		while MetaRules.buy_form(save, id):
			count += 1
		var total := 0
		for cost: int in Heroes.FORMS[id]["costs"]:
			total += cost
		_check(count == 5 and before - save.data["money"]["antimatter"] == total and MetaRules.form_rank(save, id) == 5, "%s: 5번, 비용 %d" % [id, total])
	_check(100 - save.data["money"]["antimatter"] == 5 + 15 + 16 + 15, "형태 전체 51")


# --- 위험 항로 계약 15개 ---

## 보스 러시만의 계약과 훈장
func _deal(pledged: Dictionary, kind: String = "raider_red") -> Boss:
	var save := _fresh()
	await _start(1, Loadout.new_run(save, 1, "lisha", pledged.merged({Contracts.RUSH: 1})), save)
	game.waves.reset()
	game.phase = Game.Phase.READY
	return game.spawn_enemy(kind, Vector3(0, 0, 5)) as Boss


func _m_deals() -> void:
	_check(Contracts.RUSH_ALL.size() == 10 and Contracts.max_heat(true) == 41, "보스 러시의 계약 10개, 위험도 41: %d, %d" % [Contracts.RUSH_ALL.size(), Contracts.max_heat(true)])
	_check(not Contracts.RUSH_ALL.keys().any(func(id: String) -> bool: return Contracts.ALL.has(id)) and not Honors.RUSH.keys().any(func(id: String) -> bool: return Honors.ALL.has(id)), "두 표의 이름이 겹치지 않음")
	# 열리는 조건과 저장이 따로다
	var save := _fresh()
	save.data["stats"]["wins"] = 3
	_check(MetaRules.contracts_open(save) and not MetaRules.contracts_open(save, true) and not MetaRules.set_contract(save, "rush_hand", 1), "보통 탐사를 이겨도 보스 러시의 계약은 닫혀 있음")
	save.data["rush"]["clears"]["lisha"] = 900.0
	_check(MetaRules.set_contract(save, "rush_hand", 2) and MetaRules.set_contract(save, "hard_labor", 3) and not MetaRules.set_contract(save, "rush_hand", 5), "보스 러시를 완주하면 열림")
	_check(save.data["rush_contracts"] == {"rush_hand": 2} and save.data["contracts"] == {"hard_labor": 3} and MetaRules.heat(save) == 3 and MetaRules.heat(save, true) == 2, "저장이 따로")
	_check(save.pledged() == {"hard_labor": 3}, "보통 탐사로 떠날 때")
	save.rushing = true
	_check(save.pledged() == {Contracts.RUSH: 1, "rush_hand": 2} and save.data["rush_contracts"] == {"rush_hand": 2}, "보스 러시로 떠날 때")
	save.rushing = false
	_check(Contracts.sound({Contracts.RUSH: 1, "rush_hand": 9, "hard_labor": 2, "x": 1}) == {Contracts.RUSH: 1, "rush_hand": 4} and Contracts.sound({"rush_hand": 2, "hard_labor": 2}) == {"hard_labor": 2}, "남이 보낸 계약에서 그 모드의 것만")
	var state := Loadout.new_run(save, 2, "lisha", {Contracts.RUSH: 1, "rush_hand": 2, "hard_labor": 5})
	_check(state.heat == 2 and state.mods.of_source("contract").map(func(e: Dictionary) -> String: return e["id"]) == ["rush_hand"] and Rush.on(state), "보통 탐사의 계약은 보스 러시에 듣지 않음")
	_check(Loadout.new_run(save, 2).heat == 3 and RunState.from_dict(state.to_dict()).mods.of_source("contract").size() == 1, "저장한 판을 이어도 남음")
	# 하나씩
	var plain := await _deal({})
	var hp := plain.max_hp
	_check(plain.pace == 1.0 and is_equal_approx(float(plain.bars[0]["phases"][1]["at"]), 0.5), "계약이 없으면 그대로")
	_near(_hurt(10.0), 10.0, "계약이 없을 때의 피해")
	_near((await _deal({"rush_armor": 3})).max_hp / hp, 1.45, "두꺼운 장갑", 0.001)
	await _deal({"rush_hand": 4})
	_near(_hurt(10.0), 16.0, "매서운 손맛")
	_near((await _deal({"rush_tempo": 2})).pace, 1.24, "빨라진 박자")
	for kind: String in Bosses.ALL:
		var boss := await _deal({"rush_temper": 1}, kind) if Bosses.ALL[kind].has("attacks") and kind in Regions.ALL.reduce(func(sum: Array, region: Dictionary) -> Array:
			for group: Array in region["bosses"]:
				sum.append_array(group)
			return sum, []) else null
		if boss == null:
			continue
		for spec: Dictionary in boss.bars:
			var last := 1.0
			for phase: Dictionary in spec.get("phases", []):
				_check(float(phase["at"]) < last and (not phase.get("rage", false) or is_equal_approx(float(phase["at"]), 0.65)), "때 이른 분노: %s의 단계가 차례대로 %s" % [kind, phase["at"]])
				last = float(phase["at"])
	_check(is_equal_approx(float(Bosses.ALL["raider_red"]["phases"][1]["at"]), 0.5), "자료는 그대로")
	var chief := await _deal({"rush_escort": 2})
	game.phase = Game.Phase.FIGHT
	game.hero.invuln = 1.0e6
	for i in 60 * 10:
		chief._tick_help(1.0 / 60.0)
	_check(game.enemies.size() == 3, "호위 부대: 부하 둘 (%d)" % (game.enemies.size() - 1))
	await _deal({"rush_alone": 1})
	run.state.revives = 2
	_check(run.state.revives == 0 and game.host.try_revive() == 0.0, "구조 불가: 어디서 얻어도 생기지 않음")
	# 훈장
	save = _fresh()
	save.data["totals"]["heat"] = 32
	_check(Honors.best(save, true) == 0 and Honors.next(save, true) == "trail_ember" and not Honors.has(save, "trail_ember") and Honors.has(save, "ring_origin"), "보통 탐사의 기록으로는 보스 러시의 훈장을 받지 못함")
	save = _fresh()
	var pledged := {Contracts.RUSH: 1, "rush_stand": 1, "rush_alone": 1, "rush_hand": 3}
	var first := Loadout.new_run(save, 3, "lisha", pledged)
	first.rush["beaten"] = ["raider_red", "raider_blue"]
	var anti: int = save.data["money"]["antimatter"]
	Rush.close_book(save, first, true)
	_check(first.heat == 11 and first.record["honors"] == ["trail_ember", "rush_look", "banner", "ring_hunt", "rush_body"], "위험도 11로 완주하면 훈장 다섯: %s" % [first.record["honors"]])
	_check(save.data["money"]["antimatter"] - anti == 11 + 2 and first.record["rush_pay"]["shard"] == roundi(40 * 1.55) + 300, "높인 만큼의 반전 물질과 늘어난 조각 %s" % first.record["rush_pay"])
	_check(Honors.best(save) == 0 and not Honors.has(save, "trail_blue") and int(save.data["totals"].get("heat", 0)) == 0 and MetaRules.hero_best(save, "lisha") == -1 and MetaRules.rush_best(save, "lisha") == 11, "보통 탐사의 기록은 그대로")
	_check(Rush.raise_pay(save, "lisha", 11) == 0 and Rush.raise_pay(save, "lisha", 13) == 2 and Rush.raise_pay(save, "robin", 40) == Rush.PAY_TOP, "다음에는 더 높인 만큼만")
	_check(Honors.wear(save, "ring", "ring_hunt") and Honors.worn(save, "ring")["name"] == "사냥꾼의 문양" and not Honors.wear(save, "ring", "ring_crown"), "꾸미기는 같은 자리에서 고름")
	var calm := Loadout.new_run(save, 4)
	var wild := Loadout.new_run(save, 4, "lisha", {Contracts.RUSH: 1})
	_check(wild.pick_dice == calm.pick_dice + 2 and calm.mods.of_source("honor").is_empty() and wild.mods.of_source("honor").size() == 2, "강화는 보스 러시에서만")
	var again := Loadout.new_run(save, 5, "lisha", {Contracts.RUSH: 1, "rush_hand": 1})
	Rush.close_book(save, again, true)
	_check(again.record["honors"].is_empty() and save.data["rush"]["heat"] == 11 and MetaRules.rush_best(save, "lisha") == 11, "기록은 내려가지 않음")
	var beaten := Loadout.new_run(save, 6, "robin", pledged)
	Rush.close_book(save, beaten, false)
	_check(not beaten.record.has("honors") and MetaRules.rush_best(save, "robin") == -1, "지면 훈장도 기록도 없음")
	_check(HeatFrame.step(0, true) == 0 and HeatFrame.step(11, true) == 4 and HeatFrame.step(24, true) == 7 and HeatFrame.step(11) == 2 and HeatFrame.words(0, true).contains("완주"), "보스 러시의 테두리")


func _m_contracts() -> void:
	_check(Contracts.ALL.size() == 15 and Contracts.max_heat() == 63, "계약 15개, 위험도 63: %d, %d" % [Contracts.ALL.size(), Contracts.max_heat()])
	await _contract("hard_labor", 5)
	_near(_hurt(10.0), 20.0, "hard_labor")
	await _contract("lasting", 2)
	game.lisha.hp = 50.0
	game.lisha.heal(10.0)
	_near(game.lisha.hp, 55.0, "lasting")
	await _contract("surcharge", 2)
	_check(run.price_of({"price": 100}) == 180, "surcharge")
	await _contract("crowded", 3)
	_near(run._scale({"kind": "fight"}), 1.6, "crowded")
	await _contract("extreme", 1)
	var boss := game.spawn_enemy("raider_red", Vector3(0, 0, 5))
	_check(is_equal_approx(boss.max_hp, 1800.0) and boss.hp == boss.max_hp and is_equal_approx(boss.power, 1.15), "extreme: 지역 1 보스 (%.0f)" % boss.max_hp)
	run.state.region = 1
	boss = game.spawn_enemy("raider_red", Vector3(3, 0, 5))
	_check(boss.max_hp == 1500.0, "extreme: 1단계는 지역 2 보스에 없음")
	await _contract("extreme", 4)
	run.state.region = 3
	var light := game.spawn_enemy("light_source" if Foes.ALL.has("light_source") or Bosses.ALL.has("light_source") else "raider_red", Vector3(0, 0, 5)) as Boss
	_check(is_equal_approx(light.power, 1.15), "extreme: 4단계는 지역 4 보스에도")
	if light.bars.size() > 1:
		var second: float = light.bars[1].get("hp", light.data["hp"])
		for i in 20:
			if light.bar == 1:
				break
			light.targetable = true
			light.wards.clear()
			light.shifting = 0.0
			_hit(light, 1.0e7)
		_check(light.bar == 1 and is_equal_approx(light.max_hp, second * 1.2), "extreme: 두 번째 막대도 +20%%: %.0f" % light.max_hp)
	await _room(_fresh())
	var plain := game.spawn_enemy("robot", Vector3(0, 0, 5))
	var hp := plain.max_hp
	var speed := plain.speed
	await _contract("conditioning", 2)
	_near(game.spawn_enemy("robot", Vector3(0, 0, 5)).max_hp, hp * 1.3, "conditioning")
	_near(game.spawn_enemy("raider_red", Vector3(3, 0, 5)).max_hp, 1950.0, "conditioning: 보스")
	await _contract("perks", 2)
	var changed := true
	for i in 12:
		var elite := game.spawn_enemy("robot+", Vector3(i - 6, 0, 5))
		if elite.affix.id == "swift":
			continue
		var count := int(elite.speed > speed * 1.01) + int(elite.pace > 1.01) + int(elite.power > 1.01) + int(elite.max_armor > elite.max_hp * 1.01)
		changed = changed and count == 2
	_check(changed, "perks: 정예마다 특성 2개")
	_check(game.spawn_enemy("robot", Vector3(0, 0, 5)).power == 1.0, "perks: 정예가 아니면 없음")
	await _contract("managers", 1)
	var mid := game.spawn_enemy("sawbug*", Vector3(0, 0, 5))
	_check(mid.armor > 0.0 and is_equal_approx(mid.power, 1.2) and is_equal_approx(mid.max_hp, Mids.ALL[mid.kind]["hp"] * 1.25), "managers: %.0f, 방어구 %.0f" % [mid.max_hp, mid.armor])
	await _contract("customs", 1)
	game.mods.attach("relic", "storm_attack")
	run._leave({"kind": "next_region", "reward": {}})
	_check(run.state.region == 1 and run.state.mods.of_source("relic").is_empty() and not run.state.toll, "customs: 지역을 넘으며 유물 1개")
	await _contract("overtime", 2)
	var fast := game.spawn_enemy("robot", Vector3(0, 0, 5))
	_check(is_equal_approx(fast.speed, speed * 1.4) and is_equal_approx(fast.pace, 1.4), "overtime")
	await _contract("security", 1)
	_near(_hurt(10.0, ["unblockable", "trap"]), 50.0, "security: 함정 5배")
	_near(_hurt(10.0), 10.0, "security: 다른 피해는 그대로")
	for level: int in [1, 4]:
		var save := _with("recorder", {"blind_spot": 1, "recall_hold": 1, "reroute": 1, "lucky_find": 1})
		save.data["contracts"] = {"inspection": level}
		await _room(save)
		var ids: Array = run.state.mods.of_source("recorder").map(func(e: Dictionary) -> String: return e["id"])
		if level == 1:
			_check(ids.has("blind_spot") and ids.has("recall_hold") and not ids.has("lucky_find") and not ids.has("reroute") and run.state.dice == 0, "inspection 1: 10~12번 줄 꺼짐: %s" % str(ids))
		else:
			_check(ids.is_empty() and run.state.revives == 0, "inspection 4: 모두 꺼짐")
	await _contract("barriers", 2)
	var shielded := game.spawn_enemy("robot", Vector3(0, 0, 5))
	var full := shielded.hp
	_hit(shielded, 10.0)
	_hit(shielded, 10.0, ["effect"])
	_check(shielded.hp == full, "barriers: 처음 2번 무효")
	_hit(shielded, 10.0)
	_check(shielded.hp == full - 10.0 and shielded.barrier == 0.0, "barriers: 3번째부터 맞음")
	# 이미 찬 칸의 유물을 고르면 지금 것과 견주고 한 번 더 고른다
	await _room(_fresh())
	ui.hold = true
	run.state.mods.attach("relic", "storm_call")
	var swap := {"id": "tide_call", "rarity": 1, "level": 1, "replace": "storm_call"}
	run._show_offers("tide", false, Callable(), [swap])
	ui.asked[-1]["on_pick"].call(0)
	var asked: Dictionary = ui.asked[-1]
	_check(asked.get("kind", "") == "swap" and asked["options"].size() == 2 and asked["options"][0]["title"] == "낙뢰 지원" and asked["options"][1]["title"] == "대해일 지원", "교체: 나란히 비교")
	_check(not run.state.mods.find("relic", "storm_call").is_empty(), "교체: 아직 바꾸지 않음")
	asked["on_pick"].call(0)
	_check(ui.asked[-1]["title"] == Relics.LINES["tide"]["name"] and run.state.mods.find("relic", "tide_call").is_empty(), "교체: 지금 것을 고르면 되돌아감")
	ui.asked[-1]["on_pick"].call(0)
	ui.asked[-1]["on_pick"].call(1)
	_check(run.state.mods.find("relic", "storm_call").is_empty() and not run.state.mods.find("relic", "tide_call").is_empty(), "교체: 한 번 더 고르면 바뀜")
	await _contract("approval", 2)
	ui.hold = true
	run._pick_relic("storm", false, Callable())
	_check(ui.asked[-1]["options"].size() == 1, "approval: 유물 선택지 1개")
	run._add_merchant(Vector3.ZERO, false)
	run._add_vending(Vector3(3, 0, 0))
	_check(_props("shop")[-1].data["stock"].size() == 1 and _props("vending")[-1].data["stock"].size() == 1, "approval: 상점 1개")
	await _contract("deadline", 3)
	run.state.region_time = 299.0
	game.lisha.invuln = 0.0
	_secs(0.5)
	_check(game.lisha.hp == 100.0, "deadline: 5분 전에는 없음")
	_secs(3.0)
	_near(game.lisha.hp, 85.0, "deadline: 넘기면 초당 5", 5.1)
	_check(game.lisha.hp < 100.0 and run.state.heat == 6, "deadline: 위험도 6")

	var save := _fresh()
	_check(not MetaRules.set_contract(save, "hard_labor", 1), "첫 승리 전에는 잠김")
	save.data["stats"]["wins"] = 1
	_check(MetaRules.set_contract(save, "hard_labor", 5) and not MetaRules.set_contract(save, "hard_labor", 6), "단계 상한")
	_check(MetaRules.contract_max(save, "extreme") == 3, "난폭한 강적 4단계는 공사 필요")
	save.gain("part", 100)
	_check(Works.build(save, "extreme") and MetaRules.contract_max(save, "extreme") == 4, "공사 뒤 4단계")
	for id: String in Contracts.ALL:
		_check(MetaRules.set_contract(save, id, MetaRules.contract_max(save, id)), "최대 단계: " + id)
	_check(MetaRules.heat(save) == 63, "전부 올리면 63: %d" % MetaRules.heat(save))
	await _room(save)
	_check(run.state.heat == 63, "판의 위험도 63")


# --- 공사 ---

func _fountains(works: Dictionary) -> int:
	var save := _with("works", works)
	var found := 0
	for region in Regions.LAST:
		for i in 30:
			var director := RunDirector.new(Loadout.new_run(save, hash([region, i])), save, FakeUi.new())
			director._open_region(region)
			found += int(director.state.map["nodes"].any(func(n: Dictionary) -> bool: return n["kind"] == "fountain"))
	return found


func _m_works() -> void:
	var none := _fountains({})
	var all := _fountains({"fountain_2": true, "fountain_3": true})
	_check(none > 0 and none < all and all > 30, "치료 장치: 지역 1만 %d, 전부 %d" % [none, all])
	for pair: Array in [[{}, 30.0], [{"purified": true}, 40.0], [{"purified": true, "holy": true}, 50.0]]:
		await _room(_with("works", pair[0]))
		game.lisha.hp = 10.0
		run._add_fountain(Vector3.ZERO)
		_props("fountain")[0].use()
		_near(game.lisha.hp, 10.0 + pair[1], "치료 장치 회복 %s" % str(pair[0]))
	for owned: bool in [false, true]:
		await _room(_with("works", {"chest_1": true} if owned else {}))
		var chests := 0
		for i in 300:
			chests += int(run._roll_extras("fight")["chest"])
		_check((chests > 0) == owned, "보급 상자 공사 %s: %d" % [owned, chests])
	await _room(_with("works", {"chest_1": true, "chest_2": true, "chest_3": true}))
	_near(game.mods.stat("chest_reward", 100.0), 150.0, "보급 상자 보상 +50%")
	await _room(_with("works", {"urns_1": true, "urns_2": true, "urns_3": true}))
	_room_end()
	_check(run.state.credits == 12, "크레딧 상자: %d" % run.state.credits)
	for owned: bool in [false, true]:
		await _room(_with("works", {"keepsake_rest": true} if owned else {}))
		run._furnish("rest")
		_check(_props("keepsakes").size() == int(owned), "휴식 구역 보관함 %s" % owned)
	await _room(_with("works", {"dark_hp": true}))
	run.give({"type": "shard"}, Callable())
	run.give({"type": "shard"}, Callable())
	_check(game.lisha.max_hp() == 110.0 and game.lisha.hp == 110.0, "기록 반응로: 최대 체력 +10")
	run._leave(run._spec("shop", 7))
	_check(game.lisha.max_hp() == 110.0, "기록 반응로: 구역을 옮겨도 유지")
	await _start(1, RunState.from_dict(run.save.data["run"]), run.save)
	_check(game.lisha.max_hp() == 110.0 and game.lisha.hp == 110.0, "기록 반응로: 이어해도 유지")
	await _room(_with("works", {"card_dice": true, "part_credit": true, "bean_level": true}))
	game.mods.attach("relic", "storm_attack")
	run.give({"type": "card"}, Callable())
	run.give({"type": "part"}, Callable())
	run.give({"type": "beans"}, Callable())
	_check(run.state.dice == 1 and run.state.credits == 20 and run.state.mods.find("relic", "storm_attack")["level"] == 2,
		"인증 분석기, 부품 환전기, 원두 로스터: %d, %d" % [run.state.dice, run.state.credits])
	await _room(_with("works", {"boss_parts": true}))
	run._boss_down()
	_check(run.save.data["money"]["part"] == 10, "격파 기록 장치: 부품 10")
	for owned: bool in [false, true]:
		var save := _with("works", {"sealed": true} if owned else {})
		await _room(save)
		run.state.heat = 20
		var sealed := 0
		for i in 300:
			sealed += int(run._roll_extras("fight")["sealed"])
		_check((sealed > 0) == owned, "봉쇄 구역 관문 %s: %d" % [owned, sealed])
	var save := _fresh()
	save.gain("floatstone", 100)
	save.gain("part", 2000)
	_check(not Works.build(save, "boss_parts") and save.data["money"]["floatstone"] == 100, "설계실이 먼저")
	_check(not Works.build(save, "fountain_1"), "무료 공사는 이미 되어 있음")
	for i in 4:
		for id: String in Works.ALL:
			Works.build(save, id)
	var parts := 0
	var stones := 0
	for id: String in Works.ALL:
		_check(Works.owned(save, id), "모두 지을 수 있음: " + id)
		parts += int(Works.ALL[id]["cost"].get("part", 0))
		stones += int(Works.ALL[id]["cost"].get("floatstone", 0))
	_check(save.data["money"]["part"] == 2000 - parts and save.data["money"]["floatstone"] == 100 - stones, "비용은 한 번씩")


# --- 재화, 목표, 이어하기 ---

func _m_money() -> void:
	var save := _fresh()
	_check(not save.spend("shard", 1) and not save.spend("shard", -5), "모자라거나 음수면 쓰지 않음")
	save.gain("shard", -5)  # 오류를 남기고 거부해야 한다
	_check(save.data["money"]["shard"] == 0, "음수 지급은 거부")

	_check(Goals.ALL.size() == 44, "목표 44개 (%d)" % Goals.ALL.size())
	# 챌린지 보스의 그림: 막대마다, 몸을 나눈 동안, 달리는 떼
	for kind: String in Challengers.OF:
		var spec := Bosses.find(kind)
		_check(DotSheets.ALL.has(kind) and spec["bars"].slice(1).all(func(bar: Dictionary) -> bool: return DotSheets.ALL.has(bar.get("sheet", "")) and bar["sheet"] != kind), "%s의 두 모습" % kind)
		_check(not spec.has("bare") or DotSheets.ALL.has(spec["bare"]), "%s의 뼈대" % kind)
	_check(RollingWall.SHEETS.values().all(func(s: Array) -> bool: return DotSheets.ALL.has(s[0])), "떼의 그림")
	# 챌린지 보스마다 하나씩. 그 보스를 이긴 사람만 받는다
	for kind: String in Challengers.OF:
		var mine: Array = Goals.ALL.keys().filter(func(id: String) -> bool: return Goals.ALL[id].get("who", "") == kind)
		_check(mine.size() == 1, "%s의 목표가 하나" % kind)
		var other := _fresh()
		other.data["rush"]["won"] = {kind: 2}
		var got: Array = Goals.ALL.keys().filter(func(id: String) -> bool: return Goals.ALL[id]["count"] == "challenger" and Goals.can_claim(other, id))
		_check(got == mine, "%s를 이기면 그 목표만 이룸 %s" % [kind, got])
	save = _fresh()
	_check(Goals.ALL.values().all(func(g: Dictionary) -> bool: return not g.get("hard", false) or g["reward"].keys() == ["antimatter"]), "도전 목표의 보상은 반전 물질")
	for id: String in Goals.ALL:
		_check(Goals.progress(save, id) >= 0 and not Goals.claim(save, id), "처음에는 받을 수 없음: " + id)
	var totals: Dictionary = save.data["totals"]
	totals.merge({"boss0": 1, "boss1": 1, "boss2": 1, "boss3": 1, "forms_won": {"a": 1, "b": 1, "c": 1, "d": 1}, "heat": 32, "kills": 10000, "hero_heat": {}, "clean": {0: true, 1: true, 2: true, 3: true, 4: true}, "flawless": 12, "swift": 1, "tough": 1, "steady": 1, "frugal": 1, "rush": 4000, "chain": 300, "together": 1,
		"lines": {1: 1, 2: 1, 3: 1, 4: 1, 5: 1, 6: 1, 7: 1, 8: 1}, "relics": 100, "upgrades": 10, "egg": 1}, true)
	save.data["stats"]["wins"] = 10
	save.data["rush"]["clears"]["lisha"] = 900.0
	for kind: String in Challengers.OF:
		save.data["rush"]["won"][kind] = 1
	for id: String in Heroes.ALL:
		totals["hero_heat"][id] = 8
	for id: String in Keepsakes.ALL:
		save.data["keepsakes"][id] = {"battles": 0, "level": 1}
	for id: String in Heroes.FORMS:
		save.data["forms"][id] = 1
	for id: String in Works.ALL.keys().slice(0, 10):
		save.data["works"][id] = true
	save.data["recorder"] = {"lucky_find": 30}
	var want := {}
	for id: String in Goals.ALL:
		for money: String in Goals.ALL[id]["reward"]:
			want[money] = want.get(money, 0) + Goals.ALL[id]["reward"][money]
		_check(Goals.claim(save, id), "조건을 채우면 받음: " + id)
		_check(not Goals.claim(save, id), "두 번 받지 않음: " + id)
	for money: String in want:
		_check(save.data["money"][money] == want[money], "목표 보상 합: " + money)

	# 판의 결과가 누적값에 쌓임
	save = _fresh()
	await _start(2, null, save)
	run.give({"type": "relic", "line": "storm"}, Callable())
	run.state.record["bosses"] = [0, 1]
	run.state.record["kills"] = 7
	run.finished(true)
	run.finished(true)
	totals = save.data["totals"]
	_check(totals["kills"] == 7 and totals["boss0"] == 1 and totals["boss1"] == 1 and totals["relics"] == 1 and totals["lines"].has("storm") and totals["forms_won"].has("lisha_basic")
		and save.data["stats"]["runs"] == 1, "판이 끝날 때 한 번만 누적: %s" % totals)
	_check(totals["hero_heat"] == {"lisha": 0} and totals["swift"] == 1 and totals["tough"] == 1 and totals["frugal"] == 1 and not totals.has("steady") and not totals.has("together"), "도전 기록: 낮은 위험도의 혼자 탐사 %s" % totals)
	# 느리고, 많이 맞고, 사고, 다시 일어선 탐사. 모험가마다의 기록은 내려가지 않는다
	save = _fresh()
	save.data["totals"]["hero_heat"] = {"lisha": 9}
	await _start(2, null, save)
	run.state.heat = 6
	run.state.record.merge({"time": 14.5 * 60.0, "taken": 900.0, "bought": true, "revived": true, "clean": [1], "perfects": 13}, true)
	run.finished(true)
	totals = save.data["totals"]
	_check(MetaRules.hero_best(save, "lisha") == 9 and MetaRules.hero_best(save, "luis") == -1, "모험가마다 가장 높은 위험도를 지킴")
	_check(totals["clean"].has(1) and totals["flawless"] == 13 and not ["swift", "tough", "frugal", "steady", "together"].any(func(key: String) -> bool: return totals.has(key)), "도전 기록: 조건을 못 채우면 남지 않음 %s" % totals)
	_check(HeatFrame.step(-1) == -1 and HeatFrame.step(0) == 0 and HeatFrame.step(9) == 2 and HeatFrame.step(40) == 7, "위험도마다 테두리의 단계")
	# 기록이 없던 저장은 마지막 보스의 첫 보상에서 되짚는다
	save.data["totals"].erase("hero_heat")
	save.data["boss_first"] = {"boden:4:3": true, "boden:4:12": true, "boden:3:15": true, "lisha:0:2": true}
	save.write()
	save.read()
	_check(save.data["totals"]["hero_heat"] == {"boden": 12}, "예전 저장: 모험가마다의 기록을 되짚음 %s" % save.data["totals"].get("hero_heat"))

	# 보스 첫 보상은 위험도마다 한 번
	await _room(_fresh())
	BossRewards.grant(run.save, run.state, 0)
	BossRewards.grant(run.save, run.state, 0)
	_check(run.save.data["money"]["antimatter"] == 1 and run.save.data["money"]["shard"] == 50, "첫 보상 뒤에는 조각")
	run.state.heat = 1
	BossRewards.grant(run.save, run.state, 0)
	_check(run.save.data["money"]["antimatter"] == 2, "위험도가 다르면 첫 보상")

	# 타이틀로 나갔다 이어해도 두 번 받지 않음
	var app: App = (load("res://scenes/app.tscn") as PackedScene).instantiate()
	app.save_path = folder + "app.json"
	root.add_child(app)
	await process_frame
	app.save.wipe()
	app.go_ship()
	app.start_run(5)
	app.run.give({"type": "shard", "amount": 40}, Callable())
	app.run.state.region = 0
	app.run._boss_down()
	var had: int = app.save.data["money"]["shard"] + app.save.data["money"]["antimatter"]
	_check(had > 0, "판에서 재화를 얻음")
	app.show_title()
	await process_frame
	_check(app.save.data["money"]["shard"] == 0 and app.save.data["money"]["antimatter"] == 0, "나가면 구역에 들어설 때의 저장으로")
	app.resume()
	await process_frame
	app.run.give({"type": "shard", "amount": 40}, Callable())
	app.run.enter(app.run._spec("shop", 7))
	app.show_title()
	await process_frame
	_check(app.save.data["money"]["shard"] == 40, "다음 구역에 들어가면 남음: %d" % app.save.data["money"]["shard"])
	app.resume()
	await process_frame
	app.run.finished(false)
	await process_frame
	var disk := Save.new(app.save_path)
	disk.read()
	_check(disk.data["money"]["shard"] == 40 and disk.data["stats"]["runs"] == 1, "판이 끝난 뒤의 저장")
	app.game.sfx.stop_all()
	app.queue_free()
	await process_frame


func _m_save() -> void:
	var save := _fresh()
	for money: String in Save.CURRENCIES:
		save.gain(money, 9)
	save.data["recorder"] = {"blind_spot": 3}
	save.data["recorder_side"] = {1: "B"}
	save.data["recorder_rows"] = {0: true}
	save.data["keepsakes"] = {"worn_strap": {"battles": 30, "level": 2}}
	save.data["keepsake"] = "worn_strap"
	save.data["forms"]["lisha_rush"] = 3
	save.data["form"] = "lisha_rush"
	save.data["contracts"] = {"hard_labor": 2}
	save.data["works"] = {"chest_1": true}
	save.data["bonds"] = {"boden": 2}
	save.data["helped"] = {"louis": 4}
	save.data["goals"] = {"first_city": true}
	save.data["boss_first"] = {"lisha:0:0": true}
	save.data["assist_deaths"] = 4
	save.data["settings"] = {"mouse_lock": false, "cry": false, "cry_dim": 0.5, "volume": 0.3, "music": 0.4, "sfx": 0.5, "shake": 0.0, "flash": false, "numbers": false, "assist": true, "dots": false, "light": true, "low_camera": false, "easy_timing": true, "open_all": true, "chat": false, "skip_vs": true, "lesson": false, "fx": false, "fx_dim": 0.5, "mate_fx": false, "mate_fx_dim": 0.8, "name": "별지기", "room_title": "별 보러 가는 방", "room_most": 3, "room_listed": false, "pads": {"dash": ["b", 1], "attack": ["a", 4]}, "keys": {"dash": ["key", 86], "attack": ["mouse", 3]}}
	save.data["album"] = {"foes": {"robot": 12}, "relics": {"storm_attack": 2}, "links": {"resonance:storm_bond": 1}}
	save.data["totals"] = {"shard": 9, "lines": {"storm": true}, "forms_won": {"lisha_basic": true}}
	_check(save.write() and save.write(), "저장")
	var again := Save.new(save.path)
	var got := again.read()
	_check(got and again.data == save.data, "모두 그대로 불러옴: %s" % str(save.data.keys().filter(func(key: String) -> bool: return again.data.get(key) != save.data[key])))
	var file := FileAccess.open(save.path, FileAccess.WRITE)
	file.store_string("깨진 파일")
	file.close()
	again = Save.new(save.path)
	_check(again.read() and again.restored and again.data == save.data, "깨지면 이전 사본으로")


func _m_standard() -> void:
	var path := folder + "standard.json"
	var save := MetaRules.standard_progress(path)
	var total := 0
	for id: String in RecorderData.ALL:
		if RecorderData.ALL[id]["side"] == "A":
			for cost: int in RecorderData.ALL[id]["costs"]:
				total += cost
	_near(float(MetaRules.recorder_spent(save)) / total, 0.4, "기록기 비용의 약 40%", 0.02)
	for id: String in save.data["recorder"]:
		_check(int(save.data["recorder"][id]) <= RecorderData.ALL[id]["costs"].size(), "단계 상한: " + id)
	_check(not FileAccess.file_exists(path), "저장 파일을 만들지 않음")
	await _room(save)
	_check(run.state.mods.find("keepsake", "worn_strap")["level"] == 2 and MetaRules.form_rank(save, "lisha_basic") == 3 and run.state.heat == 0, "물건 2등급, 형태 3단계, 위험도 0")
	print("  표준 상태: 최대 체력 %.0f, 보류 %d, 문 주사위 %d, 크레딧 %d" % [game.lisha.max_hp(), run.state.revives, run.state.dice, run.state.credits])


func _m_assist() -> void:
	var save := _fresh()
	await _room(save)
	_near(_hurt(10.0), 10.0, "끄면 그대로")
	save.data["settings"]["assist"] = true
	await _room(save)
	_near(_hurt(10.0), 8.0, "켜면 -20%")
	_near(_hurt(10.0, ["status"]), 8.0, "상태 이상 피해도")
	run.finished(false)
	_check(save.data["assist_deaths"] == 1, "쓰러질 때 쌓임")
	await _room(save)
	_near(_hurt(10.0), 7.8, "-22%")
	save.data["assist_deaths"] = 100
	await _room(save)
	_near(_hurt(10.0), 2.0, "최대 80%")
	save.data["settings"]["assist"] = false
	run.enter(run._spec("shop", 7))
	_check(run.state.mods.of_source("assist").is_empty(), "끄면 떨어짐")


# --- 조작 바꾸기, 게임패드, 지난 대화 ---

func _joy(button: JoyButton, down: bool = true) -> InputEventJoypadButton:
	var event := InputEventJoypadButton.new()
	event.button_index = button
	event.pressed = down
	return event


func _axis(axis: JoyAxis, value: float) -> InputEventJoypadMotion:
	var event := InputEventJoypadMotion.new()
	event.axis = axis
	event.axis_value = value
	return event


func _m_input() -> void:
	Keys.pad = false
	Keys.apply({})
	_check(Keys.say("Q를 누른 채 좌클릭, F  상호작용") == "Q를 누른 채 좌클릭, F  상호작용", "처음 배치면 글이 그대로")
	for item: Array in Keys.LIST:
		_check(Keys.label(item[0], false) == item[2], "처음 키 이름: %s = %s" % [item[1], Keys.label(item[0], false)])
	# 바꾸기, 맞바꾸기, 저장된 모양 그대로 되살리기
	var saved := {}
	_check(Keys.assign(saved, "skill_q", ["key", KEY_Y]) == "", "빈 키로 바꾸기")
	_check(Keys.say("Q를 누르면, (Q)로 던집니다. FQ와 Q2는 그대로") == "Y를 누르면, (Y)로 던집니다. FQ와 Q2는 그대로", "글도 바뀜: " + Keys.say("Q를 누르면, (Q)로 던집니다. FQ와 Q2는 그대로"))
	_check(Keys.assign(saved, "skill_e", ["mouse", 1]) == "attack" and Keys.now("attack") == ["key", int(KEY_E)], "쓰던 키는 서로 맞바꿈")
	_check(Keys.say("E를 누른 채 좌클릭으로") == "좌클릭을 누른 채 E로", "맞바꾼 글과 조사: " + Keys.say("E를 누른 채 좌클릭으로"))
	var copy: Dictionary = JSON.parse_string(JSON.stringify(saved))
	Keys.apply({})
	Keys.apply(copy)
	_check(Keys.label("skill_q", false) == "Y" and Keys.label("skill_e", false) == "좌클릭", "저장했다가 읽어도 같음")
	var press := InputEventKey.new()
	press.physical_keycode = KEY_Y
	press.pressed = true
	var input := PlayerInput.new()
	input.handle(press)
	_check(input.was_pressed(&"skill_q"), "바꾼 키가 눌림")
	for code: Key in Keys.TAKEN:
		press.physical_keycode = code
		_check(Keys.read(press).is_empty(), "쓸 수 없는 키: " + OS.get_keycode_string(code))
	Keys.apply({})
	_check(Keys.say("Q") == "Q" and Keys.label("attack") == "좌클릭", "되돌리기")
	# 게임패드
	Keys.use_pad(true)
	_check(Keys.say("좌클릭을 누르세요. F로 줍기") == "RT를 누르세요. X로 줍기", "게임패드의 단추 이름: " + Keys.say("좌클릭을 누르세요. F로 줍기"))
	input = PlayerInput.new()
	for value: float in [0.7, 0.9, 1.0]:
		input.handle(_axis(JOY_AXIS_TRIGGER_RIGHT, value))
	_check(input.was_pressed(&"attack") and input.is_held(&"attack"), "방아쇠로 공격")
	input.end_tick()
	input.handle(_axis(JOY_AXIS_TRIGGER_RIGHT, 0.95))
	_check(not input.was_pressed(&"attack") and input.is_held(&"attack"), "누르고 있는 방아쇠는 다시 세지 않음")
	input.handle(_axis(JOY_AXIS_TRIGGER_RIGHT, 0.0))
	_check(not input.is_held(&"attack"), "방아쇠를 놓음")
	for action: String in Keys.PAD:
		if Keys.PAD[action][0] == "b" and action in PlayerInput.ACTIONS.map(func(a: StringName) -> String: return a):
			input.handle(_joy(Keys.PAD[action][1]))
			_check(input.was_pressed(action), "게임패드 단추: " + action)
			input.handle(_joy(Keys.PAD[action][1], false))
	input.stick = Vector2(0.6, -0.6)
	_near(input.move_dir().length(), 1.0, "스틱으로 이동")
	await _room(_fresh())
	var foe := _foe(Vector3(0.6, 0, 5))
	var foes: Array[Enemy] = [foe]
	input.stick = Vector2.ZERO
	_check(input.pad_cursor(Vector3.ZERO, Vector3(0, 0, 1), foes) == Vector3(0.6, 0, 5), "바라보는 쪽의 적을 겨눔")
	input.aim = Vector2(1, 0)
	_check(input.pad_cursor(Vector3.ZERO, Vector3(0, 0, 1), foes).x > 5.0, "오른쪽 스틱이 우선")
	input.aim = Vector2(0.05, 1)
	_check(input.pad_cursor(Vector3.ZERO, Vector3(1, 0, 0), foes) == Vector3(0.6, 0, 5), "오른쪽 스틱도 가까운 적에 붙음")
	# 게임패드의 배치 바꾸기: 맞바꾸고, 저장한 모양 그대로 되살리고, 이상한 값은 처음 배치로
	var pads := {}
	_check(Keys.assign_pad({}, pads, "dash", ["b", int(JOY_BUTTON_DPAD_LEFT)]) == "" and Keys.label("dash") == "←", "빈 단추로 바꾸기")
	_check(Keys.assign_pad({}, pads, "skill_q", ["a", int(JOY_AXIS_TRIGGER_RIGHT)]) == "attack" and Keys.label("attack") == "RB" and Keys.label("skill_q") == "RT", "쓰던 단추는 서로 맞바꿈")
	var copied: Dictionary = JSON.parse_string(JSON.stringify(pads))
	Keys.apply({})
	_check(Keys.label("skill_q") == "RB", "처음 배치로 되돌림")
	Keys.apply({}, copied)
	_check(Keys.label("skill_q") == "RT" and Keys.label("attack") == "RB" and Keys.say("Q를 누르세요") == "RT를 누르세요", "저장했다가 읽어도 같고 글도 바뀜")
	input = PlayerInput.new()
	input.handle(_joy(JOY_BUTTON_RIGHT_SHOULDER))
	input.handle(_axis(JOY_AXIS_TRIGGER_RIGHT, 0.9))
	_check(input.was_pressed(&"attack") and input.was_pressed(&"skill_q") and not input.was_pressed(&"dash"), "바꾼 단추가 눌림")
	Keys.assign({}, "skill_e", ["key", int(KEY_Y)])
	_check(Keys.label("skill_q") == "RT", "키보드를 바꿔도 게임패드 배치는 그대로")
	for bad: Variant in [["b", 999], ["a", 0], ["b", int(JOY_BUTTON_START)], ["x", 1], "b", ["b"], [1, 2], ["b", "z"], null]:
		Keys.apply({}, {"dash": bad})
		_check(Keys.pad_now("dash") == ["b", int(JOY_BUTTON_A)], "이상한 값은 처음 배치로: " + str(bad))
	_check(Keys.read_pad(_joy(JOY_BUTTON_START)).is_empty() and Keys.read_pad(_axis(JOY_AXIS_LEFT_X, 1.0)).is_empty() and Keys.read_pad(_axis(JOY_AXIS_TRIGGER_LEFT, 0.3)).is_empty(), "멈춤, 스틱, 덜 당긴 방아쇠는 고를 수 없음")
	Keys.apply({})
	Keys.use_pad(true, "PS5 Controller")
	_check(Keys.label("dash") == "×" and Keys.say("SPACE를 누르세요. Q로 던집니다") == "×를 누르세요. R1로 던집니다", "플레이스테이션의 단추 이름: " + Keys.say("SPACE를 누르세요. Q로 던집니다"))
	for mark: String in Keys.PAD_SONY.values() + Keys.PAD_NAMES.values():
		for i in mark.length():
			_check(Chart.strong().has_char(mark.unicode_at(i)) and Chart.body().has_char(mark.unicode_at(i)), "글꼴에 있는 이름: " + mark)
	var used := {}
	for action: String in Keys.PAD:
		used[str(Keys.pad_now(action))] = true
	_check(used.size() == Keys.PAD.size(), "처음 배치에 겹치는 단추가 없음")
	Keys.use_pad(true)
	Keys.use_pad(false)
	Keys.use_pad(true)
	_check(Keys.say(Words.whole("누른 채 좌클릭은 힘, SPACE를 누르세요")) == Words.whole("누른 채 RT는 힘, A를 누르세요"), "이어 둔 글도 바뀜: " + Keys.say(Words.whole("누른 채 좌클릭은 힘, SPACE를 누르세요")).replace("\u2060", ""))
	Keys.use_pad(false)
	# 화면: 조작 바꾸기, 지난 대화
	await _drop()
	var app: App = (load("res://scenes/app.tscn") as PackedScene).instantiate()
	app.save_path = folder + "input.json"
	root.add_child(app)
	await process_frame
	app.save.wipe()
	app.go_ship()
	await process_frame
	app.open_station("talk", {"who": "boden"})
	await process_frame
	app.screens.close()
	_press(&"pause")
	await process_frame
	_check(app.game.paused, "일시정지")
	app.game.on_menu.call("log")
	await process_frame
	_check(app.screens.current is LogScreen and app.screens.spoken.size() == 1, "지난 대화가 남음")
	_press(&"pause")
	await process_frame
	_check(app.screens.current == null and app.game.paused, "닫으면 일시정지 창으로")
	app.game.on_menu.call("settings")
	await process_frame
	app.screens.current._open_keys()
	await process_frame
	var screen := app.screens.current as KeysScreen
	_check(_reachable(screen).size() >= screen.buttons.size(), "방향키로 모든 칸에 닿음")
	screen._wait("dash")
	_key(KEY_V)
	await process_frame
	_check(app.save.data["settings"]["keys"].get("dash", []) == ["key", int(KEY_V)] and Keys.label("dash", false) == "V", "화면에서 바꾸기")
	screen._wait("dash")
	_key(KEY_ESCAPE)
	await process_frame
	_check(app.screens.current == screen and Keys.label("dash", false) == "V", "ESC는 바꾸기만 그만둠")
	screen._wait("dash", true)
	root.push_input(_joy(JOY_BUTTON_Y))
	await process_frame
	_check(app.save.data["settings"]["pads"] == {"dash": ["b", int(JOY_BUTTON_Y)], "support": ["b", int(JOY_BUTTON_A)]}, "화면에서 게임패드 바꾸기: " + str(app.save.data["settings"]["pads"]))
	_check((screen._pad_rows["dash"] as Button).text == "Y" and (screen._pad_rows["support"] as Button).text == "A", "칸의 글도 바뀜")
	screen._wait("dash", true)
	root.push_input(_joy(JOY_BUTTON_START))
	await process_frame
	_check(app.screens.current == screen and screen._waiting == "" and Keys.pad_now("dash") == ["b", int(JOY_BUTTON_Y)], "START는 바꾸기만 그만둠")
	screen._wait("attack")
	root.push_input(_joy(JOY_BUTTON_X))
	await process_frame
	_check(screen._waiting == "" and Keys.now("attack") == ["mouse", 1], "키보드 칸을 기다릴 때 게임패드를 누르면 그만둠")
	screen._reset()
	_check(app.save.data["settings"]["pads"].is_empty() and Keys.pad_now("dash") == ["b", int(JOY_BUTTON_A)], "되돌리기는 게임패드까지")
	screen._wait("dash")
	_key(KEY_V)
	await process_frame
	Keys.use_pad(false)
	screen.close()
	await process_frame
	_check(app.screens.current is SettingsScreen, "닫으면 설정으로")
	app.screens.current.close()
	await process_frame
	_check(app.screens.current == null and app.game.paused, "설정을 닫으면 일시정지 창으로")
	var disk := Save.new(app.save_path)
	disk.read()
	_check(disk.data["settings"]["keys"].has("dash"), "바꾼 키를 저장")
	Keys.apply({})
	app.queue_free()
	await process_frame


# --- 게임패드로 창 다루기 ---

## 한 번 눌렀다 뗀다. 창이 막 뜬 뒤의 막힌 시간은 지나가게 한다
func _push(button: JoyButton) -> void:
	for down: bool in [true, false]:
		root.push_input(_joy(button, down))
		await process_frame


func _m_pad() -> void:
	await _drop()
	Keys.apply({})
	_check(InputMap.action_has_event(&"ui_accept", _joy(JOY_BUTTON_A)) and InputMap.action_has_event(&"ui_cancel", _joy(JOY_BUTTON_B)), "확인과 취소에 단추가 있음")
	var app: App = (load("res://scenes/app.tscn") as PackedScene).instantiate()
	app.save_path = folder + "pad.json"
	root.add_child(app)
	await process_frame
	app.save.wipe()
	app.save.data["settings"]["open_all"] = true
	var menu: PadMenu = null
	for child in app.get_children():
		if child is PadMenu:
			menu = child
	# 선택지: 십자 단추로 옮기고 A로 고른다. B는 닫을 수 있는 창만 닫는다
	var seen: Array = []
	var request := {"title": "[시험]", "options": [{"title": "하나"}, {"title": "둘"}, {"title": "셋"}], "on_pick": func(i: int) -> void: seen.append(i)}
	app.go_ship()
	await process_frame
	app.screens.ask(request)
	await process_frame
	await _push(JOY_BUTTON_DPAD_DOWN)
	_check(Keys.pad and app.screens.current.buttons[1].has_focus(), "십자 단추로 다음 칸")
	_check(menu._hint.visible and menu._hint.text.contains("A  고르기") and not menu._hint.text.contains("B"), "안내: 꼭 골라야 하는 창 " + menu._hint.text)
	await _push(JOY_BUTTON_B)
	_check(app.screens.current != null and seen.is_empty(), "꼭 골라야 하는 창은 B로 닫히지 않음")
	await _push(JOY_BUTTON_A)
	_check(seen == [1], "A로 고름 %s" % [seen])
	app.screens.close()
	request["cancel"] = "닫기"
	app.screens.ask(request)
	await process_frame
	await process_frame
	_check(menu._hint.text.contains("B  닫기"), "안내: 닫을 수 있는 창 " + menu._hint.text)
	await _push(JOY_BUTTON_B)
	_check(app.screens.current == null and seen == [1], "B로 닫음")
	# 왼쪽 스틱: 한 번에 한 칸, 밀고 있으면 이어서
	app.screens.ask(request)
	await process_frame
	for value: float in [0.6, 0.8, 1.0, 1.0]:
		root.push_input(_axis(JOY_AXIS_LEFT_Y, value))
		await process_frame
	_check(app.screens.current.buttons[1].has_focus(), "스틱을 밀면 한 칸만")
	for i in 40:
		await process_frame
	_check(not app.screens.current.buttons[1].has_focus(), "밀고 있으면 이어서 옮겨 감")
	root.push_input(_axis(JOY_AXIS_LEFT_Y, 0.0))
	# 고른 칸을 잃으면 되찾는다
	root.gui_release_focus()
	await process_frame
	await process_frame
	_check(root.gui_get_focus_owner() != null and app.screens.current.is_ancestor_of(root.gui_get_focus_owner()), "잃은 칸을 되찾음")
	app.screens.close()
	# 일시정지: START로 멈추고 B로 돌아온다
	await _push(JOY_BUTTON_START)
	_check(app.game.paused, "START로 멈춤")
	await _push(JOY_BUTTON_B)
	_check(not app.game.paused, "B로 계속하기")
	await _push(JOY_BUTTON_START)
	await _push(JOY_BUTTON_A)
	_check(not app.game.paused, "A로 '계속'을 고름")
	# 자리마다: 고른 칸이 있고, 단추를 돌아다녀도 오류가 없고, B로 닫힌다
	for info: Dictionary in Ship.STATIONS + Harbor.STATIONS + [{"id": "talk", "who": "boden"}]:
		if info["id"] in ["leave", "board", "training"]:
			continue
		app.open_station(info["id"], info)
		await process_frame
		await process_frame
		var at := root.gui_get_focus_owner()
		_check(app.screens.current != null and at != null and app.screens.current.is_ancestor_of(at), "%s: 고른 칸이 있음" % info["name"] if info.has("name") else "대화: 고른 칸이 있음")
		for button: JoyButton in [JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_LEFT]:
			await _push(button)
		_check(app.screens.current != null, "%s: 돌아다녀도 닫히지 않음" % info["id"])
		root.push_input(_axis(JOY_AXIS_RIGHT_Y, 1.0))
		await process_frame
		root.push_input(_axis(JOY_AXIS_RIGHT_Y, 0.0))
		for i in 4:
			if app.screens.current != null:
				await _push(JOY_BUTTON_B)
		_check(app.screens.current == null, "%s: B로 닫힘" % info["id"])
		app.screens.close()
	for screen: Screen in [SettingsScreen.new(), LogScreen.new(), CreditsScreen.new()]:
		app.screens.open(screen)
		await process_frame
		await process_frame
		_check(root.gui_get_focus_owner() != null and screen.is_ancestor_of(root.gui_get_focus_owner()), "설정과 글: 고른 칸이 있음")
		await _push(JOY_BUTTON_B)
		_check(app.screens.current == null, "설정과 글: B로 닫힘")
		app.screens.close()
	# 탐사: 유물, 능력치, 지도
	app.start_run(4)
	for i in 20:
		if app.screens.current != null:
			app.screens.close()
		await process_frame
	for screen: Screen in [ModsScreen.new(), StatScreen.new()]:
		app.screens.open(screen)
		await process_frame
		await process_frame
		await _push(JOY_BUTTON_DPAD_DOWN)
		_check(app.screens.current == screen, "유물과 능력치: 십자 단추로 닫히지 않음")
		await _push(JOY_BUTTON_B)
		_check(app.screens.current == null, "유물과 능력치: B로 닫힘")
	var map := MapScreen.new()
	app.screens.open(map)
	await process_frame
	_check(map.view.hover >= 0 and not map._about.text.contains("마우스"), "지도: 지금 있는 곳에서 시작 " + map._about.text)
	var before: int = app.run.state.map["nodes"][map.view.hover]["row"]
	await _push(JOY_BUTTON_DPAD_UP)
	_check(app.run.state.map["nodes"][map.view.hover]["row"] == before + 1, "지도: 위로 한 구역")
	await _push(JOY_BUTTON_A)
	_check(app.run.state.goal == map.view.hover and app.screens.current == map, "지도: A로 목적지를 정함")
	for i in 60:
		map.view.step(Vector2.UP)
	_check(app.run.state.map["nodes"][map.view.hover]["row"] == map.view.rows(), "지도: 끝까지 올라감")
	await _push(JOY_BUTTON_B)
	_check(app.screens.current == null, "지도: B로 닫힘")
	Keys.use_pad(false)
	app.queue_free()
	await process_frame


# --- 조작 배우기 ---

func _m_lesson() -> void:
	var save := _fresh()
	await _room(save)
	var lesson := run.lesson
	_check(lesson != null and lesson.steps.size() == 9, "처음 하는 사람: 아홉 단계 %d" % lesson.steps.size())
	# 싸움이 끝난 구역에서는 보상 안내가 먼저
	var clear := func(on: bool) -> void:
		game.waves.plan = [[]] if on else [[], []]
		game.waves.wave = 1
	clear.call(true)
	_check(lesson.current()["what"] == "reward", "싸움이 끝나면 보상 안내가 먼저")
	clear.call(false)
	_check(lesson.current()["what"] == "move", "싸우는 동안은 움직이기부터")
	for i in 60:
		game.hero.position.x += 0.1
		lesson.tick(1.0 / 60.0)
	var order: Array = [lesson.steps[0]["what"]]
	for i in 60 * 30:
		var step := lesson.current()
		if step.is_empty():
			break
		if order[-1] != step["what"]:
			order.append(step["what"])
		if step["what"] == "reward":
			break
		game.input.end_tick()
		if step["what"] == "catch":
			game.stats["perfect"] = int(game.stats.get("perfect", 0)) + 1
		elif step["what"] != "read":
			game.input.pressed[StringName(step["what"])] = true
			game.input.held[StringName(step["what"])] = true
		lesson.tick(1.0 / 60.0)
	game.input.release_all()
	_check(order == ["move", "dash", "attack", "guard", "skill_q", "skill_e", "read", "catch", "reward"], "해 보면 다음으로: %s" % str(order))
	_check(save.data["seen"].has("lesson_lisha") and not save.data["seen"].has("lesson"), "기술은 배움, 보상은 아직")
	# 보상을 받으면 끝
	game.focus_prop = game.add_prop(Vector3.ZERO, {"label": "시험"})
	game.input.pressed[&"interact"] = true
	lesson.tick(1.0 / 60.0)
	for i in 70:
		lesson.tick(1.0 / 60.0)
	_check(lesson.is_over() and save.data["seen"].has("lesson"), "모두 배우면 끝")
	await _room(save)
	_check(run.lesson.steps.is_empty(), "다시 나오지 않음")
	# 처음 쓰는 모험가는 기술 네 가지와 요령만
	save.data["hero"] = "boden"
	save.data["settings"]["open_all"] = true
	await _room(save)
	_check(run.lesson.steps.map(func(s: Dictionary) -> String: return s["what"]) == ["attack", "guard", "skill_q", "skill_e", "read"], "새 모험가: 기술과 요령")
	save.data["hero"] = "robin"
	await _room(save)
	_check(run.lesson.steps.map(func(s: Dictionary) -> String: return s["what"]) == ["attack", "guard", "skill_q", "skill_e", "catch", "read"], "반격하는 모험가: 반격을 한 번 해 보기")
	# 예전부터 하던 저장, 끈 설정
	save = _fresh()
	save.data["stats"]["runs"] = 5
	await _room(save)
	_check(run.lesson.steps.is_empty(), "하던 사람에게는 나오지 않음")
	save = _fresh()
	save.data["settings"]["lesson"] = false
	await _room(save)
	_check(run.lesson == null, "설정에서 끄기")


# --- 지역 사건 ---

func _m_stories() -> void:
	var titles := {}
	var heroes := {}
	for region: Dictionary in Regions.ALL.slice(0, Regions.LAST):
		var id: String = region["id"]
		var list: Array = Stories.ALL[id]
		_check(list.size() == 4, id + ": 사건 네 가지")
		var met := {}
		for runs in range(7, 11):
			met[Stories.pick(id, runs)["who"]] = true
		_check(met.size() == 4, id + ": 네 번 안에는 되풀이되지 않음")
		for story: Dictionary in list:
			_check(not titles.has(story["who"]) and not story["text"].contains("(임시)"), "제목과 글: " + story["who"])
			titles[story["who"]] = true
			_check(story["choices"].filter(func(c: Dictionary) -> bool: return not c.has("cost")).size() >= 1, story["who"] + ": 대가 없이 고를 수 있는 것이 있음")
			for choice: Dictionary in story["choices"]:
				var what := "%s: %s" % [story["who"], choice["title"]]
				await _tell_one(Regions.ALL.find(region), list.find(story), choice, what)
			# 그 모험가만 할 수 있는 일은 어느 사건에나 하나씩. 열여섯 사건에 모험가를 돌아가며 세운다
			var one: String = Heroes.ALL.keys()[titles.size() % Heroes.ALL.size()]
			heroes[one] = true
			var own := Stories.own_choice(story, one, 0)
			await _tell_one(Regions.ALL.find(region), list.find(story), own, "%s: %s" % [story["who"], own["title"]])
			_check(run.state.mods.find("own", one).get("stacks", 0) == 1 and Stories.own_choice(story, one, 1)["tail"].contains("1겹"), "그 사람만의 힘이 쌓임: " + one)
			for whose: String in story.get("own", {}):
				_check(Heroes.ALL.has(whose), "아는 모험가: " + whose)
	await _nothing_left()
	_check(heroes.size() == 11, "열한 모험가 모두 자기만의 선택이 하나씩: %d" % heroes.size())


## 사건 하나의 선택지 하나를 실제로 골라 본다
func _tell_one(region: int, runs: int, choice: Dictionary, what: String) -> void:
	var save := _fresh()
	save.data["stats"]["runs"] = runs
	save.data["settings"]["open_all"] = true
	save.data["hero"] = choice.get("hero", "lisha")
	await _room(save, 3)
	run._open_region(region)
	for relic: String in ["storm_attack", "bond_attack", "frost_attack"]:
		if Relics.ALL.has(relic):
			run.state.mods.attach("relic", relic)
	run.enter(run._spec("story", 3))
	run.state.credits = 200
	run.state.call = 0.0
	run.state.revives = 0
	run.state.revives_max = 2
	game.hero.hp = 45.0
	ui.hold = true
	ui.asked.clear()
	var props: Array = game.props.filter(func(p: Prop) -> bool: return p.data.get("role", "") == "story")
	props[0].use()
	var request: Dictionary = ui.asked[0]
	var titles: Array = request["options"].map(func(o: Dictionary) -> String: return o["title"])
	var at := titles.find(choice["title"])
	_check(at >= 0, what + ": 보임")
	if choice.has("hero"):
		_check(String(request["options"][at]["note"]).begins_with(Heroes.ALL[choice["hero"]]["name"]), what + ": 누구의 일인지 적힘")
	var snap := func() -> String:
		var s := run.state
		return str([s.credits, s.call, s.revives, s.promises, roundf(game.hero.hp), save.data["money"], s.mods.entries.map(func(e: Dictionary) -> Array: return [e["source"], e["id"], e.get("level", 0), e.get("rarity", 0)])])
	var before: String = snap.call()
	ui.hold = false
	request["on_pick"].call(at)
	_check(snap.call() != before, what + ": 무언가를 얻음")
	# 글에 적힌 만큼 유물의 등급과 레벨이 오른다
	for gift: Dictionary in (choice["give"] if choice["give"] is Array else [choice["give"]]):
		if gift["type"] in ["rarity_up", "resonance"]:
			var field := "rarity" if gift["type"] == "rarity_up" else "level"
			var sum := 0
			for entry in run.state.mods.of_source("relic"):
				sum += int(entry[field])
			_check(sum == (0 if field == "rarity" else 3) + mini(gift["amount"], 3), "%s: 유물의 %s가 오름 %d" % [what, field, sum])
	var cost: Dictionary = choice.get("cost", {})
	if cost.has("credits"):
		_check(run.state.credits == 200 - cost["credits"], what + ": 값을 치름")
		run.enter(run._spec("story", 3))
		run.state.credits = int(cost["credits"]) - 1
		_check(not _story_options()[at]["enabled"], what + ": 돈이 모자라면 고를 수 없음")
	elif cost.has("hp"):
		_check(game.hero.hp <= 45.0 - cost["hp"] + 0.01, what + ": 체력을 냄")
		run.enter(run._spec("story", 3))
		game.hero.hp = float(cost["hp"])
		_check(not _story_options()[at]["enabled"], what + ": 체력이 모자라면 고를 수 없음")


## 오를 유물이 없으면 값을 치르기 전에 막는다
func _nothing_left() -> void:
	var save := _fresh()
	save.data["stats"]["runs"] = 3
	await _room(save, 3)
	run.enter(run._spec("story", 3))
	run.state.credits = 200
	var options := _story_options()
	_check(options.size() >= 3 and not options[1]["enabled"] and options[1]["note"].contains("등급을 올릴 유물이 없습니다"), "오를 유물이 없으면 고를 수 없음: %s" % [options.map(func(o: Dictionary) -> Array: return [o["title"], o["enabled"], o["note"]])])
	# 모두 영웅이면 신화로 오르고, 등급이 없는 유물뿐이면 레벨이 오른다
	var mods := run.state.mods
	mods.attach("relic", "storm_attack", {"rarity": 2})
	run.enter(run._spec("story", 3))
	_check(_story_options()[1]["enabled"], "영웅 유물뿐이어도 고를 수 있음")
	run.give({"type": "rarity_up", "amount": 1}, Callable())
	_check(mods.find("relic", "storm_attack")["rarity"] == 3, "영웅 유물뿐이면 신화로 오름")
	var odd: String = Relics.ALL.keys().filter(func(id: String) -> bool: return Relics.ALL[id].get("tier", 1) == 2 and Relics.ALL[id].get("levels", true) and Offers.fits(run.state.hero, Relics.ALL[id]))[0]
	mods.detach("relic", "storm_attack")
	mods.attach("relic", odd, {})
	run.give({"type": "rarity_up", "amount": 1}, Callable())
	_check(mods.find("relic", odd)["level"] == 2, "등급이 없는 유물뿐이면 레벨이 오름: " + odd)
	mods.attach("relic", "storm_attack", {"rarity": 2})
	mods.attach("relic", "storm_q", {"rarity": 0})
	run.give({"type": "rarity_up", "amount": 1}, Callable())
	_check(mods.find("relic", "storm_q")["rarity"] == 1 and mods.find("relic", "storm_attack")["rarity"] == 2, "낮은 유물이 있으면 그것부터 오름")
	# 개조 부품도 다시 뽑는다
	run.state.pick_dice = 1
	run.give({"type": "upgrade"}, Callable())
	var first: Array = ui.asked[-1]["options"].map(func(o: Dictionary) -> String: return o["title"])
	_check(ui.asked[-1].has("reroll"), "개조 부품에도 다시 뽑기가 있음")
	ui.asked[-1]["reroll"].call()
	var next: Array = ui.asked[-1]["options"].map(func(o: Dictionary) -> String: return o["title"])
	_check(run.state.pick_dice == 0 and next != first and not ui.asked[-1].has("reroll") and not next.any(func(n: String) -> bool: return n in first), "다시 뽑으면 다른 부품이 나옴 %s → %s" % [first, next])


func _story_options() -> Array:
	ui.hold = true
	ui.asked.clear()
	game.props.filter(func(p: Prop) -> bool: return p.data.get("role", "") == "story")[0].use()
	return ui.asked[0]["options"]


# --- 배경 음악 ---

func _m_music() -> void:
	for title: String in ["ship", "boss"] + Regions.ALL.map(func(r: Dictionary) -> String: return r["id"]):
		var stream := Music.stream_of(title)
		_check(stream != null, "곡이 있음: " + title)
		if stream is AudioStreamSynchronized:
			_near(stream.get_sync_stream(0).get_length(), stream.get_sync_stream(1).get_length(), "평소와 전투의 길이가 같음: " + title, 0.001)
			for i in 2:
				_check((stream.get_sync_stream(i) as AudioStreamWAV).loop_end > 22050 * 20, "되풀이: %s %d" % [title, i])
	_check(Music.choose(null, null) == ["ship", false], "타이틀과 탐사선")
	await _room(_fresh())
	game.waves.plan = [[], []]
	game.waves.wave = 1
	game.phase = Game.Phase.FIGHT
	_check(Music.choose(run, game) == ["starfall", true], "싸우는 동안")
	run.state.room["kind"] = "boss"
	_check(Music.choose(run, game) == ["boss", true], "보스")
	game.waves.plan = [[]]
	_check(Music.choose(run, game) == ["starfall", false], "싸움이 끝나면 평소로")
	# 구역을 옮기면 곡이 바뀌고, 지역과 보스마다 다른 곡이 있다
	var played := {}
	var kept := [run.state.region, run.state.visited]
	for region in Regions.ALL.size():
		run.state.region = region
		game.waves.plan = [[], []]
		run.state.room["kind"] = "boss"
		played[Music.choose(run, game)[0]] = true
		run.state.room["kind"] = "fight"
		var last := ""
		for step in 6:
			run.state.visited = step
			var title: String = Music.choose(run, game)[0]
			_check(title != last and Music.stream_of(title) != null, "다음 구역은 다른 곡: %d %s" % [region, title])
			last = title
			played[title] = true
	_check(played.size() == 18, "곡의 수: %s" % str(played.keys()))
	run.state.region = kept[0]
	run.state.visited = kept[1]


# --- 탐사 기록 ---

func _m_album() -> void:
	# 분신은 진짜의 글로 대신한다
	var kinds: Array = Foes.ALL.keys().filter(func(k: String) -> bool: return not Foes.ALL[k].has("shade")) + Bosses.ALL.keys()
	for kind: String in kinds:
		_check(Album.FOES.has(kind) or Album.BOSSES.has(kind), "기록에 글이 있음: " + kind)
	_check(kinds.size() == Album.FOES.size() + Album.BOSSES.size(), "없는 적의 글이 없음")
	var save := _fresh()
	await _room(save)
	for kind: String in kinds:
		_check(game.spawn_enemy(kind, Vector3(3, 0, 3)).kind == kind, "이름이 맞음: " + kind)
	var foe := _foe()
	game.combat.apply(foe, 9999.0, "slash", Vector3.ZERO, game.hero, ["attack"])
	_check(Album.met(save, foe.kind) == 1, "쓰러뜨리면 셈")
	game.event("relic", {"id": "storm_attack"})
	_check(save.data["album"]["relics"].has("storm_attack"), "고른 유물이 남음")


# --- 효과음 ---

func _m_sounds() -> void:
	var save := _fresh()
	await _room(save)
	for key: String in Balance.SOUNDS:
		var made := ResourceLoader.exists(Sfx.FOLDER % key)
		_check(made != (key in ["cue", "warn", "ring"]), "예고음만 예전 그대로: " + key)
		_check((game.sfx._streams[key] as AudioStreamWAV).get_length() > 0.02, "소리가 있음: " + key)
	var before: int = game.sfx._next
	for i in 10:
		game.sfx.play("heavy")
	_check(posmod(game.sfx._next - before, Sfx.VOICES) == 1, "한꺼번에 여럿을 때려도 한 번만")


# --- 본편 ---

func _m_voyage() -> void:
	# 열한 모험가 모두 여덟 편. 얼굴이 있고, 말은 두 줄 안, 이웃한 두 사람은 처음부터 배에 있는 사람들
	var titles := {}
	var said := {}
	for who: String in Heroes.ALL:
		_check(Tales.ALL.has(who) and Tales.ALL[who].size() == Tales.KEYS.size(), "이야기 여덟 편: " + who)
		for key: String in Tales.KEYS:
			var name_text := Tales.title(who, key)
			_check(not titles.has(name_text), "제목이 겹치지 않음: " + name_text)
			titles[name_text] = true
			var pages := Tales.pages(who, key)
			_check(pages.size() >= 5 and pages.any(func(p: Array) -> bool: return p[0] == who), "%s %s: 다섯 쪽 넘게, 본인이 말함" % [who, key])
			_pages_ok(pages, who, "%s %s" % [who, key], said)
	_pages_ok(Voyage.PAGES, "", "머리말", said)
	for key: String in Tales.KEYS:
		_check(Tales.hint(key) != "", "언제 보는지: " + key)
	# 지역은 모험가마다 처음 한 번, 이긴 이야기는 차례로 하나씩
	var save := _fresh()
	_check(Tales.arrival(save, "lisha", 0) == "r0" and Tales.homecoming(save, "lisha") == "", "처음 닿은 지역")
	Tales.mark(save, "lisha", "r0")
	_check(Tales.arrival(save, "lisha", 0) == "" and Tales.arrival(save, "boden", 0) == "r0" and Tales.arrival(save, "lisha", 2) == "r2", "다른 모험가는 따로")
	Tales.won(save, "lisha")
	Tales.won(save, "lisha")
	_check(Tales.homecoming(save, "lisha") == "w1", "이긴 이야기는 1편부터")
	Tales.mark(save, "lisha", "w1")
	_check(Tales.homecoming(save, "lisha") == "w2", "두 번 이겼으면 2편")
	Tales.mark(save, "lisha", "w2")
	_check(Tales.homecoming(save, "lisha") == "", "결말은 세 번째 승리 뒤에")
	save = _fresh()
	save.write()
	var app: App = (load("res://scenes/app.tscn") as PackedScene).instantiate()
	app.save_path = save.path
	root.add_child(app)
	await process_frame
	save = app.save
	app.come_home()
	await process_frame
	_check(app.screens.current == null, "화면이 없는 시험에서는 장면이 뜨지 않음")
	TaleScreen.forced = true
	app.come_home()
	await process_frame
	_check(app.screens.current is TaleScreen, "처음 항구에 서면 머리말")
	_check(await _watch(app) == Voyage.PAGES.size() and Voyage.seen(save), "끝까지 보면 본 것으로")
	app.come_home()
	await process_frame
	_check(app.screens.current == null, "머리말은 한 번만")
	save.data["stats"]["runs"] = 3
	for i in 3:
		Tales.won(save, "robin")
	for i in range(1, 4):
		app.come_home()
		await process_frame
		var scene := app.screens.current as TaleScreen
		_check(scene != null and scene.who == "robin" and scene.key == "w%d" % i, "이기고 돌아온 이야기 %d" % i)
		if i == 2:
			scene.finish()
			while is_instance_valid(scene) and app.screens.current == scene:
				await process_frame
		else:
			await _watch(app)
	_check(app.screens.current is CreditsScreen and Tales.homecoming(save, "robin") == "", "결말 다음에 만든 사람들")
	app.screens.current.close()
	await process_frame
	app.come_home()
	await process_frame
	_check(app.screens.current == null, "결말 뒤에는 나오지 않음")
	save.data["hero"] = "robin"
	app.open_station("voyage", {})
	await process_frame
	_check(app.screens.current.buttons.size() == 1 + 11 + 3 + 1, "머리말과 본 이야기 셋을 다시 볼 수 있음: %d" % app.screens.current.buttons.size())
	app.screens.current.buttons[12].pressed.emit()
	await process_frame
	_check(app.screens.current is TaleScreen, "다시 보기")
	await _watch(app)
	_check(not app.screens.current is TaleScreen and app.screens.current != null, "다시 본 뒤에는 목록으로")
	app.screens.current.buttons[1].pressed.emit()
	await process_frame
	_check(app.screens.current.buttons.size() == 1 + 11 + 1, "다른 모험가의 목록으로 바꿈")
	# 탐사: 새 지역에 처음 닿으면 이야기가 나오고, 같은 모험가로 다시 가면 나오지 않는다
	save.data["settings"]["lesson"] = false
	save.data["settings"]["skip_vs"] = true
	save.data["settings"]["open_all"] = true
	MetaRules.pick_hero(save, "boden")
	for again in 2:
		app._open_run(Loadout.new_run(save, 77))
		for i in 300:
			if app.screens.current is TaleScreen or (again == 1 and i > 60):
				break
			await process_frame
		var scene := app.screens.current as TaleScreen
		if again == 0:
			_check(scene != null and scene.who == "boden" and scene.key == "r0", "첫 지역에서 그 사람의 이야기")
			await _watch(app)
			_check(save.data["tales"]["boden"].has("r0"), "본 것으로 적힘")
		else:
			_check(scene == null, "두 번째 탐사에서는 나오지 않음: %s" % ("" if scene == null else scene.who + scene.key))
	TaleScreen.forced = false
	app.go_ship()
	await process_frame
	app.open_station("album", {})
	await process_frame
	_check(app.screens.current.buttons.size() == 2, "탐사 기록에서 이야기로 갈 수 있음")
	root.remove_child(app)
	app.queue_free()
	await process_frame


func _pages_ok(pages: Array, who: String, what: String, said: Dictionary) -> void:
	for page: Array in pages:
		var text: String = page[2]
		_check(text.length() <= 100 and not said.has(text), "%s: 말이 두 줄 안, 되풀이 없음 %d자" % [what, text.length()])
		said[text] = true
		if page[0] == "":
			continue
		_check(Texts.NAMES.has(page[0]) and Portraits.MOODS.has(page[1]) or Portraits.OWN.get(page[0], "") == page[1], "%s: 표정 %s %s" % [what, page[0], page[1]])
		_check(page[0] == who or page[0] in ["lisha", "boden", "baekha", "sirius", "rubelia", "louis"], "%s: 배에 있는 사람 %s" % [what, page[0]])


## 장면을 끝까지 넘겨 본다. 본 쪽의 수
func _watch(app: App) -> int:
	var scene := app.screens.current as TaleScreen
	var most := 0
	for i in 2000:
		if not is_instance_valid(scene) or app.screens.current != scene:
			break
		most = maxi(most, scene.at + 1)
		scene.next()
		await process_frame
	return most


# --- 화면: 키보드와 마우스 ---

## 방향키만으로 닿는 단추
func _reachable(screen: Screen) -> Dictionary:
	var seen := {}
	var queue: Array = [root.gui_get_focus_owner()]
	while not queue.is_empty():
		var control: Control = queue.pop_back()
		if control == null or seen.has(control) or not screen.is_ancestor_of(control):
			continue
		seen[control] = true
		for side: Side in [SIDE_LEFT, SIDE_RIGHT, SIDE_TOP, SIDE_BOTTOM]:
			queue.append(control.find_valid_focus_neighbor(side))
	return seen


## 목록을 맨 아래까지 내리고 단추를 눌러도 보던 자리가 튀지 않는다
func _m_jump() -> void:
	var app: App = (load("res://scenes/app.tscn") as PackedScene).instantiate()
	app.save_path = folder + "jump.json"
	root.add_child(app)
	await process_frame
	app.save.wipe()
	app.save.data["stats"] = {"runs": 3, "wins": 3, "deaths": 0, "last": {"won": true, "region": 4}}
	app.go_ship()
	await process_frame
	app.save.data["rush"]["clears"]["lisha"] = 900.0
	app.open_station("rush_contracts", {"back": "rush"})
	var deals: Screen = app.screens.current
	_check(deals.rush() and deals.title_text().contains("보스 러시"), "보스 러시의 계약 화면")
	for button in deals.buttons.duplicate():
		if button.text.begins_with("+") and not button.disabled:
			button.pressed.emit()
			break
	_check(app.save.data["rush_contracts"] == {"rush_armor": 1} and not app.save.data["contracts"].has("rush_armor"), "보스 러시의 계약만 올라감 %s" % app.save.data["rush_contracts"])
	deals.buttons.filter(func(b: Button) -> bool: return b.text == "보통 탐사의 계약 보기")[0].pressed.emit()
	_check(not deals.rush() and deals.title_text() == "위험 항로 계약", "보통 탐사의 계약으로 넘어감")
	deals.close()
	_check(app.screens.current is DepartScreen and app.screens.current.rush() and app.screens.current.buttons.any(func(b: Button) -> bool: return b.text == "위험 항로 계약  (위험도 1)"), "닫으면 보스 러시 화면으로")
	app.screens.current.close()
	app.open_station("contracts")
	for i in 4:
		await process_frame
	var list: ScrollContainer = (app.screens.current as MetaScreen).scroll
	list.scroll_vertical = 99999
	await process_frame
	var bottom := list.scroll_vertical
	_check(bottom > 100, "계약 목록이 굴러간다: %d" % bottom)
	var heat := Contracts.heat_of(app.save.data["contracts"])
	for i in 3:
		var usable := app.screens.current.buttons.filter(func(b: Button) -> bool: return not b.disabled and b.text.begins_with("+"))
		(usable[-1] as Button).grab_focus()
		(usable[-1] as Button).pressed.emit()
		var far := 0
		for k in 8:
			await process_frame
			far = maxi(far, absi((app.screens.current as MetaScreen).scroll.scroll_vertical - bottom))
		_check(far == 0, "맨 아래에서 눌러도 자리가 그대로: %d번째에 %d만큼 튐" % [i + 1, far])
	_check(Contracts.heat_of(app.save.data["contracts"]) > heat, "눌린 계약이 올라감")
	_check((app.screens.current as MetaScreen).scroll.follow_focus, "다시 그린 뒤에도 초점을 따라간다")
	app.queue_free()
	await process_frame


## 둥근 틀에 넣는 얼굴: 모두에게 가운데가 적혀 있고, 잘라 낸 자리가 그림 안에 있다
func _m_faces() -> void:
	for hero: String in Heroes.ALL:
		var art := Portraits.face(hero)
		_check(Portraits.MIDDLE.has(hero), hero + ": 얼굴의 가운데")
		_check(Rect2(Vector2.ZERO, art.get_size()).encloses(Portraits.crop(hero)), hero + ": 자른 자리가 그림 안")
		_check(Rect2(Vector2.ZERO, art.get_size()).encloses(Portraits.crop(hero, art.get_width() * 0.74, 0.0)), hero + ": 결과 화면의 자른 자리가 그림 안")
	# 도감의 고리: 얼굴과 이름, 공명 상징이 서로 가리지 않는다
	var ring: Variant = (load("res://scripts/ui/meta/album.gd") as GDScript).get_script_constant_map()["LinkRing"].new(null)
	ring.size = Vector2(540, 290)
	for i in Heroes.ALL.size():
		for k in i:
			var gap: Vector2 = (ring._seat(i) - ring._seat(k)).abs()
			_check(gap.x > 58.0 or gap.y > 68.0, "고리의 얼굴 %d와 %d가 겹치지 않는다: %s" % [k, i, gap])
	for id: String in Links.RESONANCE:
		var at: Vector2 = ring.emblem_spot(ring._spot(Links.RESONANCE[id]["line"]), ring._spot(Links.RESONANCE[id]["line2"]))
		for i in Heroes.ALL.size():
			_check(at.distance_to(ring._seat(i)) > 50.0, "%s의 상징이 얼굴에 가리지 않는다" % id)
	ring.free()


func _m_screens() -> void:
	var app: App = (load("res://scenes/app.tscn") as PackedScene).instantiate()
	app.save_path = folder + "screens.json"
	root.add_child(app)
	await process_frame
	app.save.wipe()
	for money: String in Save.CURRENCIES:
		app.save.data["money"][money] = 5000
	app.save.data["stats"] = {"runs": 3, "wins": 1, "deaths": 2, "last": {"won": false, "region": 1}}
	app.save.data["totals"] = {"boss0": 1, "shard": 1000}
	app.go_ship()
	await process_frame
	var opened := 0
	var spots: Array = (Ship.STATIONS + Harbor.STATIONS).filter(func(spot: Dictionary) -> bool: return not spot["id"] in ["depart", "rush", "leave", "board", "training"])
	for person: Dictionary in Home.PEOPLE.slice(1):
		spots.append({"id": "talk", "who": person["who"], "name": person["name"]})
	for station: Dictionary in spots:
		app.open_station(station["id"], station)
		await process_frame
		await process_frame
		var screen := app.screens.current
		var title: String = station["name"]
		if screen == null or screen is ChoiceScreen:
			_check(false, "화면이 있음: " + title)
			continue
		opened += 1
		_check(root.gui_get_focus_owner() != null and screen.is_ancestor_of(root.gui_get_focus_owner()), title + ": 처음부터 초점")
		var seen := _reachable(screen)
		var missed := screen.buttons.filter(func(b: Button) -> bool: return not b.disabled and not seen.has(b))
		_check(missed.is_empty(), "%s: 방향키로 모든 단추에 닿음 (못 닿음 %s)" % [title, str(missed.map(func(b: Button) -> String: return b.text))])
		var locked := screen.buttons.filter(func(b: Button) -> bool: return b.disabled and not seen.has(b))
		if screen is MetaScreen and screen.buttons.size() > 1:
			var last: Button = screen.buttons[-2]
			_check(seen.has(last) or not locked.has(last), title + ": 방향키로 목록 끝까지 내려감")
		# 마우스: 닫기 단추
		await _click(screen.buttons[-1])
		_check(app.screens.current == null and not app.game.frozen, title + ": 마우스로 닫기")
		app.open_station(station["id"], station)
		await process_frame
		_press(&"pause")
		await process_frame
		_check(app.screens.current == null, title + ": Esc로 닫기")
	_check(opened == spots.size() and opened == 23, "화면 23곳: %d" % opened)
	# 모험가를 고르는 칸이 뒤에 더 있는 두 화면
	for id: String in ["depart", "rush"]:
		app.open_station(id, {})
		await process_frame
		await process_frame
		_check(root.gui_get_focus_owner() != null and app.screens.current.is_ancestor_of(root.gui_get_focus_owner()), id + ": 처음부터 초점")
		await _click(app.screens.current.buttons.filter(func(b: Button) -> bool: return b.text == "닫기")[0])
		_check(app.screens.current == null and not app.game.frozen, id + ": 마우스로 닫기")
	# 출발 장치: 얼굴을 가리키면 그림이 바뀌고, 형태를 갈아 끼고, 파티 모집소로 바로 간다
	app.save.data["settings"]["open_all"] = true
	app.open_station("depart", {})
	await process_frame
	var leaving := app.screens.current as DepartScreen
	_check(leaving != null and leaving.tiles.size() == Heroes.ALL.size(), "출발 장치에 모험가 모두")
	var touched := _reachable(leaving)
	_check(leaving.buttons.all(func(b: Button) -> bool: return b.disabled or touched.has(b)), "출발 장치: 방향키로 모든 단추에 닿음")
	for id: String in Heroes.ALL:
		leaving.tiles[id].grab_focus()
		_check(leaving.chosen == id and leaving._start_button.text.contains(Heroes.ALL[id]["name"]) and not leaving._start_button.disabled, "출발 장치에서 고름: " + id)
		# 설명이 형태를 고르는 줄에 닿지 않고, 그 줄은 얼굴 칸에 가려지지 않는다
		await process_frame
		await process_frame
		var low := leaving._info.get_global_rect().end.y
		var row := leaving._foot.get_global_rect()
		var letters: int = leaving._words[0].get_theme_font_size("font_size")
		_check(low <= row.position.y and row.end.y <= leaving.size.y - 200.0 and row.end.x <= leaving.size.x and letters >= 13, "출발 장치의 글이 넘치지 않음: %s 글자 %d, 설명 끝 %.0f, 형태 줄 %s" % [id, letters, low, row])
	app.save.data["forms"]["cheshire_dealer"] = 1
	leaving.tiles["lisha"].grab_focus()
	leaving.tiles["cheshire"].grab_focus()
	for button in leaving.buttons.duplicate():
		if button.has_meta("form") and button.get_meta("form") == "cheshire_dealer":
			button.pressed.emit()
	_check(MetaRules.form_of(app.save, "cheshire") == "cheshire_dealer", "출발 장치에서 형태를 갈아 낌")
	leaving._party()
	await process_frame
	_check(app.screens.current is PartyScreen and app.save.data["hero"] == "cheshire", "출발 장치에서 파티 모집소로")
	app.screens.close()
	app.save.data["settings"]["open_all"] = false
	MetaRules.pick_hero(app.save, "lisha")

	# 마우스로 사기, 키보드로 사기
	app.open_station("recorder")
	await process_frame
	var buy: Array = app.screens.current.buttons.filter(func(b: Button) -> bool: return b.text == "1단계로 올리기: 기록 조각 10" and not b.disabled)
	await _click(buy[0])
	await process_frame
	await process_frame
	_check(app.save.data["recorder"].get("blind_spot", 0) == 1 and app.save.data["money"]["shard"] == 4990, "마우스로 올리기: %s" % app.save.data["recorder"])
	var focus := root.gui_get_focus_owner() as Button
	_check(focus != null and focus.text == "2단계로 올리기: 기록 조각 15", "산 뒤에도 같은 자리에 초점")
	_key(KEY_ENTER)
	await process_frame
	await process_frame
	_check(app.save.data["recorder"].get("blind_spot", 0) == 2, "Enter로 올리기")
	# 양쪽 길 가운데 하나를 눌러 고르기
	app.save.data["totals"]["shard"] = 99999
	app.screens.current.changed()
	await process_frame
	await process_frame
	var side_b: Array = app.screens.current.buttons.filter(func(b: Button) -> bool: return "usable" in b and b.get("usable") and not b.get("on"))
	var wanted: String = side_b[0].get("id") if not side_b.is_empty() else ""
	if wanted != "":
		_check(not Loadout.is_on(app.save, wanted), "처음에는 꺼진 쪽")
		await _click(side_b[0])
		await process_frame
		await process_frame
	_check(wanted != "" and Loadout.is_on(app.save, wanted), "카드를 누르면 그쪽 길이 켜짐: %s" % str(app.save.data["recorder_side"]))
	var disk := Save.new(app.save_path)
	disk.read()
	_check(disk.data["recorder"].get("blind_spot", 0) == 2, "탐사선에서 산 것은 바로 저장")
	app.screens.close()
	app.open_station("talk", {"who": "boden"})
	await process_frame
	_key(KEY_ENTER)
	await process_frame
	_check(app.save.data["keepsakes"].size() == 1 and app.save.data["money"]["beans"] == 4999, "Enter로 선물")
	app.screens.close()

	# 의뢰서: 조건을 채우면 단추가 열리고, 이야기를 마치면 합류
	app.open_station("talk", {"who": "sirius"})
	await process_frame
	var ask := func() -> Button: return app.screens.current.buttons.filter(func(b: Button) -> bool: return b.text == "모험단 의뢰서 넣기")[0]
	_check(ask.call().disabled, "조건 전에는 의뢰서 단추가 잠김")
	app.screens.close()
	Companions.count(app.save, "sirius", 5000)
	app.open_station("talk", {"who": "sirius"})
	await process_frame
	_check(not ask.call().disabled, "조건을 채우면 의뢰서를 넣을 수 있음")
	ask.call().pressed.emit()
	for i in 3:
		await process_frame
		await process_frame
		(app.screens.current as ChoiceScreen)._pick(0)
	await process_frame
	_check(Companions.joined(app.save, "sirius") and not app.screens.current is ChoiceScreen, "이야기를 마치면 합류")
	disk.read()
	_check(disk.data["crew"].get("sirius", false), "합류는 바로 저장")
	app.screens.close()
	# 호감도 4: 예약과 미리 맺는 계약
	app.save.data["deeds"] = {"sirius": 8, "bryn": 8}
	app.save.gain("part", 10)
	for item: Array in [["sirius", "다음 탐사에 쓸 물건", "reserve"], ["bryn", "다음 탐사의 계약", "early_pact"]]:
		app.open_station("talk", {"who": item[0]})
		await process_frame
		app.screens.current.buttons.filter(func(b: Button) -> bool: return b.text.begins_with(item[1]))[0].pressed.emit()
		await process_frame
		await process_frame
		(app.screens.current as ChoiceScreen)._pick(0)
		await process_frame
		_check(app.save.data[item[2]] != "" and app.screens.current != null and not app.screens.current is ChoiceScreen, "예약하고 돌아옴: " + item[0])
		app.screens.close()
	app.save.data["reserve"] = ""
	app.save.data["early_pact"] = ""
	app.save.data["deeds"] = {}

	# 휴식 구역에서 물건 교체: 바로 적용되고 판 중에는 저장하지 않음
	app.start_run(3)
	var item: String = app.save.data["keepsakes"].keys()[0]
	app.run.enter(app.run._spec("rest", 14))
	app.open_station("keepsakes")
	await process_frame
	var take: Array = app.screens.current.buttons.filter(func(b: Button) -> bool: return b.text == "지니기")
	take[0].pressed.emit()
	await process_frame
	_check(not app.run.state.mods.find("keepsake", item).is_empty(), "휴식 구역에서 교체")
	disk.read()
	_check(disk.data["keepsake"] == "", "판 중에는 저장하지 않음")
	app.screens.close()

	app.show_title()
	# 브린의 계약: 얼굴 그림과 카드 넷이 화면 안에 들어간다
	var pacts := Pacts.roll(RandomNumberGenerator.new(), 3)
	app.screens.ask({"title": "브린", "who": "bryn", "mood": "offer", "body": "계약", "cancel": "생각한다", "options": pacts.map(Pacts.card) + [{"title": "거절한다", "note": "대가 없음", "text": "선물"}]})
	await process_frame
	await process_frame
	var panel: Control = app.screens.current._panel
	_check(pacts.size() == 3 and panel.get_global_rect().end.x <= app.screens.current.size.x and panel.get_global_rect().position.y >= 0.0, "계약 카드 넷이 화면 안: %s" % panel.get_global_rect())
	app.screens.close()
	# 설정의 음량 3종
	app.save.data["settings"]["music"] = 0.5
	app.save.data["settings"]["sfx"] = 0.25
	app.apply_settings()
	_near(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Music")), linear_to_db(0.5), "음악 음량")
	_near(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("SFX")), linear_to_db(0.25), "효과음 음량")
	# 2.5D 화면: F2, F3으로 바꾸고, 화면 없는 시험에서는 규칙이 보는 카메라가 그대로다
	for pair: Array in [[KEY_F2, "dots"], [KEY_F3, "low_camera"]]:
		var press := InputEventKey.new()
		press.physical_keycode = pair[0]
		press.pressed = true
		app._unhandled_input(press)
		_check(not app.save.data["settings"][pair[1]], "끄기: " + pair[1])
		app._unhandled_input(press)
		_check(app.save.data["settings"][pair[1]], "다시 켜기: " + pair[1])
	_check(Look.on and Look.pitch == 45.0 and not Look.can_draw(), "2.5D 설정 적용")
	app.start_training()
	_check(app.game.stage == null and app.game.camera_rig.pitch == Balance.CAMERA_PITCH, "화면 없는 시험은 예전 그대로")
	_check(app.game.sfx.get_child(0).bus == &"SFX" and app.game.mods.of_source("relic").is_empty(), "효과음은 SFX 버스, 처음에는 담은 유물 없음")
	app.game.sfx.stop_all()
	app.queue_free()
	Feedback.shake_scale = 1.0
	Actor.flash_enabled = true
	await process_frame


# --- 항구와 탐사선, 출항 ---

func _m_home() -> void:
	var app: App = (load("res://scenes/app.tscn") as PackedScene).instantiate()
	app.save_path = folder + "home.json"
	root.add_child(app)
	await process_frame
	app.save.wipe()
	# 모든 자리와 사람에게 걸어서 닿는다
	for home: Home in [Harbor.new(app), Ship.new(app)]:
		var floor := RoomFloor.make(home.shape())
		_check(floor.contains(floor.start, 0.5), home.title() + ": 시작 자리가 바닥 위")
		var spots: Array = home.stations().map(func(spot: Dictionary) -> Array: return [spot["name"], spot["at"], spot.get("reach", 2.2)])
		for person: Dictionary in Home.PEOPLE:
			if person.has(home.side()):
				spots.append([person["name"], person[home.side()], 2.2])
		for spot: Array in spots:
			var near := false
			for i in 16:
				var at: Vector3 = spot[1] + Vector3(cos(i * TAU / 16.0), 0, sin(i * TAU / 16.0)) * (float(spot[2]) - 0.3)
				near = near or floor.contains(at, 0.5)
			_check(near, "%s: %s 앞에 설 수 있음" % [home.title(), spot[0]])
		# 사람은 가구, 의자, 벽과 겹치지 않는다
		for person: Dictionary in Home.PEOPLE:
			if person.has(home.side()):
				_check(floor.contains(person[home.side()], 0.5), "%s: %s의 자리가 가구와 겹치지 않음" % [home.title(), person["name"]])
		for a in spots.size():
			for b in a:
				_check(Shapes.flat_distance(spots[a][1], spots[b][1]) > 1.5, "%s: %s과 %s이 겹치지 않음" % [home.title(), spots[a][0], spots[b][0]])
	# 장비 벽: 모험가가 서른 명이 되어도 칸이 벽 안에 있고 서로 겹치지 않는다
	for count in range(1, 31):
		var ends: Array = [ShipSet.slot(0, count, ShipSet.FORM_WALL.x, ShipSet.FORM_WALL.y), ShipSet.slot(count - 1, count, ShipSet.FORM_WALL.x, ShipSet.FORM_WALL.y)]
		_check(is_equal_approx(ends[0][0] - ends[0][1] * 0.5, -14.0) and is_equal_approx(ends[1][0] + ends[1][1] * 0.5, -5.6), "모험가 %d명의 장비 칸이 벽 안에 있음: %s" % [count, ends])
	for i in Works.ALL.size() - Works.AWAY.size():
		var at := Ship.work_spot(i)
		_check(Ship.BLOCKS.any(func(b: Array) -> bool: return absf(at.x - b[0]) <= b[2] * 0.5 and absf(at.z - b[1]) <= b[3] * 0.5), "공사 %d번의 자리가 벽 쪽 단 위" % i)
	_check(Works.ALL.size() == 23 and Works.ALL.keys().slice(-2) == Works.AWAY, "공사 스물세 가지. 카페와 정비대는 다른 방에 서서 기관실의 자리 스물한 곳을 쓰지 않음")

	# 가벼운 화면
	_check(not app.save.data["settings"]["light"] and root.scaling_3d_scale == 1.0, "가벼운 화면은 꺼진 채로 시작")
	app.save.data["settings"]["light"] = true
	app.apply_settings()
	_check(Look.light and is_equal_approx(root.scaling_3d_scale, Look.LIGHT_SCALE), "가벼운 화면을 켬")
	app.save.data["settings"]["light"] = false
	app.apply_settings()
	_check(not Look.light and root.scaling_3d_scale == 1.0, "가벼운 화면을 끔")

	# 새로 시작하면 항구, 다녀오면 탐사선
	app.come_home()
	await process_frame
	app.screens.close()
	_check(app.game.host is Harbor, "처음에는 항구")
	_check(Texts.pick_for(app.save, "robin") == Texts.HELLO["robin"][1], "떠나기 전에는 첫 만남의 말")
	app.save.data["voyage"]["seen"] = 10
	app.save.data["stats"]["runs"] = 1
	app.come_home()
	await process_frame
	_check(app.game.host is Ship and Texts.pick_for(app.save, "robin") != Texts.HELLO["robin"][1], "다녀온 뒤에는 탐사선, 말도 바뀜")

	# 합류하면 항구에서 탐사선으로
	app.go_harbor()
	var there := func() -> Array: return app.game.props.map(func(p: Prop) -> String: return p.data.get("who", "")).filter(func(who: String) -> bool: return who != "")
	_check("louis" in there.call() and not "lisha" in there.call(), "합류 전의 루이는 항구에")
	app.save.data["crew"]["louis"] = true
	for i in 45:
		await physics_frame
	_check(not "louis" in there.call() and (app.game.host as Home)._note.contains("루이"), "합류하면 항구를 떠나고 알려 줌")
	app.open_station("board", {})
	await process_frame
	_check(app.game.host is Ship and there.call() == ["louis"], "합류한 사람은 탐사선에")
	MetaRules.pick_hero(app.save, "louis")
	app.go_ship()
	_check(there.call() == ["lisha"], "다른 사람을 조작하면 그 사람은 빠지고 리샤가 배에")
	app.go_harbor()
	_check(not "louis" in there.call() and not "lisha" in there.call(), "조작하는 사람은 항구에도 없음")
	MetaRules.pick_hero(app.save, "lisha")

	# 훈련장은 항구로 돌아온다
	app.open_station("training", {})
	await process_frame
	_check(app.game.host is Training, "항구의 훈련장")
	app.screens.close()
	app.game.quit_game()
	await process_frame
	_check(app.game != null and app.game.host is Harbor, "훈련장에서 나가면 항구로")

	# 출항: 장면이 끝나면 첫 지역, 아무 키나 누르면 바로
	for skip: bool in [false, true]:
		app.go_ship()
		Launch.forced = true
		app.depart()
		var scene: Launch = app.game.get_children().filter(func(n: Node) -> bool: return n is Launch)[0]
		_check(app.run == null and app.game.frozen, "배가 뜨는 동안에는 아직 떠나지 않음")
		var high: float = scene.craft.position.y
		for i in 10:
			await process_frame
		scene.clock = 3.4
		await process_frame
		_check(scene.craft.position.y > high + 5.0 and scene.craft.folded > 0.9, "배가 떠오르고 다리를 접음")
		if skip:
			_key(KEY_SPACE)
			await process_frame
		else:
			for i in 400:
				if app.run != null:
					break
				await process_frame
		_check(app.run != null and app.run.state.region == 0, "출항 뒤 첫 지역" + (" (건너뛰기)" if skip else ""))
		Launch.forced = false
		app.run.over = true
	app.go_ship()
	app.depart()
	_check(app.run != null, "화면이 없으면 곧바로 떠남")
	root.remove_child(app)
	app.queue_free()
	await process_frame


# --- 파티와 입력 주고받기 ---

func _m_party() -> void:
	var party := Party.new()
	_check(party.join(1, "나", "lisha") and not party.can_start(), "혼자서는 함께 떠날 수 없음")
	_check(party.join(2, "  아주 긴 이름을 가진 손님입니다 ", "lisha"), "두 번째 사람")
	_check(party.members[1]["hero"] != "lisha" and (party.members[1]["name"] as String).length() <= Party.NAME_LENGTH, "모험가는 겹치지 않고 이름은 짧게")
	_check(not party.join(2, "또", "boden"), "같은 사람은 한 번만")
	_check(party.join(3, "셋", "robin") and party.join(4, "넷", "bryn") and not party.join(5, "다섯", "louis"), "네 명까지")
	_check(not party.pick(3, "bryn") and party.pick(3, "sirius"), "남이 고른 모험가는 고를 수 없음")
	for id in [1, 2, 3, 4]:
		_check(not party.can_start(), "모두 준비해야 출발")
		party.set_ready(id, true)
	_check(party.can_start() and party.is_host(1), "네 명 모두 준비")
	party.pick(3, "robin")
	_check(not party.can_start(), "모험가를 바꾸면 준비가 풀림")
	var copy := Party.from_dict(party.to_dict())
	_check(copy != null and copy.to_dict() == party.to_dict(), "보내고 받아도 같음")
	var bad := party.to_dict()
	bad["members"][1]["hero"] = bad["members"][0]["hero"]
	_check(Party.from_dict(bad) == null and Party.from_dict({"members": [{"id": "1"}]}) == null and Party.from_dict(3) == null, "모양이 틀린 자료는 받지 않음")
	party.leave(1)
	_check(party.members.size() == 3 and party.is_host(2), "방장이 나가면 다음 사람이 방장")
	for size: int in [2, 3, 4]:
		_check(Party.SCALE[size]["hp"] > Party.SCALE[size - 1]["hp"], "사람이 늘면 적의 체력도")

	var from := PlayerInput.new()
	from.held = {&"move_up": true, &"guard": true}
	from.pressed = {&"dash": true}
	from.stick = Vector2(0.5, -1.0)
	from.cursor = Vector3(3.25, 0, -7.5)
	from.lift = Vector3(-0.3, 0, 1.04)
	var to := PlayerInput.new()
	_check(to.unpack(from.pack()) and to.held == from.held and to.pressed == from.pressed and to.cursor == from.cursor and to.lift.is_equal_approx(from.lift) and to.stick.distance_to(from.stick) < 0.01, "입력을 보내고 받아도 같음")
	_check(not to.unpack(PackedByteArray([1, 2, 3])), "길이가 다른 입력은 받지 않음")
	var wrong := from.pack()
	wrong.encode_s16(6, -32768)
	_check(to.unpack(wrong) and absf(to.cursor.x) < 330.0, "이상한 커서도 가까운 자리로 읽힘")


# --- 보스와의 대결 장면 ---

func _hold_key(code: Key, on: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = on
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _m_versus() -> void:
	for region: Dictionary in Regions.ALL:
		for kinds: Array in region["bosses"]:
			_check(Bosses.find(kinds[0]).get("title", "") != "" and DotActor.sheet_for(kinds[0], Bosses.find(kinds[0])) != "", "%s: 소개 글과 그림" % kinds[0])
	var app: App = (load("res://scenes/app.tscn") as PackedScene).instantiate()
	app.save_path = folder + "versus.json"
	root.add_child(app)
	await process_frame
	app.save.wipe()
	app.start_run(4)
	app.run.enter(app.run._spec("boss", 14))
	_check(not app.screens.current is BossIntro, "화면이 없으면 뜨지 않음")
	BossIntro.forced = true
	for again: bool in [false, true]:
		app.run.enter(app.run._spec("boss", 14))
		var intro := app.screens.current as BossIntro
		_check(intro != null and app.game.frozen and intro.total == (BossIntro.SHORT if again else BossIntro.LONG), "다시 만나면 짧게" if again else "처음 만난 보스는 길게, 싸움은 멈춤")
		for i in 40:
			await process_frame
		_check(app.game.sfx.played.get("versus", 0) >= 1, "VS가 박히는 소리")
		if again:
			# 걷던 키로는 넘어가지 않고, 엔터를 꾹 눌러야 넘어간다
			for code: Key in [KEY_W, KEY_SPACE, KEY_ENTER]:
				_hold_key(code, true)
				for i in 10:
					await process_frame
				_hold_key(code, false)
			_check(intro.clock < intro.total - BossIntro.OUT and intro.hold.held < HoldSkip.HOLD, "걷는 키나 짧게 누른 엔터로는 건너뛰지 않음")
			_hold_key(KEY_ENTER, true)
			intro.total = 99.0
			for i in 120:
				if app.screens.current == null:
					break
				await process_frame
			_hold_key(KEY_ENTER, false)
		else:
			for i in 300:
				if app.screens.current == null:
					break
				await process_frame
		_check(app.screens.current == null and not app.game.frozen and app.game.phase in [Game.Phase.STARTING, Game.Phase.FIGHT], "장면이 끝나면 싸움 시작" + (" (건너뛰기)" if again else ""))
	# 함께할 때는 모두의 표가 모여야 한다
	var ballot := HoldSkip.new(3, 1)
	var done := [0]
	ballot.agreed.connect(func() -> void: done[0] += 1)
	for who: int in [1, 1, 2]:
		ballot.vote(who)
	_check(done[0] == 0 and ballot.votes.size() == 2, "두 사람이 눌러도 셋이 모두 누르기 전에는 기다림")
	ballot.vote(3)
	ballot.vote(3)
	_check(done[0] == 1, "모두 누르면 한 번만 건너뜀")
	ballot.free()
	# 설정으로 끄면 뜨지 않는다
	app.save.data["settings"]["skip_vs"] = true
	app.run.enter(app.run._spec("boss", 14))
	_check(app.screens.current == null, "설정에서 끄면 대결 장면 없음")
	app.save.data["settings"]["skip_vs"] = false
	BossIntro.forced = false
	app.run.over = true
	root.remove_child(app)
	app.queue_free()
	await process_frame


# --- 훈련장 ---

func _drill_open(who: String) -> App:
	var to: App = (load("res://scenes/app.tscn") as PackedScene).instantiate()
	to.save_path = folder + "drill_%s.json" % who
	root.add_child(to)
	await process_frame
	to.drill = Drill.new()
	to.drill.hero = who
	to.drill.greeted = true
	to.start_training()
	await process_frame
	to.game.set_physics_process(false)
	return to


func _run_ticks(of: Game, count: int) -> void:
	for i in count:
		of._physics_process(1.0 / 60.0)


func _m_training() -> void:
	# 모험가마다 열리고, 허수아비 셋이 맞고 버틴다
	for who: String in Heroes.ALL:
		var one := await _drill_open(who)
		var yard := one.game.host as Training
		_check(one.game.hero.id == who and one.game.enemies.size() == 3 and one.game.mods.of_source("form").size() == 1, who + ": 훈련장에 섬")
		var foe := one.game.enemies[1]
		one.game.hero.position = foe.position + Vector3(0, 0, 2.0)
		one.game.input.cursor_override = foe.position
		one.game.input.pressed[&"attack"] = true
		one.game.input.held[&"attack"] = true
		_run_ticks(one.game, 180)
		_check(yard.total > 5.0 and yard.best > 0.0 and yard.pace() > 0.0 and foe.position.distance_to(Training.SPOTS[1]) < 0.01, "%s: 3초 동안 %.0f, 가장 큰 한 방 %.0f" % [who, yard.total, yard.best])
		_check(is_equal_approx(one.game.mods.scale["damage"] if one.game.mods.scale.has("damage") else 1.0, Heroes.scaled(who, RunRules.scale).get("damage", 1.0)), who + ": 탐사와 같은 배율")
		_check(one.game.hero.hp == one.game.hero.max_hp(), who + ": 꺼 두면 공격하지 않음")
		one.queue_free()
		await process_frame

	var to := await _drill_open("lisha")
	var host := to.game.host as Training
	var drill := to.drill
	# 버티는 허수아비: 체력을 다 깎아도 쓰러지지 않고, 준 피해가 그대로 적힌다
	var foe := to.game.enemies[0] as Dummy
	to.game.combat.apply(foe, 1400.0, "slash", to.game.hero.position, to.game.hero, ["attack"])
	to.game.combat.apply(foe, 99999.0, "slash", to.game.hero.position, to.game.hero, ["attack"])
	_check(not foe.dead and foe.hp == 1.0 and is_equal_approx(host.total, Training.STURDY - 1.0), "버팀: %.0f" % host.total)
	_run_ticks(to.game, 2)
	_check(foe.hp == foe.max_hp and to.game.enemies.size() == 3, "곧바로 다시 참")
	# 쉬었다가 때리면 새로 잰다
	_run_ticks(to.game, 260)
	to.game.combat.apply(foe, 10.0, "slash", to.game.hero.position, to.game.hero, ["attack"])
	_check(host.total < 100.0, "쉬었다가 다시 때리면 새로 잼: %.0f" % host.total)
	# 쓰러지는 허수아비
	drill.falls = true
	host.equip()
	to.game.combat.apply(foe, 99999.0, "slash", to.game.hero.position, to.game.hero, ["attack"])
	_check(foe.dead, "쓰러짐")
	_run_ticks(to.game, 30)
	_check(to.game.enemies.size() == 2, "빈자리")
	_run_ticks(to.game, 90)
	_check(to.game.enemies.size() == 3 and to.game.enemies.all(func(e: Enemy) -> bool: return e.max_hp == Training.FRAIL), "잠시 뒤에 다시 일어섬")
	drill.falls = false
	host.equip()

	# 공격 켜고 끄기: 꺼져 있으면 아무 일도 없고, 켜면 하나씩 때린다. 막으면 막히고, 맞아도 쓰러지지 않는다
	var hero := to.game.hero
	for near: bool in [true, false]:
		drill.strikes = true
		drill.mend = false
		host.refresh()
		hero.position = Training.SPOTS[1] + Vector3(0, 0, 2.2 if near else 8.0)
		hero.hp = hero.max_hp()
		var most := 0
		for i in 420:
			_run_ticks(to.game, 1)
			most = maxi(most, to.game.enemies.filter(func(e: Enemy) -> bool: return e.is_attacking()).size())
		_check(hero.hp < hero.max_hp() and most == 1, "%s 한 번에 하나씩 때림: 남은 체력 %.0f" % ["가까이서" if near else "멀리서", hero.hp])
	hero.position = Training.SPOTS[1] + Vector3(0, 0, 2.2)
	hero.facing = Vector3(0, 0, -1)
	to.game.input.cursor_override = Training.SPOTS[1]
	hero.hp = hero.max_hp()
	var blocked: float = to.game.stats["blocked"]
	to.game.input.pressed[&"guard"] = true
	to.game.input.held[&"guard"] = true
	_run_ticks(to.game, 240)
	to.game.input.release_all()
	_check(float(to.game.stats["blocked"]) > blocked, "허수아비의 공격은 막을 수 있음: %.0f" % (float(to.game.stats["blocked"]) - blocked))
	hero.invuln = 0.0
	to.game.combat.apply(hero, 9999.0, "hurt", Vector3.ZERO)
	_check(not hero.dead and hero.hp == hero.max_hp() and host.falls == 1, "쓰러지지 않고 다시 시작")
	drill.mend = true
	hero.hp = 5.0
	_run_ticks(to.game, 200 if not drill.strikes else 1)
	var strike: Prop = to.game.props.filter(func(p: Prop) -> bool: return p.data.get("id", "") == "strike")[0]
	strike.use()
	_check(not drill.strikes, "장치 앞에서 F로 끔")
	_run_ticks(to.game, 420)
	hero.hp = 20.0
	_run_ticks(to.game, 2)
	_check(hero.hp == hero.max_hp() and to.game.enemies.all(func(e: Enemy) -> bool: return not e.is_attacking()), "끄면 공격이 멎고, 체력이 저절로 참")

	# 고르는 화면: 찾은 유물만, 원하는 만큼
	var ids: Array = Relics.ALL.keys().filter(func(id: String) -> bool: return Offers.fits("lisha", Relics.ALL[id]))
	to.open_drill()
	await process_frame
	var screen := to.screens.current as DrillScreen
	_check(to.game.frozen, "고르는 동안 멈춤")
	screen.turn("relic")
	screen._open_line("lisha")
	var first: String = screen.cells[0].id
	screen._press(first)
	_check(drill.relics.is_empty() and screen.cells[0].unseen, "도감에서 찾지 못한 유물은 담을 수 없음")
	for id: String in ids:
		to.save.data["album"]["relics"][id] = 1
	screen._open_line("lisha")
	screen._press(first)
	_check(drill.relics.has(first) and screen.cells[0].taken, "찾은 유물은 담김")
	screen._tune("level", 4)
	screen._tune("rarity", 3)
	_check(drill.relics[first] == {"rarity": 3, "level": 4}, "등급과 레벨을 정함")
	screen._press(first)
	_check(drill.relics.is_empty(), "다시 누르면 빠짐")
	screen._tune("level", 1)
	screen._tune("rarity", 0)
	for line: String in _pages_of():
		screen._open_line(line)
		_check(screen.cells.size() >= 10, line + "의 유물 %d칸" % screen.cells.size())
		for cell in screen.cells:
			screen._press(cell.id) if not drill.relics.has(cell.id) else screen._point(cell.id)
	_check(drill.held().size() == ids.size(), "맞는 유물 %d개를 모두 담음(칸의 제한 없음)" % ids.size())
	screen._open_line("held")
	_check(screen.cells.size() == ids.size(), "담은 유물을 모아 봄")
	# 부품: 원하는 만큼, 함께 쓸 수 없는 것끼리는 바꿔 끼움
	screen.turn("part")
	for card in screen.cards.duplicate():
		if not card.id in drill.worn():
			card.pressed.emit()
	var worn := drill.worn()
	_check(worn.size() > 5 and worn.all(func(id: String) -> bool: return not Upgrades.ALL[id].get("excludes", []).any(func(o: String) -> bool: return o in worn)), "부품 %d개" % worn.size())
	# 형태: 열지 않은 것은 여기서만
	screen.turn("hero")
	screen.choose("lisha")
	var forms: Array = Heroes.ALL["lisha"]["forms"]
	screen._wear(forms[2])
	_check(drill.form(to.save) == forms[2] and MetaRules.form_of(to.save, "lisha") == forms[0], "열지 않은 형태는 훈련장에서만")
	to.save.data["forms"][forms[1]] = 2
	screen._wear(forms[1])
	_check(drill.form(to.save) == forms[1] and MetaRules.form_of(to.save, "lisha") == forms[1], "연 형태는 탐사에도")
	screen.close()
	await process_frame
	_check(to.game.mods.of_source("relic").size() == ids.size() and to.game.mods.of_source("upgrade").size() == worn.size() and to.game.mods.find("form", forms[1])["level"] == 2, "닫으면 모두 붙음")
	_check(to.game.mods.of_source("resonance").size() > 20 and to.game.mods.of_source("awaken").size() == Links.MOST_AWAKE, "공명과 각성이 켜짐")
	# 모든 유물을 지닌 채 싸워도 멈추지 않고, 지원 요청이 듣는다
	to.game.set_physics_process(false)
	hero = to.game.hero
	hero.position = Training.SPOTS[1] + Vector3(0, 0, 2.0)
	to.game.input.cursor_override = Training.SPOTS[1]
	drill.strikes = true
	host.refresh()
	_check(host.can_call() and host.state.call == 4.0, "지원 게이지는 가득 찬 채로 시작")
	to.game.input.pressed[&"support"] = true
	to.game.input.held[&"attack"] = true
	to.game.input.pressed[&"attack"] = true
	_run_ticks(to.game, 2)
	_check(host.state.call < 2.0, "지원 요청을 부름: %.2f" % host.state.call)
	for i in 900:
		to.game.input.held[&"attack"] = true
		if i % 90 == 0:
			for key: StringName in [&"skill_q", &"skill_e", &"dash"]:
				to.game.input.pressed[key] = true
		_run_ticks(to.game, 1)
	_check(host.total > 1000.0 and to.game.enemies.size() == 3 and not hero.dead, "모든 유물로 15초: %.0f" % host.total)
	# 다른 사람으로 바꾸면 새로 열리고, 맞지 않는 유물은 빠졌다가 돌아오면 다시 붙는다
	to.open_drill()
	await process_frame
	(to.screens.current as DrillScreen).turn("hero")
	(to.screens.current as DrillScreen).choose("bryn")
	to.screens.current.close()
	await process_frame
	_check(to.game.hero.id == "bryn" and to.save.data["hero"] == "lisha" and to.game.mods.of_source("upgrade").is_empty(), "모험가를 바꿈. 탐사에 나갈 사람은 그대로")
	_check(to.game.mods.of_source("relic").size() == ids.filter(func(id: String) -> bool: return Offers.fits("bryn", Relics.ALL[id])).size(), "맞는 유물만 붙음")
	# 단축키
	for action: String in ["relic_list", "stats"]:
		var press := InputEventAction.new()
		press.action = action
		press.pressed = true
		to._unhandled_input(press)
		await process_frame
		_check(to.screens.current is DrillScreen if action == "relic_list" else to.screens.current is StatScreen, action + ": 화면이 열림")
		to.screens.close()
	_check(to.save.data["album"]["relics"][first] == 1 and to.save.data["stats"]["runs"] == 0 and Album.met(to.save, "straw") == 0, "훈련장은 기록을 바꾸지 않음")
	to.queue_free()
	await process_frame


func _pages_of() -> Array:
	return Heroes.ALL.keys() + ["far"]


# --- 조력자 고정 ---

func _m_pinned() -> void:
	for who: String in Companions.AIDS:
		_check(Texts.PINNED.has(who) and Texts.PINNED_MOODS.get(who, "happy") in ["neutral", Portraits.OWN[who]] + Portraits.MOODS, "고정했을 때의 대답: " + who)
	_check(Companions.PIN_LEVEL == ceili(Companions.MAX_LEVEL * 0.75), "호감도의 75%")
	var app: App = (load("res://scenes/app.tscn") as PackedScene).instantiate()
	app.save_path = folder + "pin.json"
	root.add_child(app)
	await process_frame
	var save := app.save
	save.data["stats"]["runs"] = 1
	save.data["crew"] = {"louis": true, "bryn": true}
	for item: Array in [["louis", 8], ["bryn", 7], ["sirius", 10]]:
		save.data["bonds"][item[0]] = Companions.STEPS[item[1] - 1]
	app.go_ship()
	await process_frame
	var pick := func() -> Button:
		var found: Array = app.screens.current.buttons.filter(func(b: Button) -> bool: return b.text.contains("조력자"))
		return found[0] if not found.is_empty() else null
	app.open_station("talk", {"who": "bryn"})
	_check((pick.call() as Button).disabled and (pick.call() as Button).text.contains("호감도 8부터"), "호감도가 모자라면 고정할 수 없음")
	app.open_station("talk", {"who": "sirius"})
	_check(pick.call() == null and not Companions.pin(save, "sirius"), "합류하지 않은 사람은 고정할 수 없음")
	app.open_station("talk", {"who": "louis"})
	(pick.call() as Button).pressed.emit()
	await process_frame
	_check(Companions.pinned(save) == "louis" and (pick.call() as Button).text == "조력자 고정 풀기", "루이를 고정")
	var again := Save.new(app.save_path)
	again.read()
	_check(Companions.pinned(again) == "louis", "저장됨")
	for i in 20:
		var state := Loadout.new_run(save, 40 + i)
		_check(state.pinned == Companions.line_of("louis") and state.pinned in Offers.lines(state) and state.helpers.size() == 6, "탐사마다 루이가 나옴 %d" % i)
	save.data["bonds"]["bryn"] = Companions.STEPS[9]
	app.open_station("talk", {"who": "bryn"})
	_check((pick.call() as Button).text.contains("지금은 루이"), "바꾸기 전에 지금 고정한 사람을 알려 줌")
	(pick.call() as Button).pressed.emit()
	await process_frame
	_check(Companions.pinned(save) == "bryn", "한 명만: 브린으로 바뀜")
	app.open_station("depart")
	await process_frame
	_check(app.screens.current.find_children("*", "Label", true, false).any(func(l: Label) -> bool: return l.text == "고정한 조력자  브린"), "출발 장치에 보임")
	app.open_station("talk", {"who": "bryn"})
	(pick.call() as Button).pressed.emit()
	await process_frame
	_check(Companions.pinned(save) == "" and Loadout.new_run(save, 4).pinned == "", "다시 누르면 풀림")
	await _board(app)
	# 남의 자료: 모르는 이름은 받지 않는다. 자격이 없으면 보내지 않는다
	_check(Companions.sound_pin("zzz") == "" and Companions.sound_pin(3) == "" and Companions.sound_pin("robin") == "robin", "남이 보낸 값")
	save.data["pinned"] = "robin"
	_check(Online.outgoing(save)["pinned"] == "", "자격이 없는 값은 보내지 않음")
	app.queue_free()
	await process_frame


## 탐사단 현황판: 얼굴마다 호감도와 지원이 보이고, 여기서도 조력자를 고정한다
func _board(app: App) -> void:
	var save := app.save
	var before := JSON.stringify([save.data["money"], save.data["cafe"], save.data["reserve"], save.data["early_pact"], save.data["used"] if save.data.has("used") else 0])
	save.data["cafe"]["brew"] = "latte"
	app.open_station("bonuses")
	await process_frame
	await process_frame
	var board := app.screens.current as BonusBoard
	_check(board != null and board.tiles.size() == Companions.AIDS.size(), "현황판에 모두의 얼굴")
	_check(save.data["cafe"]["brew"] == "latte", "현황판을 보아도 마실 커피를 쓰지 않음")
	save.data["cafe"]["brew"] = ""
	_check(JSON.stringify([save.data["money"], save.data["cafe"], save.data["reserve"], save.data["early_pact"], save.data["used"] if save.data.has("used") else 0]) == before, "현황판은 저장을 바꾸지 않음")
	(board.tiles["sirius"] as Button).grab_focus()
	_check(board.chosen == "sirius" and board.pin_button.disabled, "합류하지 않은 사람은 고정할 수 없음")
	(board.tiles["louis"] as Button).grab_focus()
	_check(not board.pin_button.disabled, "호감도 8이면 고정할 수 있음")
	board.pin_button.pressed.emit()
	await process_frame
	var again := Save.new(app.save_path)
	again.read()
	_check(Companions.pinned(save) == "louis" and Companions.pinned(again) == "louis" and board.pin_button.text == "조력자 고정 풀기", "현황판에서 고정하고 저장됨")
	(board.tiles["bryn"] as Button).grab_focus()
	board.pin_button.pressed.emit()
	_check(Companions.pinned(save) == "bryn", "다른 사람으로 바꿈")
	board.pin_button.pressed.emit()
	_check(Companions.pinned(save) == "", "다시 누르면 풀림")
	# 아래의 수치는 실제로 떠난 탐사의 것과 같다
	var state := Loadout.new_run(save, 1)
	MetaRules.attach_ship_mods(save, state)
	var seen := board.preview()
	for title: String in StatScreen.NAMES:
		_check(StatScreen.written(title, seen.mods.sum_of(title)) == StatScreen.written(title, state.mods.sum_of(title)), "현황판의 수치: " + title)
	for who: String in Companions.AIDS:
		_check(Companions.AIDS[who]["short"].length() <= 8 and Companions.aid_mark(who, 10).length() <= 6, "얼굴 아래의 짧은 글: " + who)
	_check(Companions.aid_mark("lisha", 6) == "-6%" and Companions.aid_mark("florain", 7) == "+1.75", "지원의 크기: %s %s" % [Companions.aid_mark("lisha", 6), Companions.aid_mark("florain", 7)])
	app.screens.close()
	await process_frame


# --- 준 피해의 숫자 ---

## 겨눈 자리로 쏜 탄이 화면에서 마우스를 지나간다. 바닥의 자리로 겨누면 위로 빗나간다
func _aimed(of: Game) -> void:
	var rig := of.camera_rig
	var hero := of.hero
	for lean: float in [55.0, 45.0]:
		rig.set_pitch(lean)
		var from := hero.position + Vector3(0, Balance.AIM_HEIGHT, 0)
		var worst := 0.0
		var floor_worst := 0.0
		for spot: Vector2 in [Vector2(0.75, 0.5), Vector2(0.25, 0.5), Vector2(0.7, 0.3), Vector2(0.3, 0.65), Vector2(0.5, 0.2), Vector2(0.6, 0.7)]:
			var mouse := spot * of.get_viewport().get_visible_rect().size
			var feet := rig.floor_point(mouse)
			var chest := rig.floor_point(mouse, Balance.AIM_HEIGHT)
			for pair: Array in [[chest, true], [feet, false]]:
				var way := Shapes.flat_dir(from, pair[0], Vector3.BACK)
				var near := INF
				for k in 400:
					near = minf(near, rig.camera.unproject_position(from + way * 0.05 * k).distance_to(mouse))
				if pair[1]:
					worst = maxf(worst, near)
				else:
					floor_worst = maxf(floor_worst, near)
		_check(worst < 2.5 and floor_worst > 12.0, "%d도: 탄이 마우스를 지나감 %.1f점(바닥으로 겨누면 %.1f점 빗나감)" % [int(lean), worst, floor_worst])
	of.input.cursor = Vector3(4, 0, -0.7)
	of.input.lift = Vector3(0, 0, 0.7)
	hero.position = Vector3.ZERO
	hero._face_cursor()
	_check(hero.facing.is_equal_approx(Vector3(1, 0, 0)), "겨눈 자리를 봄: %s" % hero.facing)
	of.input.lift = Vector3.ZERO


## 지원 유물의 떠오르는 것과 흩어지는 것은 그 유물을 준 사람의 모습이다
func _own_shapes() -> void:
	var kinds := {}
	for line: String in ["edge", "cards", "soul"]:
		var one := RelicFx.floating(line)
		kinds[one.multimesh] = true
		one.free()
	_check(kinds.size() == 3, "백하, 체셔, 이스카제나의 지원은 저마다 다른 모습")
	for item: Array in [["cards", [3.0, 360.0]], ["ghosts", [3.0, 360.0]], ["cards", [1.4, 120.0]], ["ghosts", [1.4, 120.0]], ["card", [4.5]], ["ghost", [4.5]]]:
		var made := Voxel.make(item[0], item[1], Color.WHITE)
		_check(made.multimesh.instance_count > 20 and made.multimesh.instance_count < 1400, "%s%s 조각 %d개" % [item[0], item[1], made.multimesh.instance_count])
		made.free()
	for path: String in ["cheshire", "iskazena"]:
		_check(not "\"blades\"" in FileAccess.get_file_as_string("res://scripts/heroes/%s.gd" % path), path + ": 백하의 칼날을 쓰지 않음")


func _m_numbers() -> void:
	_own_shapes()
	DamagePops.forced = true
	var to := await _drill_open("lisha")
	var from := to.game
	var foe := from.enemies[0]
	var sum := func(kind: String) -> float:
		var out := 0.0
		for item in from.numbers.items:
			out += item["dealt"] if item["kind"] == kind else 0.0
		return out
	var strike := func(amount: float, tags: Array[String]) -> float:
		var before := foe.hp
		from.combat.apply(foe, amount, "slash", from.hero.position, from.hero, tags)
		return before - foe.hp
	var dealt: float = strike.call(40.0, ["attack"] as Array[String])
	_check(from.numbers.items.size() == 1 and is_equal_approx(sum.call("hit"), dealt) and dealt > 0.0, "때린 만큼 보임: %.1f" % dealt)
	dealt += strike.call(10.0, ["attack"] as Array[String])
	_check(from.numbers.items.size() == 1 and is_equal_approx(sum.call("hit"), dealt), "한꺼번에 맞은 것은 더해서 하나로")
	strike.call(10.0, ["effect"] as Array[String])
	strike.call(3.0, ["status", "effect"] as Array[String])
	_check(from.numbers.items.size() == 3, "직접 때린 것, 유물, 상태이상은 따로")
	_run_ticks(from, 12)
	strike.call(10.0, ["attack"] as Array[String])
	_check(from.numbers.items.size() == 4 and from.numbers.items[3]["lane"] != from.numbers.items[0]["lane"], "조금 뒤의 타격은 옆에 새로")
	from.numbers.mark(foe)
	_check(from.numbers.items[3]["crit"], "치명타 표시")
	_aimed(from)
	for i in 200:
		from.combat.apply(from.enemies[i % 3], 5.0, "slash", from.hero.position, from.hero, ["attack"])
		_run_ticks(from, 1)
	_check(from.numbers.items.size() <= DamagePops.MOST, "숫자가 끝없이 쌓이지 않음")
	_run_ticks(from, 90)
	_check(from.numbers.items.is_empty(), "잠시 뒤에 사라짐")
	# 설정에서 끄면 아무것도 뜨지 않는다. 피해는 그대로다
	strike.call(5.0, ["attack"] as Array[String])
	to.save.data["settings"]["numbers"] = false
	to.apply_settings()
	_check(from.numbers.items.is_empty(), "끄면 떠 있던 것도 사라짐")
	dealt = strike.call(10.0, ["attack"] as Array[String])
	_check(dealt > 0.0 and from.numbers.items.is_empty(), "꺼 두면 보이지 않음")
	to.open_settings(Callable())
	await process_frame
	_check(to.screens.current.find_children("*", "CheckButton", true, false).any(func(b: CheckButton) -> bool: return b.text.contains("준 피해") and not b.button_pressed), "설정 화면에 단추가 있음")
	to.save.data["settings"]["numbers"] = true
	to.apply_settings()
	DamagePops.forced = false
	to.queue_free()
	await process_frame
