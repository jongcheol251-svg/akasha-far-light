class_name Mods
extends RefCounted
## 보정의 한 경로. 유물, 개조, 물건, 기록기, 계약, 판매기 품목이 모두 attach와 detach로 붙고 떨어진다.
## 데이터 형식, 보정 이름, 사건 목록은 game/README.md

## 고정 피해를 우리 게임의 세기로 바꾸는 상수
const FLAT_SCALE := 0.45
const CRIT := 3.0
## 재사용 대기시간을 줄이는 것은 모두 '스킬 가속'으로 더한다. 대기시간은 100 ÷ (100 + 가속)배가 되므로 아무리 모아도 0이 되지 않는다.
## 가속 100이면 절반, 200이면 3분의 1이다. HASTE_MOST에서 멈춘다. 대기시간을 늘리는 것(저주, 대가)은 대기시간의 add나 mul로 적는다
const HASTE := {"throw_cooldown": "q_haste", "e_cooldown": "e_haste", "dash_cooldown": "dash_haste", "guard_cooldown": "guard_haste"}
const HASTE_MOST := 500.0
const EFFECT_FOLDERS: Array[String] = ["res://scripts/mods/effects/", "res://scripts/meta/effects/"]

## 항목: {source, id, data, level(1~), rarity(0~3), stacks, left(남은 전투, -1은 계속), time(남은 초, -1은 계속), ready, memory}
var entries: Array[Dictionary] = []
var clock: float = 0.0
var rng := RandomNumberGenerator.new()
var _stats: Dictionary = {}
var _events: Dictionary = {}
var _flags: Dictionary = {}
var _depth: int = 0
## 한 판 전체의 밸런스 배율(수치 이름 → 배율). 저장하지 않고 RunRules.scale을 다시 넣는다
var scale: Dictionary = {}
## 마지막으로 갱신한 전투. 리샤의 수치처럼 ctx가 없는 곳의 조건에 쓴다
var _world: Variant = null
## 이번 탐사에 한 번이라도 켜진 공명과 각성("출처:이름"). 처음 켜진 것만 fresh에 담아 크게 알린다
var lit: Dictionary = {}
var fresh: Array = []
static var _effects: Dictionary = {}


# --- 붙이기와 떼기 ---

## 목록(Catalog)에서 데이터를 찾아 붙인다. 이미 있으면 stacks를 1 늘리고 기간을 새로 잰다
func attach(source: String, id: String, options: Dictionary = {}) -> Dictionary:
	return attach_data(source, id, Catalog.find(source, id), options)


func attach_data(source: String, id: String, data: Dictionary, options: Dictionary = {}) -> Dictionary:
	if data.is_empty():
		push_error("보정 데이터가 없음: %s/%s" % [source, id])
		return {}
	var entry := find(source, id)
	if entry.is_empty():
		entry = {"source": source, "id": id, "data": data, "level": 1, "rarity": 0, "stacks": 0, "ready": {}, "memory": {}}
		entries.append(entry)
	entry["stacks"] += 1
	entry["left"] = data.get("encounters", -1)
	entry["time"] = data.get("time", -1.0)
	entry.merge(options, true)
	entry["rarity"] = maxi(entry["rarity"], data.get("least", 0))
	if source == "relic":
		_settle()
	_rebuild()
	return entry


func detach(source: String, id: String) -> void:
	var entry := find(source, id)
	if not entry.is_empty():
		entries.erase(entry)
		if source == "relic":
			_settle()
		_rebuild()


func detach_source(source: String) -> void:
	entries = entries.filter(func(e: Dictionary) -> bool: return e["source"] != source)
	if source == "relic":
		_settle()
	_rebuild()


## 가진 유물에 맞춰 공명과 각성을 켜고 끈다(Links)
func _settle() -> void:
	var want := Links.active(of_source("relic").map(func(e: Dictionary) -> String: return e["id"]))
	entries = entries.filter(func(e: Dictionary) -> bool: return not e["source"] in Links.SOURCES or [e["source"], e["id"]] in want)
	for item: Array in want:
		if not find(item[0], item[1]).is_empty():
			continue
		entries.append({"source": item[0], "id": item[1], "data": Links.find(item[0], item[1]), "level": 1, "rarity": 0, "stacks": 1, "ready": {}, "memory": {}, "left": -1, "time": -1.0})
		var key := "%s:%s" % item
		if not lit.has(key):
			lit[key] = true
			fresh.append(item)


func find(source: String, id: String) -> Dictionary:
	for entry in entries:
		if entry["source"] == source and entry["id"] == id:
			return entry
	return {}


func of_source(source: String) -> Array[Dictionary]:
	return entries.filter(func(e: Dictionary) -> bool: return e["source"] == source)


