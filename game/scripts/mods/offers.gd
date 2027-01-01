class_name Offers
extends RefCounted
## 유물과 개조의 선택지를 만드는 규칙(boons.md 1~3절).
## 선택지: {id, rarity, level, replace(바뀌는 유물 id 또는 ""), then(먼 빛의 축복 id)}

const RARITY_NAMES: Array[String] = ["일반", "희귀", "영웅", "신화"]
const RARITY_COLORS: Array[Color] = [Color(0.85, 0.87, 0.9), Color(0.4, 0.65, 1.0), Color(0.8, 0.45, 1.0), Color(1.0, 0.55, 0.25)]
const DUO_COLOR := Color(0.45, 1.0, 0.55)
const LEGEND_COLOR := Color(1.0, 0.75, 0.2)
## 비어 있으면 먼저 채워 주는 칸(차례는 뜻이 없다). 부름은 여기에 없다
const PRIORITY: Array[String] = ["attack", "q", "dash", "e", "magic"]
## 계열별 [희귀, 영웅] 기본 확률. 없으면 base
const CHANCES := {"base": [0.10, 0.05]}
## 전설과 이중이 선택지에 끼는 확률
const LEGEND := {"base": 0.12, "swift": 0.06}
const EXCHANGE := 0.1
## 막기 유물의 카드에 붙는 말(Hero.press_on)
const READY := "막지 않아도, 기본 공격이 맞으면 %d초에 한 번 나갑니다."


## 지금 보상으로 나올 수 있는 계열(신속과 먼 빛 제외)
static func lines(state: RunState) -> Array[String]:
	var out: Array[String] = []
	for line: String in Relics.LINES:
		if not Relics.LINES[line].get("special", false) and has_offer(state, line) and helping(state, line):
			out.append(line)
	return out


## 이번 탐사를 돕는 사람의 유물인가. 소지품이 부르는 사람의 유물은 여섯 명에 없어도 나온다
static func helping(state: RunState, line: String) -> bool:
	return state.helpers.is_empty() or line in state.helpers or line == MetaRules.gift_line(state)


static func has_offer(state: RunState, line: String) -> bool:
	for id: String in Relics.ALL:
		if Relics.ALL[id]["line"] == line and Relics.ALL[id].get("pickable", true) and fits(state.hero, Relics.ALL[id]):
			return true
	return not _owned(state, line).is_empty()


static func met_lines(state: RunState) -> Array[String]:
	var out: Array[String] = []
	for entry in state.mods.of_source("relic"):
		var line: String = entry["data"]["line"]
		if not Relics.LINES[line].get("special", false) and not out.has(line):
			out.append(line)
	return out


static func _owned(state: RunState, line: String) -> Array[Dictionary]:
	return state.mods.of_source("relic").filter(func(e: Dictionary) -> bool: return line == "" or e["data"]["line"] == line)


## 등급을 더 올릴 수 있는 유물. 영웅까지 다 오른 뒤에는 영웅을 신화로 올린다
static func raisable(state: RunState) -> Array[Dictionary]:
	var able := state.mods.of_source("relic").filter(func(e: Dictionary) -> bool: return e["rarity"] < RARITY_NAMES.size() - 1 and e["data"].get("tier", 1) == 1 and e["data"]["line"] != "far")
	var low := able.filter(func(e: Dictionary) -> bool: return e["rarity"] < 2)
	return able if low.is_empty() else low


## 레벨을 올릴 수 있는 유물
static func levelable(state: RunState) -> Array[Dictionary]:
	return _owned(state, "").filter(func(e: Dictionary) -> bool: return e["data"].get("levels", true))


