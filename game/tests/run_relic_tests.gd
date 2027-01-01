extends "res://tests/run_flow_tests.gd"
## 유물과 개조 시험. 하나씩 얻어 실제 전투에서 수치를 잰다. 기대값은 데이터에서 읽지 않고 여기에 적는다.
## 실행: … --headless --fixed-fps 60 --path game --script res://tests/run_relic_tests.gd [-- relics offers soak:1-50]

const AHEAD := Vector3(0, 0, 1)

var tested: Dictionary = {}
var soak_range := [1, 50]


func _go() -> void:
	DirAccess.make_dir_recursive_absolute(folder)
	await process_frame
	var only: Array[String] = []
	for item in ",".join(OS.get_cmdline_user_args()).split(",", false):
		if item.begins_with("soak:"):
			var parts := item.trim_prefix("soak:").split("-")
			soak_range = [int(parts[0]), int(parts[1])]
			item = "soak"
		only.append(item)
	for test: Callable in [_t_words, _t_relics, _t_offers, _t_soak]:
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

## 빈 방에서 유물(또는 개조)을 얻는다. 첫 이름이 시험 대상, 나머지는 선행
func _arm(id: String, others: Array = [], rarity: int = 0) -> void:
	await _lab()
	section = id
	tested[id] = true
	for item: String in [id] + others:
		var source := "upgrade" if Upgrades.ALL.has(item) else "relic"
		run.change_mods(func() -> void: game.mods.attach(source, item, {"rarity": rarity}))
	# 유물 하나의 값만 잰다. 모은 수로 켜지는 각성의 단계는 따로 시험한다
	for entry in game.mods.of_source("step"):
		game.mods.detach("step", entry["id"])


func _foe(z: float, x: float = 0.0, kind: String = "robot") -> Enemy:
	return _dummy(kind, Vector3(x, 0, z))


func _lost(enemy: Enemy) -> float:
	return 1000.0 - enemy.hp


func _attack() -> void:
	game.input.held[&"attack"] = true
	_step()
	game.input.release_all()
	_secs(0.35)


func _press_key(action: StringName, time: float) -> void:
	game.input.pressed[action] = true
	_secs(time)


func _throw() -> void:
	_press_key(&"skill_q", 0.35)


func _dash() -> void:
	_press_key(&"dash", 0.3)


func _guard(attacker: Enemy = null) -> void:
	game.input.held[&"guard"] = true
	_secs(0.1)
	game.lisha.invuln = 0.0
	game.combat.apply(game.lisha, 5.0, "hurt", Vector3(0, 0, 5), attacker)
	game.input.release_all()
	# 저스트 가드의 짧은 멈춤이 끝나고 막기가 풀릴 때까지
	_secs(0.25)


## 앞 4m에 머무는 방패로 돌진한다
func _leap() -> void:
	game.shield.throw_shield(AHEAD)
	game.shield.position = Vector3(0, 0.8, 4)
	game.shield.state = Shield.State.HOVER
	game.shield.age = 1.0
	_press_key(&"skill_q", 0.4)


func _call(charge: float = 1.0) -> void:
	run.state.call = charge
	_press_key(&"support", 1.0 / 60.0)


## 리샤가 맞고 잃은 체력
func _hurt(amount: float, attacker: Enemy = null, tags: Array[String] = []) -> float:
	var lisha := game.lisha
	lisha.invuln = 0.0
	var before := lisha.hp
	game.combat.apply(lisha, amount, "hurt", Vector3(0, 0, 5), attacker, tags)
	return before - lisha.hp


func _shot(from: Vector3, dir: Vector3 = AHEAD) -> Projectile:
	var shot := Projectile.new()
	game.add_child(shot)
	shot.setup(game, from, dir)
	game.projectiles.append(shot)
	return shot


func _zones() -> Array:
	return game.zones.filter(func(z: Zone) -> bool: return not z.done)


## 치명타를 무조건 내는 시험용 보정
func _sure_crit() -> void:
	game.mods.attach_data("test", "crit", {"stats": [{"stat": "crit", "flat": 1.0}]})


## times번 때려 [치명타 비율, 보통 피해, 치명타 피해]
func _crits(tags: Array[String], times: int = 600) -> Array:
	var enemy := _foe(3)
	var seen := {}
	for i in times:
		enemy.hp = 1000.0
		var lost := snappedf(_hit(enemy, 10.0, tags), 0.01)
		seen[lost] = seen.get(lost, 0) + 1
	var values := seen.keys()
	values.sort()
	return [float(seen[values[-1]]) / times, values[0], values[-1]]


func _between(value: float, low: float, high: float, what: String) -> void:
	_check(value >= low and value <= high, "%s: %.3f (기대 %.3f~%.3f)" % [what, value, low, high])


func _has(enemy: Enemy, id: String, what: String) -> void:
	_check(enemy.statuses.has(id), "%s: %s 상태" % [what, id])


func _t_relics() -> void:
	await _storm()
	await _tide()
	await _bond()
	await _mirage()
	await _debt()
	await _edge()
	await _venom()
	await _frost()
	await _cards()
	await _soul()
	await _ultimates()
	await _duos()
	await _swift()
	await _far()
	await _parts()
	section = "relics"
	# 다른 모험가의 개조는 run_hero_tests.gd가 보고, 함께할 때만 나오는 것은 run_party_tests.gd가 본다
	for id: String in Relics.ALL.keys() + Upgrades.ALL.keys().filter(func(up: String) -> bool: return Upgrades.ALL[up]["hero"] == "lisha" and not Upgrades.ALL[up].get("party", false)):
		_check(tested.has(id), "시험이 없는 항목: " + id)
	var lines := {}
	var count := {"slot": 0, "support": 0, "legend": 0, "duo": 0, "swift": 0, "curse": 0, "bless": 0}
	for id: String in Relics.ALL:
		var data: Dictionary = Relics.ALL[id]
		var key := "support"
		if data["line"] == "far":
			key = "curse" if data.get("pickable", true) else "bless"
		elif data["line"] == "swift" and not data.has("line2"):
			key = "swift"
		elif data.has("line2"):
			key = "duo"
			lines["%s+%s" % [data["line"], data["line2"]]] = true
		elif data["tier"] == 3:
			key = "legend"
		elif data.has("slot"):
			key = "slot"
		count[key] += 1
		_check(not Mods.describe(data, {"level": 1, "data": data}).contains("{"), "설명에 빈칸: " + id)
	_check(count == {"slot": 60, "support": 96, "legend": 10, "duo": 50, "swift": 27, "curse": 10, "bless": 12} and lines.size() == 50, "개수: %s, 이중 짝 %d" % [count, lines.size()])
	var own := Upgrades.ALL.keys().filter(func(id: String) -> bool: return Upgrades.ALL[id]["hero"] == "lisha")
	_check(own.size() == 14, "개조 14개")
	print("  유물 %d (%s), 개조 %d" % [Relics.ALL.size(), count, Upgrades.ALL.size()])


func _storm() -> void:
	await _arm("storm_attack")
	var a := _foe(2)
	var b := _foe(3, 2)
	var c := _foe(4, 4)
	_attack()
	_near(_lost(a), 11.0, "맞은 적")
	_near(_lost(b), 4.5, "번개 1")
	_near(_lost(c), 4.5, "번개 2")
	await _arm("storm_q")
	a = _foe(4)
	_throw()
	_near(_lost(a), 20.0 + 13.5, "낙뢰")
	await _arm("storm_magic")
	a = _foe(2.2)
	_guard()
	_near(_lost(a), 27.0, "막기 번개")
	# 등 뒤에서, 닿지 않을 만큼 멀리서 쏜 적에게도 뻗어 간다
	await _arm("storm_magic")
	a = _foe(-11)
	game.input.held[&"guard"] = true
	_secs(0.1)
	game.lisha.invuln = 0.0
	game.combat.apply(game.lisha, 5.0, "hurt", a.position, a, ["projectile"])
	_near(_lost(a), 27.0, "멀리서 쏜 적에게도 막기 반격")
	_check(game.lisha.said.any(func(w: Dictionary) -> bool: return w["text"] == "방전 방벽"), "나간 유물의 이름이 머리 위에 뜸")
	game.input.release_all()
	_secs(0.3)
	await _arm("storm_dash")
	a = _foe(5)
	_dash()
	_near(_lost(a), 4.5, "대쉬 번개")
	await _arm("storm_call")
	a = _foe(3)
	var distant := _foe(12)
	_call()
	_near(_lost(a), 60.0, "지원")
	_near(_lost(distant), 0.0, "한 칸은 주변만")
	await _arm("storm_call")
	distant = _foe(12)
	distant.max_hp = 5000.0
	distant.hp = 5000.0
	_call(4.0)
	_secs(2.0)
	_near(5000.0 - distant.hp, 300.0, "가득하면 구역 전체에 다섯 번")
	await _arm("storm_retort")
	a = _foe(3)
	_hurt(10.0)
	_near(_lost(a), 36.0, "반격")
	await _arm("storm_reflex")
	a = _foe(3)
	_press_key(&"dash", 1.0 / 60.0)
	_hurt(10.0)
	_near(_lost(a), 9.0, "회피 번개")
	await _arm("storm_cloud", ["storm_call"])
	_hit(_foe(3), 600.0)
	_near(run.state.call, 1.1, "게이지 +10%")
	await _arm("storm_swell", ["storm_call"])
	_call()
	_near(_hit(_foe(3), 10.0), 12.0, "지원 뒤 피해")
	await _arm("storm_bounce", ["storm_attack"])
	var chain: Array[Enemy] = []
	for i in 6:
		chain.append(_foe(2.0 if i == 0 else 4.0, i * 2.2))
	_attack()
	_check(chain.filter(func(e: Enemy) -> bool: return absf(_lost(e) - 4.5) < 0.01).size() == 4, "번개가 4번 튐")
	await _arm("storm_double", ["storm_call"])
	a = _foe(3)
	a.hp = 1.0e6
	for i in 200:
		game.mods.clock += 1.0
		_call()
	_between((1.0e6 - a.hp - 200 * 60.0) / 13.5, 30, 72, "200번 중 추가 낙뢰")
	await _arm("storm_voltage", ["storm_q"])
	_foe(4)
	b = _foe(4, 1.6)
	_throw()
	_near(_lost(b), 13.5, "넓어진 낙뢰")
	await _arm("storm_static", ["storm_call"])
	a = _foe(3)
	_call()
	_has(a, "jolt", "번개에 맞음")
	a.attack = Enemy.Attack.WINDUP
	_step()
	_near(_lost(a), 60.0 + 27.0, "감전")
	_check(not a.statuses.has("jolt"), "한 번 터지면 풀림")
	await _arm("storm_legend", ["storm_call"])
	a = _foe(3)
	_call()
	_near(_lost(a), 60.0 + 18.0, "추가 방전")


func _tide() -> void:
	await _arm("tide_attack")
	var a := _foe(2)
	_attack()
	_near(_lost(a), 14.3, "피해 +30%")
	_check(a.position.z > 3.0, "밀려남 %.2f" % a.position.z)
	await _arm("tide_q")
	a = _foe(4)
	_throw()
	_near(_lost(a), 34.0, "Q +70%")
	_secs(0.2)
	_check(a.position.z > 5.5, "밀려남 %s" % a.position)
	await _arm("tide_magic")
	a = _foe(2.2)
	_guard()
	_near(_lost(a), 27.0, "물결")
	_check(a.position.z > 3.5, "밀려남 %.2f" % a.position.z)
	await _arm("tide_dash")
	a = _foe(5)
	_dash()
	_near(_lost(a), 15.75, "물보라")
	_secs(0.2)
	_check(a.position.z > 6.0, "밀려남 %s" % a.position)
	await _arm("tide_call")
	a = _foe(3)
	_call()
	_near(_lost(a), 110.0, "파도")
	_check(game.lisha.invuln > 0.4, "부르는 순간 잠깐 무적")
	_secs(0.2)
	_check(a.position.z > 5.0, "밀려남")
	await _arm("tide_surge")
	game.event("room_start", {"kind": "fight"})
	a = _foe(3)
	_near(_hit(a, 10.0), 15.0, "첫 10초")
	_secs(10.1)
	_near(_hit(a, 10.0), 10.0, "10초 뒤")
	await _arm("tide_bounty")
	run.give({"type": "credits", "amount": 100}, Callable())
	_check(run.state.credits == 150, "크레딧 1.5배")
	await _arm("tide_boil", ["storm_call"])
	_hurt(10.0)
	_near(run.state.call, 0.3, "게이지 추가")
	await _arm("tide_shoals", ["tide_attack"])
	a = _foe(2)
	_attack()
	_has(a, "rupture", "밀침")
	_near(_lost(a), 14.3 + 4.5, "움직인 만큼 균열 피해")
	await _arm("tide_pound")
	var boss := game.spawn_enemy("raider_red", Vector3(0, 0, 4))
	boss.stun = 1.0e6
	_near(_hit(boss, 10.0), 12.0, "보스 +20%")
	_near(_hit(_foe(3, 5), 10.0), 10.0, "보스가 아니면 그대로")
	for item: Array in [["tide_typhoon", 14.3 + 18.0], ["tide_breaker", 14.3 + 6.0 + 45.0]]:
		await _arm(item[0], ["tide_attack"])
		game.lisha.position = Vector3(0, 0, 6.5)
		game.input.cursor_override = Vector3(0, 0, 12)
		a = _foe(8.5)
		_attack()
		_near(_lost(a), item[1], "벽 충돌")
	await _arm("tide_rip", ["tide_call"])
	a = _foe(1.5)
	_call()
	_check(_zones().size() == 1 and _zones()[0].spec["pull"], "소용돌이")
	_secs(0.9)
	_check(a.position.z < 3.8, "끌려옴 %.2f" % a.position.z)
	await _arm("tide_treasure")
	game.event("relic", {"id": "tide_treasure"})
	_check(run.state.credits == 80 and run.save.data["money"]["shard"] >= 10, "즉시 보상")
	await _arm("tide_legend", ["tide_attack"])
	a = _foe(2)
	_attack()
	_near(_lost(a), 14.3 + 13.5, "두 번째 물결")
	_check(a.position.z > 4.0, "더 밀림 %.2f" % a.position.z)