func _rebuild() -> void:
	_stats.clear()
	_events.clear()
	_flags.clear()
	for entry in entries:
		var data: Dictionary = entry["data"]
		for spec: Dictionary in data.get("stats", []):
			_stats.get_or_add(spec["stat"], []).append([entry, spec])
		var on: Array = data.get("on", [])
		for i in on.size():
			_events.get_or_add(on[i]["event"], []).append([entry, on[i], i])
		for flag: String in data.get("flags", []):
			_flags[flag] = true


## 판매기 품목처럼 기간이 있는 항목. 전투가 끝날 때마다 부른다
func encounter_done() -> void:
	var over: Array[Dictionary] = []
	for entry in entries:
		if entry["left"] > 0:
			entry["left"] -= 1
			if entry["left"] == 0:
				over.append(entry)
	_expire(over)


func _expire(over: Array[Dictionary]) -> void:
	for entry in over:
		entries.erase(entry)
	if over.any(func(e: Dictionary) -> bool: return e["source"] == "relic"):
		_settle()
	_rebuild()
	for entry in over:
		# 먼 빛: 저주가 끝나면 축복이 남는다. 짝이 항목에 적혀 있으면 그것을 쓴다
		var then: String = entry.get("then", entry["data"].get("then", ""))
		if then != "":
			attach(entry["source"], then, {"rarity": entry["rarity"], "level": entry["level"]})


func tick(delta: float, game: Game) -> void:
	_world = game
	if entries.is_empty():
		return
	clock += delta
	var over: Array[Dictionary] = []
	for entry in entries:
		if entry["time"] > 0.0:
			entry["time"] -= delta
			if entry["time"] <= Balance.EPS:
				over.append(entry)
	if not over.is_empty():
		_expire(over)
	if _events.has("tick"):
		emit("tick", {"game": game, "delta": delta, "pos": game.hero.position})


# --- 수치 ---

func has_flag(flag: String) -> bool:
	return _flags.has(flag)


## (기본 + flat) × (1 + add 합) × mul들. 재사용 대기시간은 여기에 스킬 가속(HASTE)까지 곱한다. 붙은 보정이 없으면 base를 그대로 돌려준다
func stat(title: String, base: float, ctx: Dictionary = {}) -> float:
	var out := stat_of([title], base, ctx) if _stats.has(title) else base * float(scale.get(title, 1.0))
	if HASTE.has(title):
		out *= 100.0 / (100.0 + haste(title, ctx))
	return out


## 이 대기시간에 듣는 스킬 가속
func haste(title: String, ctx: Dictionary = {}) -> float:
	return clampf(stat_of([HASTE[title]], 0.0, ctx), 0.0, HASTE_MOST)


## 이름 여러 개를 한 덩어리로 합산한다(예: damage와 attack_damage)
func stat_of(titles: Array[String], base: float, ctx: Dictionary = {}) -> float:
	var flat := 0.0
	var add := 0.0
	var mul := 1.0
	var found := false
	for title in titles:
		for pair: Array in _stats.get(title, []):
			var spec: Dictionary = pair[1]
			if spec.has("when"):
				if not ctx.has("game") and is_instance_valid(_world):
					ctx = ctx.merged({"game": _world})
				if not Conditions.passes(spec["when"], ctx):
					continue
			found = true
			if spec.has("flat"):
				flat += value(spec["flat"], pair[0])
			if spec.has("add"):
				add += value(spec["add"], pair[0])
			if spec.has("mul"):
				mul *= value(spec["mul"], pair[0])
	for title in titles:
		if scale.has(title):
			mul *= scale[title]
			found = true
	return (base + flat) * (1.0 + add) * mul if found else base


## 이 수치를 키운 것들의 몫: "relic:이름" → 키운 정도. 결산 창의 장부(ledger.gd)에 쓴다. 줄이는 것은 세지 않는다
func lifts(titles: Array[String], ctx: Dictionary, field: String = "") -> Dictionary:
	var out := {}
	for title in titles:
		for pair: Array in _stats.get(title, []):
			var spec: Dictionary = pair[1]
			if spec.has("when"):
				if not ctx.has("game") and is_instance_valid(_world):
					ctx = ctx.merged({"game": _world})
				if not Conditions.passes(spec["when"], ctx):
					continue
			var by := 0.0
			if field != "":
				by = value(spec[field], pair[0]) if spec.has(field) else 0.0
			else:
				by = (value(spec["add"], pair[0]) if spec.has("add") else 0.0) + (value(spec["mul"], pair[0]) - 1.0 if spec.has("mul") else 0.0)
			if by > 0.0:
				var key := "%s:%s" % [pair[0]["source"], pair[0]["id"]]
				out[key] = float(out.get(key, 0.0)) + by
	return out


