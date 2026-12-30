extends "res://tests/run_relic_tests.gd"
## 공명, 각성, 고점 표시 시험. 기대값은 데이터에서 읽지 않고 여기에 적는다.
## 실행: … --headless --fixed-fps 60 --path game --script res://tests/run_link_tests.gd [-- data settle resonance awaken peak]


func _go() -> void:
	DirAccess.make_dir_recursive_absolute(folder)
	await process_frame
	var only: PackedStringArray = ",".join(OS.get_cmdline_user_args()).split(",", false)
	for test: Callable in [_t_data, _t_settle, _t_resonance, _t_awaken, _t_peak]:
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


## 켜진 것 하나만 붙인 빈 방
## 유물(helper)은 먼저 붙인다: 유물이 바뀌면 조건을 못 채운 공명은 꺼지기 때문이다
func _bare(source: String, id: String, helper: String = "") -> void:
	await _lab()
	if helper != "":
		game.mods.attach("relic", helper)
	section = id
	tested[source + id] = true
	game.mods.attach_data(source, id, Links.find(source, id))


func _t_data() -> void:
	var names := {}
	var share := {}
	for id: String in Links.RESONANCE:
		var data: Dictionary = Links.RESONANCE[id]
		_check(id in ["%s_%s" % [data["line"], data["line2"]]], "이름표와 두 계열이 같음: " + id)
		_check(data["needs"].size() == 2 and data["line"] != data["line2"], "두 사람: " + id)
		for i in 2:
			_check(data["needs"][i].size() >= 3, "한쪽에 셋 이상: " + id)
			for one: String in data["needs"][i]:
				_check(Relics.ALL.has(one) and Relics.ALL[one]["line"] == data[["line", "line2"][i]] and not Relics.ALL[one].has("line2"), "%s의 %s" % [id, one])
		for key: String in ["line", "line2"]:
			share[data[key]] = int(share.get(data[key], 0)) + 1
		names[data["name"]] = true
		_check(data.has("tie") and not Mods.describe(data, {"data": data}).contains("{"), "설명에 빈칸 없음: " + id)
	for line: String in Links.AWAKEN:
		names[Links.AWAKEN[line]["name"]] = true
		_check(not Mods.describe(Links.AWAKEN[line], {"data": Links.AWAKEN[line]}).contains("{"), "각성 설명에 빈칸 없음: " + line)
	for id: String in Relics.ALL:
		_check(not names.has(Relics.ALL[id]["name"]), "유물과 이름이 겹치지 않음: " + id)
	_check(names.size() == Links.RESONANCE.size() + Links.AWAKEN.size() and Links.AWAKEN.size() == 11, "이름이 저마다 다름")
	# 체셔와 이스카제나는 다른 열 사람 모두와 이어진다(사용자 지시). 다른 사람은 여섯 개에서 일곱 개
	print("  공명 %d, 사람마다 %s" % [Links.RESONANCE.size(), share])
	_check(share.size() == 11 and share.values().min() >= 6 and share["cards"] == 10 and share["soul"] == 10, "공명이 고르게 나뉨: %s" % share)
	# 누구로 떠나도 모든 공명과 각성을 켤 수 있다
	for hero: String in Heroes.ALL:
		for id: String in Links.RESONANCE:
			for group: Array in Links.RESONANCE[id]["needs"]:
				_check(group.any(func(one: String) -> bool: return Offers.fits(hero, Relics.ALL[one])), "%s에게 불가능한 공명 %s" % [hero, id])
		for line: String in Links.AWAKEN:
			var count := Relics.ALL.keys().filter(func(id: String) -> bool: return Relics.ALL[id]["line"] == line and Offers.fits(hero, Relics.ALL[id])).size()
			_check(count >= Links.need_of(line) + 4, "%s의 %s 유물 %d개" % [hero, line, count])