func _bond() -> void:
	await _arm("bond_attack")
	var a := _foe(2)
	_shot(Vector3(2, 0, 0))
	_attack()
	_near(_lost(a), 11.0 + 12.0, "처음에는 반사만")
	_check(game.projectiles.is_empty(), "탄이 사라짐")
	_near(game.lisha.over, 2.0, "때리면 보호막")
	_near(_hit(_foe(3), 10.0, ["attack"]), 14.2, "보호막이 있으면 +42%")
	await _arm("bond_q")
	a = _foe(4)
	_shot(Vector3(2, 0, 0))
	_throw()
	_near(_lost(a), 29.0 + 12.0, "Q +45%와 반사")
	game.lisha.over = 20.0
	_near(_hit(_foe(3), 10.0, ["q"]), 14.5, "Q 피해")
	await _arm("bond_q")
	a = _foe(3)
	game.lisha.over = 20.0
	_hit(a, 10.0, ["q"])
	_near(_lost(a), 14.5 + 10.0, "보호막의 절반만큼 더")
	_near(game.lisha.over, 20.0, "보호막은 그대로")
	await _arm("bond_e")
	a = _foe(3)
	game.lisha.over = 20.0
	game.event("e_end", {"pos": game.lisha.position, "radius": 3.0})
	_near(_lost(a), 67.5 + 32.0, "모은 보호막을 터뜨림")
	_near(game.lisha.over, 0.0, "보호막을 모두 씀")
	await _arm("bond_magic")
	a = _foe(2.2)
	_shot(Vector3(2, 0, 0))
	_guard()
	_near(_lost(a), 36.0 + 12.0, "방벽과 반사")
	_near(game.lisha.over, 11.0 + 4.0, "막으면 보호막")
	await _arm("bond_dash")
	a = _foe(5)
	_shot(Vector3(2, 0, 0))
	_dash()
	_near(_lost(a), 5.4 + 12.0, "대쉬 피해와 반사")
	var late := _shot(Vector3(0, 0, 1))
	_secs(0.1)
	_check(not is_instance_valid(late) or late.done, "시작한 자리에 방벽이 남음")
	_secs(2.0)
	_check(_zones().is_empty(), "2초 뒤에 사라짐")
	await _arm("bond_call")
	a = _foe(5)
	_shot(Vector3(5, 0, 0))
	_call()
	_between(game.lisha.invuln, 1.4, 1.5, "무적")
	_near(_lost(a), 12.0, "반사")
	_near(game.lisha.over, 15.0, "보호막")
	await _arm("bond_footing")
	a = _foe(6)
	_shot(Vector3(1.5, 0, 0))
	_secs(0.1)
	_check(game.projectiles.is_empty() and _lost(a) == 0.0, "탄이 붙음")
	_attack()
	_near(_lost(a), 12.0, "휘두르면 날아감")
	_secs(0.3)
	_attack()
	_near(_lost(a), 12.0, "붙은 것이 없으면 그대로")
	await _arm("bond_skin")
	game.event("room_start", {"kind": "fight"})
	_near(game.lisha.over, 5.0, "전투 시작 보호막")
	_secs(6.0)
	_near(game.lisha.over, 5.0, "저절로 줄지 않음")
	game.lisha.gain_over(100.0)
	_near(game.lisha.over, 65.0, "한도 +15")
	await _arm("bond_thorns")
	a = _foe(3)
	_hurt(20.0)
	_hit(a, 10.0, ["attack"])
	_near(_lost(a), 10.0, "아직 모자람")
	_hurt(10.0)
	_hit(a, 10.0, ["attack"])
	_near(_lost(a), 20.0 + 48.0, "모은 30의 1.6배")
	_hit(a, 10.0, ["attack"])
	_near(_lost(a), 30.0 + 48.0, "한 번에 다 씀")
	await _arm("bond_ring", ["bond_attack"])
	a = _foe(6)
	game.event("e_start", {"pos": game.lisha.position})
	_shot(Vector3(1.5, 0, 0))
	_secs(0.1)
	_near(_lost(a), 12.0, "따라다니는 방벽")
	_secs(3.0)
	_shot(Vector3(1.5, 0, 0))
	_secs(0.1)
	_near(_lost(a), 12.0, "3초 뒤에는 없음")
	await _arm("bond_bearing", ["storm_call"])
	run.enter(run._spec("story", 3))
	_near(run.state.call, 0.8, "전투 시작 게이지")
	await _arm("bond_deathless")
	a = _foe(3)
	run.state.revives = 1
	_hurt(500.0)
	_check(not game.lisha.dead and run.state.revives == 1, "긴급 소생을 쓰지 않고 버팀")
	_near(game.lisha.hp, 1.0, "체력 1")
	_hit(a, 100.0)
	_near(game.lisha.hp, 9.0, "준 피해의 8%")
	_hit(a, 800.0)
	_near(game.lisha.hp, 35.0, "35%까지만")
	_secs(3.5)
	_near(_hurt(10.0), 0.0, "4초 동안은 다치지 않음")
	_secs(0.7)
	_near(_hurt(10.0), 10.0, "끝나면 맞음")
	_hurt(500.0)
	_check(run.state.revives == 0, "150초 안에는 긴급 소생을 씀")
	await _arm("bond_laststand")
	a = _foe(3)
	_hurt(20.0)
	for i in 5:
		_hit(a, 1.0, ["attack"])
		_secs(0.25)
	_near(game.lisha.hp, 80.0 + 5.6, "네 번에 28%")
	_hurt(20.0)
	_secs(4.1)
	_hit(a, 1.0, ["attack"])
	_near(game.lisha.hp, 65.6, "4초가 지나면 못 되찾음")
	await _arm("bond_riposte", ["bond_attack"])
	a = _foe(5)
	var beside := _foe(5, 1.8)
	_shot(Vector3(2, 0, 0))
	_attack()
	_near(_lost(a), 20.4, "반사 +70%")
	_near(_lost(beside), 10.2, "옆에도 절반")
	await _arm("bond_flash", ["bond_attack"])
	a = _foe(5)
	_shot(Vector3(2, 0, 0))
	_attack()
	_has(a, "exposed", "반사")
	_near(_hit(a, 10.0, ["e"]), 15.0, "노출 등 뒤 +50%")
	await _arm("bond_legend")
	a = _foe(3)
	a.stun = 0.0
	_near(_hurt(10.0), 0.0, "막아 줌")
	_near(game.lisha.over, 12.0, "막으면 보호막")
	_check(a.stun > 1.0, "주변의 적이 멈춤")
	game.lisha.over = 0.0
	_near(_hurt(10.0), 10.0, "20초 안에는 한 번")
	for i in 5:
		game.event("deflect", {"target": a, "pos": a.position})
	_secs(15.1)
	_near(_hurt(10.0), 0.0, "튕겨 낸 만큼 빨리 참")


func _mirage() -> void:
	await _arm("mirage_attack")
	var a := _foe(2)
	_attack()
	_near(_lost(a), 16.5, "+50%")
	_has(a, "weak", "공격")
	_near(_hurt(10.0, a), 7.0, "약화된 적의 피해 -30%")
	await _arm("mirage_q")
	a = _foe(4)
	_throw()
	_near(_lost(a), 36.0, "Q +80%")
	_has(a, "weak", "Q")
	await _arm("mirage_magic")
	a = _foe(2.2)
	_guard()
	_near(_lost(a), 40.5, "마법")
	_has(a, "weak", "마법")
	await _arm("mirage_dash")
	a = _foe(5)
	_dash()
	_near(_lost(a), 9.0, "대쉬")
	_has(a, "weak", "대쉬")
	await _arm("mirage_call")
	a = _foe(3)
	a.stun = 0.0
	_call()
	_between(a.stun, 1.9, 2.0, "홀림")
	await _arm("mirage_despair")
	a = _foe(3)
	_hurt(10.0)
	_near(_lost(a), 22.5, "파문")
	_has(a, "weak", "파문")
	await _arm("mirage_lament")
	a = _foe(2)
	var b := _foe(3.5)
	_hit(a, 1.0e6)
	_near(_lost(b), 18.0, "터짐")
	_has(b, "weak", "터짐")
	await _arm("mirage_league")
	_step()
	_near(_hurt(10.0, _foe(3)), 9.0, "가까운 적 -10%")
	_near(_hurt(10.0, _foe(8)), 10.0, "먼 적은 그대로")
	await _arm("mirage_life")
	_near(game.lisha.max_hp(), 110.0, "최대 체력")
	game.lisha.hp = 50.0
	game.lisha.heal(10.0)
	_near(game.lisha.hp, 63.0, "회복 +30%")
	await _arm("mirage_empty", ["mirage_attack"])
	a = _foe(2)
	_attack()
	_between(a.statuses["weak"]["time"], 8.6, 9.0, "약화 9초")
	await _arm("mirage_surrender", ["mirage_attack"])
	a = _foe(2)
	_attack()
	_near(_hurt(10.0, a), 6.0, "-30% - 10%")
	await _arm("mirage_resolve")
	a = _foe(3)
	Status.add(game, a, "weak", 0.0)
	_near(_hit(a, 10.0), 11.0, "+10%")
	await _arm("mirage_kiss", ["mirage_magic"])
	a = _foe(4.8)
	_guard()
	_near(_lost(a), 60.75, "2배 범위, 다치지 않은 적 +50%")
	await _arm("mirage_legend")
	a = _foe(3)
	var charmed := 0
	for i in 400:
		a.stun = 0.0
		Status.add(game, a, "weak", 0.0)
		charmed += int(a.stun >= 3.9)
	_between(charmed / 400.0, 0.1, 0.2, "홀림 확률")