static func roll(state: RunState, line: String, boost: bool, rng: RandomNumberGenerator) -> Array[Dictionary]:
	if line == "far":
		return _roll_far(state, boost, rng)
	var priority: Array[String] = []
	var general: Array[String] = []
	var rare: Array[String] = []
	var taken: Array[String] = []
	var filled := false
	for slot: String in Relics.SLOTS:
		filled = filled or not in_slot(state, slot).is_empty()
	for id: String in Relics.ALL:
		var data: Dictionary = Relics.ALL[id]
		if not (data["line"] == line or data.get("line2", "") == line) or not data.get("pickable", true):
			continue
		if not state.mods.find("relic", id).is_empty() or not _allowed(state, data) or id in state.locked:
			continue
		var slot: String = data.get("slot", "")
		if data.get("tier", 1) >= 3:
			rare.append(id)
		elif slot != "" and not in_slot(state, slot).is_empty():
			taken.append(id)
		elif slot in PRIORITY:
			priority.append(id)
		else:
			general.append(id)
	var offers: Array[Dictionary] = []
	# 전설과 이중은 조건을 채운 것마다 확률로 낀다(조건이 있으므로 첫 유물에는 나오지 않는다)
	var legend: float = state.mods.stat("legend_chance", LEGEND.get(line, LEGEND["base"]))
	for id in rare.duplicate():
		if offers.size() < 3 and rng.randf() < legend:
			rare.erase(id)
			offers.append(_offer(state, id, boost, rng))
	# 빈 칸의 것을 먼저. 이미 채운 칸이 있으면 우선 항목은 하나만
	var first := mini(offers.size() + (1 if filled else 3), 3)
	while offers.size() < first and not priority.is_empty():
		offers.append(_offer(state, _pop(priority, rng), boost, rng))
	# 채워진 칸이 없을 때는 남은 우선 항목이 모자라야 여기까지 온다
	general.append_array(priority)
	while offers.size() < 3 and not general.is_empty():
		offers.append(_offer(state, _pop(general, rng), boost, rng))
	var exchange := not taken.is_empty() and rng.randf() < EXCHANGE
	if exchange and offers.size() == 3:
		offers.pop_at(rng.randi_range(0, 2))
	while offers.size() < 3 and not taken.is_empty() and (exchange or general.is_empty()):
		var id := _pop(taken, rng)
		var held := in_slot(state, Relics.ALL[id]["slot"])
		offers.append({"id": id, "rarity": mini(held["rarity"] + 1, 3), "level": held["level"], "replace": held["id"]})
		exchange = false
	while offers.size() < 3 and not rare.is_empty():
		offers.append(_offer(state, _pop(rare, rng), boost, rng))
	# 새로 줄 것이 모자라면 가진 유물의 레벨 상승으로 채운다
	for entry in _owned(state, line):
		if offers.size() < 3 and entry["data"].get("levels", true):
			offers.append({"id": entry["id"], "rarity": entry["rarity"], "level": entry["level"] + 1, "replace": entry["id"]})
	return offers


## 먼 빛: 저주 3개, 저주마다 축복 하나가 짝
static func _roll_far(state: RunState, boost: bool, rng: RandomNumberGenerator) -> Array[Dictionary]:
	var curses: Array[String] = []
	var blessings: Array[String] = []
	var blessed := false
	for id: String in Relics.ALL:
		var data: Dictionary = Relics.ALL[id]
		if data["line"] != "far":
			continue
		var held := not state.mods.find("relic", id).is_empty()
		blessed = blessed or (held and not data.get("pickable", true))
		if not held and data.get("pickable", true):
			curses.append(id)
		elif not held and not data.get("needs_blessing", false):
			blessings.append(id)
	if blessed and state.mods.find("relic", "far_revive_bless").is_empty():
		blessings.append("far_revive_bless")
	var offers: Array[Dictionary] = []
	while offers.size() < 3 and not curses.is_empty() and not blessings.is_empty():
		var offer := _offer(state, _pop(curses, rng), boost, rng)
		offer["then"] = _pop(blessings, rng)
		offers.append(offer)
	return offers


static func _pop(pool: Array[String], rng: RandomNumberGenerator) -> String:
	return pool.pop_at(rng.randi_range(0, pool.size() - 1))


static func _offer(state: RunState, id: String, boost: bool, rng: RandomNumberGenerator) -> Dictionary:
	var data: Dictionary = Relics.ALL[id]
	var rarity := 0 if data.get("tier", 1) >= 3 else roll_rarity(state, boost, rng, data["line"])
	return {"id": id, "rarity": maxi(rarity, data.get("least", 0)), "level": 1, "replace": ""}


