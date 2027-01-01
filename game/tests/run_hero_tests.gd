extends SceneTree
## 리샤 말고 여덟 모험가의 시험. 실패가 있으면 종료 코드 1.
## 자동 조종으로 같은 싸움을 되풀이해, 장비 형태와 개조 부품이 모두 실제로 무언가를 바꾸는지 본다.
## 실행: ... --headless --fixed-fps 60 --path game --script res://tests/run_hero_tests.gd [-- boden sirius]

const DELTA := 1.0 / 60.0
const SECONDS := 45.0
const BOT := preload("res://tests/hero_bot.gd")

var checks: int = 0
var failures: int = 0
var section: String = ""
var game: Game


class Stand extends RoomHost:
	var who: String
	var state := {"call": 0.0}

	func hero_id() -> String:
		return who

	func try_revive() -> float:
		return 60.0
## 요리를 다 먹은 뒤 머리 위에 떠 있는 글(아래부터). 불과 익힘이 없을 때의 수치
const TOLD := {
	"210": ["12초 동안 주는 피해 +26%, 공격 속도 +15%", "매콤달콤 꼬치"], "120": ["12초 동안 이동 속도 +20%, 공격 속도 +20%", "체력 10 회복", "따뜻한 스튜"], "030": ["체력 18 회복", "꿀단지 한 상"],
	"021": ["걸려 있던 나쁜 상태가 풀림", "12초 동안 받는 피해 -20%", "개운한 허브차"], "111": ["체력 7 회복", "특선 요리 한 그릇"]}



func _initialize() -> void:
	RunRules.scale = {}
	_go()