func _debt() -> void:
	await _arm("debt_attack")
	var a := _foe(2)
	_attack()
	_secs(1.0)
	_near(_lost(a), 11.0 + 22.5, "채무")
	await _arm("debt_q")
	a = _foe(4)
	_throw()
	_secs(1.0)
	_near(_lost(a), 20.0 + 27.0, "채무")
	await _arm("debt_magic")
	a = _foe(2)
	_guard()
	_secs(1.2)
	_near(_lost(a), 4 * 9.0, "칼날 4번")
	await _arm("debt_dash")
	a = _foe(4)
	_dash()
	_secs(1.0)
	_near(_lost(a), 3 * 4.5, "칼날 3번")
	await _arm("debt_call")
	a = _foe(2)
	_call()
	_secs(1.5)
	_near(_lost(a), 6 * 13.5, "폭풍 6번")
	await _arm("debt_vengeance")
	a = _foe(3)
	_hurt(10.0, a)
	_secs(1.3)
	_near(_lost(a), 45.0, "되갚음")
	# 보험 처리: 9초마다 맞은 셈 쳐서 맞아야 나가는 유물이 나간다. 체력은 그대로다
	await _arm("debt_claim", ["storm_retort", "debt_vengeance"])
	a = _foe(3)
	a.max_hp = 9999.0
	a.hp = 9999.0
	var whole := game.lisha.hp
	_secs(8.8)
	_near(9999.0 - a.hp, 0.0, "아직")
	_secs(1.8)
	_check(9999.0 - a.hp >= 36.0 + 45.0 - 0.5, "맞은 셈: 번개 36, 채무 45 (%.1f)" % (9999.0 - a.hp))
	_near(game.lisha.hp, whole, "체력은 잃지 않음")
	a.targetable = false
	a.position = Vector3(0, 0, 40)
	_secs(0.1)
	var waited: float = game.mods.find("relic", "debt_claim")["memory"]["wait"]
	_secs(2.0)
	_near(game.mods.find("relic", "debt_claim")["memory"]["wait"], waited, "적이 없으면 시간이 멈춤")
	# 대쉬로 흘려도 맞아야 나가는 유물이 나간다. 2.5초에 한 번, 체력과 이어진 것은 빼고
	await _arm("storm_retort")
	a = _foe(3)
	a.hp = 9999.0
	for i in 2:
		game.lisha.invuln = 0.0
		game.lisha.dash.invuln = 0.2
		game.combat.apply(game.lisha, 10.0, "hurt", Vector3(0, 0, 5), a)
		_near(9999.0 - a.hp, 36.0, "흘린 공격 %d" % i)
		game.lisha.dash.invuln = 0.0
		_secs(0.7)
	# 막기를 키우는 유물들. 공격하는 도중에는 나가지 않는다
	await _arm("bond_strap")
	_near(game.hero.guard_most(), 150.0, "막기 게이지 +50%")
	game.hero.guard_gauge = 150.0
	var spent := [0.0, 0.0]
	for i in 2:
		var full: float = game.hero.guard_gauge
		game.hero._wear(20.0)
		spent[i] = full - game.hero.guard_gauge
		game.mods.detach("relic", "bond_strap")
	_near(spent[0], spent[1] * 0.85, "15% 덜 줄어듦")
	await _arm("bond_vigor")
	a = _foe(2)
	a.hp = 9999.0
	_attack()
	_near(9999.0 - a.hp, 11.0, "공격만으로는 그대로")
	_guard()
	_near(game.mods.stat("damage", 1.0), 1.2, "막으면 +20%")
	_secs(5.2)
	_near(game.mods.stat("damage", 1.0), 1.0, "5초 뒤 끝남")
	await _arm("bond_eye")
	_near(game.hero._just(0.35), 0.49, "저스트 가드 +40%")
	_guard()
	_check(game.hero.over >= 3.0, "막으면 보호막 %.1f" % game.hero.over)
	await _arm("swift_shutter")
	game.input.pressed[&"dash"] = true
	_secs(0.05)
	_check(game.hero.dash.invuln > 0.24 * 1.35 - 0.06, "흘리는 시간 %.2f" % game.hero.dash.invuln)
	game.combat.apply(game.lisha, 5.0, "hurt", Vector3(0, 0, 5), null, ["melee"] as Array[String])
	_near(game.mods.stat("move_speed", 1.0), 1.2, "흘리면 빨라짐")
	# 막지 않아도 기본 공격이 맞으면 막기 유물이 6초에 한 번 나간다
	await _arm("storm_magic")
	a = _foe(2)
	a.hp = 9999.0
	_attack()
	var first := 9999.0 - a.hp
	_check(first > 11.5, "첫 타에 함께 나감 %.1f" % first)
	_secs(2.0)
	a.hp = 9999.0
	_attack()
	_near(9999.0 - a.hp, 11.0, "곧바로는 나가지 않음")
	_check(game.hero.reply_wait > 2.0, "기다리는 중 %.1f" % game.hero.reply_wait)
	await _arm("debt_urge")
	a = _foe(3)
	_near(_hit(a, 10.0, ["attack"]), 11.0, "공격 +10%")
	_near(_hit(a, 10.0, ["q"]), 11.0, "Q +10%")
	_near(_hit(a, 10.0, ["magic"]), 11.0, "마법 +10%")
	await _arm("debt_rage")
	_hit(_foe(5), 1.0e6)
	a = _foe(3)
	_near(_hit(a, 10.0), 20.0, "처치 뒤 2배")
	_secs(3.1)
	_near(_hit(a, 10.0), 10.0, "3초 뒤")
	await _arm("debt_frenzy")
	a = _foe(3)
	_step()
	_near(_hit(a, 10.0), 11.5, "보류 없음 +15%")
	run.state.revives = 1
	_near(_hit(a, 10.0), 10.0, "보류가 있으면 그대로")
	await _arm("debt_metal", ["debt_dash"])
	_dash()
	_near(_zones()[0].radius, 1.8 * 1.3, "범위 +30%")
	await _arm("debt_vortex", ["debt_dash"])
	a = _foe(4, 2.5)
	_dash()
	_check(_zones()[0].spec["pull"], "끌어당김")
	_secs(1.0)
	_check(a.position.x < 2.4, "끌려옴 %.2f" % a.position.x)
	await _arm("debt_misfortune", ["debt_attack"])
	a = _foe(3)
	_hit(a, 10.0)
	_hit(a, 10.0)
	_near(a.statuses["debt"]["power"], 22.5 + 4.5, "겹치면 +10(×0.45)")
	await _arm("debt_looming", ["debt_attack"])
	a = _foe(3)
	_hit(a, 10.0)
	_secs(1.4)
	_near(_lost(a), 10.0, "1.6초 전")
	_secs(0.3)
	_near(_lost(a), 10.0 + 36.0, "+60%")
	await _arm("debt_legend", ["debt_dash"])
	a = _foe(4)
	_dash()
	_secs(1.0)
	_near(_lost(a), 4.5 + 5.4 + 6.3, "때릴 때마다 +0.9")


func _edge() -> void:
	await _arm("edge_attack")
	var got := _crits(["attack"])
	_between(got[0], 0.11, 0.19, "공격 치명타 확률")
	_near(got[1], 12.0, "공격 +20%")
	_near(got[2], 36.0, "치명타 3배")
	await _arm("edge_q")
	got = _crits(["q"])
	_between(got[0], 0.15, 0.25, "Q 치명타 확률")
	_near(got[1], 14.0, "Q +40%")
	await _arm("edge_magic")
	var a := _foe(2.2)
	a.hp = 1.0e6
	var crits := 0
	for i in 400:
		var before := a.hp
		game.lisha.facing = AHEAD
		game.mods.clock += 1.0
		game.event("guard", {"pos": game.lisha.position})
		var lost := before - a.hp
		crits += int(absf(lost - 94.5) < 0.01)
		if absf(lost - 94.5) > 0.01 and absf(lost - 31.5) > 0.01:
			_check(false, "마법 피해 %.2f" % lost)
			break
	_between(crits / 400.0, 0.06, 0.14, "마법 치명타 확률")
	await _arm("edge_dash")
	a = _foe(6)
	_dash()
	_attack()
	_near(_lost(a), 16.5, "대쉬 뒤 +50%")
	await _arm("edge_call")
	a = _foe(3)
	_call()
	_check(_lost(a) == 0.0, "검은 떠오른 뒤에 날아감")
	_secs(0.38)
	_check([45.0, 135.0].any(func(v: float) -> bool: return absf(_lost(a) - v) < 0.01), "첫 자루만 먼저: %.1f" % _lost(a))
	_secs(0.3)
	_check([135.0, 225.0, 315.0, 405.0].any(func(v: float) -> bool: return absf(_lost(a) - v) < 0.01), "검 3자루: %.1f" % _lost(a))
	await _arm("edge_pressure")
	_between(_crits(["attack"], 2000)[0], 0.01, 0.033, "치명타 +2%")
	await _arm("edge_cleankill")
	_sure_crit()
	_near(_hit(_foe(3), 10.0), 34.5, "치명타 3.45배")
	await _arm("edge_hide")
	_sure_crit()
	a = game.spawn_enemy("robot+", Vector3(0, 0, 3))
	a.stun = 1.0e6
	_hit(a, 3.0)
	_near(a.armor, 45.0 - 9.0 - 18.0, "방어구 치명타 +200%")
	await _arm("edge_instinct", ["storm_call"])
	_sure_crit()
	_hit(_foe(3), 10.0)
	_near(run.state.call, 30.0 / 600.0 + 0.05, "치명타 게이지")
	await _arm("edge_flawless", [], 1)
	for hurt: bool in [false, true, false]:
		game.event("room_end", {"kind": "fight", "hurt": hurt})
	_near(_hit(_foe(3), 10.0), 10.4, "다치지 않은 전투 2번에 +4%")
	await _arm("debt_harvest", [], 3)
	var fallen := _foe(9)
	for i in 160:
		if i == 10:
			_near(_hit(_foe(3), 10.0), 10.2, "10명에 +2%")
		game.event("kill", {"target": fallen, "tags": [], "pos": Vector3.ZERO})
	_near(_hit(_foe(3), 10.0), 13.0, "15번까지만 쌓임")
	game.event("room_start", {"kind": "fight"})
	_near(_hit(_foe(3), 10.0), 13.0, "새 구역에서는 세지 않음")
	await _arm("edge_mark")
	a = _foe(3)
	var b := _foe(3, 2)
	_sure_crit()
	_hit(a, 10.0)
	_has(b, "marked", "옆 적")
	game.mods.detach("test", "crit")
	_near(game.mods.stat("crit", 0.0, {"target": b}), 0.3, "표적 치명타 +30%")
	await _arm("edge_support")
	a = _foe(2)
	b = _foe(6, 3)
	_attack()
	_near(_lost(b), 4.5, "따라붙는 검")
	await _arm("edge_exit")
	a = _foe(2)
	b = _foe(6)
	_hit(a, 1.0e6)
	_near(_lost(b), 45.0, "이어 베기")
	await _arm("edge_legend")
	a = _foe(5)
	_guard()
	_near(_lost(a), 63.0, "검 2자루")


func _venom() -> void:
	await _arm("venom_attack")
	var a := _foe(3)
	_hit(a, 10.0)
	_secs(4.2)
	_near(_lost(a), 10.0 + 8 * 1.8, "취기 8번")
	for i in 7:
		_hit(a, 10.0)
	_check(a.statuses["hangover"]["stacks"] == 5, "최대 5중첩")
	a.stun = 0.0
	a.peaks.clear()
	Status.add(game, a, "hangover", 1.0)
	_check(a.stun > 0.5 and a.stun < 2.0 and a.frozen <= 0.0, "5번 쌓이면 만취해 쓰러짐: %.2f" % a.stun)
	a.stun = 0.0
	_hit(a, 10.0)
	_check(a.stun <= 0.0, "바로 다시 쓰러지지는 않음")
	for i in 490:
		a.tick(1.0 / 60.0)
	a.stun = 0.0
	Status.add(game, a, "hangover", 1.0, 5)
	_check(a.stun > 0.5, "8초 뒤에는 다시 만취")
	var tough := _foe(6)
	tough.is_boss = true
	tough.stun = 0.0
	Status.add(game, tough, "hangover", 1.0, 5)
	_near(_lost(tough), 20.0, "쓰러지지 않는 적은 취기 4번치 피해")
	_check(tough.stun <= 0.0, "보스는 쓰러지지 않음")
	await _arm("venom_q")
	a = _foe(3)
	_hit(a, 10.0, ["q"])
	_secs(4.2)
	_near(_lost(a), 10.0 + 8 * 2.25, "취기")
	await _arm("venom_magic")
	a = _foe(2.2)
	_guard()
	_near(_lost(a), 45.0, "안개 피해")
	_check(_zones().size() == 1 and _zones()[0].spec.has("mist"), "안개")
	await _arm("venom_dash")
	a = _foe(5)
	_dash()
	_near(a.statuses["hangover"]["power"], 0.9, "취기 세기")
	await _arm("venom_call")
	a = _foe(3)
	_call()
	_secs(0.55)
	_near(_lost(a), 5 * 6.75, "5중첩 한 번")
	# 지원이 건 센 매운맛은 약한 매운맛으로 이어지지 않는다
	a = _foe(3)
	Status.add(game, a, "hangover", 3.0, 5, true)
	_secs(2.0)
	Status.add(game, a, "hangover", 1.0)
	_near(Status.bite(a.statuses["hangover"]), 3.0, "4초 동안은 센 매운맛")
	_secs(2.6)
	_near(Status.bite(a.statuses["hangover"]), 1.0, "그 뒤에는 약한 쪽")
	Status.add(game, a, "hangover", 2.0, 1, true)
	_check(Status.bite(a.statuses["hangover"]) == 2.0 and Status._by_call(a.statuses["hangover"]), "지원의 매운맛으로 셈")
	await _arm("venom_party")
	game.lisha.hp = 10.0
	game.event("room_end", {"kind": "fight", "hurt": true})
	_near(game.lisha.hp, 30.0, "30%까지")
	await _arm("venom_outlook")
	_step()
	_near(_hurt(10.0), 10.0, "체력이 많으면 그대로")
	game.lisha.hp = 30.0
	_near(_hurt(10.0), 9.0, "40% 아래 -10%")
	await _arm("venom_drink")
	a = _foe(3)
	_near(game.mods.stat("fountain_heal", 0.4), 0.6, "치료 +50%")
	game.event("room_start", {"kind": "fight"})
	_near(_hit(a, 10.0), 10.0, "전투 구역은 그대로")
	game.event("room_start", {"kind": "rest"})
	_near(_hit(a, 10.0), 10.3, "들를 때마다 +3%")
	await _arm("venom_vintage")
	_near(game.lisha.max_hp(), 120.0, "최대 체력")
	game.lisha.hp = 50.0
	game.event("room_end", {"kind": "fight", "hurt": true})
	_near(game.lisha.hp, 54.0, "구역 끝 회복")
	await _arm("venom_peer", ["venom_attack"])
	a = _foe(3)
	var b := _foe(3, 2)
	_hit(a, 10.0)
	_has(b, "hangover", "옮음")
	await _arm("venom_numb")
	a = _foe(3)
	Status.add(game, a, "hangover", 1.0, 2)
	_near(Status.factor(a, "speed"), 1.0 - 0.06, "감속")
	await _arm("venom_influence")
	var foes := [_foe(3), _foe(3, 2), _foe(3, 4)]
	for i in 3:
		if i == 2:
			_near(_hit(foes[0], 10.0), 10.0, "두 명이면 그대로")
		Status.add(game, foes[i], "weak", 0.0)
	_near(_hit(foes[0], 10.0), 15.0, "세 명이면 +50%")
	await _arm("venom_tolerance", ["venom_magic"])
	_step()
	_near(_hurt(10.0), 10.0, "안개 밖")
	_secs(0.3)
	_guard()
	game.lisha.over = 0.0
	_near(_hurt(10.0), 9.0, "안개 안 -10%")
	await _arm("venom_legend", ["venom_magic"])
	a = _foe(2.2)
	_guard()
	Status.add(game, a, "hangover", 0.0)
	_near(_hit(a, 10.0), 16.0, "+60%")