func _t_settle() -> void:
	await _lab()
	var mods := game.mods
	mods.attach("relic", "storm_attack")
	_check(mods.of_source("resonance").is_empty(), "한쪽만으로는 켜지지 않음")
	var card := Offers.card(run.state, {"id": "bond_attack", "rarity": 0, "level": 1, "replace": ""})
	_check(card["links"].size() == 1 and "튀는 불꽃" in card["links"][0][0] and not "로봇" in card["links"][0][0], "처음 보는 공명은 이름을 감추고 알림: %s" % [card["links"]])
	mods.attach("relic", "bond_attack")
	_check(not mods.find("resonance", "storm_bond").is_empty(), "두 유물이 모이면 켜짐")
	_check(mods.fresh == [["resonance", "storm_bond"]], "처음 켜진 것을 알릴 목록에 담음")
	_step()
	_check(mods.fresh.is_empty() and Album.lit(run.save, "resonance:storm_bond") == 1 and run.state.record["links"] == ["resonance:storm_bond"], "탐사 기록에 남음")
	card = Offers.card(run.state, {"id": "tide_attack", "rarity": 0, "level": 1, "replace": "bond_attack"})
	_check(card["links"].any(func(l: Array) -> bool: return "둘이서 모는 로봇" in l[0] and "꺼집니다" in l[0]), "바꾸면 꺼진다고 알림: %s" % [card["links"]])
	mods.detach("relic", "bond_attack")
	_check(mods.of_source("resonance").is_empty(), "하나를 잃으면 꺼짐")
	card = Offers.card(run.state, {"id": "bond_attack", "rarity": 0, "level": 1, "replace": ""})
	_check("둘이서 모는 로봇" in card["links"][0][0], "켜 본 공명은 이름을 알려 줌")
	mods.attach("relic", "bond_q")
	_check(mods.fresh.is_empty(), "다시 켜진 것은 크게 알리지 않음")
	for id: String in ["storm_q", "storm_dash", "storm_call"]:
		mods.attach("relic", id)
	card = Offers.card(run.state, {"id": "storm_magic", "rarity": 0, "level": 1, "replace": ""})
	_check(card["links"].any(func(l: Array) -> bool: return "5 / 6" in l[0]), "각성까지 남은 수: %s" % [card["links"]])
	mods.attach("relic", "storm_magic")
	_check(mods.of_source("awaken").is_empty(), "다섯으로는 각성하지 않음")
	mods.attach("relic", "duo_storm_tide")
	_check(not mods.find("awaken", "storm").is_empty() and mods.find("awaken", "tide").is_empty(), "융합 유물도 세어 일곱이면 각성")
	# 각성은 먼저 채운 두 사람까지
	var many: Array = []
	for line: String in ["storm", "tide", "bond"]:
		many.append_array(Relics.ALL.keys().filter(func(r: String) -> bool: return Relics.ALL[r]["line"] == line and not Relics.ALL[r].has("line2")).slice(0, Links.need_of(line)))
	_check(Links.awake(many) == ["storm", "tide"] and Links.count_of(many, "bond") == Links.need_of("bond"), "세 번째 사람은 각성하지 않음: %s" % [Links.awake(many)])
	many.reverse()
	_check(Links.awake(many) == ["bond", "tide"], "먼저 채운 순서대로")
	# 저장했다가 이어도 그대로이고, 다시 알리지 않는다
	var again := Mods.new()
	again.from_list(JSON.parse_string(JSON.stringify(mods.to_list())))
	_check(not again.find("awaken", "storm").is_empty() and not again.find("resonance", "storm_bond").is_empty() and again.fresh.is_empty(), "이어하기")
	_check(again.entries.size() == mods.entries.size(), "이어해도 두 번 붙지 않음: %d, %d" % [again.entries.size(), mods.entries.size()])
	mods.detach_source("relic")
	_check(mods.of_source("awaken").is_empty() and mods.of_source("resonance").is_empty(), "모두 잃으면 모두 꺼짐")