## 이 모험가에게 통하는 유물인가. 다른 모험가의 기술에만 듣는 것은 나오지 않는다
static func fits(hero: String, data: Dictionary) -> bool:
	return not data.has("heroes") or hero in data["heroes"]


static func _allowed(state: RunState, data: Dictionary) -> bool:
	if not fits(state.hero, data):
		return false
	# needs: 유물 id의 묶음들. 묶음마다 하나 이상 있어야 한다
	for group: Array in data.get("needs", []):
		if not group.any(func(id: String) -> bool: return not state.mods.find("relic", id).is_empty()):
			return false
	return true


static func in_slot(state: RunState, slot: String) -> Dictionary:
	if slot != "":
		for entry in state.mods.of_source("relic"):
			if entry["data"].get("slot", "") == slot:
				return entry
	return {}


static func roll_rarity(state: RunState, boost: bool, rng: RandomNumberGenerator, line: String = "") -> int:
	var chances: Array = CHANCES.get(line, CHANCES["base"])
	var roll_value := rng.randf()
	var epic := state.mods.stat("epic_chance", chances[1] + (0.125 if boost else 0.0))
	if roll_value < epic:
		return 2
	if boost or roll_value < epic + state.mods.stat("rare_chance", chances[0]):
		return 1
	return 0


static func apply(state: RunState, offer: Dictionary) -> void:
	if offer["replace"] != "":
		state.mods.detach("relic", offer["replace"])
	var options := {"rarity": offer["rarity"], "level": offer["level"]}
	if offer.has("then"):
		options["then"] = offer["then"]
	state.mods.attach("relic", offer["id"], options)
	# 한 번만 쓰는 '다음 유물' 보정
	for entry in state.mods.entries.duplicate():
		if entry["data"].get("until_relic", false):
			state.mods.detach(entry["source"], entry["id"])


## 막아 냈을 때 나가는 유물인가
static func replies(data: Dictionary) -> bool:
	return data.get("on", []).any(func(spec: Dictionary) -> bool: return spec["event"] == "guard" and not spec.get("quiet", false) and not spec.get("real", false))


static func card(state: RunState, offer: Dictionary) -> Dictionary:
	var data: Dictionary = Relics.ALL[offer["id"]]
	var note := "%s · %s" % [Relics.LINES[data["line"]]["name"], RARITY_NAMES[offer["rarity"]]]
	var color := RARITY_COLORS[offer["rarity"]]
	if data.has("line2"):
		note = "%s + %s의 유물 · 융합" % [Relics.short(data["line"]), Relics.short(data["line2"])]
		color = DUO_COLOR
	elif data.get("tier", 1) >= 3:
		note = "%s · 전설" % Relics.LINES[data["line"]]["name"]
		color = LEGEND_COLOR
	if data.get("slot", "") != "":
		note += " · %s (%s)" % [Words.turned(Relics.SLOTS[data["slot"]]), Relics.SLOT_KEYS[data["slot"]]]
	else:
		note += " · " + MARKS[mark(data)]
	var text := Mods.describe(data, offer.merged({"data": data}))
	if offer.has("then"):
		var bless: Dictionary = Relics.ALL[offer["then"]]
		text += "\n그 뒤로는 " + Mods.describe(bless, offer.merged({"data": bless}, true))
	if offer["replace"] != "" and offer["replace"] != offer["id"]:
		text += "\n지금 가진 '%s'을(를) 대신합니다." % Relics.ALL[offer["replace"]]["name"]
	if data.get("slot", "") == "call" and in_slot(state, "call").is_empty():
		text += "\n지금 비어 있는 R 칸이 열립니다. 게이지는 적과 싸우는 동안 찹니다."
	if replies(data):
		text += "\n" + READY % roundi(Hero.REPLY_WAIT)
	if offer["level"] > 1:
		text += "\n레벨 %d" % offer["level"]
	return {"title": data["name"], "note": note, "text": text, "color": color, "line": Relics.LINES[data["line"]]["color"], "kind": data["line"], "icon": icon(state.hero, data), "links": links_of(state, offer), "relic": data, "rarity": offer["rarity"]}