func _frost() -> void:
	await _arm("frost_attack")
	var a := _foe(2)
	_attack()
	_near(_lost(a), 15.4, "+40%")
	_has(a, "chill", "공격")
	await _arm("frost_q")
	a = _foe(4)
	_throw()
	_near(_lost(a), 32.0, "Q +60%")
	_near(Status.factor(a, "speed"), 0.92, "서리 2중첩 감속")
	a.stun = 0.0
	Status.add(game, a, "chill", 0.0, 8)
	_check(a.stun > 1.0 and a.stun < 2.0 and a.frozen > 1.0, "서리 10번이면 꽁꽁 언다")
	for i in 160:
		a.tick(1.0 / 60.0)
	_check(a.stun <= 0.0 and a.frozen <= 0.0, "1.2초 뒤에 풀림")
	var stout := _foe(6)
	stout.is_boss = true
	stout.stun = 0.0
	Status.add(game, stout, "chill", 0.0, 10)
	_check(stout.stun <= 0.0 and stout.frozen <= 0.0, "보스는 얼지 않음")
	await _arm("frost_magic")
	a = _foe(2)
	_guard()
	_secs(1.2)
	_near(_lost(a), 5 * 3.6, "광선 5번")
	await _arm("frost_dash")
	a = _foe(5)
	_dash()
	_near(_lost(a), 6.75, "대쉬")
	_has(a, "chill", "대쉬")
	await _arm("frost_call")
	a = _foe(3)
	_call()
	_secs(5.2)
	_near(_lost(a), 20 * 4.5 + 17.6, "정령 떼 20번과 정령꼬임의 피해")
	_has(a, "chill", "눈보라")
	await _arm("frost_burst")
	a = _foe(-2)
	_guard()
	_near(_lost(a), 18.0, "뒤의 적도")
	_has(a, "chill", "폭발")
	await _arm("frost_ravenous")
	a = _foe(5)
	_step()
	_near(_hit(a, 10.0), 10.0, "방패가 손에 있으면 그대로")
	game.shield.throw_shield(Vector3(-1, 0, 0))
	_near(_hit(a, 10.0), 11.0, "+10%")
	_near(_hurt(10.0), 9.0, "-10%")
	await _arm("frost_touch")
	a = _foe(3)
	_hurt(10.0, a)
	_check(a.statuses["chill"]["stacks"] == 10, "10중첩")
	await _arm("frost_soul")
	game.lisha.hp = 50.0
	game.lisha.heal(10.0)
	_near(game.lisha.hp, 63.0, "회복 +30%")
	await _arm("frost_crop")
	game.mods.attach("relic", "debt_q")
	for i in 3:
		_check(game.mods.find("relic", "debt_q")["rarity"] == 0, "3번째 전에는 그대로")
		game.event("room_end", {"kind": "fight", "hurt": false})
	_check(game.mods.find("relic", "debt_q")["rarity"] == 1, "등급 상승")
	await _arm("frost_arctic", ["frost_attack"])
	a = _foe(3)
	Status.add(game, a, "chill", 0.0, 10)
	_near(_lost(a), 36.0, "10중첩 폭발")
	await _arm("frost_killing", ["frost_attack"])
	a = _foe(3)
	Status.add(game, a, "chill", 0.0)
	_step()
	_near(_lost(a), 9.0, "모두 서리: 피해")
	_near(Status.factor(a, "speed"), 1.0 - 0.06, "더 느림")
	await _arm("frost_glare", ["frost_magic"])
	a = _foe(2)
	_guard()
	_secs(3.2)
	_near(_lost(a), 15 * 3.6 + 10.4, "3초 물줄기와 정령꼬임의 피해")
	_has(a, "chill", "광선")
	await _arm("frost_legend")
	a = _foe(3)
	var b := _foe(3, 2)
	Status.add(game, a, "chill", 0.0)
	a.hp = 105.0
	_hit(a, 10.0)
	_check(a.dead, "부서짐")
	_near(_lost(b), 22.5, "주위 피해")


## 체셔의 유물
func _cards() -> void:
	await _arm("cards_attack")
	var a := _foe(1.6)
	var b := _foe(4, 3)
	_attack()
	_secs(0.3)
	_check(_lost(b) > 2.0, "cards_attack: 옆의 적에게 카드 %.1f" % _lost(b))
	await _arm("cards_q")
	a = _foe(4)
	game.event("throw", {"pos": game.lisha.position, "dir": AHEAD})
	_secs(0.5)
	_check(_lost(a) > 20.0, "cards_q: 카드 네 장 %.1f" % _lost(a))
	_near(game.mods.stat("throw_cooldown", 10.0), 9.09, "cards_q: 가속 10")
	await _arm("cards_magic")
	a = _foe(2)
	_guard(a)
	_secs(0.5)
	_check(_lost(a) > 20.0, "cards_magic: %.1f" % _lost(a))
	await _arm("cards_dash")
	a = _foe(0.5, 1.2)
	_dash()
	_check(_lost(a) > 5.0 and game.lisha.veil_time > 0.0, "cards_dash: 터지고 숨음 %.1f, %.2f" % [_lost(a), game.lisha.veil_time])
	var at := game.lisha.veiled()
	game.lisha.position += Vector3(2, 0, 0)
	_check(at != Vector3.INF and game.lisha.veiled() == at, "적은 숨은 자리를 계속 봄")
	_attack()
	_check(game.lisha.veil_time <= 0.0, "공격하면 드러남")
	await _arm("cards_call")
	a = _foe(4)
	_call()
	_secs(2.0)
	_check(_lost(a) > 100.0, "cards_call: %.1f" % _lost(a))
	await _arm("cards_haste")
	_near(game.mods.stat("e_cooldown", 10.0), 9.17, "cards_haste: 가속 9")
	await _arm("cards_encore")
	game.lisha.q_cooldown = 5.0
	game.event("throw", {"pos": Vector3.ZERO, "dir": AHEAD})
	_secs(0.05)
	_check(game.lisha.q_cooldown == 0.0, "cards_encore: 바로 한 번 더")
	game.lisha.q_cooldown = 5.0
	game.event("throw", {"pos": Vector3.ZERO, "dir": AHEAD})
	_secs(0.05)
	_check(game.lisha.q_cooldown > 4.0, "cards_encore: 곧바로 또는 안 됨")
	await _arm("cards_finale")
	game.lisha.e_cooldown = 10.0
	game.event("e_end", {"pos": Vector3.ZERO, "radius": 3.0})
	_near(game.lisha.e_cooldown, 8.0, "cards_finale")
	await _arm("cards_hide")
	game.event("throw", {"pos": Vector3.ZERO, "dir": AHEAD})
	_near(game.lisha.veil_time, 1.2, "cards_hide")
	await _arm("cards_ambush")
	a = _foe(3)
	a.body.rotation.y = 0.0
	_near(_hit(a, 10.0), 11.5, "cards_ambush: 등 뒤")
	await _arm("cards_tempo")
	game.lisha.q_cooldown = 5.0
	a = _foe(3)
	a.hp = 1.0
	_hit(a, 10.0)
	_near(game.lisha.q_cooldown, 4.6, "cards_tempo")
	await _arm("cards_wild")
	a = _foe(1.6)
	b = _foe(1.6, 1.4)
	for i in 60:
		a.position = Vector3(0, 0, 1.6)
		b.position = Vector3(1.4, 0, 1.6)
		_hit(a, 1.0, ["attack"])
		_secs(0.25)
	_check(_lost(b) > 10.0, "cards_wild: %.1f" % _lost(b))
	await _arm("cards_deal")
	a = _foe(3)
	game.event("throw", {"pos": Vector3.ZERO, "dir": AHEAD})
	_near(_hit(a, 10.0, ["attack"]), 12.2, "cards_deal")
	await _arm("cards_legend")
	_near(game.mods.stat("throw_cooldown", 10.0), 4.0, "cards_legend: 가속 150")
	a = _foe(5)
	game.phase = Game.Phase.FIGHT
	_secs(1.5)
	_check(_lost(a) > 0.0, "cards_legend: 저절로 나감 %.1f" % _lost(a))


## 이스카제나의 유물
func _soul() -> void:
	await _arm("soul_attack")
	var a := _foe(3)
	_near(_hit(a, 10.0, ["attack"]), 12.4, "soul_attack")
	_near(game.mods.stat("attack_range", 1.0), 1.15, "soul_attack: 거리")
	await _arm("soul_q")
	a = _foe(3)
	var b := _foe(3, 1.6)
	_hit(a, 10.0, ["q"])
	_check(_lost(b) > 5.0, "soul_q: 둘레까지 %.1f" % _lost(b))
	await _arm("soul_magic")
	a = _foe(2)
	_guard(a)
	_check(_lost(a) > 20.0, "soul_magic: %.1f" % _lost(a))
	await _arm("soul_dash")
	a = _foe(4)
	_dash()
	_secs(0.3)
	var once := _lost(a)
	await _arm("soul_dash")
	a = _foe(4)
	game.lisha.hp = 40.0
	_dash()
	_secs(0.3)
	_check(once > 0.0 and is_equal_approx(_lost(a), once * 2.0), "soul_dash: 체력이 적으면 두 번 %.1f, %.1f" % [once, _lost(a)])
	await _arm("soul_call")
	a = _foe(4)
	_call()
	_secs(0.5)
	_check(_lost(a) > 30.0, "soul_call: %.1f" % _lost(a))
	_has(a, "weak", "soul_call")
	await _arm("soul_brink")
	a = _foe(3)
	game.lisha.hp = game.lisha.max_hp() * 0.5
	_secs(0.05)
	_near(_hit(a, 10.0), 11.0, "soul_brink: 절반이면 절반만")
	await _arm("soul_pulse")
	_near(game.mods.stat("attack_speed", 1.0, {"game": game}), 1.0, "soul_pulse: 체력이 많으면 없음")
	game.lisha.hp = 40.0
	_near(game.mods.stat("attack_speed", 1.0, {"game": game}), 1.1, "soul_pulse")
	await _arm("soul_reach")
	_near(game.mods.stat("attack_range", 1.0), 1.12, "soul_reach")
	await _arm("soul_feast")
	game.lisha.hp = 50.0
	a = _foe(3)
	a.hp = 1.0
	_hit(a, 10.0)
	_check(game.lisha.hp > 50.0, "soul_feast: %.1f" % game.lisha.hp)
	await _arm("soul_spree")
	b = _foe(3, 3)
	for i in 3:
		a = _foe(2, -i)
		a.hp = 1.0
		_hit(a, 10.0)
	_check(_lost(b) > 20.0 and game.mods.stat("attack_speed", 1.0) > 1.2, "soul_spree: %.1f" % _lost(b))
	await _arm("soul_thrill")
	for share: float in [0.9, 0.2]:
		game.lisha.hp = game.lisha.max_hp() * share
		game.event("room_start", {"kind": "battle"})
		game.event("room_end", {"kind": "battle", "hurt": true})
	a = _foe(3)
	_near(_hit(a, 10.0), 10.3, "soul_thrill: 아슬아슬한 한 번만")
	await _arm("soul_last")
	game.lisha.hp = 25.0
	_hurt(5.0)
	_check(game.lisha.over >= 18.0 and game.lisha.invuln > 0.9, "soul_last: 보호막 %.0f" % game.lisha.over)
	await _arm("soul_avenge")
	a = _foe(3)
	a.hp = 1.0
	_hit(a, 10.0)
	a = _foe(3)
	_near(_hit(a, 10.0), 11.2, "soul_avenge")
	await _arm("soul_legend")
	a = _foe(3)
	b = _foe(3, 1.6)
	_hit(a, 10.0, ["attack"])
	_near(_lost(b), 0.0, "soul_legend: 체력이 많으면 없음")
	game.lisha.hp = 40.0
	_hit(a, 10.0, ["attack"])
	_check(_lost(b) > 10.0, "soul_legend: %.1f" % _lost(b))


func _cast() -> void:
	game.event("e_start", {"pos": game.lisha.position})