## 보정이 붙은 수치의 이름들
func titles() -> Array:
	return _stats.keys()


## 능력치 화면용: 얻은 것들이 이 수치를 얼마나 바꾸는가. 때를 가리는 것은 sometimes에 따로 담는다
func sum_of(title: String) -> Dictionary:
	var out := {"flat": 0.0, "add": 0.0, "mul": 1.0, "from": [], "sometimes": []}
	for pair: Array in _stats.get(title, []):
		var spec: Dictionary = pair[1]
		var flat := value(spec["flat"], pair[0]) if spec.has("flat") else 0.0
		var add := value(spec["add"], pair[0]) if spec.has("add") else 0.0
		var mul := value(spec["mul"], pair[0]) if spec.has("mul") else 1.0
		if is_zero_approx(flat) and is_zero_approx(add) and is_equal_approx(mul, 1.0):
			continue
		if spec.has("when"):
			out["sometimes"].append(pair[0])
			continue
		out["flat"] += flat
		out["add"] += add
		out["mul"] *= mul
		out["from"].append(String(pair[0]["data"].get("name", "지금 걸린 효과")))
	return out


## 데이터의 값 하나를 읽는다. 숫자이거나 아래 항목의 합이다.
## rarity: 등급별 배열, rank: 단계별 배열, each: 단계마다, level: 2레벨부터 레벨마다, stack: 겹친 수마다
## slow_e: E를 드물게 쓰는 모험가에게 커지는 수치(Relics.SLOW_E)
## pom: 첫 강화의 증가 비율(일반값 대비). 이후 0.7배씩 줄고 하한은 0.1
## 문자열이면 그 항목 show의 같은 이름 값(설명과 효과가 한 수치를 쓴다)
static func value(v: Variant, entry: Dictionary) -> float:
	if v is String:
		return value(entry["data"]["show"][v], entry)
	if not v is Dictionary:
		return float(v)
	var out := float(v.get("base", 0.0))
	if v.has("rarity"):
		var list: Array = v["rarity"]
		out += float(list[clampi(entry.get("rarity", 0), 0, list.size() - 1)])
	if v.has("rank"):
		var list: Array = v["rank"]
		out += float(list[clampi(entry.get("level", 1) - 1, 0, list.size() - 1)])
	out += float(v.get("each", 0.0)) * entry.get("level", 1)
	out += float(v.get("level", 0.0)) * (entry.get("level", 1) - 1)
	out += float(v.get("stack", 0.0)) * entry.get("stacks", 1)
	if v.has("pom"):
		var common: float = v["rarity"][0] if v.has("rarity") else v.get("base", 0.0)
		for n in entry.get("level", 1) - 1:
			out += common * maxf(float(v["pom"]) * pow(0.7, n), 0.1)
	if v.has("slow_e"):
		# 싸울 때는 가진 사람, 고르는 화면에서는 보고 있는 사람
		out *= float(Relics.SLOW_E.get(entry.get("hero", Words.hero), 1.0))
	return out


## 설명의 {이름}을 show의 값으로 채운다. percent면 백분율, flat이면 FLAT_SCALE을 곱해 보여 준다
## 설명의 빈칸을 수치와 지금 모험가의 기술 이름으로 채운다
static func fill(text: String, values: Dictionary = {}) -> String:
	return Words.josa(Words.turned(text.format(values).format(Words.names())))


## next를 주면 바뀌는 수치를 "20% → 26%"처럼 함께 적는다(레벨 올리기)
static func describe(data: Dictionary, entry: Dictionary = {}, next: Dictionary = {}) -> String:
	var values := {}
	var empty := data.has("zero")
	for key: String in data.get("show", {}):
		var spec: Variant = data["show"][key]
		var number := value(spec, entry)
		empty = empty and is_zero_approx(number)
		values[key] = _written(spec, number)
		if not next.is_empty():
			var after := _written(spec, value(spec, next))
			if after != values[key]:
				values[key] += " → " + after
	# 아직 강화하지 않은 장비는 "0% 늘어납니다" 대신 zero를 보여 준다
	return fill(String(data["zero"] if empty else data.get("desc", "")), values)


static func _written(spec: Variant, number: float) -> String:
	if not spec is Dictionary:
		return String.num(number, 1).trim_suffix(".0")
	# abs: 낮추는 수치(음수)를 설명에서 크기만 보여 준다
	if spec.get("abs", false):
		number = absf(number)
	if spec.get("flat", false):
		number *= FLAT_SCALE
	if spec.get("percent", false):
		return "%s%%" % String.num(number * 100.0, 1).trim_suffix(".0")
	# 1보다 작은 수는 레벨마다 조금씩 오르므로 둘째 자리까지 적는다
	return String.num(number, 2 if number < 1.0 and spec.has("pom") else 1).trim_suffix(".0")