func _check(ok: bool, text: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("실패 [%s] %s" % [section, text])


func _go() -> void:
	await process_frame
	var only := OS.get_cmdline_user_args()
	if only.is_empty() or "guards" in only:
		section = "guards"
		for id: String in Heroes.ALL:
			await _guards(id)
		print("[guards] 끝")
	for id: String in Heroes.ALL:
		if id == "lisha" or (not only.is_empty() and not id in only):
			continue
		section = id
		_data(id)
		await _open(id)
		var odd := PoseCheck.bad(game.hero)
		_check(odd.is_empty(), "그림에 없는 장면: %s" % ", ".join(odd.slice(0, 3)))
		await _fight_all(id)
		await _own(id)
		await _walls(id)
		await _curtain(id)
		await _hush(id)
		print("[%s] 끝" % id)
	print("검사 %d개, 실패 %d개" % [checks, failures])
	OS.delay_msec(200)
	await process_frame
	quit(1 if failures > 0 else 0)


func _open(id: String, seed_value: int = 7) -> void:
	await _close()
	seed(seed_value)
	game = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	var host := Stand.new()
	host.who = id
	game.host = host
	host.game = game
	root.add_child(game)
	await process_frame
	game.set_physics_process(false)
	game.fight_rng.seed = seed_value
	game.mods.rng.seed = seed_value
	game.phase = Game.Phase.FIGHT


func _close() -> void:
	if game == null:
		return
	game.sfx.stop_all()
	game.host = null
	game.queue_free()
	game = null
	await process_frame


func _step(count: int = 1) -> void:
	for i in count:
		game._physics_process(DELTA)


func _dummy(at: Vector3, hp: float = 2000.0, kind: String = "robot") -> Enemy:
	var enemy := game.spawn_enemy(kind, at)
	enemy.max_hp = hp
	enemy.hp = hp
	enemy.cooldown = 999.0
	return enemy


# --- 공격을 금하는 명 ---

## 누구든 한 번만 공격해도, Q나 E를 한 번만 써도 어긴 것이 된다. 걷고 막고 대쉬하는 것은 괜찮다
func _hush(id: String) -> void:
	for key: StringName in [&"attack", &"skill_q", &"skill_e", &"guard", &"dash"]:
		await _open(id)
		game.load_room({"half": Vector2(14, 10)})
		var judge := game.spawn_enemy("grand_inquisitor", Vector3(0, 0, -3)) as Judge
		judge.speed = 0.0
		for item in judge.attacks:
			item.enabled = false
		judge.attacks[9]._bag.assign(["hush"])
		game.hero.position = Vector3(0, 0, 1)
		game.hero.invuln = 1.0e6
		game.input.cursor_override = judge.position
		judge.start_attack(judge.attacks[9])
		var had := game.hero.deeds
		var broken := false
		for i in 260:
			if judge.decree != null and judge.decree.live and i >= 140 and i % 30 == 0 and game.hero.deeds == had:
				game.input.pressed[key] = true
			_step()
			broken = broken or judge.current == judge.attacks[13]
		_check(broken == (game.hero.deeds > had) and (broken or key != &"attack") and not (broken and key in [&"guard", &"dash"]), "공격 금지: %s → %s (%d)" % [key, "벌" if broken else "그대로", game.hero.deeds - had])
		if key in [&"skill_q", &"skill_e"] and not broken:
			print("[%s] 공격 금지: %s를 쓰지 못함" % [id, key])


# --- 자료 ---

func _data(id: String) -> void:
	var data: Dictionary = Heroes.ALL[id]
	_check(data["skills"].size() == 4 and data["forms"].size() == 4, "기술 4개, 형태 4개")
	_check(["Q", "Q기술", "E", "나감", "나간곳"].all(func(k: String) -> bool: return data["words"].has(k)), "설명에 들어갈 이름 다섯 개")
	for key: String in ["attack", "guard", "q", "e"]:
		_check(ResourceLoader.exists("res://assets/icons/%s_%s.png" % [id, key]), "아이콘: " + key)
	_check(DotSheets.ALL.has("hero_" + id), "도트 그림")
	_check(Portraits.face(id) != null, "초상화")
	var own := Upgrades.ALL.values().filter(func(u: Dictionary) -> bool: return u["hero"] == id)
	var alone := own.filter(func(u: Dictionary) -> bool: return not u.get("party", false))
	_check(alone.size() == 12, "혼자서도 나오는 개조 12개: %d" % alone.size())
	for item: Dictionary in own + data["forms"].map(func(f: String) -> Dictionary: return Heroes.FORMS[f]):
		_check(not item["desc"].is_empty() and item["desc"].ends_with("."), "설명: " + item["name"])
	_check(Companions.REQUESTS.has(id) and Texts.SELF.has(id), "의뢰서와 돌아온 뒤의 말")


# --- 모든 형태와 개조가 싸움을 바꾸는가 ---

## 싸움은 네 가지: 0은 E를 자주 쓰고 약한 적이 많음, 나머지는 E가 제 속도이고 적과 움직임이 다름
func _fight(id: String, extra: Dictionary, way: int = 0) -> Dictionary:
	await _open(id, 7 + way)
	if not extra.is_empty():
		game.mods.attach_data(extra["source"], extra["id"], extra["data"], extra["options"])
	game.hero.reset()
	var bot: Object = BOT.new(game, "expert", 11 + way)
	bot.run = game.host
	bot.stay = way >= 4
	var trail := 0
	var spawn := RandomNumberGenerator.new()
	spawn.seed = 5 + way
	for i in int(SECONDS / DELTA):
		if i % 30 == 0:
			while game.enemies.size() < 6:
				var kind: String = ["robot", "robot", "drone", "katana", "robot+", "turret"][spawn.randi_range(0, 5)]
				var foe := game.spawn_enemy(kind, Vector3(spawn.randf_range(-7, 7), 0, spawn.randf_range(-5, 5)))
				foe.hp *= 4.0
				foe.max_hp *= 4.0
		# 다친 채로 싸우고 E를 자주 쓰게 해서 드문 효과도 보이게 한다
		if i % 300 == 0:
			game.hero.hp = 60.0
		game.hero.hp = maxf(game.hero.hp, 25.0)
		if way == 0:
			game.hero.e_cooldown = maxf(game.hero.e_cooldown - DELTA * 3.0, 0.0)
		bot.tick(DELTA)
		_step()
		game.hero.dead = false
		if i % 10 == 0:
			var total := 0.0
			for enemy: Enemy in game.enemies:
				total += enemy.hp + enemy.armor
			trail = hash([trail, total, game.hero.hp, game.hero.over, game.hero.position, game.hero.q_cooldown, game.hero.e_cooldown])
	var out := {"trail": trail, "taken": game.stats["taken"], "perfect": game.stats.get("perfect", 0), "actions": bot.actions.duplicate()}
	_screen()
	if OS.has_environment("SHOW"):
		print(extra.get("id", "-"), " ", out, " ", game.hero.get("ammo"), game.enemies.map(func(e: Enemy) -> String: return "%s %s %.0f %.1f" % [e.kind, e.marks, e.hp, Shapes.flat_distance(e.position, game.hero.position)]))
	bot.run = null
	return out


## 하단 칸과 자원 표시가 언제나 그려질 수 있는가
func _screen() -> void:
	var slots := game.hero.slots()
	_check(slots.size() == 5 and slots.all(func(s: Dictionary) -> bool: return s["name"] != ""), "하단 칸 다섯 개")
	var gauge := game.hero.gauge()
	_check(["value", "max", "color", "text"].all(func(k: String) -> bool: return gauge.has(k)), "자원 표시")
	_check(game.hero.guide().size() == 4, "조작 안내 네 줄")


func _fight_all(id: String) -> void:
	var plain := await _fight(id, {})
	var plains := {0: plain["trail"]}
	_check((await _fight(id, {}))["trail"] == plain["trail"], "같은 시드는 같은 싸움")
	var hits: int = plain["perfect"]
	for way in [1, 2, 3]:
		if hits > 0:
			break
		hits += (await _fight(id, {}, way))["perfect"]
	_check(hits > 0, "박자를 맞춘 적이 있음: %d" % hits)
	for key: StringName in [&"attack", &"guard", &"skill_q", &"skill_e"]:
		_check(plain["actions"].get(key, 0) > 0, "쓴 적이 있음: " + key)
	for up: String in Upgrades.ALL:
		# 함께할 때만 나오는 부품은 run_party_tests.gd의 pact가 본다
		if Upgrades.ALL[up]["hero"] == id and not Upgrades.ALL[up].get("party", false):
			var changed := false
			for way in 7:
				if not plains.has(way):
					plains[way] = (await _fight(id, {}, way))["trail"]
				var got := await _fight(id, {"source": "upgrade", "id": up, "data": Upgrades.ALL[up], "options": {}}, way)
				changed = got["trail"] != plains[way]
				if changed:
					break
			_check(changed, "개조가 싸움을 바꿈: " + up)
	# Q가 나가 있는 동안 듣는 유물과 Q를 바꾸는 유물은 모험가마다 뜻이 다르므로 정말 통하는지 싸워 본다
	for relic: String in ["duo_storm_edge", "frost_ravenous", "swift_throw", "swift_flight"]:
		if Offers.fits(id, Relics.ALL[relic]):
			var got := await _fight(id, {"source": "relic", "id": relic, "data": Relics.ALL[relic], "options": {}})
			_check(got["trail"] != plain["trail"], "유물이 싸움을 바꿈: " + relic)
	for form: String in Heroes.ALL[id]["forms"]:
		var data: Dictionary = Heroes.FORMS[form]
		var got := await _fight(id, {"source": "form", "id": form, "data": data, "options": {"level": data["base"] + 4}})
		_check(got["trail"] != plain["trail"], "형태가 싸움을 바꿈: " + form)


# --- 모험가마다의 약속 ---

func _tap(action: StringName) -> void:
	game.input.pressed[action] = true


func _hold(action: StringName, on: bool = true) -> void:
	if on:
		game.input.pressed[action] = true
		game.input.held[action] = true
	else:
		game.input.held.erase(action)


## 막기: 모습이 저마다 있고, 보이는 만큼 막는다
## 체셔의 '태엽 인형극': 누르지 않아도 E가 나간다. 저절로 나가면 다치는 두 사람에게는 나오지 않는다
func _curtain(id: String) -> void:
	await _open(id)
	var may := Offers.fits(id, Relics.ALL["cards_curtain"])
	_check(may == (not id in ["bryn", "iskazena"]), "저절로 나가는 E를 고를 수 있는가: %s" % may)
	if not may:
		return
	game.mods.attach("relic", "cards_curtain")
	var hero := game.hero
	if id == "florain":
		hero.set("notes", ["spicy", "sweet", "spicy"] as Array[String])
	_dummy(hero.position + Vector3(0, 0, 3.0), 1.0e6)
	game.phase = Game.Phase.READY
	_step(60)
	_check(hero.e_time <= 0.0 and hero.e_cooldown <= 0.0, "싸우지 않을 때는 나가지 않음")
	game.phase = Game.Phase.FIGHT
	_step(150)
	_check(hero.e_time > 0.0 or hero.e_cooldown > 0.0, "저절로 나가는 E")


## 루벨리아의 자리바꿈, 지목, 해방
func _ruby_moves(ruby: Rubelia, foe: Enemy) -> void:
	foe.stun = 99.0
	for title: String in ["onyx", "pebbles"]:
		ruby.reset()
		ruby.spirit = title
		ruby.position = Vector3(-4, 0, 0)
		foe.position = Vector3(0, 0, 0)
		game.input.cursor_override = Vector3(3.2, 0, 0)
		_tap(&"skill_q")
		_step(4)
		_check(not ruby.can_again(), title + ": 보내자마자는 바꾸지 않음")
		_step(12)
		var goal := ruby.away_point()
		var life := foe.hp
		_check(ruby.can_again() and goal.x > -3.0, title + ": 정령이 나가 있으면 Q를 다시 쓸 수 있음")
		_tap(&"skill_q")
		_step(2)
		var hp := ruby.hp
		game.combat.apply(ruby, 20.0, "hurt", foe.position, foe, ["melee"])
		_check(ruby.hp == hp, title + ": 옮기는 동안 다치지 않음")
		_step(20)
		_check(Shapes.flat_distance(ruby.position, goal) < 0.8, "%s: 정령이 있던 자리로 옮김 %s → %s" % [title, goal, ruby.position])
		_check(foe.hp < life and not ruby.can_again() and ruby.combo_next in [1, 3], title + ": 지나는 길을 베고, 한 번 보낼 때 한 번")
	# 지목: 먼 적이라도 마지막 타격에 맞으면 정령이 그리로 간다
	ruby.reset()
	ruby.spirit = "pebbles"
	ruby.position = Vector3(5, 0, 0)
	foe.position = Vector3(6.5, 0, 0)
	var other := _dummy(Vector3(-6, 0, 0))
	other.stun = 99.0
	ruby.sent = {"title": "onyx", "at": Vector3(-5, 0, 2), "left": Rubelia.STAY, "beat": 0.35, "age": 1.0, "switched": true, "foe": null, "rush": false}
	(ruby._pets["onyx"] as Pet).global_position = Vector3(-5, 0, 2)
	game.input.cursor_override = foe.position
	_hold(&"attack")
	_step(60)
	_hold(&"attack", false)
	_check(is_same(ruby.named(), foe), "마지막 타격에 맞은 적을 정령이 노림")
	_step(60)
	_check(Shapes.flat_distance(ruby.away_point(), foe.position) < 6.0, "정령이 지목한 적에게 달려감: %.1f" % Shapes.flat_distance(ruby.away_point(), foe.position))
	other.hp = 0.0
	other.dead = true
	# 해방: 늦게 터뜨릴수록 강하고, 몸이 커서 쪽으로 간다
	for title: String in ["onyx", "pebbles"]:
		var dealt: Array[float] = []
		for wait: float in [1.0, 6.4]:
			ruby.reset()
			ruby.spirit = title
			ruby.position = Vector3(-3, 0, 0)
			foe.position = Vector3(1.5, 0, 0)
			foe.hp = foe.max_hp
			game.input.cursor_override = Vector3(1.0, 0, 0)
			_tap(&"skill_e")
			_step(20)
			_step(roundi(wait * 60.0) - 6)
			_check(ruby.armed() == title and ruby.ripe() == (wait > 5.0), "%s: %.1f초 뒤 알맞은 때 %s" % [title, wait, ruby.ripe()])
			ruby.position = Vector3(-3, 0, 0)
			var life := foe.hp
			_tap(&"skill_e")
			_step(40)
			dealt.append(life - foe.hp)
			_check(ruby.armed() == "" and ruby.e_cooldown > 0.0 and ruby.position.x > -0.5, "%s: 해방하면 무장이 끝나고 커서 쪽으로 몸을 던짐 %s" % [title, ruby.position])
		_check(dealt[1] > dealt[0] * 1.5, "%s: 오래 참을수록 강함 %s" % [title, dealt])


## 막기와 회피를 키우는 유물: 나오는 모험가에게는 정말로 듣고, 듣지 않는 모험가에게는 나오지 않는다
func _guards(id: String) -> void:
	var works := {"bond_strap": _lasting, "bond_eye": _late_guard, "bond_vigor": _after_guard, "swift_shutter": _late_dash}
	for relic: String in works:
		var seen: Array[float] = []
		for has: bool in [false, true]:
			await _open(id)
			game.load_room({"half": Vector2(14, 10)})
			game.hero.position = Vector3.ZERO
			game.input.cursor_override = Vector3(0, 0, 5)
			if has:
				game.mods.attach("relic", relic, {"rarity": 0})
			_step(5)
			seen.append((works[relic] as Callable).call())
		var fits := Offers.fits(id, Relics.ALL[relic])
		_check((seen[1] > seen[0] + 0.001) == fits, "%s: %s → %s (%s)" % [id, Relics.ALL[relic]["name"], seen, "나옴" if fits else "나오지 않음"])
	# 막으면 나가는 유물은 누구에게 나오든 그 사람의 막기나 반격으로 나간다
	await _open(id)
	game.hero.position = Vector3.ZERO
	game.input.cursor_override = Vector3(0, 0, 5)
	game.mods.attach_data("test", "ear", {"on": [{"event": "guard", "real": true, "do": "grant", "data": {"time": 9.0, "stats": [{"stat": "move_speed", "add": 1.0}]}}]})
	var held := _block_one(12)
	_check(held and game.mods.stat("move_speed", 1.0) > 1.9, "%s: 막으면 유물이 나감" % id)
	for relic: String in Relics.ALL:
		for spec: Dictionary in Relics.ALL[relic].get("stats", []):
			if spec["stat"] in ["guard_full", "guard_wear"]:
				_check(Offers.fits(id, Relics.ALL[relic]) != game.hero.counters(), "%s: 게이지 유물 %s" % [id, relic])
			elif spec["stat"] == "counter_window":
				_check(Offers.fits(id, Relics.ALL[relic]) == (game.hero.counters() or id == "lisha"), "%s: 때를 맞추는 유물 %s" % [id, relic])


## 막기를 누르고 wait틱 뒤에 맞는다. 막았는가
func _block_one(wait: int) -> bool:
	var hero := game.hero
	_hold(&"guard")
	game.input.pressed[&"guard"] = true
	_step(wait)
	hero.invuln = 0.0
	hero.hitstop = 0.0
	var hp := hero.hp
	game.combat.apply(hero, 10.0, "hurt", Vector3(0, 0, 3), null, ["melee"] as Array[String])
	_hold(&"guard", false)
	return hero.hp >= hp


## 들고 버티는 시간
func _lasting() -> float:
	_hold(&"guard")
	for i in 60 * 30:
		if i % 20 == 10:
			game.hero.invuln = 0.0
			game.combat.apply(game.hero, 10.0, "hurt", Vector3(0, 0, 3), null, ["melee"] as Array[String])
			game.hero.hp = game.hero.max_hp()
		_step()
		if game.hero.guard_broken or game.hero.counters() and i > 120:
			return i / 60.0 if game.hero.guard_broken else 0.0
	return 30.0


## 조금 일찍 누르고도 맞춰 막았는가
func _late_guard() -> float:
	var lisha := game.hero.id == "lisha"
	_block_one(25 if lisha else 37)
	if lisha or not game.hero.counters():
		return float(game.hero.get("just") == true)
	return float(game.hero.hp >= game.hero.max_hp())


func _after_guard() -> float:
	_block_one(12)
	return game.mods.stat("damage", 1.0)


## 대쉬한 뒤 늦게 온 공격도 흘렸는가
func _late_dash() -> float:
	game.input.pressed[&"dash"] = true
	_step(17)
	game.hero.invuln = 0.0
	game.combat.apply(game.hero, 10.0, "hurt", Vector3(0, 0, 3), null, ["melee"] as Array[String])
	return float(game.hero.hp >= game.hero.max_hp())


func _walls(id: String) -> void:
	await _open(id)
	var hero := game.hero
	var looks: Array = [hero.guard_look()]
	if id == "rubelia":
		hero.set("spirit", "pebbles")
		looks.append(hero.guard_look())
		hero.set("spirit", "onyx")
		_check(looks[0][0] != looks[1][0], "정령마다 다른 벽")
	var view := GuardLook.new()
	hero.add_child(view)
	for look: Array in looks:
		view.shape(look[0], deg_to_rad(hero.guard_angle() * 0.5), look[1])
		_check(not view._parts.is_empty(), "막기의 모습 %s" % look[0])
		_check(view.around == (hero.guard_angle() >= 360.0), "온몸을 막으면 온몸을 감쌈")
	hero.position = Vector3.ZERO
	game.input.cursor_override = Vector3(0, 0, -5)
	if hero.counters():
		_counter(hero)
		return
	_hold(&"guard")
	_step(12)
	var blocks: Array[bool] = []
	for from: Vector3 in [Vector3(0, 0, -3), Vector3(0, 0, 3)]:
		hero.over = 0.0
		var hp := hero.hp
		game.combat.apply(hero, 20.0, "hurt", from, null, ["melee"])
		blocks.append(hp - hero.hp < 19.0)
		_step(40)
	_check(blocks[0] and blocks[1] == (id in ["bryn", "iskazena"]), "앞과 뒤를 막는가: %s" % [blocks])
	_hold(&"guard", false)
	_step(60)
	if id != "rubelia":
		return
	# 물은 적시고 밀어내고, 바위는 보호막을 더 준다
	var over := {}
	for spirit: String in ["onyx", "pebbles"]:
		for enemy in game.enemies:
			enemy.queue_free()
		game.enemies.clear()
		hero.set("spirit", spirit)
		hero.position = Vector3.ZERO
		var foe := _dummy(Vector3(0, 0, -1.5))
		foe.stun = 99.0
		_hold(&"guard")
		_step(12)
		hero.over = 0.0
		game.combat.apply(hero, 20.0, "hurt", foe.position, foe, ["melee"])
		over[spirit] = hero.over
		_step(30)
		var far := Shapes.flat_distance(foe.position, hero.position)
		_check(far > 2.4 if spirit == "onyx" else far < 2.4, "%s: 적과의 거리 %.1f" % [spirit, far])
		_check(foe.hp < 2000.0 and foe.statuses.has("wet") == (spirit == "onyx"), "%s: 되받아치고, 물은 적심 %s" % [spirit, foe.statuses.keys()])
		_hold(&"guard", false)
		_step(60)
	_check(over["pebbles"] > over["onyx"], "바위의 보호막: %s" % over)


static func _once(list: Array) -> int:
	var seen := {}
	for item: Variant in list:
		seen[item] = true
	return seen.size()


## 갈라진 덩굴: 흩어진 적 셋에게 하나씩, 적이 하나면 세 갈래가 함께
func _vines() -> void:
	for many: bool in [false, true]:
		await _open("bryn")
		if many:
			game.mods.attach("upgrade", "bryn_many")
		var bryn := game.hero as Bryn
		bryn.position = Vector3.ZERO
		bryn.hp = 50.0
		var foes: Array[Enemy] = []
		for at: Vector3 in [Vector3(0, 0, -3), Vector3(3, 0, 0), Vector3(-3, 0, 1), Vector3(0, 0, -9)]:
			foes.append(_dummy(at))
		_tap(&"skill_q")
		_step(60)
		_check(foes.filter(func(e: Enemy) -> bool: return e.hp < e.max_hp).size() == 3, "둘레의 셋만 덩굴에 맞음")
		_check(bryn.hp >= 53.0 + (1.0 if many else 0.0) and bryn.hp < 58.0, "맞은 적만큼 회복: %.1f" % bryn.hp)
		var lost := foes[0].max_hp - foes[0].hp
		_check(lost > 22.0 if many else lost < 22.0, "덩굴의 피해: %.0f" % lost)


## 반격: 잠깐의 자세 동안만 흘리고, 성공하면 되받아치며 바로 다시 쓸 수 있다. 헛치면 빈틈과 긴 대기가 남는다
func _counter(hero: Hero) -> void:
	for behind: bool in [false, true]:
		var foe := _dummy(Vector3(0, 0, 1.8 if behind else -1.8))
		foe.stun = 99.0
		if hero is Bryn:
			# 이어 누르는 보호막은 따로 시험한다
			(hero as Bryn).ward_wait = 99.0
		_hold(&"guard")
		_step(20)
		hero.over = 0.0
		var hp := hero.hp
		var hurt := foe.hp
		_check(hero.is_blocking() and hero._stance.visible, "받아칠 자세와 발밑의 고리")
		game.combat.apply(hero, 20.0, "hurt", foe.position, foe, ["melee"])
		_check(hero.hp == hp and hero.over == 0.0 and hero.state == Hero.State.FREE, "흘리면 다치지 않고 보호막도 없음")
		game.combat.apply(hero, 20.0, "hurt", foe.position, foe, ["melee"])
		_check(hero.hp == hp and hero.guard_cooldown < 0.3, "잠시 다치지 않고, 곧 다시 쓸 수 있음")
		_step(40)
		_check(foe.hp < hurt - 5.0, "되받아친 피해: %.0f" % (hurt - foe.hp))
		if hero.id in ["robin", "florain"]:
			_check(Shapes.flat_distance(foe.position, hero.position) > 3.0, "때린 적을 멀리 밀어냄: %.1f" % Shapes.flat_distance(foe.position, hero.position))
		_hold(&"guard", false)
		foe.dead = true
		_step(60)
	if hero is Louis:
		# 길게 누르면 영창으로 이어지는 사람은 짧게 눌러야 헛친 것이다
		_tap(&"guard")
	else:
		_hold(&"guard")
	_step(int(hero.counter_window() * 60) + 3)
	_check(hero.state == Hero.State.GUARD_RECOVER and hero.guard_cooldown > 0.7, "헛치면 빈틈과 대기: %.1f" % hero.guard_cooldown)
	var before := hero.hp
	game.combat.apply(hero, 20.0, "hurt", Vector3(0, 0, 3), null, ["melee"])
	_check(hero.hp < before, "빈틈에는 맞음")
	_step(120)
	_check(not hero.is_blocking() and hero.state == Hero.State.FREE, "누르고만 있으면 되풀이하지 않음")
	_hold(&"guard", false)
	_step(30)
	before = hero.hp
	_tap(&"guard")
	_step(3)
	game.combat.apply(hero, 20.0, "hurt", Vector3(0, 0, 3), null, ["ring", "unblockable"])
	_check((hero.hp < before) and (before - hero.hp < 14.0) == (hero.id == "sirius"), "막을 수 없는 공격은 시리우스만 절반: %.1f" % (before - hero.hp))


func _own(id: String) -> void:
	await _open(id)
	var hero := game.hero
	hero.position = Vector3.ZERO
	game.input.cursor_override = Vector3(0, 0, -5)
	match id:
		"boden":
			var boden := hero as Boden
			var one := _dummy(Vector3(0, 0, -2))
			var two := _dummy(Vector3(0.9, 0, -2.6))
			var far := _dummy(Vector3(0, 0, -9))
			game.input.cursor_override = Vector3(0, 0, -6)
			_step(2)
			var hurt := one.hp
			_tap(&"skill_q")
			_step(40)
			_check(hero.position.z > 3.5 and hero.facing.z < -0.9, "바라보던 쪽을 본 채 뒤로 물러남: %s" % hero.position)
			_check(boden.links.size() == 2 and one.hp < hurt and far.hp == 2000.0, "있던 자리의 드론이 원 안의 적 2명만 때리고 포착: %d" % boden.links.size())
			var before := two.hp
			game.combat.apply(one, 40.0, "effect", Vector3.ZERO, null, ["effect"])
			_check(is_equal_approx(before - two.hp, 10.0), "포착된 적이 25%%를 나눠 받음: %.1f" % (before - two.hp))
			boden._clear_treats()
			hero.hp = 40.0
			boden.drop_treat(hero.position + Vector3(0.4, 0, 0), Color.GREEN, 5.0, func(who: Hero) -> void: who.heal(10.0))
			_step(2)
			_check(hero.hp > 45.0 and boden.treats.is_empty(), "구슬을 밟으면 회복: %.1f" % hero.hp)
			boden.lines.donate(["크레딧 3"])
			_check(boden.lines.cards.size() >= 1 and BodenLines.TIPS.size() == _once(BodenLines.TIPS), "후원 알림이 뜸")
			for above: float in [0.0, 80.0, 172.0, 293.0]:
				for slide: float in [0.0, 60.0]:
					_check(BodenLines.card_rect(Vector2(1280, 720), 290.0, 84.0, above, slide).position.y > above, "후원 알림은 오른쪽 위의 글(%d까지) 아래에 놓임" % int(above))
			boden.ammo = 0.0
			_hold(&"guard")
			_step(4 + int(0.66 * 60))
			_hold(&"guard", false)
			_step(2)
			_check(boden.ammo == boden.magazine() and boden.sharp == 6, "편집점: 밝은 칸에서 놓으면 바로 장전")
			var talkers := {}
			for moment: String in BodenLines.CHAT:
				for line: Array in BodenLines.CHAT[moment]:
					talkers[line[0]] = true
			for who: String in BodenLines.OWNERS.keys() + BodenLines.ELDERS:
				_check(talkers.has(who), "채팅에 나오는 사람: " + who)
			# 채팅: 상황마다 말이 넉넉하고, 이름과 말은 짝짓지 않아도 이어서 나온다
			var lines := BodenLines.new()
			for moment: String in BodenLines.BURST:
				var words: Array = BodenLines.TALK[moment]
				_check(words.size() >= 15 and words.size() == _once(words), "%s: 겹치지 않는 말 %d개" % [moment, words.size()])
				lines._quiet = 0.0
				lines.say(moment)
				for i in 200:
					lines.tick(1.0 / 60.0, game)
				_check(not lines.feed.is_empty() and lines.feed.size() <= BodenLines.ROWS, moment + ": 채팅이 올라옴")
			_check(_once(BodenLines.CROWD) == BodenLines.CROWD.size() and BodenLines.CROWD.size() >= 50, "지어낸 시청자 %d명" % BodenLines.CROWD.size())
			_check(BodenLines.OWNERS.size() == 10 and BodenLines.ELDERS.size() == 5, "주인 열, 원로 다섯")
		"cheshire":
			var cat := hero as Cheshire
			var foe := _dummy(Vector3(0, 0, -5))
			var near := _dummy(Vector3(1.2, 0, -5.4))
			foe.stun = 99.0
			near.stun = 99.0
			_check(cat.cards == 54 and cat.suit == "", "덱은 54장, 처음에는 문양이 없음")
			_hold(&"attack")
			_step(20)
			_hold(&"attack", false)
			_step(30)
			_check(cat.cards < 54 and cat.cards % 3 == 0 and foe.hp < foe.max_hp, "세 장씩 던짐: %d장, %.0f" % [cat.cards, foe.max_hp - foe.hp])
			# 섞을 때마다 다른 문양
			var seen := {}
			for i in 12:
				var was := cat.suit
				cat._shuffle_deck(true)
				_check(cat.suit != was and cat.cards == 54, "방금 쓰던 문양은 나오지 않음: " + cat.suit)
				seen[cat.suit] = true
			_check(seen.size() == 4, "네 문양이 모두 나옴")
			# 문양마다의 힘. 옆의 적은 하트와 다이아몬드일 때 더 다친다
			for suit: String in ["heart", "diamond"]:
				cat.suit = suit
				near.position = Vector3(1.6, 0, -5.0)
				near.hp = near.max_hp
				cat._throw(cat.position, Vector3(0, 0, -1), 7.0, suit, 1)
				_step(60)
				_check(near.hp < near.max_hp, "%s: 옆의 적까지 닿음 %.1f" % [suit, near.max_hp - near.hp])
			var back := _dummy(Vector3(0, 0, -7))
			back.stun = 99.0
			near.position = Vector3(8, 0, 8)
			cat._throw(cat.position, Vector3(0, 0, -1), 7.0, "spade", 1)
			_step(60)
			_check(back.hp < back.max_hp, "스페이드: 뒤의 적까지 꿰뚫음")
			back.position = Vector3(-9, 0, 9)
			near.position = Vector3(3.5, 0, -5)
			near.hp = near.max_hp
			cat._throw(cat.position, Vector3(0.3, 0, -1).normalized(), 7.0, "clover", 1)
			_step(80)
			_check(near.hp < near.max_hp or foe.hp < foe.max_hp, "클로버: 쫓아가 맞음")
			# 승부수
			cat.cards = 9
			_tap(&"guard")
			_step(4)
			_check(cat.all_in == Cheshire.ALL_IN and cat.cards == 54, "얼마 남지 않았을 때 섞으면 승부수")
			_step(60)
			# 분신과 은신: 적은 분신을 보고, 숨은 사람은 맞지 않는다
			hero.position = Vector3.ZERO
			_tap(&"skill_q")
			_step(12)
			_check(cat.twins.size() == 1 and cat.veil_time > 3.0 and cat.veiled() == cat.twins[0]["at"], "분신을 남기고 숨음")
			hero.position = Vector3(4, 0, 3)
			var real := game._hide()
			_check(hero.out_of_sight and Shapes.flat_distance(hero.position, cat.twins[0]["at"]) < 0.1 and game.combat.apply(hero, 20.0, "hurt", foe.position, foe, ["melee"]) == "ignored", "적의 차례에는 분신의 자리로 보이고 맞지 않음")
			hero.position = real[game.seats[0]]
			hero.out_of_sight = false
			var twin_hp := foe.hp
			_step(60)
			_check(foe.hp < twin_hp and cat.veil_time > 0.0, "분신이 카드를 던지고, 그래도 숨어 있음")
			_hold(&"attack")
			_step(12)
			_hold(&"attack", false)
			_check(cat.veil_time <= 0.0 and foe.statuses.has("exposed"), "던지면 드러나고 적은 등이 빔")
			foe.position = cat.twins[0]["at"] + Vector3(1, 0, 0)
			var left := foe.hp
			cat.twins[0]["left"] = 0.01
			_step(3)
			_check(cat.twins.is_empty() and foe.hp < left - 20.0, "분신이 터짐: %.0f" % (left - foe.hp))
			# 장비 형태 '두 얼굴': 분신은 가만히 있다가 체셔가 던질 때마다 한 번씩 따라 던진다
			game.mods.attach("form", "cheshire_phantom", {"level": 1})
			hero.position = Vector3.ZERO
			hero.q_cooldown = 0.0
			foe.position = Vector3(0, 0, -5)
			near.position = Vector3(9, 0, 9)
			back.position = Vector3(-9, 0, 9)
			_step(60)
			_tap(&"skill_q")
			_step(12)
			_check(cat.twins.size() == 1, "분신이 섬")
			left = foe.hp
			_step(90)
			_check(cat.twins.size() == 1 and is_equal_approx(foe.hp, left), "두 얼굴: 분신은 스스로 던지지 않음")
			var usual := 0
			for quick: float in [0.0, 0.5]:
				if quick > 0.0:
					game.mods.attach_data("test", "quick", {"stats": [{"stat": "attack_speed", "add": quick}]})
				cat.twins[0]["left"] = 9.0
				cat.cards = 54
				cat.suit = "spade"
				var ammo := cat.cards
				var twins_before := foe.hp
				# 체셔의 카드는 표적에 닿지 않게 멀리 서서 던진다. 다친 만큼은 모두 분신의 몫이다
				hero.position = Vector3(-9, 0, 9)
				back.position = Vector3(9, 0, 9)
				game.input.cursor_override = Vector3(-12, 0, 9)
				_hold(&"attack")
				_step(120)
				_hold(&"attack", false)
				var times := (ammo - cat.cards) / 3
				if quick == 0.0:
					usual = times
				_check(times > usual or quick == 0.0 and times >= 3, "두 얼굴: 2초 동안 %d번 던짐" % times)
				var each: float = (twins_before - foe.hp) / times
				_check(each > 0.0, "두 얼굴: 분신이 한 번마다 %.1f의 피해" % each)
				hero.position = Vector3.ZERO
				back.position = Vector3(-9, 0, 9)
				game.input.cursor_override = foe.position
				_step(60)
			game.mods.detach("test", "quick")
			game.mods.detach("form", "cheshire_phantom")
			cat.twins[0]["left"] = 0.01
			_step(60)
			hero.q_cooldown = 0.0
			# 순간이동: 한 틱에 가고, 있던 자리가 터진다
			_step(60)
			hero.position = Vector3.ZERO
			foe.position = Vector3(1.0, 0, 0.5)
			left = foe.hp
			_hold(&"move_down")
			_tap(&"dash")
			_step(3)
			_hold(&"move_down", false)
			_check(cat.last != "dash" and not Cheshire.MIMICS.has("dash"), "카피 캣은 대쉬를 기억하지 않음: %s" % cat.last)
			_check(hero.position.length() > 3.0 and foe.hp < left, "순간이동 %.1f, 있던 자리의 피해 %.0f" % [hero.position.length(), left - foe.hp])
			# 카피 캣: 마지막에 쓴 기술마다 다르다
			for what: String in Cheshire.MIMICS:
				hero.position = Vector3.ZERO
				foe.position = Vector3(0, 0, -2.0)
				game.input.cursor_override = Vector3(0, 0, -6)
				hero.e_cooldown = 0.0
				cat.last = what
				cat.last_left = 5.0
				foe.hp = foe.max_hp
				foe.stun = 99.0
				# 분신은 가까운 적부터 노리므로 다른 적은 멀리 둔다
				near.position = Vector3(9, 0, 9)
				left = foe.hp
				var stood := cat.twins.size()
				_tap(&"skill_e")
				_step(80 if what == "q" else 40)
				_check(foe.hp < left and hero.e_cooldown > 2.0, "%s 흉내: %.0f" % [what, left - foe.hp])
				_check(what != "q" or cat.twins.size() == stood + 1, "분신 흉내는 분신을 하나 더 세움")
				_step(40)
			cat.cards = 1
			_hold(&"attack")
			_step(30)
			_hold(&"attack", false)
			_check(cat.cards == 0, "다 쓰면 던질 수 없음")
			_step(120)
			_check(cat.cards == 54 and cat.suit == "", "잠시 뒤 저절로 섞이고 문양은 꺼짐")
		"iskazena":
			var lover := hero as Iskazena
			var foe := _dummy(Vector3(0, 0, -1.6))
			var behind := _dummy(Vector3(0, 0, 2.2))
			foe.stun = 99.0
			behind.stun = 99.0
			_hold(&"attack")
			_step(24)
			_check(foe.hp < foe.max_hp and behind.hp == behind.max_hp, "처음 두 번은 앞만")
			_step(40)
			_hold(&"attack", false)
			_check(behind.hp < behind.max_hp, "세 번째는 둘레를 모두")
			_step(40)
			# 영혼: 쓰러진 적이 남기고, 정예는 더 많이
			for item: Array in [[false, 1], [true, 3]]:
				var prey := _dummy(Vector3(2.0, 0, 0))
				prey.elite = item[0]
				_step(3)
				var had := lover.souls
				game.combat.apply(prey, 9999.0, "heavy", hero.position, hero, ["attack"])
				_step(90)
				_check(prey.dead and lover.souls == had + item[1], "영혼 %d개" % (lover.souls - had))
			# 막으면서 좌클릭: 영혼 셋으로 둘레를 크게 베고, 3초 동안 강해진다
			lover.souls = 5
			hero.position = Vector3.ZERO
			foe.position = Vector3(0, 0, -3.4)
			behind.position = Vector3(0, 0, 3.4)
			_hold(&"guard")
			_step(16)
			_check(hero.is_blocking() and hero.guard_angle() >= 360.0, "모든 방향을 막음")
			var ahead := foe.hp
			var back := behind.hp
			_tap(&"attack")
			_step(1)
			_check(lover.imbued == 3.0 and lover.souls == 2 and not hero.is_blocking(), "영혼 셋을 싣고 막기를 품: %.1f, %d" % [lover.imbued, lover.souls])
			_check(ahead - foe.hp > 20.0 and back - behind.hp > 20.0 and hero.state != Hero.State.ATTACK, "평타보다 먼저 앞뒤를 모두 크게 벰: %.0f, %.0f" % [ahead - foe.hp, back - behind.hp])
			ahead = foe.hp
			_step(10)
			_check(hero.state != Hero.State.ATTACK and foe.hp == ahead and lover.imbued == 3.0, "베는 동안은 평타도 시간도 기다림")
			_hold(&"guard", false)
			_step(20)
			_check(hero.state == Hero.State.ATTACK or lover.imbued < 3.0, "누른 좌클릭이 이어서 나감")
			_step(40)
			hero.position = Vector3.ZERO
			foe.position = Vector3(0, 0, -1.6)
			var plain := foe.hp
			_tap(&"attack")
			_step(30)
			_check(plain - foe.hp > 20.0 and lover.imbued > 0.0, "실은 공격이 강함: %.0f" % (plain - foe.hp))
			_step(150)
			plain = foe.hp
			hero.position = Vector3.ZERO
			foe.position = Vector3(0, 0, -1.6)
			_check(lover.imbued <= 0.0, "3초가 지나면 끝남")
			_tap(&"attack")
			_step(30)
			_check(plain - foe.hp > 10.0 and plain - foe.hp < 20.0, "끝난 뒤에는 보통 공격: %.0f" % (plain - foe.hp))
			_step(40)
			# 영혼 공명
			_hold(&"guard")
			_step(9)
			var hurt := foe.hp
			game.combat.apply(hero, 10.0, "hurt", foe.position, foe, ["melee"])
			_check(foe.hp < hurt and foe.statuses.has("weak"), "누른 직후에 막으면 영혼 공명")
			_hold(&"guard", false)
			_step(60)
			# 도끼 투척: 맞히면 달려든다
			hero.position = Vector3.ZERO
			foe.position = Vector3(0, 0, -6)
			hurt = foe.hp
			_tap(&"skill_q")
			_step(60)
			_check(Shapes.flat_distance(hero.position, foe.position) < 2.0 and hurt - foe.hp > 40.0 and lover.armed() and lover.rage > 0.0, "맞히면 달려들어 벰: %.0f, %s" % [hurt - foe.hp, hero.position])
			_step(420)
			# 빗나가면 주우러 간다
			hero.position = Vector3.ZERO
			foe.position = Vector3(9, 0, 9)
			behind.position = Vector3(-9, 0, 9)
			hero.q_cooldown = 0.0
			_tap(&"skill_q")
			_step(50)
			_check(lover.axe_at != Vector3.INF and not lover.armed(), "빗나가면 도끼가 떨어짐")
			_tap(&"attack")
			_step(6)
			_check(hero.state != Hero.State.ATTACK, "도끼가 없으면 벨 수 없음")
			hero.position = lover.axe_at
			_step(2)
			_check(lover.armed() and hero.q_cooldown <= 1.5, "밟으면 주움")
			# 광애: 체력이 줄고, 적을수록 세지고, 30% 아래면 영혼이 대신 탄다
			hero.hp = hero.max_hp()
			hero.e_cooldown = 0.0
			lover.souls = 4
			_tap(&"skill_e")
			_step(60)
			var full := game.mods.stat("damage", 1.0)
			_check(lover.frenzy and hero.hp < hero.max_hp() - 1.0, "켜면 체력이 줄어듦: %.1f" % hero.hp)
			hero.hp = hero.max_hp() * 0.28
			_step(10)
			var low := hero.hp
			_check(lover.ghosting() and game.mods.stat("damage", 1.0) > full + 0.2, "체력이 적을수록 강함: %.2f → %.2f" % [full, game.mods.stat("damage", 1.0)])
			_step(100)
			_check(hero.hp == low and lover.souls < 4, "영혼이 대신 탐: %d" % lover.souls)
			lover.souls = 0
			_step(60)
			_check(hero.hp < low, "영혼이 다하면 다시 체력이 줄어듦")
			hero.hp = 1.0
			_step(120)
			_check(not hero.dead and hero.hp > 0.0, "광애로 쓰러지지는 않음")
			hero.e_cooldown = 0.0
			_tap(&"skill_e")
			_step(20)
			_check(not lover.frenzy, "다시 누르면 꺼짐")
		"sirius":
			var sirius := hero as Sirius
			var foe := _dummy(Vector3(0, 0, -1.4))
			_hold(&"attack")
			_step(60)
			_hold(&"attack", false)
			var owed := sirius.debt_of(foe)
			_check(owed > 10.0, "때리면 외상이 쌓임: %.0f" % owed)
			_step(60)
			_check(sirius.debt_of(foe) > owed, "외상에 이자가 붙음")
			owed = sirius.debt_of(foe)
			_tap(&"guard")
			_step(3)
			game.combat.apply(hero, 20.0, "hurt", foe.position, foe, ["melee"])
			_check(sirius.debt_of(foe) > owed + 15.0 and sirius.claim_time > 0.0, "받아치면 흘린 만큼 외상: %.0f" % (sirius.debt_of(foe) - owed))
			_step(12)
			Status.add(game, hero, "venom", 3.0)
			_check(not hero.statuses.has("venom"), "독에 걸리지 않음")
			var light := _dummy(Vector3(0, 0, -4))
			hero.position = Vector3.ZERO
			foe.hp = 0.0
			foe.dead = true
			_step(2)
			_tap(&"skill_q")
			_step(60)
			_check(light.position.z < -6.0, "붙잡아 던짐: %s" % light.position)
			# 강제 집행: 외상이 많을수록 여러 번, 쓰러뜨리면 곧바로 다시
			hero.position = Vector3.ZERO
			light.position = Vector3(0, 0, -3)
			light.hp = 1e5
			light.max_hp = 1e5
			light.marks["bill"] = {"sum": 0.0}
			_check(sirius.raid_hits(light) == Sirius.RAID_HITS, "외상이 없으면 기본 횟수")
			sirius.add_debt(light, 80.0)
			_check(sirius.raid_hits(light) == Sirius.RAID_HITS + 5, "외상 80이면 다섯 번 더")
			hero.e_cooldown = 0.0
			game.input.cursor = light.position
			var life := light.hp
			_tap(&"skill_e")
			_step(40)
			_check(not sirius.raid.is_empty() and hero.receive(Combat.Hit.new())["result"] == "ignored", "집행하는 동안 무적")
			_step(200)
			_check(sirius.raid.is_empty() and life - light.hp > 150.0, "집행의 피해: %.0f" % (life - light.hp))
			_check(sirius.debt_of(light) < 1.0 and hero.e_cooldown > 5.0, "다 받아 내면 외상이 없어지고 기다림")
			light.hp = 20.0
			hero.e_cooldown = 0.0
			_tap(&"skill_e")
			_step(90)
			_check(light.dead and hero.e_cooldown <= 0.0, "집행하다 쓰러뜨리면 곧바로 다시 쓸 수 있음")
		"bryn":
			var bryn := hero as Bryn
			var hp := hero.hp
			for i in 4:
				hero.e_cooldown = 0.0
				_tap(&"skill_e")
				_step(20)
				_check(hero.state == Hero.State.E_WINDUP and hero.choices().size() == 3, "E를 누르고 떼어도 고를 것 셋이 남아 있음")
				_tap([&"attack", &"guard", &"skill_q", &"skill_e"][i])
				_step(5)
				_check(hero.state != Hero.State.E_WINDUP and bryn.brands[-1]["id"] == ["might", "bark", "vigor", "vigor"][i], "다시 누른 키의 열매를 먹음: %s" % bryn.brands[-1]["id"])
				_step(20)
			var kept := hero.hp
			hero.e_cooldown = 0.0
			hero.state = Hero.State.FREE
			_tap(&"skill_e")
			_step(20)
			_tap(&"dash")
			_step(3)
			_check(hero.state == Hero.State.DASH and hero.hp == kept and hero.e_cooldown <= 0.0, "대쉬하면 값을 치르지 않고 접음")
			_step(60)
			_check(bryn.brands.size() == 3, "낙인은 최대 3개: %d" % bryn.brands.size())
			_check(hero.hp < hp and hero.hp > 0.0, "열매마다 체력을 냄: %.0f" % hero.hp)
			for i in 3:
				hero.e_cooldown = 0.0
				hero.hp = 100.0
				_tap(&"skill_e")
				_step(20)
				_tap(&"attack")
				_step(20)
			_check(game.mods.stat("damage", 10.0) > 15.0, "힘의 낙인 셋: %.1f" % game.mods.stat("damage", 10.0))
			var foe := _dummy(Vector3(0, 0, -3))
			var guarded := hero.over
			_tap(&"guard")
			_step(4)
			_check(hero.state == Hero.State.GUARD_HOLD and bryn.contractor() == hero, "우클릭은 받아치는 자세, 혼자면 자신이 계약자")
			_step(50)
			_tap(&"guard")
			_step(2)
			_check(hero.over > guarded + 8.0 and not bryn.ward_ready(), "다시 누르면 보호막: %.0f" % hero.over)
			_tap(&"skill_q")
			_step(50)
			_check(bryn.thorns_of(foe) == 1, "덩굴에 맞으면 가시 하나: %d" % bryn.thorns_of(foe))
			var health := foe.hp
			_step(90)
			_check(foe.hp == health, "가시는 저절로 아프지 않음")
			bryn.plant(foe, 9)
			_check(bryn.thorns_of(foe) == Bryn.THORN_MAX and bryn.mark_of(foe) == "가시꽃!", "가시가 가득 참: %d" % bryn.thorns_of(foe))
			await _open("bryn")
			await _vines()
			await _open("bryn")
			hero = game.hero
			bryn = hero as Bryn
			foe = _dummy(Vector3(0, 0, -3))
			bryn.plant(foe, 9)
			var side := _dummy(foe.position + Vector3(1.5, 0, 0))
			health = side.hp
			var blow := Combat.Hit.new()
			blow.tags.assign(["attack", "step1"])
			bryn.landed_hit(blow, foe, 1.0)
			_check(bryn.thorns_of(foe) == Bryn.THORN_MAX and side.hp == health, "첫 타격으로는 피지 않음")
			blow.tags.assign(["attack", "step3"])
			bryn.landed_hit(blow, foe, 1.0)
			_check(side.hp < health - 5.0 and bryn.thorns_of(side) == 1, "세 번째 타격에 가시꽃이 피어 옆의 적까지: %.1f" % (health - side.hp))
			_check(bryn.thorns_of(foe) == 2, "피고 나면 그 타격의 가시부터 다시: %d" % bryn.thorns_of(foe))
		"baekha":
			var baekha := hero as Baekha
			# 커서가 있는 곳에 꽂힌다
			var spots: Array[Vector3] = [Vector3(4, 0, -3), Vector3(-4, 0, -3), Vector3(0, 0, -6)]
			for spot in spots:
				game.input.cursor_override = spot
				_tap(&"attack")
				_step(24)
			_check(baekha.stuck.size() == 3 and baekha.stuck.all(func(item: Dictionary) -> bool: return Shapes.flat_distance(item["at"], spots[baekha.stuck.find(item)]) < 0.3), "검 세 자루가 커서 자리에 꽂힘: %d" % baekha.stuck.size())
			_check(baekha.held <= 1, "던진 만큼 손의 검이 줄어듦: %d" % baekha.held)
			# 꽂힌 검의 수만큼 이어서 날아간다. 커서를 올린 검으로 간다
			for spot: Vector3 in [spots[1], spots[2], spots[0]]:
				game.input.cursor_override = spot
				_tap(&"skill_q")
				_step(30)
				_check(Shapes.flat_distance(hero.position, spot) < 0.6, "커서를 올린 검으로 날아감: %s" % hero.position)
			_check(baekha.stuck.is_empty() and hero.q_cooldown > 0.0, "세 번을 다 쓰면 쉼")
			# 날아가는 검에 Q를 미리 눌러 두면 꽂히자마자 날아간다
			for early: bool in [true, false]:
				_step(60 * 6)
				baekha.held = 3
				hero.position = Vector3(0, 0, 4)
				hero.q_cooldown = 0.0
				var far := Vector3(0, 0, -4)
				game.input.cursor_override = far
				_tap(&"attack")
				for i in 30:
					if not baekha._air.is_empty():
						break
					_step(1)
				_check(baekha._air.size() == 1 and baekha.stuck.is_empty(), "검이 날아가는 중")
				if not early:
					# 꽂히기 바로 앞에서 누르면 착검으로 쳐 준다
					for i in 30:
						if float(baekha._air[0].spec["range"]) - baekha._air[0].travelled < 34.0 * 0.05:
							break
						_step(1)
				var from := hero.position
				_tap(&"skill_q")
				_step(1)
				_check(baekha._booked != null and hero.state != Hero.State.LEAP and Shapes.flat_distance(hero.position, from) < 0.4, "아직 날아가지 않고 기다림")
				var waited := 0
				while hero.state != Hero.State.LEAP and waited < 40:
					_step(1)
					waited += 1
				_check(hero.state == Hero.State.LEAP and waited <= 16 and baekha._air.is_empty(), "꽂히자마자 날아감: %d틱" % waited)
				_check(baekha._good == not early, "착검은 꽂히는 순간에 가까이 눌렀을 때만: %s" % baekha._good)
				_step(30)
				_check(Shapes.flat_distance(hero.position, far) < 0.7 and baekha.stuck.is_empty() and baekha._booked == null and baekha._sure.is_empty(), "그 검의 자리로: %s" % hero.position)
			# 쉬는 동안에는 걸리지 않고, 거두면 풀린다
			_step(60 * 2)
			baekha.held = 3
			hero.q_cooldown = 3.0
			baekha.leaps = 0
			game.input.cursor_override = hero.position + Vector3(0, 0, 8)
			_tap(&"attack")
			_step(5)
			_tap(&"skill_q")
			_step(1)
			_check(baekha._booked == null, "재사용 대기 중에는 미리 걸리지 않음")
			_step(60)
			hero.q_cooldown = 0.0
			_check(baekha.stuck.size() == 1, "그 검은 그대로 꽂힘")
			# 꽂힌 검에 커서를 옮기면 날아가는 검이 있어도 꽂힌 검으로 간다
			var planted: Vector3 = baekha.stuck[0]["at"]
			game.input.cursor_override = hero.position + Vector3(0, 0, -8)
			_tap(&"attack")
			_step(5)
			game.input.cursor_override = planted
			_tap(&"skill_q")
			_step(40)
			_check(Shapes.flat_distance(hero.position, planted) < 0.7, "커서를 올린 꽂힌 검이 먼저: %s" % hero.position)
			# 네 번째 검이 꽂히면 가장 먼저 꽂힌 검이 사라진다
			_step(60 * 5)
			for i in 4:
				baekha.held = 3
				game.input.cursor_override = hero.position + Vector3(-2.0 - i, 0, 1)
				_tap(&"attack")
				_step(24)
			_check(baekha.stuck.size() == 3, "꽂아 둘 수 있는 검은 3자루: %d" % baekha.stuck.size())
			# 우클릭으로 모두 거두고, 돌아오는 길의 적을 벤다
			baekha.held = 0
			var between := _dummy(hero.position + Vector3(-1.6, 0, 0.6))
			var whole := between.hp
			hero.guard_cooldown = 0.0
			_tap(&"guard")
			_step(40)
			_check(baekha.stuck.is_empty() and baekha.held == 3 and between.hp < whole, "모두 거두며 벰: 검 %d, 피해 %.0f" % [baekha.held, whole - between.hp])
			between.hp = 0.0
			between.dead = true
			_step(60)
			_tap(&"skill_e")
			_step(20)
			_check(baekha.drawn, "청명검을 뽑음")
			var near_foe := _dummy(hero.position + Vector3(0, 0, -3.0))
			game.input.cursor_override = near_foe.position
			var before := near_foe.hp
			_tap(&"attack")
			_step(20)
			_check(near_foe.hp < before and baekha.stuck.is_empty(), "청명검을 뽑으면 몸으로 벰: %.0f" % (before - near_foe.hp))
			near_foe.hp = 0.0
			near_foe.dead = true
			var hp := hero.hp
			_step(60 * 10)
			_check(not baekha.drawn and hero.hp < hp and hero.hp > 0.0, "거두지 않으면 체력을 잃음: %.0f" % hero.hp)
			# '네 번째 검'은 넷으로 만드는 것이 아니라 지금보다 한 자루를 더한다. 어느 쪽을 먼저 얻어도 같다
			_check(baekha.most() == 3, "처음에는 세 자루: %d" % baekha.most())
			game.mods.attach("upgrade", "baekha_four")
			_check(baekha.most() == 4, "세 자루에 하나 더: %d" % baekha.most())
			game.mods.attach("form", "baekha_five", {"level": 1})
			_check(baekha.most() == 6, "다섯 자루에 하나 더: %d" % baekha.most())
			game.mods.detach("upgrade", "baekha_four")
			_check(baekha.most() == 5, "장비 형태만으로는 다섯 자루: %d" % baekha.most())
			_step(60 * 10)
			_check(baekha.held == 5, "다섯 자루까지 참: %d" % baekha.held)
			game.mods.attach("upgrade", "baekha_four")
			_step(60 * 2)
			_check(baekha.held == 6 and baekha._swords.filter(func(one: Node3D) -> bool: return one.visible).size() == 6, "싸우다 얻어도 여섯 번째가 차고 모두 보임: %d" % baekha.held)
			_check(baekha.near()[0]["pips"] == 6 and hero.guard_look()[1] == 6, "발밑의 칸과 막는 모습도 여섯")
			hero.position = Vector3.ZERO
			for i in 6:
				game.input.cursor_override = Vector3(-5.0 + i * 2.0, 0, -3)
				_tap(&"attack")
				_step(24)
			_check(baekha.stuck.size() == 6, "여섯 자루를 모두 꽂아 둠: %d" % baekha.stuck.size())
			baekha.held = 0
			hero.guard_cooldown = 0.0
			_tap(&"guard")
			_step(40)
			_check(baekha.stuck.is_empty() and baekha.held == 6, "여섯 자루를 모두 거둠: %d" % baekha.held)
		"rubelia":
			var ruby := hero as Rubelia
			var foe := _dummy(Vector3(0, 0, -5))
			game.input.cursor_override = foe.position
			_step(60)
			var life := foe.hp
			hero.e_cooldown = 10.0
			_tap(&"skill_q")
			_step(30)
			_check(ruby.spirit == "pebbles" and ruby.sent["title"] == "onyx" and Shapes.flat_distance(ruby.away_point(), Vector3(0, 0, -5)) < 1.0, "정령을 보내고 다른 정령을 부름: %s %s" % [ruby.spirit, ruby.away_point()])
			_check(Shapes.flat_distance(hero.position, Vector3.ZERO) < 1.5, "나는 자리를 옮기지 않음: %s" % hero.position)
			var greeted := life - foe.hp
			_step(150)
			_check(life - foe.hp > greeted + 5.0, "보낸 정령이 스스로 싸움: %.0f" % (life - foe.hp - greeted))
			_check(hero.e_cooldown < 10.0 - 3.0 - 0.9, "보낸 정령이 때리면 E의 대기가 줄어듦: %.1f" % hero.e_cooldown)
			# 풀어놓은 정령은 적을 쫓아다닌다. 오닉스는 조금 떨어지고, 페블스는 바로 앞까지 붙는다
			for title: String in ["onyx", "pebbles"]:
				foe.stun = 99.0
				foe.position = Vector3(8, 0, 6)
				ruby.sent = {"title": title, "at": Vector3(-6, 0, -5), "left": Rubelia.STAY, "beat": 0.35}
				(ruby._pets[title] as Pet).global_position = Vector3(-6, 0, -5)
				(ruby._pets[title] as Pet).strike = 0.0
				ruby.spirit = "pebbles" if title == "onyx" else "onyx"
				life = foe.hp
				_step(180)
				var gap := Shapes.flat_distance(ruby.away_point(), foe.position)
				_check(gap < foe.radius + Rubelia.CLOSE[title] + 0.5 and foe.hp < life, "%s가 적을 쫓아가 싸움: 거리 %.1f, 피해 %.0f" % [title, gap, life - foe.hp])
				foe.position = Vector3(-7, 0, 5)
				_step(150)
				_check(Shapes.flat_distance(ruby.away_point(), foe.position) < foe.radius + Rubelia.CLOSE[title] + 0.5, "%s: 적이 옮기면 다시 쫓아감" % title)
			foe.stun = 0.0
			ruby.spirit = "pebbles"
			_step(150)
			_check(ruby.sent.is_empty(), "시간이 지나면 돌아옴")
			hero.position = Vector3.ZERO
			foe.position = Vector3(0, 0, -6)
			hero.e_cooldown = 0.0
			_tap(&"skill_e")
			_step(20)
			_check(ruby.armed() == "pebbles", "페블스면 대검")
			life = foe.hp
			_hold(&"attack")
			_step(50)
			_hold(&"attack", false)
			_check(foe.hp < life - 5.0, "검기가 멀리 닿음: %.0f" % (life - foe.hp))
			hero.q_cooldown = 0.0
			_step(20)
			_tap(&"skill_q")
			_step(20)
			_check(ruby.armed() == "onyx" and hero.attacks()[0]["windup"] < 0.08, "정령을 바꾸면 무기도 쌍검으로")
			_ruby_moves(ruby, foe)
		"louis":
			var louis := hero as Louis
			var foe := _dummy(Vector3(0, 0, -2))
			_hold(&"attack")
			_step(100)
			_hold(&"attack", false)
			_check(louis.charge > 10.0, "맞히면 전하가 모임: %.0f" % louis.charge)
			_step(20)
			_tap(&"skill_q")
			_step(40)
			_check(louis.volt_out and louis.gadgets.size() == 1, "볼트가 마법진을 새김")
			var goal := louis.away_point()
			_tap(&"skill_q")
			_step(30)
			_check(Shapes.flat_distance(hero.position, goal) < 0.6 and not louis.volt_out, "볼트에게 이동")
			var hp := foe.hp
			louis.charge = 100.0
			hero.position = Vector3(0, 0, -1)
			game.input.cursor_override = foe.position
			# 짧게 누르면 전하가 거의 들지 않고 작은 벼락, 길게 누르면 커지고 세진다
			_tap(&"skill_e")
			_step(20)
			_check(louis.storms.size() == 1 and louis.charge > 85.0 and louis.storms[0]["wide"] < 3.0, "짧은 모든 톱니: 작은 벼락 (전하 %.0f)" % louis.charge)
			var small := hp - foe.hp
			_step(40)
			small = hp - foe.hp
			hero.e_cooldown = 0.0
			louis.charge = 100.0
			foe.hp = foe.max_hp
			hp = foe.hp
			_hold(&"skill_e")
			_step(40)
			_check(hero.state == Hero.State.E_WINDUP and louis.poured > 30.0 and louis.poured < 60.0 and louis.storm_wide() > 3.0, "누르고 있으면 전하를 쏟아 커짐: %.0f, %.1f" % [louis.poured, louis.storm_wide()])
			var spot := Vector3(6, 0, 2)
			game.input.cursor_override = spot
			_step(2)
			_check(Shapes.flat_distance(louis.storm_at(), spot) < 0.1 and Shapes.flat_distance(louis._spot.global_position, spot) < 0.2, "쏟는 동안 떨어질 곳을 옮김")
			hero.invuln = 0.0
			var nick := Combat.Hit.new()
			nick.amount = 5.0
			nick.source = Vector3(0, 0, -2)
			var health := hero.hp + hero.over
			hero.receive(nick)
			_check(hero.hp + hero.over < health and hero.state == Hero.State.E_WINDUP and louis.poured > 30.0, "쏟다가 맞아도 끊기지 않음")
			game.input.cursor_override = foe.position
			_step(70)
			_check(louis.charge <= 0.01 and louis.poured > 99.0, "가득 쏟음")
			_hold(&"skill_e", false)
			_step(3)
			_check(louis.storms.size() == 1 and louis.charge < 5.0 and louis.storms[0]["wide"] > 5.0, "모든 톱니 뒤에 벼락이 다가옴")
			var linked := hp - foe.hp
			_step(40)
			_check(louis.storms.is_empty() and hp - foe.hp > linked + 100.0 and hp - foe.hp > small * 1.6, "겨눈 곳에 큰 벼락: %.0f, %.0f (짧게 누르면 %.0f)" % [linked, hp - foe.hp, small])
			# 대쉬로 그만두면 쏟던 전하가 돌아온다
			hero.e_cooldown = 0.0
			louis.charge = 80.0
			_hold(&"skill_e")
			_step(50)
			_tap(&"dash")
			_step(2)
			_check(hero.state == Hero.State.DASH and louis.charge > 78.0 and louis.storms.is_empty() and hero.e_cooldown <= 0.0, "대쉬로 그만두면 전하가 돌아옴: %.0f" % louis.charge)
			_hold(&"skill_e", false)
			_step(40)
			# 게임패드: 오른쪽 스틱을 민 만큼 자리를 옮기고, 놓으면 머문다
			var pad := PlayerInput.new()
			pad.cursor = Vector3(2, 0, 0)
			pad.aim = Vector2(0, 1)
			for i in 12:
				pad.cursor = pad.glide(Vector3.ZERO, 11.0, DELTA)
			_check(absf(pad.cursor.z - 3.0) < 0.1 and absf(pad.cursor.x - 2.0) < 0.01, "오른쪽 스틱으로 자리 옮기기: %s" % pad.cursor)
			pad.aim = Vector2.ZERO
			_check(pad.glide(Vector3.ZERO, 11.0, DELTA) == pad.cursor, "스틱을 놓으면 머묾")
			hero.position = Vector3(0, 0, -1)
			# 번개의 창: 짧게 누르면 반격 자세, 길게 누르면 세 겹까지
			var last := 0.0
			for hold: Array in [[36, 1], [66, 2], [100, 3]]:
				for item in louis.gadgets:
					item["node"].queue_free()
				louis.gadgets.clear()
				hero.position = Vector3(0, 0, 3)
				louis.charge = 100.0
				hero.guard_cooldown = 0.0
				_step(30)
				foe.hp = foe.max_hp
				_hold(&"guard")
				_step(hold[0])
				_check(louis.layers() == hold[1] and hero.state == Hero.State.GUARD_WINDUP, "술식 %d겹: %d" % [hold[1], louis.layers()])
				_hold(&"guard", false)
				_step(30)
				var dealt := foe.max_hp - foe.hp
				_check(dealt > last * 1.5 + 10.0 and is_equal_approx(louis.charge, 100.0 - 12.0 * hold[1]), "%d겹의 창: %.0f, 전하 %.0f" % [hold[1], dealt, louis.charge])
				last = dealt
			_step(60)
			louis.charge = 0.0
			_hold(&"guard")
			_step(110)
			_check(louis.layers() == 1, "전하가 없으면 한 겹까지")
			var blow := Combat.Hit.new()
			blow.amount = 5.0
			blow.source = Vector3(0, 0, -2)
			hero.invuln = 0.0
			hero.receive(blow)
			_check(hero.state == Hero.State.GUARD_WINDUP and louis.chant > 1.0, "맞아도 영창이 끊기지 않음")
			_hold(&"guard", false)
			_step(70)
			louis._place(Vector3(0, 0, 0.5))
			foe.hp = foe.max_hp
			louis.charge = 0.0
			_hold(&"guard")
			_step(36)
			_hold(&"guard", false)
			_step(30)
			_check(foe.max_hp - foe.hp > 44.0 * 0.82 * 1.2, "마법진을 지나면 더 강한 창: %.0f" % (foe.max_hp - foe.hp))
		"robin":
			var robin := hero as Robin
			var foe := _dummy(Vector3(0, 0, -5))
			_hold(&"attack")
			_step(94)
			_check(robin.reload >= 0.0 and foe.marks.has("ember") and robin.last_spirit == "sala", "누르고 있으면 여섯 발, 마지막은 샐러맨더의 불: %.2f" % robin.reload)
			while robin.reload < 0.6 and robin.reload >= 0.0:
				_step()
			_check(robin.reload > 0.5 and robin.near()[0].has("window"), "재장전 막대가 밝은 칸에 옴: %.2f" % robin.reload)
			_tap(&"attack")
			_step(2)
			_check(robin.reload < 0.0 and robin._on_beat and robin.arrows() >= 5, "정령의 박자: 바로 가득 %.2f %s %d" % [robin.reload, robin._on_beat, robin.arrows()])
			_step(200)
			_check(robin.reload >= 0.0 or robin.arrows() < 6, "누르고만 있어도 다시 채워 이어 쏨")
			_hold(&"attack", false)
			_step(150)
			_check(robin.arrows() == 6 and robin.near()[0]["pips"] == 6, "쉬면 저절로 가득")
			var away := _dummy(Vector3(9, 0, 9))
			robin._mark(away, "ember", {"time": 5.0, "beat": 1.0}, Color.RED)
			robin._mark(away, "wind", {"time": 5.0}, Color.GREEN)
			var hurt := [foe.hp, away.hp]
			game.input.cursor_override = foe.position
			_tap(&"skill_e")
			_step(20)
			_check(foe.hp < hurt[0] - 40.0 and away.hp < hurt[1] - 30.0 and not away.marks.has("ember") and away.stun > 0.5, "화살비는 커서 자리에, 표식은 멀리서도 터짐: %.0f %.0f" % [hurt[0] - foe.hp, hurt[1] - away.hp])
			away.dead = true
			hero.position = Vector3.ZERO
			robin.last_spirit = "sala"
			var before := robin.favor
			_tap(&"skill_q")
			_step(30)
			_check(robin.favor > before and robin.wind_shots == 3 and hero.position.z > 3.0, "실프: 물러나고 바람 화살 3발 %s" % hero.position)
		"florain":
			var cook := hero as Florain
			var foe := _dummy(Vector3(0, 0, -4))
			_check(cook.taste() == "spicy" and cook.dish() == "", "처음은 매운맛, 기록은 빔")
			_tap(&"skill_e")
			_step(20)
			_check(hero.state != Hero.State.E_WINDUP, "기록이 차지 않으면 요리할 수 없음")
			_hold(&"attack")
			_step(30)
			_hold(&"attack", false)
			_step(30)
			_check(cook.notes == ["spicy"], "맞힌 맛이 기록됨: %s" % str(cook.notes))
			# 맞힌 적이 없으면 재료도 없다. 쏘아도, 날아가도, 흘려도 마찬가지다
			cook.notes.clear()
			foe.position = Vector3(0, 0, 9)
			game.input.cursor_override = Vector3(0, 0, -8)
			_hold(&"attack")
			_step(30)
			_hold(&"attack", false)
			_step(60)
			_tap(&"skill_q")
			_step(60)
			cook._blocked(null)
			_check(cook.notes.is_empty(), "맞히지 못하면 맛을 얻지 못함: %s" % str(cook.notes))
			cook._tasted(foe, "sweet", {"new": false})
			_check(cook.notes.is_empty(), "꿰뚫은 화살도 한 칸만")
			game.phase = Game.Phase.READY
			cook._clear_treats()
			cook.now = 1
			cook._landed(null)
			_check(cook.treats.is_empty(), "싸우지 않을 때는 꿀이 나오지 않음")
			game.phase = Game.Phase.FIGHT
			cook.now = 0
			cook.heat = 0.0
			hero.position = Vector3.ZERO
			hero.q_cooldown = 0.0
			foe.position = Vector3(0, 0, -4)
			_step(60)
			_tap(&"guard")
			_step(2)
			_check(cook.taste() == "sweet" and hero.state == Hero.State.GUARD_HOLD, "우클릭: 맛이 바뀌고 반격 자세")
			for i in 2:
				_tap(&"guard")
				_step(2)
			_check(cook.taste() == "spicy", "세 번이면 처음 맛으로")
			_step(60)
			# 단맛 화살은 다친 사람을 채우고 쓴맛 화살은 약하게 한다
			hero.hp = 50.0
			cook._tasted(foe, "sweet")
			_check(hero.hp > 50.0, "단맛 화살의 회복")
			cook._tasted(foe, "bitter")
			_check(foe.statuses.has("weak") and foe.statuses["weak"]["time"] < 2.0, "쓴맛 화살의 짧은 약화")
			_step(130)
			# 바람: 맛마다 다르다
			for what in 3:
				cook.notes.clear()
				cook._clear_treats()
				hero.position = Vector3(0, 0, 2)
				hero._enter(Hero.State.FREE)
				hero.q_cooldown = 0.0
				cook.now = what
				var zones := game.zones.size()
				foe.statuses.clear()
				game.input.cursor_override = Vector3(0, 0, -8)
				_step(1)
				_tap(&"skill_q")
				_step(35)
				var made := [game.zones.size() - zones == 3, cook.treats.size() == 1, foe.statuses.has("weak")]
				_check(made[what] and made.count(true) == 1 and cook.notes == [Florain.TASTES[what]], "실피의 바람 %s: %s" % [Florain.TASTES[what], str(made)])
				_step(60 * 3)
			# 열 가지 요리가 모두 저마다 다른 일을 한다
			var seen := {}
			for key: String in Florain.DISHES:
				cook.notes.clear()
				cook._clear_treats()
				for zone in game.zones:
					zone.queue_free()
				game.zones.clear()
				foe.statuses.clear()
				foe.stun = 0.0
				foe.position = Vector3(0, 0, -5)
				hero.position = Vector3(0, 0, -1)
				hero.hp = 50.0
				for title in ["dish_power", "dish_speed", "dish_calm", "dish_special"]:
					hero.set_boon(title, [])
				for i in 3:
					for k in int(key[i]):
						cook.notes.append(Florain.TASTES[i])
				_check(cook.dish() == key, "조합 " + key)
				var hp := foe.hp
				cook._steamed = false
				hero._enter(Hero.State.FREE)
				cook._fire_e()
				var what := {"hurt": foe.hp < hp, "food": cook.treats.size(), "zones": game.zones.size(), "wide": snappedf(game.zones[0].radius, 0.1) if game.zones.size() == 1 else 0.0, "weak": foe.statuses.has("weak"), "stun": foe.stun > 0.0}
				_check(cook.notes.is_empty() and hero.e_cooldown > 0.0, "%s: 기록을 비우고 쉼" % Florain.DISHES[key][0])
				# 음식은 먹어서 확인한다
				hero.said.clear()
				for treat in cook.treats.duplicate():
					treat["eat"].call(hero)
				var told := hero.said.map(func(item: Dictionary) -> String: return item["text"])
				if TOLD.has(key):
					_check(told == TOLD[key], "%s: 먹으면 이름과 효과가 뜸 %s" % [Florain.DISHES[key][0], str(told)])
				else:
					_check(told.is_empty(), "%s: 먹을 것이 없음 %s" % [Florain.DISHES[key][0], str(told)])
				what["heal"] = hero.hp > 50.0
				what["boon"] = ["dish_power", "dish_speed", "dish_calm", "dish_special"].filter(func(t: String) -> bool: return not game.mods.find("temp", t).is_empty())
				var mark := str(what)
				_check(not seen.has(mark), "%s: 다른 요리와 다름 %s" % [Florain.DISHES[key][0], mark])
				seen[mark] = true
			_check(cook.recipes.size() == 10, "열 가지 조합")
			hero.said.clear()
			hero.hp = hero.max_hp()
			cook._serve(1, 6.0, "꿀단지 한 상", func(who: Hero, gain: float) -> Array:
				who.heal(gain)
				return [], 1.0, true)
			cook.treats[-1]["eat"].call(hero)
			_check(hero.said[0]["text"] == "체력이 이미 가득합니다" and hero.said.size() == 2, "체력이 가득할 때 먹으면 그렇다고 알림")
			cook._clear_treats()
			# 알맞게 익힘
			for i in 3:
				cook.notes.append("spicy")
			hero._enter(Hero.State.FREE)
			hero.e_cooldown = 0.0
			var perfects: int = game.stats.get("perfect", 0)
			_hold(&"skill_e")
			_step(int(0.7 * 60))
			_hold(&"skill_e", false)
			_step(3)
			_check(game.stats.get("perfect", 0) == perfects + 1 and cook._dish == "불벼락 볶음", "김이 오를 때 놓은 요리")
			# 맛이 밴 적은 가만히 두어도 다친다
			foe.statuses.clear()
			foe.position = Vector3(6, 0, 6)
			for zone in game.zones:
				zone.queue_free()
			game.zones.clear()
			cook._steep(foe, 9)
			var soaked := foe.hp
			_step(60)
			_check(foe.statuses["steeped"]["stacks"] == 6 and soaked - foe.hp > 15.0, "배인 맛이 1초에 주는 피해: %.1f" % (soaked - foe.hp))
			# 큰 냄비: 1초 뒤 한 번 더
			game.mods.attach_data("temp", "big", {"name": "", "flags": ["florain_big"]})
			_step(30)
			cook.notes.assign(["spicy", "spicy", "spicy"])
			cook._fire_e()
			var after := foe.hp
			foe.position = hero.position + Vector3(0, 0, -3)
			_step(66)
			_check(foe.hp < after - 10.0, "큰 냄비의 두 번째 요리")
	# 닿을 수 없는 자리로 달려들어도 반드시 끝난다
	hero.position = Vector3.ZERO
	hero.leap_to(Vector3(0, 0, 4), 0.0)
	hero.leap_target = Vector3(0, 0, 60)
	_step(180)
	_check(hero.state != Hero.State.LEAP, "막힌 자리로 달려들어도 멈추지 않고 내림")
	hero.reset()
	# 나아간 만큼 계속 되밀려도 끝난다
	hero.position = Vector3.ZERO
	hero.leap_to(Vector3(0, 0, 3), 0.0)
	for i in 120:
		if hero.state == Hero.State.LEAP:
			hero.position = Vector3.ZERO
		_step()
	_check(hero.state != Hero.State.LEAP, "계속 밀려나도 내림")
	hero.reset()
	await _close()