func _t_resonance() -> void:
	await _bare("resonance", "tide_bond", "storm_call")
	run.state.call = 1.0
	_guard()
	_between(run.state.call, 1.11, 1.2, "막으면 게이지 0.12칸")
	_near(game.mods.stat("damage_taken", 1.0), 0.85, "2초 동안 받는 피해 -15%")
	await _bare("resonance", "storm_bond", "tide_call")
	_call()
	_near(game.mods.stat("attack_speed", 1.0), 1.15, "지원 뒤 공격 속도")
	_near(game.mods.stat("damage", 1.0), 1.15, "지원 뒤 피해")
	await _bare("resonance", "bond_mirage")
	game.lisha.hp = 50.0
	var a := _foe(3)
	a.hp = 5.0
	_hit(a, 50.0)
	_near(game.lisha.hp, 50.0, "약화되지 않은 적은 회복 없음")
	a = _foe(3)
	a.hp = 5.0
	Status.add(game, a, "weak", 0.0)
	_hit(a, 50.0)
	_near(game.lisha.hp, 50.9, "약화된 적을 쓰러뜨리면 회복")
	await _bare("resonance", "bond_venom")
	game.event("room_start", {})
	_near(game.lisha.over, 9.0, "보호막")
	await _bare("resonance", "storm_edge")
	_sure_crit()
	a = _foe(3)
	_near(_hit(a, 10.0), 10.0 * 3.0 + 9.9, "치명타 3배와 번개")
	await _bare("resonance", "storm_tide", "tide_attack")
	a = _foe(2)
	_attack()
	_has(a, "wet", "밀쳐 낸 적")
	_between(float(a.statuses["wet"]["time"]), 4.0, 5.0, "젖은 시간")
	await _bare("resonance", "storm_frost")
	a = _foe(3)
	game.combat.apply(a, 5.0, "effect", Vector3.ZERO, null, ["effect", "lightning"])
	_check(a.statuses.get("chill", {}).get("stacks", 0) == 1, "번개에 정령 하나")
	await _bare("resonance", "tide_frost")
	a = _foe(3)
	var b := _foe(3, 2)
	Status.add(game, a, "chill", 0.0, 9)
	_near(_lost(a), 0.0, "아홉으로는 터지지 않음")
	Status.add(game, a, "chill", 0.0)
	_near(_lost(a), 40.5, "열이면 물결")
	_near(_lost(b), 40.5, "주변에도")
	await _bare("resonance", "tide_venom")
	var purse := run.state.credits
	game.lisha.hp = 50.0
	game.event("room_end", {})
	_check(run.state.credits == purse + 5 and is_equal_approx(game.lisha.hp, 52.0), "전투를 마치면 크레딧 5와 체력 2: %d, %.1f" % [run.state.credits - purse, game.lisha.hp])
	await _bare("resonance", "tide_debt")
	a = _foe(3)
	Status.add(game, a, "debt", 20.0)
	_secs(1.4)
	_near(_lost(a), 26.3, "채무 20과 덧붙은 피해 6.3")
	_check(a.position.z > 3.3, "밀려남: %.2f" % a.position.z)
	await _bare("resonance", "debt_frost")
	a = _foe(3)
	Status.add(game, a, "chill", 0.0, 2)
	_near(_hit(a, 10.0), 10.0, "둘까지는 그대로")
	Status.add(game, a, "chill", 0.0)
	_near(_hit(a, 10.0), 11.2, "셋부터 +12%")
	await _bare("resonance", "debt_mirage")
	a = _foe(3)
	b = _foe(3, 2)
	Status.add(game, a, "weak", 0.0)
	Status.add(game, a, "debt", 20.0)
	_secs(1.4)
	_near(_lost(b), 13.5, "약화된 적의 채무가 번짐")
	await _bare("resonance", "debt_edge")
	a = _foe(3)
	a.max_hp = 1.0e6
	var crits := 0
	for i in 800:
		a.hp = 1.0e6
		a.statuses.clear()
		Status.add(game, a, "debt", 1.0)
		crits += int(_hit(a, 10.0) > 20.0)
	_between(crits / 800.0, 0.05, 0.11, "채무가 있는 적에게 치명타")
	await _bare("resonance", "mirage_edge")
	_sure_crit()
	a = _foe(3)
	b = _foe(3, 2)
	_hit(a, 10.0)
	_near(_lost(b), 0.0, "약화되지 않은 적은 그대로")
	Status.add(game, a, "weak", 0.0)
	_hit(a, 10.0)
	_near(_lost(b), 16.2, "꽃잎이 터짐")
	_has(b, "weak", "주변의 적")
	await _bare("resonance", "edge_frost")
	a = _foe(6)
	_dash()
	_check(is_equal_approx(_lost(a), 16.2) or is_equal_approx(_lost(a), 48.6), "대쉬 뒤 검 한 자루: %.2f" % _lost(a))
	await _bare("resonance", "venom_frost")
	a = _foe(3)
	Status.add(game, a, "hangover", 1.0, 5)
	_check(a.statuses.get("chill", {}).get("stacks", 0) == 3, "매운맛 다섯이면 정령 셋")
	await _bare("resonance", "mirage_venom")
	a = _foe(3)
	Status.add(game, a, "weak", 0.0)
	_near(float(a.statuses.get("hangover", {"power": 0.0})["power"]), 2.25, "약화시키면 매운맛")
	await _bare("resonance", "swift_edge")
	_guard()
	_near(game.mods.stat("crit", 0.0), 0.12, "막아 낸 뒤 치명타 확률")
	await _bare("resonance", "swift_debt")
	purse = run.state.credits
	for i in 200:
		game.event("kill", {"target": _foe(5), "pos": Vector3.ZERO})
	# 200번 가운데 30번쯤, 한 번에 2 크레딧. 적이 주는 크레딧은 따로 떨어진다
	_near(game.mods.stat("move_speed", 1.0), 1.15, "3초 동안 빨라짐")
	_check(run.state.credits > purse, "크레딧을 얻음")
	await _bare("resonance", "swift_storm", "tide_call")
	_call()
	_between(run.state.call, 0.34, 0.6, "쓴 게이지가 0.35칸 되돌아옴")
	await _bare("resonance", "swift_bond")
	_near(game.mods.stat("move_speed", 1.0, {"game": game}), 1.0, "멀쩡하면 그대로")
	game.lisha.hp = 30.0
	_near(game.mods.stat("move_speed", 1.0, {"game": game}), 1.12, "절반 아래면 빨라짐")
	_near(game.mods.stat("damage_taken", 1.0, {"game": game}), 0.88, "덜 다침")
	await _bare("resonance", "cards_soul")
	a = _foe(3)
	b = _foe(3, 3)
	a.hp = 1.0
	_hit(a, 10.0)
	_secs(0.3)
	_near(_lost(b), 2 * 15.3, "쓰러뜨리면 카드 둘")
	await _bare("resonance", "cards_edge")
	game.event("throw", {"pos": Vector3.ZERO, "dir": AHEAD})
	_near(game.mods.stat("crit", 0.0), 0.12, "Q를 쓴 뒤 치명타 확률")
	await _bare("resonance", "cards_venom")
	a = _foe(3)
	game.event("throw", {"pos": Vector3.ZERO, "dir": AHEAD})
	_near(float(a.statuses.get("hangover", {"power": 0.0})["power"]), 2.7, "Q를 쓰면 매운맛")
	await _bare("resonance", "cards_swift")
	game.lisha.q_cooldown = 5.0
	game.lisha.e_cooldown = 9.0
	game.event("evade", {"pos": Vector3.ZERO})
	_near(game.lisha.q_cooldown, 4.0, "피하면 Q")
	_near(game.lisha.e_cooldown, 8.0, "피하면 E")
	await _bare("resonance", "bond_soul")
	game.event("guard", {"pos": Vector3.ZERO})
	_near(game.lisha.over, 0.0, "멀쩡하면 없음")
	game.lisha.hp = 40.0
	game.event("guard", {"pos": Vector3.ZERO})
	_near(game.lisha.over, 6.0, "절반 아래면 보호막")
	await _bare("resonance", "mirage_soul")
	a = _foe(3)
	b = _foe(3, 2)
	Status.add(game, a, "weak", 0.0)
	a.hp = 1.0
	_hit(a, 10.0)
	_near(_lost(b), 20.7, "약화된 적이 쓰러지면")
	await _bare("resonance", "frost_soul")
	a = _foe(3)
	_hit(a, 1.0)
	_check(not a.statuses.has("chill"), "멀쩡하면 꼬이지 않음")
	game.lisha.hp = 40.0
	_hit(a, 1.0)
	_check(int(a.statuses.get("chill", {}).get("stacks", 0)) == 2, "절반 아래면 정령 둘")
	await _bare("resonance", "storm_cards")
	game.event("throw", {"pos": Vector3.ZERO, "dir": AHEAD})
	_near(game.mods.stat("attack_speed", 1.0), 1.15, "Q를 쓴 뒤 공격 속도")
	await _bare("resonance", "tide_cards")
	a = _foe(5)
	a.position = game.lisha.position + Vector3(1.5, 0, 0)
	game.event("dash_end", {"pos": game.lisha.position})
	_near(_lost(a), 10.8, "대쉬 뒤 물결")
	_secs(0.3)
	_check(Shapes.flat_distance(a.position, game.lisha.position) > 1.8, "밀려남: %.2f" % Shapes.flat_distance(a.position, game.lisha.position))
	await _bare("resonance", "bond_cards")
	game.event("throw", {"pos": Vector3.ZERO, "dir": AHEAD})
	_near(game.mods.stat("damage_taken", 1.0), 0.88, "Q를 쓴 뒤 덜 다침")
	await _bare("resonance", "mirage_cards")
	a = _foe(3)
	a.body.rotation.y = 0.0
	_near(_hit(a, 10.0), 10.0, "첫 타격")
	_has(a, "weak", "등 뒤에서 맞은 적")
	_near(_hit(a, 10.0), 10.8, "약화된 적")
	await _bare("resonance", "debt_cards")
	a = _foe(3)
	game.event("throw", {"pos": Vector3.ZERO, "dir": AHEAD})
	_near(float(a.statuses.get("debt", {"power": 0.0})["power"]), 16.2, "Q를 쓰면 채무")
	await _bare("resonance", "frost_cards", "cards_q")
	a = _foe(4)
	game.event("throw", {"pos": Vector3.ZERO, "dir": AHEAD})
	_secs(0.3)
	_check(int(a.statuses.get("chill", {}).get("stacks", 0)) == 4, "카드 네 장이면 정령 넷")
	await _bare("resonance", "storm_soul")
	a = _foe(3)
	b = _foe(3, 2)
	a.hp = 1.0
	_hit(a, 10.0)
	_near(_lost(b), 18.0, "쓰러진 자리에서 번개")
	await _bare("resonance", "tide_soul")
	game.lisha.hp = 80.0
	game.event("room_end", {"kind": "battle", "hurt": true})
	_near(game.lisha.hp, 80.0, "멀쩡하면 없음")
	game.lisha.hp = 40.0
	game.event("room_end", {"kind": "battle", "hurt": true})
	_near(game.lisha.hp, 45.0, "절반 아래로 이기면 회복")
	await _bare("resonance", "debt_soul")
	a = _foe(3)
	b = _foe(3, 2)
	a.hp = 1.0
	_hit(a, 10.0)
	_near(float(b.statuses.get("debt", {"power": 0.0})["power"]), 16.2, "주변의 적에게 채무")
	await _bare("resonance", "edge_soul")
	_near(game.mods.stat("crit_damage", 3.0, {"game": game}), 3.0, "멀쩡하면 그대로")
	game.lisha.hp = 40.0
	_near(game.mods.stat("crit_damage", 3.0, {"game": game}), 3.4, "절반 아래면 치명타 피해")
	await _bare("resonance", "venom_soul")
	a = _foe(3)
	_hurt(5.0, a)
	_check(not a.statuses.has("hangover"), "멀쩡하면 없음")
	game.lisha.hp = 40.0
	_hurt(5.0, a)
	_near(float(a.statuses.get("hangover", {"power": 0.0})["power"]), 2.7, "적힌 피해와 같음")
	_check(int(a.statuses.get("hangover", {}).get("stacks", 0)) == 2, "때린 적이 매운맛 둘")
	await _bare("resonance", "swift_soul")
	a = _foe(3)
	a.hp = 1.0
	_hit(a, 10.0)
	_near(game.mods.stat("attack_speed", 1.0), 1.12, "쓰러뜨린 뒤 공격 속도")
	_near(game.mods.stat("move_speed", 1.0), 1.15, "쓰러뜨린 뒤 이동 속도")
	for id: String in Links.RESONANCE:
		_check(tested.has("resonance" + id), "시험이 없는 공명: " + id)
	for who: String in ["cards", "soul"]:
		for other: String in Links.AWAKEN:
			if other == who:
				continue
			_check(Links.RESONANCE.has("%s_%s" % [who, other]) or Links.RESONANCE.has("%s_%s" % [other, who]), "공명이 있음: %s와 %s" % [who, other])
			_check(Relics.ALL.has("duo_%s_%s" % [who, other]) or Relics.ALL.has("duo_%s_%s" % [other, who]), "융합이 있음: %s와 %s" % [who, other])