## E를 돕는 유물
func _ultimates() -> void:
	await _arm("storm_e")
	var a := _foe(3)
	_cast()
	_cast()
	_secs(4.5)
	_near(_lost(a), 8 * 12.6, "먹구름의 낙뢰 8번")
	await _arm("storm_dynamo", ["storm_call"])
	_cast()
	_cast()
	_near(run.state.call, 1.0, "지원 게이지")
	await _arm("tide_e")
	a = _foe(2.6)
	_cast()
	_secs(1.2)
	_check(a.position.z < 2.3, "끌려옴 %.2f" % a.position.z)
	_check(_lost(a) < 20.0, "아직 터지지 않음 %.1f" % _lost(a))
	_secs(0.6)
	_between(_lost(a), 85.5 + 5.0, 85.5 + 15.0, "물결")
	_check(a.position.z > 2.4, "밀려남 %.2f" % a.position.z)
	await _arm("tide_ebb", ["tide_attack"])
	game.lisha.e_cooldown = 10.0
	game.event("slam", {"target": _foe(3), "pos": Vector3.ZERO})
	_near(game.lisha.e_cooldown, 9.1, "벽에 부딪히면 -0.9초")
	await _arm("mirage_e")
	var four := [_foe(2), _foe(3), _foe(4), _foe(6)]
	for enemy: Enemy in four:
		enemy.stun = 0.0
	_cast()
	_check(four.filter(func(e: Enemy) -> bool: return e.stun > 1.7 and e.statuses.has("weak")).size() == 3, "가까운 셋만 매혹")
	await _arm("mirage_reap", ["mirage_attack"])
	game.lisha.hp = 50.0
	for i in 7:
		Status.add(game, _foe(3, i - 3), "weak", 0.0)
	_cast()
	_near(game.lisha.hp, 60.0, "다섯까지만")
	await _arm("debt_e")
	a = _foe(4)
	_cast()
	_secs(1.2)
	_near(_lost(a), 94.5, "채무")
	await _arm("debt_collector", ["debt_attack"])
	game.lisha.e_cooldown = 10.0
	_hit(_foe(3), 10.0, ["attack"])
	_secs(1.2)
	_between(game.lisha.e_cooldown, 8.4, 8.5, "터지면 -0.35초")
	await _arm("edge_e")
	a = _foe(4)
	_cast()
	_secs(2.0)
	_check(_lost(a) >= 98.9 and _lost(a) <= 297.1, "검 다섯 자루 %.1f" % _lost(a))
	await _arm("edge_sure", ["edge_attack"])
	_cast()
	for i in 3:
		_near(minf(game.mods.stat("attack_crit", 0.0), 1.0), [1.0, 1.0, 1.0][i], "%d번째까지 치명타" % i)
		game.event("swing", {"pos": Vector3.ZERO, "dir": AHEAD, "step": 1})
	_check(game.mods.stat("attack_crit", 0.0) < 0.5, "다 쓰면 끝")
	await _arm("venom_e")
	a = _foe(2)
	_cast()
	_secs(4.5)
	_check(a.statuses["hangover"]["stacks"] == 5 and _lost(a) > 20.0, "매운맛이 쌓임 %.1f" % _lost(a))
	await _arm("venom_snack")
	a = _foe(3)
	game.lisha.hp = 50.0
	_cast()
	_near(_hit(a, 10.0), 11.8, "매운맛")
	_secs(8.1)
	_near(_hit(a, 10.0), 10.0, "8초 뒤에는 끝")
	_cast()
	_near(game.lisha.hp, 60.0, "단맛")
	_secs(5.1)
	_cast()
	_near(_hurt(10.0), 8.2, "짠맛")
	await _arm("frost_e")
	a = _foe(2.5)
	_cast()
	_secs(4.5)
	_has(a, "chill", "정령")
	_check(_lost(a) >= 9 * 7.2, "정령의 피해 %.1f" % _lost(a))
	await _arm("frost_breeze")
	game.lisha.dash.used = 1
	game.lisha.dash.cooldown = 0.5
	_cast()
	_check(game.lisha.dash.cooldown == 0.0 and game.lisha.dash.used == 0, "대쉬가 다시 참")
	_near(game.mods.stat("move_speed", 1.0), 1.2, "빨라짐")
	a = _foe(5)
	_dash()
	_check(a.statuses["chill"]["stacks"] == 2, "대쉬가 끝난 자리")
	await _arm("cards_e")
	a = _foe(4)
	_cast()
	_near(game.lisha.veil_time, 2.0, "숨음")
	_secs(0.8)
	_near(_lost(a), 4 * 16.2, "카드 넉 장")
	await _arm("cards_curtain", ["cards_attack"])
	_near(game.mods.stat("e_cooldown", 10.0), 6.45, "가속 55")
	_foe(4)
	_secs(1.0)
	_check(game.lisha.e_time <= 0.0, "싸움 밖에서는 나가지 않음")
	game.phase = Game.Phase.FIGHT
	_secs(1.0)
	_check(game.lisha.e_time > 0.0, "저절로 나감")
	await _arm("soul_e")
	a = _foe(3)
	_cast()
	_near(_lost(a), 81.0, "체력이 가득")
	_secs(8.1)
	game.lisha.hp = 20.0
	_cast()
	_near(_lost(a), 81.0 + 81.0 * 1.8, "체력이 적으면 더 세짐")
	var words := Mods.describe(Relics.ALL["soul_e"])
	Words.hero = "bryn"
	_check(words.contains("81의") and Mods.describe(Relics.ALL["soul_e"]).contains("40.5의"), "설명의 수치도 모험가를 따름: " + words)
	Words.hero = "lisha"
	await _arm("soul_plea", ["soul_attack"])
	_cast()
	_check(game.lisha.invuln <= 0.0, "체력이 많으면 없음")
	game.lisha.hp = 40.0
	_cast()
	_near(game.lisha.invuln, 1.0, "다치지 않음")
	_near(game.mods.stat("e_cooldown", 10.0, {"game": game}), 7.41, "가속 35")
	await _arm("swift_e")
	_near(game.mods.stat("e_cooldown", 10.0), 9.09, "가속 10")
	await _arm("swift_onair")
	_cast()
	_near(game.mods.stat("attack_speed", 1.0), 1.15, "공격 속도")
	_secs(6.1)
	_near(game.mods.stat("move_speed", 1.0), 1.0, "6초 뒤에는 끝")


func _duos() -> void:
	await _arm("duo_storm_bond", ["bond_magic"])
	var a := _foe(2.2)
	var others := [_foe(2.2, 3.8), _foe(2.2, 5.6), _foe(2.2, 7.4)]
	_guard()
	_near(_lost(a), 36.0, "마법")
	for enemy: Enemy in others:
		_near(_lost(enemy), 20.25, "튄 번개")
	await _arm("duo_storm_mirage", ["storm_call"])
	_secs(2.1)
	_between(run.state.call, 0.2, 0.3, "자동 충전")
	await _arm("duo_storm_debt")
	a = _foe(3)
	game.phase = Game.Phase.FIGHT
	_step()
	_near(_lost(a), 45.0, "벼락")
	_secs(3.1)
	_near(_lost(a), 90.0, "3초마다")
	await _arm("duo_storm_venom", ["venom_magic"])
	a = _foe(2.2)
	_guard()
	_secs(5.5)
	_near(_lost(a), 45.0 + 6 * 27.0, "안개 번개")
	await _arm("duo_storm_tide", ["tide_attack"])
	a = _foe(2)
	_attack()
	_near(_lost(a), 14.3 + 18.0, "밀침 번개")
	await _arm("duo_storm_edge")
	a = _foe(0, 7.5)
	game.shield.throw_shield(Vector3(1, 0, 0))
	game.shield.position = Vector3(6, 0.8, 0)
	game.shield.state = Shield.State.HOVER
	game.shield.hit_list.append(a)
	_secs(0.1)
	_near(_lost(a), 31.5, "방패 자리 번개")
	await _arm("duo_storm_frost", ["storm_static", "storm_call"])
	a = _foe(3)
	_call()
	a.attack = Enemy.Attack.WINDUP
	_step()
	_secs(1.1)
	_near(_lost(a), 60.0 + 2 * 27.0, "감전이 두 번")
	_has(a, "jolt", "풀리지 않음")
	await _arm("duo_tide_mirage")
	game.mods.attach("relic", "debt_q")
	_secs(0.3)
	game.mods.find("relic", "debt_q")["level"] += 1
	_secs(0.3)
	_check(game.mods.find("relic", "debt_q")["level"] == 3, "레벨 +1이 +2로")
	await _arm("duo_tide_debt")
	a = _foe(3)
	_guard()
	_secs(1.0)
	_near(_lost(a), 3 * 9.0, "칼날 구역")
	await _arm("duo_tide_bond")
	_hurt(10.0)
	_near(game.lisha.invuln, 0.9, "무적 +50%")
	game.spawn_enemy("raider_red", Vector3(0, 0, 8)).stun = 1.0e6
	_step()
	_near(_hurt(10.0), 9.0, "보스전 -10%")
	await _arm("duo_tide_venom")
	var seen := [0, 0, 0]
	for i in 500:
		seen[Offers.roll_rarity(run.state, false, run.state.rng)] += 1
	_check(seen[0] == 0 and seen[2] > 110, "희귀 이상: %s" % [seen])
	await _arm("duo_tide_edge")
	a = _foe(2.2)
	_guard()
	_near(_lost(a), 13.5, "추가 마법")
	await _arm("duo_tide_frost", ["tide_magic"])
	a = _foe(4.5)
	_guard()
	_secs(2.2)
	_near(_lost(a), 4 * 9.0 + 1.6, "느린 구슬과 정령꼬임의 피해")
	_has(a, "chill", "구슬")
	await _arm("duo_bond_mirage", ["bond_magic"])
	a = _foe(2.2)
	_guard()
	_near(_lost(a), 36.0 * 1.35, "등 뒤 1.35배")
	await _arm("duo_bond_venom")
	var shot := _shot(Vector3(8, 0, -8))
	_secs(0.5)
	_near(shot.position.z, -8.0 + 2.5, "탄 속도 절반", 0.2)
	await _arm("duo_bond_frost")
	game.lisha.hp = 50.0
	game.phase = Game.Phase.FIGHT
	_secs(1.0)
	_near(game.lisha.hp, 50.0, "보호막이 없으면 그대로")
	game.lisha.over = 40.0
	_secs(2.1)
	_near(game.lisha.hp, 51.8, "2초마다 0.9")
	await _arm("duo_bond_edge", ["bond_attack"])
	_foe(5)
	_shot(Vector3(2, 0, 0))
	_attack()
	_near(game.mods.stat("crit", 0.0), 0.2, "반사 뒤 치명타")
	await _arm("duo_bond_debt", ["bond_attack"])
	a = _foe(5)
	Status.add(game, a, "debt", 27.0)
	_shot(Vector3(2, 0, 0))
	_attack()
	_near(_lost(a), 12.0 + 27.0 + 18.0, "즉시 청산")
	await _arm("duo_mirage_venom")
	a = _foe(3)
	Status.add(game, a, "hangover", 1.0, 20)
	_check(a.statuses["hangover"]["stacks"] == 8, "최대 8")
	await _arm("duo_mirage_edge")
	a = _foe(3)
	Status.add(game, a, "weak", 0.0)
	_sure_crit()
	_near(_hit(a, 10.0), 45.0, "치명타 4.5배")
	await _arm("duo_mirage_debt")
	a = _foe(3)
	Status.add(game, a, "weak", 0.0)
	Status.add(game, a, "debt", 27.0)
	_secs(2.5)
	_near(_lost(a), 27.0 + 13.5, "절반이 다시")
	await _arm("duo_mirage_frost", ["frost_magic"])
	a = _foe(2)
	_guard()
	_secs(5.2)
	_near(_lost(a), 25 * 3.6 * 1.3, "+30%, 5초")
	await _arm("duo_edge_venom")
	a = _foe(3)
	Status.add(game, a, "hangover", 1.0, 3)
	_near(game.mods.stat("crit", 0.0, {"target": a}), 0.045, "중첩마다 1.5%")
	await _arm("duo_edge_frost", ["frost_magic"])
	a = _foe(2, 3.5)
	_guard()
	_secs(1.2)
	_check(_lost(a) > 3.9 and absf(fmod(_lost(a) + 0.001, 3.96)) < 0.01, "따라가는 광선 +10%%: %.2f" % _lost(a))
	await _arm("duo_edge_debt", ["debt_magic"])
	a = _foe(2, 3.5)
	_guard()
	_secs(1.2)
	_check(_lost(a) >= 9.0, "쫓아가는 칼날: %.2f" % _lost(a))
	await _arm("duo_debt_venom")
	a = _foe(3)
	Status.add(game, a, "hangover", 1.8)
	_secs(1.45)
	_near(_lost(a), 4 * 1.8, "0.35초마다")
	await _arm("duo_debt_frost", ["debt_dash"])
	a = _foe(4)
	_dash()
	_secs(1.5)
	_near(_lost(a), 5 * 4.5 + 2.0, "1.25초와 정령꼬임의 피해")
	_has(a, "chill", "칼날")
	await _arm("duo_venom_frost", ["venom_magic"])
	a = _foe(2.2)
	_guard()
	_secs(1.2)
	_near(_lost(a), 45.0 + 4 * 6.75 + 1.6, "불티와 정령꼬임의 피해")
	await _duos_cards()
	await _duos_soul()


## 체셔와 다른 사람의 융합 유물
func _duos_cards() -> void:
	await _arm("duo_storm_cards", ["cards_q"])
	var a := _foe(4)
	game.event("throw", {"pos": Vector3.ZERO, "dir": AHEAD})
	_secs(0.3)
	_has(a, "jolt", "카드에 맞은 적")
	_near(float(a.statuses.get("jolt", {"power": 0.0})["power"]), 27.0, "감전의 세기")
	await _arm("duo_storm_cards", ["edge_call"])
	a = _foe(4)
	_call()
	_secs(1.5)
	_check(_lost(a) > 0.0 and not a.statuses.has("jolt"), "검에 맞은 것은 카드가 아님")
	await _arm("duo_tide_cards")
	a = _foe(3)
	game.event("shove", {"target": a, "pos": a.position})
	_secs(0.3)
	_near(_lost(a), 2 * 10.8, "밀쳐 낸 적에게 카드 둘")
	await _arm("duo_bond_cards")
	game.lisha.q_cooldown = 5.0
	game.lisha.e_cooldown = 9.0
	game.event("deflect", {"pos": Vector3.ZERO})
	_near(game.lisha.q_cooldown, 4.3, "튕겨 내면 Q")
	_near(game.lisha.e_cooldown, 8.3, "튕겨 내면 E")
	await _arm("duo_mirage_cards")
	a = _foe(3)
	var b := _foe(9)
	a.stun = 0.0
	b.stun = 0.0
	game.event("throw", {"pos": Vector3.ZERO, "dir": AHEAD})
	_check(a.charm > 1.3 and b.charm <= 0.0, "가까운 적만 매혹: %.2f, %.2f" % [a.charm, b.charm])
	await _arm("duo_debt_cards")
	a = _foe(3)
	Status.add(game, a, "debt", 10.0)
	_secs(1.5)
	_near(_lost(a), 10.0 + 2 * 13.5, "채무가 터지면 카드 둘")
	await _arm("duo_edge_cards")
	a = _foe(3)
	a.body.rotation.y = 0.0
	_near(game.mods.stat("crit", 0.0, {"target": a, "source": Vector3.ZERO}), 0.22, "등 뒤")
	_near(game.mods.stat("crit", 0.0, {"target": a, "source": Vector3(0, 0, 9)}), 0.0, "앞에서는 없음")
	await _arm("duo_venom_cards", ["cards_q"])
	a = _foe(4)
	game.event("throw", {"pos": Vector3.ZERO, "dir": AHEAD})
	_secs(0.3)
	_check(int(a.statuses.get("hangover", {}).get("stacks", 0)) == 4, "카드 네 장이면 매운맛 넷")
	await _arm("duo_frost_cards")
	a = _foe(3)
	b = _foe(3, 4)
	_hit(b, 0.0)
	Status.add(game, a, "chill", 0.0)
	a.hp = 0.5
	_hit(a, 10.0)
	_secs(0.3)
	_near(_lost(b), 3 * 13.5, "정령이 꼬인 적이 쓰러지면 카드 셋")
	await _arm("duo_swift_cards")
	a = _foe(6)
	_dash()
	_secs(0.3)
	_near(_lost(a), 2 * 12.6, "대쉬를 마치면 카드 둘")
	await _arm("duo_cards_soul")
	a = _foe(3)
	a.hp = 1.0
	_hit(a, 10.0)
	_near(game.lisha.veil_time, 1.2, "쓰러뜨리면 숨음")


