extends SceneTree
## 한 판 전체를 자동으로 여러 번 돌려 판마다 JSON 한 줄을 적는다. sim.gd(훈련실)의 한 판 버전.
## 실행: ... --headless --path game --script res://tests/run_sim.gd -- <수준> <첫 시드> <판 수> <출력 파일> [progress=standard] [hero=boden] [mates=robin,bryn: 함께하는 자동 플레이] [enemy_hp=1.1] [boss_hp=1] [enemy_damage=0.9] [enemy_count=1] [parts=개조 부품,…] [bond=1: 브린이 동료와 계약] [form=장비 형태] [pin=고정한 조력자] [rush=1: 보스 러시. 챌린지 보스에는 늘 도전한다] [jump=3: 그 지역의 챌린지 보스만 제대로 싸우고, 앞은 다치지 않고 지나간다] [deals=rush_hand:2,rush_clock:1 보스 러시의 계약]

const DELTA := 1.0 / 60.0
const LIMIT := 5400.0
const ROOM_LIMIT := 400.0
const BOT := preload("res://tests/run_bot.gd")
const HERO_BOT := preload("res://tests/hero_bot.gd")

var game: Game
var tune: Dictionary = {}
var progress: String = "none"
var who: String = "lisha"
var mates: PackedStringArray = []
var choices: Dictionary = {}
var parts: PackedStringArray = []
var bond: bool = false
var form: String = ""
var pin: String = ""
var rush: bool = false
## 잴 챌린지 보스의 지역. -1이면 처음부터 끝까지 싸운다
var jump: int = -1
var deals: Dictionary = {}
var taken: Dictionary = {}
var last_hit: String = ""
## 지역과 보스방 여부로 나눈 받은 피해
var where: Dictionary = {}


class Meter extends Combat:
	var sim: SceneTree

	func apply(target: Actor, amount: float, kind: String, source: Vector3, attacker: Object = null, tags: Array[String] = [], after: Callable = Callable()) -> String:
		var state: RunState = (game.host as RunDirector).state
		var goal: bool = sim.jump >= 0 and state.region == sim.jump and state.room.get("challenge", false)
		if sim.jump >= 0 and not goal:
			if target is Hero:
				return ""
			amount *= 25.0
		var before: float = game.stats["taken"]
		var result := super.apply(target, amount, kind, source, attacker, tags, after)
		var hurt := float(game.stats["taken"]) - before
		if target is Hero and hurt > 0.0:
			var from := "field"
			if attacker is Enemy:
				var enemy := attacker as Enemy
				from = enemy.kind if enemy.kind != "" else String((enemy.get_script() as Script).get_global_name()).to_lower()
			elif attacker == null and kind == "hurt" and not tags.has("trap"):
				from = "ring" if tags.has("unblockable") else "shot"
			elif tags.has("trap"):
				from = "trap"
			sim.taken[from] = sim.taken.get(from, 0.0) + hurt
			sim.last_hit = from
			if from == "field" and (target as Hero).statuses.get("sunk", {}).get("stacks", 0) >= 5:
				from = "drown"
			var room: Dictionary = (game.host as RunDirector).state.room
			var spot := "%d%s:%s" % [(game.host as RunDirector).state.region, "b" if room.get("kind", "") == "boss" else "", from]
			if goal and attacker is Foe and (attacker as Foe).current != null:
				spot += "/" + String((attacker as Foe).current.spec.get("way", (attacker as Foe).current.spec["type"]))
			sim.where[spot] = sim.where.get(spot, 0.0) + hurt
		return result


class AutoUi extends RefCounted:
	var bot: Object

	func station(_id: String, _info: Dictionary = {}) -> void:
		pass

	func ask(request: Dictionary) -> void:
		bot.answer(request)


func _initialize() -> void:
	_go()