func _t_awaken() -> void:
	await _bare("awaken", "storm")
	var a := _foe(3)
	var b := _foe(3, 2)
	game.combat.apply(a, 5.0, "effect", Vector3.ZERO, null, ["effect", "lightning"])
	_has(a, "jolt", "번개에 맞은 적")
	_near(_lost(a), 5.0, "번개 5")
	game.event("jolted", {"target": a, "status": "jolt", "pos": a.position})
	_near(_lost(b), 31.5, "감전이 옆으로 옮음")
	await _bare("awaken", "tide", "tide_attack")
	a = _foe(2)
	b = _foe(4.5)
	_attack()
	_near(_lost(b), 36.0, "밀려난 적이 뒤의 적을 침")
	_check(b.position.z > 4.6 or b.position.z < 4.4, "뒤의 적도 밀림: %.2f" % b.position.z)
	await _bare("awaken", "bond")
	_guard()
	# 막은 피해가 바뀐 보호막 11에 더해진다
	_near(game.lisha.over, 11.0 + 10.0, "막으면 보호막")
	_check(game.lisha.invuln > 0.3, "잠깐 무적: %.2f" % game.lisha.invuln)
	await _bare("awaken", "mirage")
	a = _foe(3)
	b = _foe(3, 2)
	b.stun = 0.0
	Status.add(game, a, "weak", 0.0)
	a.hp = 1.0
	_hit(a, 10.0)
	_check(b.charm > 1.0 and b.stun > 1.0, "주변의 적이 매혹됨: %.2f" % b.charm)
	await _bare("awaken", "debt")
	a = _foe(3)
	b = _foe(3, 2)
	Status.add(game, a, "debt", 100.0)
	_secs(1.2)
	_has(b, "debt", "터진 채무가 옮음")
	_near(float(b.statuses["debt"]["power"]), 55.0, "절반 남짓 55%")
	_secs(8.0)
	_check(a.statuses.is_empty() and b.statuses.is_empty(), "언젠가는 그침")
	await _bare("awaken", "cards")
	a = _foe(3)
	game.lisha.e_cooldown = 10.0
	game.event("throw", {"pos": Vector3.ZERO, "dir": AHEAD})
	_secs(0.5)
	_check(_lost(a) > 50.0 and game.lisha.e_cooldown < 8.6, "기술을 쓰면 카드 다섯 장과 남은 대기: %.0f, %.1f" % [_lost(a), game.lisha.e_cooldown])
	await _bare("awaken", "soul")
	a = _foe(3)
	b = _foe(3, 2)
	a.hp = 1.0
	_hit(a, 10.0)
	_secs(0.5)
	_check(_lost(b) > 30.0, "쓰러진 적의 영혼이 달려듦: %.0f" % _lost(b))
	await _bare("awaken", "edge")
	_sure_crit()
	a = _foe(3)
	var lost := _hit(a, 10.0)
	_check(is_equal_approx(lost, 66.0) or is_equal_approx(lost, 138.0), "치명타에 검이 뒤따름: %.2f" % lost)
	await _bare("awaken", "venom")
	game.lisha.hp = 50.0
	a = _foe(3)
	b = _foe(3, 2)
	Status.add(game, a, "hangover", 1.0, 5)
	_check(b.statuses.get("hangover", {}).get("stacks", 0) == 4, "매운맛이 주변으로 넷 번짐")
	_near(game.lisha.hp, 52.0, "회복")
	await _bare("awaken", "frost")
	a = _foe(3)
	a.stun = 0.0
	Status.add(game, a, "chill", 0.0, 5)
	_check(a.frozen <= 0.0, "다섯으로는 붙들리지 않음")
	Status.add(game, a, "chill", 0.0)
	_check(a.frozen > 1.0, "여섯이면 붙들림")
	_near(_lost(a), 72.0, "주변 피해")
	await _bare("awaken", "swift")
	_dash()
	_near(game.mods.stat("damage", 1.0), 1.25, "대쉬 뒤 피해")
	_near(game.mods.stat("attack_speed", 1.0), 1.25, "대쉬 뒤 공격 속도")
	for line: String in Links.AWAKEN:
		_check(tested.has("awaken" + line), "시험이 없는 각성: " + line)