# --- 사건 ---

## 이 사건을 듣는 유물이나 공명이 있는가
func listens(event: String) -> bool:
	return _events.get(event, []).any(func(item: Array) -> bool: return not item[1].get("real", false) and not item[1].get("quiet", false) and (item[0]["source"] == "relic" or item[0]["source"] in Links.SOURCES))


func emit(event: String, ctx: Dictionary) -> void:
	# 효과가 다시 사건을 부르는 되풀이를 막는다
	if not _events.has(event) or _depth >= 6:
		return
	_depth += 1
	for item: Array in _events[event].duplicate():
		var entry: Dictionary = item[0]
		var spec: Dictionary = item[1]
		if entry["ready"].get(item[2], 0.0) > clock:
			continue
		if spec.has("when") and not Conditions.passes(spec["when"], ctx):
			continue
		# 맞은 셈 치는 것(effects/claim.gd)은 유물과 공명만 듣는다
		if ctx.has("sham") and entry["source"] != "relic" and not entry["source"] in Links.SOURCES:
			continue
		# real: 정말로 맞거나 막아야 나가는 것. 대쉬로 흘리거나 공격하는 도중에는 나가지 않는다
		if ctx.has("near") and spec.get("real", false):
			continue
		# 지원 게이지를 가득 채워 부를 때만
		if spec.get("full_only", false) and ctx.get("charge", 1) < 4:
			continue
		if spec.has("chance") and rng.randf() >= value(spec["chance"], entry):
			continue
		if spec.has("cooldown"):
			entry["ready"][item[2]] = clock + value(spec["cooldown"], entry)
		var effect := _effect(spec["do"])
		if effect != null:
			var game: Game = ctx.get("game")
			var was := game.credit if game != null else ""
			if game != null:
				entry["hero"] = game.hero.id
				game.credit = "%s:%s" % [entry["source"], entry["id"]]
				if event != "tick" and game.host != null:
					game.host.tally("uses", game.credit, 1.0)
			effect.run(self, entry, spec, ctx)
			if game != null and entry["source"] in ["awaken", "zenith"] and event != "tick" and game.feedback.calm("woken_" + entry["id"], 0.35):
				var struck := ctx.get("target") as Enemy
				RelicFx.woken(game.feedback, entry["data"]["line"], struck.position if struck != null else game.hero.position, 2.4)
			if game != null:
				game.credit = was
			if event in SPOKEN and not spec.get("quiet", false):
				speak(entry, ctx)
	_depth -= 1


## 막거나 피하거나 맞은 순간 저절로 나가는 유물은, 나갔다는 것을 머리 위에 이름으로 알린다
const SPOKEN := ["guard", "evade", "hurt", "before_hurt", "perfect"]

func speak(entry: Dictionary, ctx: Dictionary) -> void:
	if entry["source"] != "relic" or entry["ready"].get("said", -9.0) > clock:
		return
	entry["ready"]["said"] = clock + 1.2
	var line: Dictionary = Relics.LINES.get(entry["data"].get("line", ""), {})
	(ctx["game"] as Game).hero.say(entry["data"]["name"], Color(line.get("color", Color.WHITE)).lightened(0.25), 17)


static func _effect(title: String) -> ModEffect:
	if not _effects.has(title):
		_effects[title] = null
		for folder in EFFECT_FOLDERS:
			if ResourceLoader.exists(folder + title + ".gd"):
				_effects[title] = (load(folder + title + ".gd") as GDScript).new()
				break
		if _effects[title] == null:
			push_error("효과 파일이 없음: " + title)
	return _effects[title]


# --- 저장 ---

func to_list() -> Array:
	var out: Array = []
	for entry in entries:
		var item := entry.duplicate()
		item.erase("data")
		item.erase("ready")
		out.append(item)
	return out


## 내용까지 그대로 담긴 목록으로 바꾼다. 잠깐 붙은 효과와 남은 대기시간도 지킨다
func restore(list: Array) -> void:
	entries.assign(list)
	_rebuild()


func from_list(list: Array) -> void:
	entries.clear()
	for item: Dictionary in list:
		var data := Catalog.find(item["source"], item["id"])
		# 데이터에서 사라진 항목은 버린다
		if data.is_empty():
			continue
		var entry := item.duplicate(true)
		entry["data"] = data
		entry["ready"] = {}
		entries.append(entry)
	_settle()
	# 이어하는 탐사에서는 이미 켜져 있던 것을 다시 알리지 않는다
	fresh.clear()
	_rebuild()