## 이스카제나와 다른 사람의 융합 유물
func _duos_soul() -> void:
	await _arm("duo_storm_soul")
	var a := _foe(3)
	var b := _foe(3, 2)
	_hit(a, 10.0, ["attack"])
	_near(_lost(b), 0.0, "멀쩡하면 튀지 않음")
	game.lisha.hp = 40.0
	_hit(a, 10.0, ["attack"])
	_near(_lost(b), 11.7, "절반 아래면 번개")
	await _arm("duo_tide_soul")
	a = _foe(3)
	b = _foe(3, 1.8)
	game.event("shove", {"target": a, "pos": a.position})
	_near(_lost(a), 21.6, "밀쳐 낸 적")
	_near(_lost(b), 21.6, "그 주변")
	await _arm("duo_bond_soul")
	_near(game.mods.stat("damage_taken", 1.0, {"game": game}), 1.0, "멀쩡하면 그대로")
	game.lisha.hp = 35.0
	_near(game.mods.stat("damage_taken", 1.0, {"game": game}), 0.8, "덜 다침")
	_near(game.mods.stat("magic_damage", 1.0, {"game": game}), 1.5, "막기 반격")
	await _arm("duo_mirage_soul")
	a = _foe(3)
	_hit(a, 10.0, ["attack"])
	_check(not a.statuses.has("weak"), "멀쩡하면 약화시키지 않음")
	game.lisha.hp = 40.0
	_hit(a, 10.0, ["attack"])
	_has(a, "weak", "절반 아래면")
	_near(_hit(a, 10.0, ["attack"]), 12.0, "약화된 적")
	await _arm("duo_debt_soul")
	a = _foe(3)
	b = _foe(3, 2)
	Status.add(game, a, "debt", 10.0)
	a.hp = 1.0
	_hit(a, 10.0)
	_near(_lost(b), 36.0, "채무가 남은 적이 쓰러지면")
	await _arm("duo_edge_soul")
	_near(game.mods.stat("crit", 0.0, {"game": game}), 0.0, "멀쩡하면 없음")
	game.lisha.hp = 40.0
	_near(game.mods.stat("crit", 0.0, {"game": game}), 0.12, "절반 아래")
	game.lisha.hp = 20.0
	_near(game.mods.stat("crit", 0.0, {"game": game}), 0.24, "25% 아래")
	await _arm("duo_swift_storm")
	a = _foe(3)
	_dash()
	_secs(0.5)
	_near(_lost(a), 3 * 10.8, "대쉬 뒤 번개 세 번")
	await _arm("duo_swift_edge")
	game.event("evade", {"pos": game.lisha.position})
	_near(game.mods.stat("attack_crit", game.mods.stat("crit", 0.0)), 0.25, "피하면 치명타 +25%")
	await _arm("duo_swift_bond")
	_dash()
	_near(game.lisha.over, 4.0, "대쉬 뒤 보호막")
	await _arm("duo_swift_soul")
	a = _foe(2)
	game.event("evade", {"pos": Vector3.ZERO})
	_near(_lost(a), 27.0, "피하면 영혼이 몰려옴")
	await _arm("duo_venom_soul")
	game.lisha.hp = 50.0
	a = _foe(3)
	Status.add(game, a, "hangover", 1.0)
	a.hp = 0.5
	_hit(a, 10.0)
	_near(game.lisha.hp, 51.0, "회복")
	await _arm("duo_frost_soul")
	a = _foe(3)
	b = _foe(3, 2)
	Status.add(game, a, "chill", 0.0)
	a.hp = 0.5
	_hit(a, 10.0)
	_check(int(b.statuses.get("chill", {}).get("stacks", 0)) == 3, "정령이 옮아 감")


func _swing_ticks() -> int:
	game.input.held[&"attack"] = true
	_step()
	game.input.release_all()
	for i in 60:
		if game.lisha.state != Lisha.State.ATTACK:
			return i
		_step()
	return 60


func _walk() -> float:
	# 방의 기둥과 지형은 무작위이므로 치우고 잰다
	Arena.pillars.clear()
	game.terrain.build([])
	game.lisha.position = Vector3.ZERO
	# 전투가 없으면 걸음이 1.4배이므로 전투 중의 걸음을 잰다
	var phase := game.phase
	game.phase = Game.Phase.FIGHT
	game.input.held[&"move_right"] = true
	_secs(1.0)
	game.input.release_all()
	game.phase = phase
	return game.lisha.position.x


func _swift() -> void:
	await _lab()
	var plain := _swing_ticks()
	await _arm("swift_strike", [], 3)
	var fast := _swing_ticks()
	_between(float(plain) / fast, 1.25, 1.55, "공격 속도 +40%% (%d → %d틱)" % [plain, fast])
	await _arm("swift_throw")
	_press_key(&"skill_q", 7.0 / 60.0)
	_near(game.lisha.q_cooldown, 4.55, "Q 대기", 0.03)
	await _arm("swift_guard")
	game.input.held[&"guard"] = true
	_secs(0.1)
	game.input.release_all()
	# 짧게 눌러도 저스트 가드의 시간만큼은 방패를 들고 있다가 내린다
	_secs(1.0)
	game.lisha.guard_gauge = 0.0
	game.lisha.guard_rest = 0.0
	_secs(1.0)
	_near(game.lisha.guard_gauge, 42.0 / 0.8, "막기 게이지가 빨리 참", 1.5)
	await _arm("swift_haste")
	_near(_walk(), 7.2, "이동 +20%", 0.05)
	await _arm("swift_sprint")
	_dash()
	_near(game.mods.stat("move_speed", 6.0), 9.0, "가속")
	_near(_hurt(10.0), 7.0, "받는 피해 -30%")
	await _arm("swift_reflex")
	_press_key(&"dash", 0.25)
	var z := game.lisha.position.z
	_dash()
	_check(game.lisha.position.z > z + 3.0, "대쉬 2연속")
	await _arm("swift_evasion")
	var dodged := 0
	for i in 1000:
		game.lisha.invuln = 0.0
		game.lisha.hp = 100.0
		dodged += int(game.combat.apply(game.lisha, 1.0, "hurt", Vector3.ZERO) == "dodged")
	_between(dodged / 1000.0, 0.07, 0.13, "회피")
	await _arm("swift_rally")
	_hurt(20.0)
	_secs(0.15)
	_press_key(&"dash", 0.1)
	_near(game.lisha.hp, 86.0, "30% 되찾음")
	await _arm("swift_return")
	_press_key(&"skill_q", 7.0 / 60.0)
	var hover := 0
	for i in 200:
		_step()
		hover += int(game.shield.state == Shield.State.HOVER)
	_between(hover / 60.0, 1.5, 1.62, "머무는 시간 1.56초")
	await _arm("swift_flight")
	game.lisha.position = Vector3(0, 0, -6)
	game.input.cursor_override = Vector3(0, 0, 9)
	_press_key(&"skill_q", 0.8)
	_near(game.shield.position.z, -6.0 + 10.35, "거리 +15%", 0.05)
	_near(game.mods.stat("throw_speed", 22.0), 25.3, "속도")
	_near(game.mods.stat("throw_range", 9.0), 10.35, "거리")
	await _arm("swift_hustle")
	game.event("room_start", {"kind": "fight"})
	_check(run.state.credits == 10, "크레딧 10")
	await _arm("swift_favor", ["storm_call"])
	game.phase = Game.Phase.FIGHT
	_secs(2.1)
	_near(run.state.call, 0.1, "2초마다 0.05칸")
	await _arm("swift_wind", ["storm_call"])
	_call()
	_near(game.mods.stat("move_speed", 6.0), 7.8, "이동 +30%")
	_near(game.mods.stat("dodge", 0.0), 0.3, "회피 +30%")
	await _arm("swift_delivery", ["swift_haste"])
	_step()
	_near(_hit(_foe(3), 10.0), 11.0, "이속 20%의 50%")
	# 희귀보다 낮게는 나오지 않는 여섯 개
	await _arm("swift_scoop")
	_check(game.mods.find("relic", "swift_scoop")["rarity"] == 1, "가장 낮은 등급이 희귀")
	game.event("room_start", {"kind": "fight"})
	_near(_hit(_foe(3), 10.0), 12.5, "들어선 뒤 +25%")
	_secs(10.1)
	_near(_hit(_foe(3), 10.0), 10.0, "10초 뒤에는 끝남")
	await _arm("swift_follow")
	game.lisha.q_cooldown = 4.0
	game.lisha.e_cooldown = 9.0
	game.event("kill", {"target": _foe(3), "pos": Vector3.ZERO})
	_check(is_equal_approx(game.lisha.q_cooldown, 3.4) and is_equal_approx(game.lisha.e_cooldown, 8.4), "쓰러뜨리면 0.6초")
	await _arm("swift_double")
	var twice := 0
	var soft := _foe(3)
	for i in 1000:
		soft.hp = 1000.0
		twice += int(_hit(soft, 10.0, ["attack"]) > 15.0)
	_between(twice / 1000.0, 0.11, 0.19, "한 번 더 들어갈 확률")
	await _arm("swift_flash")
	var near := _foe(1.5)
	_dash()
	_near(_lost(near), 18.0, "떠난 자리의 플래시")
	_check(near.stun > 0.0, "멈춤")
	await _arm("swift_relay")
	_dash()
	_near(_hit(_foe(3), 10.0, ["attack"]), 13.0, "대쉬 뒤 기본 공격 +30%")
	_near(_hit(_foe(3), 10.0, ["q"]), 10.0, "다른 기술은 그대로")
	await _arm("swift_source")
	_near(_hurt(10.0), 10.0, "처음 맞은 것은 그대로")
	_near(_hurt(10.0), 7.0, "그 뒤 3초 동안 -30%")
	await _arm("swift_marathon_legend")
	_near(game.mods.stat("attack_speed", 1.0), 1.25, "공격 속도 +25%")
	_near(game.mods.stat("e_cooldown", 10.0), 8.0, "E 가속 25")
	await _arm("swift_shot_legend")
	game.event("evade", {"pos": game.lisha.position})
	_near(game.mods.stat("attack_crit", 0.0), 1.0, "다음 공격은 치명타")
	for i in 4:
		game.event("swing", {"step": 1, "dir": Vector3.FORWARD})
	_near(game.mods.stat("attack_crit", 0.0), 0.0, "세 번을 쓰면 끝남")
	await _arm("swift_recall_legend")
	_press_key(&"skill_q", 7.0 / 60.0)
	_near(game.lisha.q_cooldown, 3.45, "Q 가속 45", 0.03)
	hover = 0
	for i in 100:
		_step()
		hover += int(game.shield.state == Shield.State.HOVER)
	_check(hover <= 1, "머물지 않음")
	await _arm("swift_news_legend")
	var a := _foe(5)
	_step()
	_near(_hit(a, 10.0), 10.0, "방패가 손에 있음")
	game.shield.throw_shield(Vector3(-1, 0, 0))
	_near(_hit(a, 10.0), 15.0, "+50%")


## 저주 한 가지를 재고, 정해진 전투 수 뒤에 짝지은 축복으로 바뀌는지 본다
func _curse(id: String, fights: int, measure: Callable, expected: float) -> void:
	await _lab()
	section = id
	tested[id] = true
	run.change_mods(func() -> void: game.mods.attach("relic", id, {"then": "far_rest_bless"}))
	_near(measure.call(), expected, "저주", 0.06)
	for i in fights - 1:
		game.mods.encounter_done()
	_check(not game.mods.find("relic", id).is_empty(), "아직 저주")
	game.mods.encounter_done()
	_check(game.mods.find("relic", id).is_empty() and not game.mods.find("relic", "far_rest_bless").is_empty(), "축복으로 바뀜")