func _t_peak() -> void:
	var record := {"time": 0.0}
	_check(Peak.note(record, 50.0, ["slot:attack"]).is_empty(), "작은 한 방은 불태우지 않음")
	_check(Peak.note(record, 100.0, ["slot:q", "relic:storm_q"]) == ["hit"], "큰 한 방")
	_check(Peak.of(record)["hit_by"] == ["slot:q", "relic:storm_q"], "함께 터진 것")
	_check(Peak.note(record, 105.0, ["slot:attack"]) == ["rush"] and is_equal_approx(Peak.of(record)["hit"], 105.0), "조금 넘은 것은 적기만 함")
	_near(Peak.of(record)["rush"], 255.0, "5초의 피해")
	record["time"] = 4.4
	Peak.note(record, 10.0, ["slot:attack"])
	_near(Peak.of(record)["rush"], 265.0, "5초 안이면 더함")
	_check(int(Peak.of(record)["run"]) == 1, "2초를 넘기면 이은 타격이 끊김")
	record["time"] = 30.0
	Peak.note(record, 10.0, ["slot:attack"])
	_near(Peak.of(record)["rush"], 265.0, "지난 기록이 남음")
	for i in 40:
		record["time"] += 0.5
		var fresh := Peak.note(record, 1.0, ["slot:attack"])
		_check(("chain" in fresh) == (i == 28), "이은 타격 서른에 한 번 알림: %d %s" % [i, fresh])
	_check(int(Peak.of(record)["chain"]) == 41, "이은 타격 %d" % Peak.of(record)["chain"])
	Peak.broken(record)
	record["time"] += 0.1
	Peak.note(record, 1.0, [])
	_check(int(Peak.of(record)["run"]) == 1, "다치면 끊김")
	var again: Dictionary = JSON.parse_string(JSON.stringify(record))
	again["time"] += 0.1
	Peak.note(again, 1.0, ["slot:attack"])
	_check(int(Peak.of(again)["run"]) == 2, "저장해도 이어짐")
	var save := Save.new(folder + "peak.json")
	_check(Peak.keep(save, "louis", record).is_empty() and is_equal_approx(save.data["peaks"]["louis"]["hit"], 105.0), "첫 탐사의 기록이 남음")
	record["peak"]["hit"] = 200.0
	_check(Peak.keep(save, "louis", record) == ["hit"], "넘은 것만 알림")
	# 실제 전투: 기록이 저절로 쌓이고, 화면에 불타는 숫자가 뜬다
	await _lab()
	run.state.record["rooms"] = 5
	_hit(_foe(3), 150.0)
	_check(run.pops.any(func(p: Dictionary) -> bool: return p.has("hot")), "불타는 숫자")
	_near(float(Peak.of(run.state.record)["hit"]), 150.0, "판의 기록")