func _go() -> void:
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_IGNORE
	root.content_scale_size = Vector2i(1280, 720)
	await process_frame
	var args := OS.get_cmdline_user_args()
	for arg in args.slice(4):
		var pair := arg.split("=")
		if pair[0] == "progress":
			progress = pair[1]
		elif pair[0] == "hero":
			who = pair[1]
		elif pair[0] == "mates":
			mates = pair[1].split(",", false)
		elif pair[0] == "just":
			# just=off: 리샤의 자동 플레이가 저스트 가드를 노리지 않는다
			choices["just_on"] = pair[1] != "off"
			choices["just_all"] = pair[1] == "all"
		elif pair[0].begins_with("crowd"):
			# crowd4=hp:2.1,group:2.5 네 명일 때의 값을 바꿔 잰다
			for item in pair[1].split(","):
				Party.scales[int(pair[0].trim_prefix("crowd"))][item.get_slice(":", 0)] = float(item.get_slice(":", 1))
		elif pair[0] == "parts":
			# parts=bryn_favor,bryn_fee 그 모험가에게 처음부터 붙인다
			parts = pair[1].split(",", false)
		elif pair[0] == "form":
			# form=cheshire_phantom 그 장비 형태를 3번 강화해서 떠난다
			form = pair[1]
		elif pair[0] == "pin":
			# pin=louis 그 사람이 반드시 조력자로 나온다
			pin = pair[1]
		elif pair[0] == "rush":
			rush = pair[1] == "1"
		elif pair[0] == "jump":
			jump = int(pair[1])
		elif pair[0] == "deals":
			for item in pair[1].split(",", false):
				deals[item.get_slice(":", 0)] = int(item.get_slice(":", 1))
		elif pair[0] == "bond":
			# bond=1 브린이 언제나 첫 동료를 계약자로 삼는다
			bond = pair[1] == "1"
		elif pair[0] in ["pact", "loan", "focus"]:
			choices[pair[0]] = pair[1]
		else:
			tune[pair[0]] = float(pair[1])
	var out := FileAccess.open(args[3], FileAccess.WRITE)
	for i in int(args[2]):
		out.store_line(JSON.stringify(await _play(args[0], int(args[1]) + i, args[3] + ".save")))
		out.flush()
	out.close()
	for tail: String in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(args[3] + ".save" + tail):
			DirAccess.remove_absolute(args[3] + ".save" + tail)
	quit()


func _new_save(path: String, id: String = who) -> Save:
	if progress == "standard":
		var made := MetaRules.standard_progress(path, id)
		if form != "" and Heroes.FORMS[form]["hero"] == id:
			made.data["form"] = form
			made.data["forms"][form] = int(Heroes.FORMS[form]["base"]) + 3
		return made
	var save := Save.new(path)
	save.wipe()
	return save