func _far() -> void:
	var lost_hp := func(action: Callable) -> float:
		action.call()
		return 100.0 - game.lisha.hp
	await _curse("far_edge", 3, func() -> float: return _hurt(10.0), 12.0)
	await _curse("far_trap", 4, func() -> float: return _hurt(10.0, null, ["unblockable", "trap"]), 40.0)
	await _curse("far_frail", 3, func() -> float: return game.lisha.max_hp(), 70.0)
	for item: Array in [["far_attack_cost", "attack_speed", 0.5, _attack], ["far_q_cost", "throw_cooldown", 1.5, _throw], ["far_guard_cost", "guard_cooldown", 1.5, _guard], ["far_dash_cost", "dash_cooldown", 1.5, _dash]]:
		await _curse(item[0], 3, func() -> float: return game.mods.stat(item[1], 1.0), item[2])
		_near(lost_hp.call(item[3]), 0.0, "먼 빛의 저주로 체력을 잃지 않음")
	await _curse("far_slow", 3, _walk, 3.6)
	await _curse("far_short", 4, func() -> float:
		_dash()
		return game.lisha.position.z, 2.6)
	await _curse("far_crowd", 3, func() -> float: return run._scale({"kind": "fight"}), 1.4)
	var cases := {"far_edge_bless": [["attack"], 11.0], "far_attack_bless": [["attack"], 13.5], "far_q_bless": [["q"], 14.5],
		"far_magic_bless": [["magic"], 13.5], "far_dash_bless": [["dash"], 15.0], "far_fresh_bless": [["e"], 14.0], "far_back_bless": [["e"], 17.0]}
	for id: String in cases:
		await _arm(id)
		var tags: Array[String] = []
		tags.assign(cases[id][0])
		_near(_hit(_foe(3), 10.0, tags), cases[id][1], "축복 피해")
	await _arm("far_vital_bless")
	_near(game.lisha.max_hp(), 135.0, "최대 체력")
	await _arm("far_fortune_bless")
	_near(game.mods.stat("rare_chance", 0.1), 0.25, "희귀 확률")
	await _arm("far_riches_bless")
	run.give({"type": "credits", "amount": 100}, Callable())
	_check(run.state.credits == 140, "크레딧 +40%")
	await _arm("far_rest_bless")
	game.lisha.hp = 50.0
	run._cleared()
	_near(game.lisha.hp, 55.0, "전투 끝 회복")
	await _arm("far_revive_bless")
	game.event("room_start", {"kind": "fight"})
	game.event("room_start", {"kind": "fight"})
	_check(run.state.revives == 1, "보류 +1, 한 번만")


func _parts() -> void:
	await _lab()
	var a := _foe(3.6)
	_attack()
	_near(_lost(a), 0.0, "개조 전에는 닿지 않음")
	await _arm("wide_sweep")
	a = _foe(3.6)
	_attack()
	_near(_lost(a), 11.0, "거리 +25%")
	_near(game.mods.stat("attack_angle", 120.0), 150.0, "각도 +30")
	_near(_hit(a, 10.0, ["attack", "step3"]), 12.0, "3타 +20%")
	await _arm("dash_shock")
	a = _foe(5)
	_dash()
	_near(_lost(a), 17.0, "대쉬 충격")
	await _arm("rush_wave")
	a = _foe(6.5)
	_leap()
	_near(_lost(a), 36.0, "충격파")
	await _arm("ricochet")
	a = _foe(4)
	var b := _foe(4, 3)
	var c := _foe(2, 3.5)
	_throw()
	for enemy: Enemy in [a, b, c]:
		_near(_lost(enemy), 20.0, "도탄", 0.05)
	_near(game.mods.stat("throw_speed", 22.0), 26.4, "속도 +20%")
	await _arm("catch_blast")
	a = _foe(0, 2.5)
	_press_key(&"skill_q", 3.0)
	_near(_lost(a), 23.0, "회수 폭발")
	await _arm("breaker_rush")
	a = game.spawn_enemy("robot+", Vector3(0, 0, 2))
	a.stun = 1.0e6
	_leap()
	_near(a.armor, 0.0, "18×5가 방어구 45를 깸")
	await _arm("quick_return")
	_press_key(&"skill_q", 7.0 / 60.0)
	_near(game.lisha.q_cooldown, 2.5, "대기 절반", 0.03)
	await _arm("perfect_rush")
	a = _foe(2)
	_guard()
	_leap()
	_near(_lost(a), 54.0, "막은 뒤 돌진 3배")
	await _arm("heavy_throw")
	a = _foe(4)
	_throw()
	_near(_lost(a), 60.0, "나가는 방패 3배")
	_near(game.mods.stat("throw_cooldown", 5.0), 7.0, "대기 +40%")
	await _arm("throw_empower")
	a = _foe(3)
	game.shield.throw_shield(Vector3(-1, 0, 0))
	_near(_hit(a, 10.0, ["attack", "step2"]), 18.0, "2타 +80%")
	_secs(3.1)
	_near(_hit(a, 10.0, ["attack", "step2"]), 10.0, "3초 뒤")
	await _arm("block_empower")
	a = _foe(5)
	_guard()
	_near(_hit(a, 10.0), 12.0, "피해 +20%")
	_near(game.mods.stat("move_speed", 6.0), 7.2, "이속 +20%")
	await _arm("ram")
	a = _foe(2)
	b = _foe(2, 1.6)
	_leap()
	_near(_lost(a), 54.0, "돌진 3배")
	_near(_lost(b), 54.0, "넓은 돌진")


# --- 선택지 규칙 ---

func _fresh(seed_value: int = 1, relics: Array = []) -> RunState:
	var state := _state(seed_value)
	state.locked = []
	for id: String in relics:
		state.mods.attach("relic", id)
	return state


func _ids(offers: Array) -> Array:
	return offers.map(func(o: Dictionary) -> String: return o["id"])


## 스크립트 하나 또는 폴더 하나의 글을 모두 읽는다
func _source(path: String, skip: Array = []) -> String:
	if path.ends_with(".gd"):
		return FileAccess.get_file_as_string(path)
	var out := ""
	for file in DirAccess.get_files_at(path):
		if file.ends_with(".gd") and not file in skip:
			out += FileAccess.get_file_as_string(path + "/" + file)
	for folder_name in DirAccess.get_directories_at(path):
		if not folder_name in skip:
			out += _source(path + "/" + folder_name, skip)
	return out


## 다른 모험가의 기술에만 듣는 유물이 나오지 않는다: 유물이 바꾸는 수치를 그 모험가가 정말 읽고, 글에 남의 물건이 없다
func _fits_all() -> void:
	const COMMON := ["attack", "q", "magic", "dash", "e", "call"]
	var shared := _source("res://scripts", ["heroes", "lisha.gd", "shield.gd", "extra_shields.gd", "storm_disc.gd", "data"])
	var own := {}
	for hero: String in Heroes.ALL:
		own[hero] = _source(Heroes.ALL[hero]["script"]) + (_source("res://scripts/shield.gd") if hero == "lisha" else "")
	var sizes: Array = []
	for data: Dictionary in Relics.ALL.values():
		for spec: Dictionary in data.get("on", []):
			sizes.append(spec.get("size", ""))
	for hero: String in Heroes.ALL:
		Words.hero = hero
		var count := 0
		for id: String in Relics.ALL:
			var data: Dictionary = Relics.ALL[id]
			if not Offers.fits(hero, data):
				continue
			count += 1
			for spec: Dictionary in data.get("stats", []):
				var stat: String = spec["stat"]
				var known: bool = shared.contains('"%s"' % stat) or own[hero].contains('"%s"' % stat) or stat in sizes
				for slot: String in COMMON:
					known = known or stat == slot + "_damage" or stat == slot + "_crit"
				# 상태 이상과 돈은 이름을 이어 붙여 읽는다(debt + _time, shard + _gain)
				known = known or Status.DEFS.has(stat.get_slice("_", 0)) or stat in ["credit_gain", "shard_gain", "part_gain"]
				_check(known, "%s에게 통하지 않는 유물: %s (%s)" % [hero, id, stat])
				# 머무는 시간을 말하는 유물은 방패의 것뿐이다
				_check(stat != "hover_time" or hero == "lisha", "%s에게 해로운 유물: %s" % [hero, id])
			var text: String = data["name"] + " " + Mods.describe(data, {"level": 1, "data": data})
			_check(ResourceLoader.exists(Offers.icon(hero, data)), "%s: 그림이 없는 유물 %s" % [hero, id])
			# 레벨을 올릴 수 있는 유물은 올릴 때마다 카드의 숫자가 달라진다
			if hero == "lisha" and data.get("levels", true):
				for level in range(1, 4):
					_check(Mods.describe(data, {"level": level, "data": data}) != Mods.describe(data, {"level": level + 1, "data": data}), "레벨을 올려도 글이 같은 유물: %s %d" % [id, level])
			# 유물의 이름은 준 사람의 말이라 그 사람의 기술이 나와도 된다. 설명은 받은 사람의 기술로 적는다
			text = text.trim_prefix(data["name"])
			for foreign: String in ["방패", "볼트", "덩굴", "가시 화원", "드론", "어검", "실프", "실피"]:
				_check(not text.contains(foreign) or str(Heroes.ALL[hero]["words"].values()).contains(foreign), "%s의 카드에 남의 기술: %s" % [hero, text])
		var state := _fresh(1)
		state.hero = hero
		for line: String in Relics.LINES:
			_check(Offers.has_offer(state, line), "%s: 나올 것이 있는 계열 %s" % [hero, line])
			for i in 150:
				var offers := Offers.roll(state, line, false, state.rng)
				if offers.size() != 3 or not offers.all(func(o: Dictionary) -> bool: return Offers.fits(hero, Relics.ALL[o["id"]])):
					_check(false, "%s: 맞지 않는 선택지 %s" % [hero, str(_ids(offers))])
					break
		print("  %s: 유물 %d / %d" % [hero, count, Relics.ALL.size()])
	# 신속을 거의 다 가져도 선택지에 맞지 않는 것이 끼지 않는다
	for hero: String in Heroes.ALL:
		var state := _fresh(2, ["swift_strike", "swift_throw", "swift_guard", "swift_haste", "swift_sprint", "swift_reflex", "swift_evasion", "swift_rally"])
		state.hero = hero
		var seen := {}
		for i in 400:
			for id: String in _ids(Offers.roll(state, "swift", false, state.rng)):
				seen[id] = true
		_check(seen.has("swift_return") == (hero == "lisha") and seen.has("swift_recall_legend") == (hero == "lisha"), "%s: 방패 유물" % hero)
		_check(seen.has("swift_flight") == (hero in ["lisha", "baekha", "louis"]), "%s: 날아가는 기술의 유물" % hero)
	Words.hero = "lisha"


## 재사용 대기시간은 스킬 가속으로만 줄어든다. 모두 모아도 0이 되지 않고, 쌓을수록 줄어드는 폭이 작아진다
func _haste() -> void:
	var tables := ["relic", "upgrade", "keepsake", "recorder", "contract", "form", "vending", "item", "own", "brew", "kit", "resonance", "awaken", "zenith"].map(func(source: String) -> Dictionary: return Catalog.table(source))
	tables.append(Steps.ALL)
	for data: Dictionary in tables + [Pacts.GAINS, Pacts.COSTS]:
		for id: String in data:
			for spec: Dictionary in _specs(data[id]):
				if Mods.HASTE.has(spec["stat"]):
					var entry := {"data": data[id], "level": 5, "rarity": 3, "stacks": 1}
					_check(Mods.value(spec.get("add", 0.0), entry) >= 0.0 and Mods.value(spec.get("flat", 0.0), entry) >= 0.0 and Mods.value(spec.get("mul", 1.0), entry) >= 1.0, "대기시간을 곧바로 줄이지 않음: " + id)
	var mods := Mods.new()
	var last := 5.0
	var step := INF
	for i in 12:
		mods.attach_data("test", str(i), {"stats": [{"stat": "q_haste", "flat": 50}]})
		var now := mods.stat("throw_cooldown", 5.0)
		if i < 10:
			_check(now < last and last - now < step, "가속 %d: %.2f초. 줄어드는 폭이 앞보다 작음" % [(i + 1) * 50, now])
			step = last - now
		else:
			_near(now, 5.0 / 6.0, "500에서 멈춤", 0.001)
		last = now
	# 실제로 있는 것을 모두 모은다
	for title: String in Mods.HASTE:
		var all := Mods.new()
		for source in tables.size():
			for id: String in tables[source]:
				var stats := _specs(tables[source][id]).filter(func(s: Dictionary) -> bool: return s["stat"] == Mods.HASTE[title])
				if not stats.is_empty():
					all.attach_data("t%d" % source, id, {"show": tables[source][id].get("show", {}), "stats": stats.map(func(s: Dictionary) -> Dictionary: return {"stat": s["stat"], "flat": s["flat"]})}, {"rarity": 3, "level": 5})
		var left := all.stat(title, 10.0)
		_check(left >= 10.0 / 6.0 - 0.001 and left < 10.0, "%s을(를) 모두 모아도 남음: %.2f초 (가속 %d)" % [title, left, roundi(all.haste(title))])
		print("모두 모은 가속 %s %d → 10초가 %.2f초" % [title, roundi(all.haste(title)), left])


static func _specs(data: Dictionary) -> Array:
	var out: Array = data.get("stats", []).duplicate()
	for on: Dictionary in data.get("on", []):
		if on.get("data") is Dictionary:
			out.append_array(_specs(on["data"]))
	return out


## 화면의 글: 조사가 맞고, 메모처럼 끊기지 않고, 빈칸이 남지 않는다
func _t_words() -> void:
	_haste()
	_fits_all()
	for gain: String in Pacts.GAINS:
		for hero: String in Heroes.ALL:
			Words.hero = hero
			var text := Mods.fill(Pacts.GAINS[gain]["text"])
			_check(text.ends_with("다.") and not text.contains("{"), "%s의 계약 %s: %s" % [hero, gain, text])
			if gain == "second_passion":
				_check(text.contains("길어집니다") == (hero in ["lisha", "bryn", "rubelia"]), "E가 이어지는 사람에게만: " + text)
	Words.hero = "lisha"
	_check(Words.josa("방패을(를) 드론은(는) 30(으)로 7(으)로 볼트(으)로 검이(가)") == "방패를 드론은 30으로 7로 볼트로 검이", "조사: " + Words.josa("방패을(를) 드론은(는) 30(으)로 7(으)로 볼트(으)로 검이(가)"))
	_check(Words.notes("서늘한 바람").is_empty() and Words.notes("채무를 지웁니다.").size() == 1, "용어 풀이")
	for hero: String in Heroes.ALL:
		Words.hero = hero
		for source: String in ["relic", "upgrade", "keepsake", "recorder", "contract", "form", "vending", "item"]:
			var table := Catalog.table(source)
			for id: String in table:
				var text := Mods.describe(table[id], {"level": 1, "data": table[id]})
				_check(text.ends_with("다.") and not text.contains("{") and not text.contains("(를)") and not text.contains("(으)") and not text.contains("(가)"), "%s의 글 %s: %s" % [hero, id, text])
	Words.hero = "lisha"