## 이 유물을 고르면 켜지거나 꺼지는 공명과 각성, 그 효과: [[글, 색], …]. 켜 본 적 없는 공명은 이름만 감춘다
static func links_of(state: RunState, offer: Dictionary) -> Array:
	var out: Array = []
	if offer["replace"] == offer["id"]:
		return out
	var change := Links.change(state.mods, offer["id"], offer["replace"])
	var known: Save = state.kit.save
	for item: Array in change["on"]:
		var data := Links.find(item[0], item[1])
		var seen := Album.lit(known, "%s:%s" % item) > 0
		if item[0] == "step":
			out.append(["%s: %s" % [data["name"], Mods.describe(data, {"data": data})], Links.color(data)])
			continue
		if item[0] in ["awaken", "zenith"]:
			out.append(["%s '%s': %s" % [Links.kind_of(item[0]), data["name"], Mods.describe(data, {"data": data})], Links.color(data)])
			continue
		var mates: Array = []
		for group: Array in data["needs"]:
			for entry in state.mods.of_source("relic"):
				if not offer["id"] in group and entry["id"] in group and mates.is_empty():
					mates.append(entry["data"]["name"])
		out.append(["%s 켜짐 (+ %s): %s" % ["공명 '%s'" % data["name"] if seen else "새 공명", mates[0], Mods.describe(data, {"data": data})], Links.color(data)])
	for item: Array in change["off"]:
		var gone := Links.find(item[0], item[1])
		var title: String = gone["name"] if item[0] == "step" else "%s '%s'" % [Links.kind_of(item[0]), gone["name"]]
		out.append(["%s 꺼짐: %s" % [title, Mods.describe(gone, {"data": gone})], Color(1.0, 0.62, 0.55)])
	# 다음 단계까지 몇 개가 모였는지 알려 준다
	var ids: Array = state.mods.of_source("relic").map(func(e: Dictionary) -> String: return e["id"])
	ids.erase(offer["replace"])
	if not offer["id"] in ids:
		ids.append(offer["id"])
	for line: String in Links.AWAKEN:
		var count := Links.count_of(ids, line)
		var next := Links.next_of(ids, line)
		if Links.count_of([offer["id"]], line) > 0 and not next.is_empty() and not change["on"].any(func(item: Array) -> bool: return item[0] != "resonance" and String(item[1]).get_slice("_", 0) == line):
			out.append(["%s의 %s까지 유물 %d/%d" % [Relics.short(line), Links.kind_of(next[1]) if next[1] != "step" else "다음 단계", count, next[0]], Relics.LINES[line]["color"]])
	return out


## 이 유물이 없어지면 꺼지는 공명과 각성, 그 효과: [[글, 색], …]. 분해기와 통관 절차가 쓴다
static func losses(state: RunState, id: String) -> Array:
	var out: Array = []
	var change := Links.without(state.mods, id)
	for item: Array in change["off"]:
		var data := Links.find(item[0], item[1])
		var title: String = data["name"] if item[0] == "step" else "%s '%s'" % [Links.kind_of(item[0]), data["name"]]
		out.append(["%s이(가) 꺼집니다: %s" % [title, Mods.describe(data, {"data": data})], Color(1.0, 0.62, 0.55)])
	for item: Array in change["on"]:
		out.append(["그 대신 %s '%s'이(가) 켜집니다." % [Links.kind_of(item[0]), Links.find(item[0], item[1])["name"]], Links.color(Links.find(item[0], item[1]))])
	if out.is_empty():
		out.append(["꺼지는 공명이나 각성이 없습니다.", Color(0.5, 0.6, 0.62)])
	return out


## 기술에 붙지 않는 유물이 하는 일. 그림(glyph/mark_이름)과 카드의 글에 쓴다
const MARKS := {"power": "항상 피해 증가", "burst": "저절로 나가는 공격", "foe": "적을 약하게", "guard": "항상 방어", "heart": "체력",
	"speed": "항상 빠르게", "call": "지원 요청", "coin": "보상", "curse": "저주"}