func _play(profile: String, seed_value: int, path: String) -> Dictionary:
	seed(seed_value)
	taken.clear()
	where.clear()
	last_hit = ""
	var save := _new_save(path)
	# 지역 사건은 탐사 횟수에 따라 돌아 나오므로 판마다 다르게 둔다
	save.data["stats"]["runs"] = 25 + seed_value
	var state := Loadout.new_run(save, seed_value, "", deals.merged({Contracts.RUSH: 1}) if rush else null, pin)
	var stats: Array = []
	for title: String in tune:
		stats.append({"stat": title, "mul": tune[title]})
	if not stats.is_empty():
		state.mods.attach_data("tune", "tune", {"name": "조정", "stats": stats})
	for id in mates:
		var mate := _new_save("", id)
		mate.data["stats"]["runs"] = 25 + seed_value
		state.add(Loadout.new_run(mate, seed_value).kit)
	for kit in state.kits:
		for id in parts:
			if Upgrades.ALL[id]["hero"] == kit.hero:
				kit.mods.attach("upgrade", id)
	var ui := AutoUi.new()
	var run := RunDirector.new(state, save, ui)
	game = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	game.host = run
	run.attach_to(game)
	root.add_child(game)
	await process_frame
	game.set_physics_process(false)
	var meter := Meter.new(game)
	meter.sim = self
	game.combat = meter
	var bot: Object = (BOT if who == "lisha" else HERO_BOT).new(game, profile, seed_value)
	bot.run = run
	for title: String in choices:
		bot.set(title, choices[title])
	ui.bot = bot
	var bots: Array = [bot]
	for i in range(1, game.seats.size()):
		var other: Object = (BOT if mates[i - 1] == "lisha" else HERO_BOT).new(game, profile, seed_value + i * 1000)
		other.run = run
		var screen := AutoUi.new()
		screen.bot = other
		game.seats[i].ui = screen
		bots.append(other)
	var downs := []
	downs.resize(bots.size())
	downs.fill(0)
	var was_down := downs.duplicate()
	var lying := 0.0
	var stood := {}
	var again := 0

	run.begin()
	var ticks := 0
	var lowest := 1.0
	var danger := 0.0
	var room_time := 0.0
	var idle := 0
	var room_key := -1
	var problem := ""
	var regions: Array = []
	var before := {"time": 0.0, "taken": 0.0, "rooms": 0}
	var region := 0
	var fights: Array = []
	# 방이 바뀌면 횟수가 0으로 돌아갈 수 있어 늘어난 만큼 더한다
	var perfect := 0
	var counted := 0
	while not run.over and problem == "" and not (jump >= 0 and (state.rush["won"] + state.rush["lost"]).has(jump)):
		var record: Dictionary = state.record
		if game.phase == Game.Phase.FIGHT:
			for i in bots.size():
				game.take(game.seats[i])
				if bond and game.seats[i].hero is Bryn:
					(game.seats[i].hero as Bryn).pact = 1 if i == 0 else 0
				bots[i].tick(DELTA)
			game.take(game.me)
			room_time += DELTA
			idle = 0
		elif game.phase == Game.Phase.READY:
			if room_time > 0.0:
				fights.append([state.region, Rush.kinds(state.room)[0] if Rush.on(state) and state.room["kind"] == "boss" else state.room["kind"], snappedf(room_time, 0.1)])
				room_time = 0.0
			idle += 1
			if idle % 4 == 0 and not _explore(bots) and idle > 600:
				problem = "길이 없음: %s" % state.room["kind"]
		game._physics_process(DELTA)
		ticks += 1
		for i in bots.size():
			var down := int(game.seats[i].is_down())
			downs[i] += maxi(down - int(was_down[i]), 0)
			lying += down * DELTA
			if down > int(was_down[i]) and ticks * DELTA - stood.get(i, -99.0) < 10.0:
				again += 1
			if down < int(was_down[i]):
				stood[i] = ticks * DELTA
			was_down[i] = down
		var hits := int(game.stats.get("perfect", 0))
		perfect += maxi(hits - (counted if hits >= counted else 0), 0)
		counted = hits
		var ratio: float = game.lisha.hp / maxf(game.lisha.max_hp(), 1.0)
		lowest = minf(lowest, ratio)
		if game.phase == Game.Phase.FIGHT and ratio < 0.3:
			danger += DELTA
		if state.region != region or run.over:
			regions.append({"region": region, "time": snappedf(record["time"] - before["time"], 0.1), "taken": roundi(record["taken"] - before["taken"]),
				"rooms": record["rooms"] - before["rooms"], "relics": state.mods.of_source("relic").size(), "revives": state.revives, "hp": roundi(state.hp)})
			before = {"time": record["time"], "taken": record["taken"], "rooms": record["rooms"]}
			region = state.region
		if room_time > ROOM_LIMIT:
			problem = "전투가 끝나지 않음: %s %s" % [state.room["kind"], game.enemies.map(func(e: Enemy) -> String: return "%s %d" % [e.kind, e.hp])]
		elif record["time"] > LIMIT:
			problem = "시간 초과"
		if ticks % 120 == 0:
			await process_frame
	if room_time > 0.0:
		fights.append([state.region, Rush.kinds(state.room)[0] if Rush.on(state) and state.room["kind"] == "boss" else state.room["kind"], snappedf(room_time, 0.1)])
	var relics: Array = state.mods.of_source("relic").map(func(e: Dictionary) -> String: return e["id"])
	var result := {"profile": profile, "seed": seed_value, "won": run.over and game.won, "problem": problem, "region": state.region, "number": state.number,
		"room": state.room["kind"], "time": snappedf(state.record["time"], 0.1), "taken_total": roundi(state.record["taken"]), "dealt": roundi(state.record["dealt"]),
		"kills": state.record["kills"], "earned": state.record.get("earned", 0), "bounty": state.record.get("bounty", 0), "loans": state.record.get("loans", []), "rooms": state.record["rooms"], "hp_lowest": snappedf(lowest, 0.01), "danger_time": snappedf(danger, 0.1),
		"regions": regions, "fights": fights, "taken": taken.duplicate(), "where": where.duplicate(), "killer": "" if game.won else last_hit, "relics": relics, "links": state.record.get("links", []), "peak": [roundi(Peak.of(state.record)["hit"]), roundi(Peak.of(state.record)["rush"]), Peak.of(state.record)["chain"]],
		"pact": state.mods.of_source("pact").map(func(e: Dictionary) -> String: return e["id"]), "deeds": state.deeds.duplicate(), "requests": save.data["requests"].duplicate(),
		"upgrades": state.mods.of_source("upgrade").size(), "actions": bot.actions.duplicate()}
	result["perfect"] = perfect
	if rush:
		result["rush"] = state.rush.duplicate(true)
	if who != "lisha":
		result["hero"] = who
	if not mates.is_empty():
		result["raises"] = run.raise_log.map(func(e: Array) -> int: return roundi(e[1]))
		result["lying"] = snappedf(lying, 0.1)
		result["again"] = again
		result["party"] = []
		for i in bots.size():
			var kit: Kit = state.kits[i]
			result["party"].append({"hero": kit.hero, "dealt": roundi(kit.record["dealt"]), "taken": roundi(kit.record["taken"]), "downs": downs[i], "earned": kit.record.get("earned", 0),
				"relics": kit.mods.of_source("relic").size(), "upgrades": kit.mods.of_source("upgrade").size(), "credits": kit.credits, "money": kit.save.data["money"].duplicate()})
	for i in bots.size():
		bots[i].run = null
		if game.seats[i].ui != null:
			game.seats[i].ui.set("bot", null)
	bot.run = null
	ui.bot = null
	game.sfx.stop_all()
	game.host = null
	game.queue_free()
	game = null
	await process_frame
	await process_frame
	return result


## 나머지 사람이 자기 몫의 가게와 장치를 쓰고 나면 방장이 문을 연다
func _explore(bots: Array) -> bool:
	for i in range(1, bots.size()):
		game.take(game.seats[i])
		var busy: bool = bots[i].explore()
		game.take(game.me)
		if busy:
			return true
	return bots[0].explore()