func _t_offers() -> void:
	# 호감도에 따라 열리는 유물
	var shut := Companions.locked(Save.new("user://test_locks.json"))
	_check(shut.size() == Relics.LOCKS.size() and shut.all(func(id: String) -> bool: return Relics.ALL.has(id)), "처음에는 %d개가 잠김" % shut.size())
	var tight := _fresh(5, ["storm_attack", "storm_bounce"])
	tight.locked = shut
	var got := {}
	for i in 1500:
		for id: String in _ids(Offers.roll(tight, "storm", false, tight.rng)):
			got[id] = true
	_check(got.size() > 4 and not got.keys().any(func(id: String) -> bool: return id in shut), "잠긴 유물은 나오지 않음")
	var friend := Save.new("user://test_locks.json")
	var rose := 0
	for i in 24:
		rose += 1 if Companions.help(friend, "louis") else 0
	_check(rose == 4 and Companions.level(friend, "louis") == 4 and not "storm_legend" in Companions.locked(friend) and "tide_legend" in Companions.locked(friend), "유물 6개마다 호감도 1")
	var mods := Mods.new()
	Companions.attach_aids(friend, mods)
	_check(mods.of_source("aid").size() == 1 and is_equal_approx(mods.stat("call_gain", 1.0), 1.16), "영구 지원")
	for who: String in Companions.AIDS:
		_check(Companions.line_of(who) != "" and AidLines.ALL[who]["give"].size() == 4 and AidLines.ALL[who]["own"].size() == 3, "유물의 주인: " + who)
		for at in [1, 2, 3, 4]:
			_check(Companions.opened(who, at) != "" and not Companions.opened(who, at).contains("%"+"s"), "호감도 %d에서 열리는 것: %s" % [at, who])
		for pool: String in AidLines.ALL[who]:
			for line: Array in AidLines.ALL[who][pool]:
				_check(line[0] in Portraits.MOODS or line[0] == Portraits.OWN[who], "표정: %s %s" % [who, line[0]])
	# 빈 칸 우선
	for i in 200:
		var state := _fresh(i)
		var offers := Offers.roll(state, "storm", false, state.rng)
		if offers.size() != 3 or not offers.all(func(o: Dictionary) -> bool: return Relics.ALL[o["id"]].get("slot", "") in Offers.PRIORITY):
			_check(false, "첫 선택지는 칸 유물: %s" % str(_ids(offers)))
			break
	# 선행 조건: 모든 유물에 대해, 선택지에 나온 것은 조건을 채운 것뿐이고 채우면 나온다
	var needy := 0
	for id: String in Relics.ALL:
		var data: Dictionary = Relics.ALL[id]
		if not data.has("needs"):
			continue
		needy += 1
		var held: Array = data["needs"].map(func(group: Array) -> String: return group[0])
		var state := _fresh(needy, held)
		var bare := _fresh(needy)
		var found := false
		for i in 600:
			found = found or _ids(Offers.roll(state, data["line"], false, state.rng)).has(id)
			if i < 100 and _ids(Offers.roll(bare, data["line"], false, bare.rng)).has(id):
				_check(false, "선행 없이 나옴: " + id)
				break
			if found and i >= 100:
				break
		_check(found, "선행을 채우면 나옴: " + id)
		if data.has("line2"):
			var other := false
			for i in 600:
				other = other or _ids(Offers.roll(state, data["line2"], false, state.rng)).has(id)
				if other:
					break
			_check(other, "이중은 다른 계열에서도 나옴: " + id)
	_check(needy > 50, "선행이 있는 유물 %d" % needy)
	# 교환
	var state := _fresh(3, ["storm_attack"])
	state.mods.find("relic", "storm_attack")["level"] = 3
	var swaps := 0
	var sample: Dictionary = {}
	for i in 4000:
		for offer: Dictionary in Offers.roll(state, "debt", false, state.rng):
			if offer["replace"] != "":
				swaps += 1
				sample = offer
	_between(swaps / 4000.0, 0.08, 0.12, "교환 확률")
	_check(sample.get("id") == "debt_attack" and sample["rarity"] == 1 and sample["level"] == 3, "교환: 등급 +1, 레벨 유지 %s" % sample)
	Offers.apply(state, sample)
	_check(state.mods.find("relic", "storm_attack").is_empty() and state.mods.find("relic", "debt_attack")["level"] == 3, "바뀜")
	state.mods.find("relic", "debt_attack")["rarity"] = 2
	for i in 400:
		for offer: Dictionary in Offers.roll(state, "tide", false, state.rng):
			if offer["replace"] != "":
				_check(offer["rarity"] == 3, "영웅의 교환은 전승")
				i = 400
	# 등급 확률 1만 번
	for item: Array in [["storm", 0.10, 0.05], ["swift", 0.10, 0.05]]:
		var seen := [0, 0, 0]
		state = _fresh(7)
		for i in 10000:
			seen[Offers.roll_rarity(state, false, state.rng, item[0])] += 1
		_near(seen[1] / 10000.0, item[1], "%s 희귀 확률" % item[0], 0.01)
		_near(seen[2] / 10000.0, item[2], "%s 영웅 확률" % item[0], 0.007)
		print("  %s 1만 번: 일반 %d, 희귀 %d, 영웅 %d" % [item[0], seen[0], seen[1], seen[2]])
	# 전설: 조건을 채운 1개가 12%
	state = _fresh(9, ["bond_riposte", "bond_attack"])
	var legends := 0
	for i in 10000:
		legends += int(_ids(Offers.roll(state, "bond", false, state.rng)).has("bond_legend"))
	_near(legends / 10000.0, 0.12, "전설 확률", 0.012)
	print("  전설 1만 번: %d" % legends)
	# 레벨
	var levels := {"mirage_dash": [20.0, 36.0, 47.2], "debt_q": [60.0, 80.4, 94.68], "storm_attack": [10.0, 12.0, 14.0]}
	for id: String in levels:
		for level in 3:
			var data: Dictionary = Relics.ALL[id]
			_near(Mods.value(data["show"]["d"], {"level": level + 1, "rarity": 0, "data": data}), levels[id][level], "%s 레벨 %d" % [id, level + 1])
	_near(Mods.value({"rarity": [10], "pom": 0.4}, {"level": 20}) - Mods.value({"rarity": [10], "pom": 0.4}, {"level": 19}), 1.0, "증가 하한 0.1")
	await _lab()
	game.mods.attach("relic", "debt_q")
	run.state.mods = game.mods
	ui.hold = true
	run.give({"type": "resonance", "amount": 2}, Callable())
	ui.asked[-1]["on_pick"].call(0)
	var enemy := _foe(3)
	_hit(enemy, 10.0, ["q"])
	_secs(1.2)
	_near(_lost(enemy), 10.0 + 94.68 * 0.45, "연마석 +2가 전투에 반영")
	# 먼 빛: 저주와 축복의 짝, 저장
	state = _fresh(11)
	var far := Offers.roll(state, "far", false, state.rng)
	_check(far.size() == 3 and far.all(func(o: Dictionary) -> bool: return o.has("then") and o["then"] != "far_revive_bless"), "저주 3개와 짝")
	Offers.apply(state, far[0])
	var again := RunState.from_dict(state.to_dict())
	_check(again.mods.find("relic", far[0]["id"]).get("then") == far[0]["then"], "짝이 저장됨")
	_check(Offers.card(state, far[1])["text"].contains("그 뒤로는"), "카드에 축복 설명")
	# 도우미는 탐사마다 여섯 명, 그 사람들의 유물만 나온다
	var met := {}
	for i in 40:
		state = _fresh(900 + i)
		var twin := RunState.new()
		twin.start(900 + i)
		_check(state.helpers.size() == 6 and state.helpers == twin.helpers and not state.helpers.any(func(l: String) -> bool: return state.helpers.count(l) > 1), "같은 씨앗이면 같은 여섯 명")
		_check(Offers.lines(state).all(func(l: String) -> bool: return l in state.helpers) and Offers.lines(state).size() == 6 - int("swift" in state.helpers), "여섯 명의 유물만")
		for line: String in state.helpers:
			met[line] = true
	_check(met.size() == 11, "누구든 도우미가 될 수 있음: %d" % met.size())
	_check(RunState.from_dict(state.to_dict()).helpers == state.helpers, "도우미가 저장됨")
	# 고정한 조력자는 언제나 맨 앞에 있고, 나머지는 고정하지 않았을 때와 같다
	for who: String in Companions.AIDS:
		var line := Companions.line_of(who)
		for i in 12:
			var plain := RunState.new()
			plain.start(700 + i)
			var vowed := RunState.new()
			vowed.start(700 + i, who)
			var rest := plain.helpers.filter(func(l: String) -> bool: return l != line).slice(0, 5)
			_check(plain.pinned == "" and vowed.pinned == line and vowed.helpers == [line] + rest and vowed.rng.state == plain.rng.state, "%s 고정, 씨앗 %d" % [who, 700 + i])
	var kept := RunState.new()
	kept.start(5, "louis")
	_check(RunState.from_dict(kept.to_dict()).pinned == kept.pinned, "고정한 사람이 저장됨")
	# 소지품이 부르는 사람은 여섯 명에 없어도 나온다
	var absent: String = ["storm", "tide", "bond", "debt", "mirage", "edge", "venom"].filter(func(l: String) -> bool: return not l in state.helpers)[0]
	for id: String in Keepsakes.ALL:
		if Keepsakes.ALL[id].get("line", "") == absent:
			state.mods.attach("keepsake", id, {"level": 1})
			_check(absent in Offers.lines(state), "소지품이 부른 사람의 유물: " + absent)
			break


# --- 무작위 조합 ---

func _t_soak() -> void:
	var slowest := 0.0
	var total := 0.0
	var ids: Array = Relics.ALL.keys()
	var parts: Array = Upgrades.ALL.keys()
	for seed_value in range(soak_range[0], soak_range[1] + 1):
		await _start(seed_value)
		var rng := RandomNumberGenerator.new()
		rng.seed = seed_value * 977
		var pool := ids.duplicate()
		var held: Array = []
		for i in 15:
			held.append(pool.pop_at(rng.randi_range(0, pool.size() - 1)))
		for id: String in held:
			game.mods.attach("relic", id, {"rarity": rng.randi_range(0, 3), "level": rng.randi_range(1, 4)})
		for i in 2:
			game.mods.attach("upgrade", parts[(seed_value + i * 5) % parts.size()])
		if Offers.in_slot(run.state, "call").is_empty():
			game.mods.attach("relic", Relics.CALLS[seed_value % 8])
		var region := seed_value % Regions.LAST
		game.waves.reset()
		run._fight(EncounterBuilder.build(region, rng.randi_range(3, 10), 1.2, int(seed_value % 4 == 0), game.fight_rng))
		var ticks := 0
		var most := 0
		while game.phase == Game.Phase.FIGHT and ticks < 60 * 90:
			ticks += 1
			_drive(ticks, rng)
			_step()
			most = maxi(most, int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)))
			if ticks % 600 == 0:
				await process_frame
		var left := game.enemies.size()
		_check(game.phase != Game.Phase.FIGHT, "시드 %d: 90초 안에 안 끝남 (남은 적 %d) %s" % [seed_value, left, held])
		_check(most < 2500, "시드 %d: 노드 %d" % [seed_value, most])
		slowest = maxf(slowest, ticks / 60.0)
		total += ticks / 60.0
	print("  전투 %d번, 평균 %.1f초, 최장 %.1f초" % [soak_range[1] - soak_range[0] + 1, total / (soak_range[1] - soak_range[0] + 1), slowest])


## 가장 가까운 적을 보고 모든 기술을 돌려 쓴다. 쓰러지지 않게 체력을 채운다
func _drive(ticks: int, rng: RandomNumberGenerator) -> void:
	var lisha := game.lisha
	lisha.hp = maxf(lisha.hp, 40.0)
	var best: Enemy = null
	for enemy: Enemy in game.enemies:
		if enemy.targetable and not enemy.dead and (best == null or Shapes.flat_distance(lisha.position, enemy.position) < Shapes.flat_distance(lisha.position, best.position)):
			best = enemy
	game.input.release_all()
	if best == null:
		return
	game.input.cursor_override = best.position
	game.input.cursor = best.position
	var away := Shapes.flat_dir(lisha.position, best.position, AHEAD)
	if Shapes.flat_distance(lisha.position, best.position) > 2.0:
		game.input.held[&"move_right" if away.x > 0.3 else &"move_left"] = absf(away.x) > 0.3
		game.input.held[&"move_down" if away.z > 0.3 else &"move_up"] = absf(away.z) > 0.3
	var phase := ticks % 180
	if phase > 140:
		game.input.held[&"guard"] = true
	else:
		game.input.held[&"attack"] = true
	for item: Array in [[&"skill_q", 90], [&"dash", 70], [&"skill_e", 400], [&"support", 200]]:
		if ticks % int(item[1]) == rng.randi_range(0, 20):
			game.input.pressed[item[0]] = true