const MARK_STATS := {
	"heart": ["heal", "max_hp", "revive_ratio", "fountain_heal", "room_heal"], "guard": ["damage_taken", "dodge", "hurt_invuln"],
	"coin": ["credit_gain", "shard_gain", "part_gain", "rare_chance", "epic_chance"], "call": ["call_gain", "call_start"],
	"speed": ["move_speed", "dash_count", "dash_distance", "attack_speed", "q_haste", "e_haste", "dash_haste", "guard_haste", "hover_time", "throw_speed"],
	"foe": ["weak_time", "weak_dealt", "hangover_speed", "hangover_max", "hangover_interval", "chill_speed", "jolt_keep", "debt_repeat", "debt_power"],
}
const MARK_WORKS := {
	"heart": ["heal", "rally", "regain", "reap", "snack"], "guard": ["cancel", "slow_shots", "aegis", "rampart", "magnet", "bank", "shield"], "coin": ["reward", "extra_level", "crop"], "call": ["gauge"],
	"foe": ["status", "spread", "shove", "echo"], "burst": ["area", "arrows", "field", "chain", "shatter", "collect", "spree", "surehit"], "speed": ["refund", "veil", "redash"],
}


static func mark(data: Dictionary) -> String:
	if data["line"] == "far" and data.get("pickable", true):
		return "curse"
	for spec: Dictionary in data.get("stats", []):
		for name: String in MARK_STATS:
			if spec["stat"] in MARK_STATS[name]:
				return name
	for spec: Dictionary in data.get("on", []):
		if spec["event"] == "death":
			return "heart"
		if spec["event"] == "call" or spec["event"] == "dash_end":
			return "call" if spec["event"] == "call" else "speed"
		for name: String in MARK_WORKS:
			if spec["do"] in MARK_WORKS[name]:
				return "heart" if spec.has("revive") else name
	return "power"


## 유물마다 따로 그린 그림(assets/icons/relic). 그림이 있는 유물부터 저절로 쓴다. 이름 → 그림의 자리
static var _drawn: Dictionary = {}


static func own_art(data: Dictionary) -> String:
	if _drawn.is_empty():
		for id: String in Relics.ALL:
			var path := "res://assets/icons/relic/%s.png" % id
			_drawn[Relics.ALL[id]["name"]] = path if ResourceLoader.exists(path) else ""
	return _drawn.get(data.get("name", ""), "")


## 유물의 그림: 따로 그린 것이 없으면 바꾸는 기술의 그림(막기 반격은 막기), 기술에 붙지 않으면 하는 일의 그림
static func icon(hero: String, data: Dictionary) -> String:
	var own := own_art(data)
	if own != "":
		return own
	var slot: String = data.get("slot", "")
	if slot == "":
		return "res://assets/icons/glyph/mark_%s.png" % mark(data)
	return "res://assets/icons/glyph/%s_%s.png" % ["common" if slot in ["dash", "call"] else hero, "guard" if slot == "magic" else slot]


## 아직 가지지 않은 개조 부품 최대 3개
## without: 방금 떼어 낸 부품. 다른 후보가 둘보다 적을 때만 다시 나온다
## seen: 앞에서 이미 보여 준 것. 다른 것이 모자랄 때만 다시 나온다
static func upgrades(state: RunState, rng: RandomNumberGenerator, without: String = "", seen: Array = []) -> Array[String]:
	var pool: Array[String] = []
	for id: String in Upgrades.ALL:
		var data: Dictionary = Upgrades.ALL[id]
		if not Upgrades.fits(id, state):
			continue
		if data.get("excludes", []).any(func(other: String) -> bool: return not state.mods.find("upgrade", other).is_empty()):
			continue
		pool.append(id)
	if pool.size() > 2:
		pool.erase(without)
	var late: Array[String] = []
	for id: String in seen:
		if id in pool:
			pool.erase(id)
			late.append(id)
	var out: Array[String] = []
	while out.size() < 3 and not (pool.is_empty() and late.is_empty()):
		out.append(_pop(late if pool.is_empty() else pool, rng))
	return out
