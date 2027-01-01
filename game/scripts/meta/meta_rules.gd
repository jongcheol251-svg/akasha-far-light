class_name MetaRules
extends RefCounted
## 판 밖 성장의 규칙: 사기, 고르기, 선물, 전투 수 세기, 판의 결과, 표준 성장 상태. 저장 파일 쓰기는 부르는 쪽이 한다.

const ASSIST_BASE := 0.2
const ASSIST_STEP := 0.02
const ASSIST_MAX := 0.8


# --- 항해 기록기 ---

static func row_group(row: int) -> int:
	for i in RecorderData.ROW_GROUPS.size():
		var group: Array = RecorderData.ROW_GROUPS[i]
		if row >= group[0] and row <= group[1]:
			return i
	return -1


static func row_open(save: Save, row: int) -> bool:
	var group := row_group(row)
	return group < 0 or save.data["recorder_rows"].has(group)


## 앞 묶음부터 차례로 연다
static func open_rows(save: Save, group: int) -> bool:
	if save.data["recorder_rows"].has(group) or (group > 0 and not save.data["recorder_rows"].has(group - 1)):
		return false
	if not save.spend("card", RecorderData.ROW_GROUPS[group][2]):
		return false
	save.data["recorder_rows"][group] = true
	return true


static func side_b_open(save: Save) -> bool:
	return int(save.data["totals"].get("shard", 0)) >= RecorderData.SIDE_B_SHARDS


static func recorder_usable(save: Save, id: String) -> bool:
	var line: Dictionary = RecorderData.ALL[id]
	return row_open(save, line["row"]) and (line["side"] == "A" or side_b_open(save))


## 다음 단계의 값. 끝까지 올렸으면 -1
static func recorder_cost(save: Save, id: String) -> int:
	var costs: Array = RecorderData.ALL[id]["costs"]
	var level := int(save.data["recorder"].get(id, 0))
	return int(costs[level]) if level < costs.size() else -1


static func buy_recorder(save: Save, id: String) -> bool:
	var cost := recorder_cost(save, id)
	if cost < 0 or not recorder_usable(save, id) or not save.spend("shard", cost):
		return false
	save.data["recorder"][id] = int(save.data["recorder"].get(id, 0)) + 1
	return true


static func set_side(save: Save, row: int, side: String) -> bool:
	if not row_open(save, row) or (side == "B" and not side_b_open(save)):
		return false
	save.data["recorder_side"][row] = side
	return true


static func recorder_spent(save: Save) -> int:
	var sum := 0
	for id: String in save.data["recorder"]:
		if RecorderData.ALL.has(id):
			var costs: Array = RecorderData.ALL[id]["costs"]
			for i in mini(int(save.data["recorder"][id]), costs.size()):
				sum += int(costs[i])
	return sum


## 인증 카드 1장으로 모든 단계를 지우고 기록 조각을 돌려받는다
static func reset_recorder(save: Save) -> bool:
	var back := recorder_spent(save)
	if back <= 0 or not save.spend("card", RecorderData.RESET_CARDS):
		return false
	save.data["recorder"] = {}
	save.data["money"]["shard"] += back  # 돌려받는 것은 '모은 양'에 넣지 않는다
	return true


# --- 장비 형태 ---

static func form_level(save: Save, id: String) -> int:
	return int(save.data["forms"].get(id, 0))


static func form_rank(save: Save, id: String) -> int:
	return maxi(form_level(save, id) - int(Heroes.FORMS[id]["base"]), 0)


static func form_cost(save: Save, id: String) -> int:
	var data: Dictionary = Heroes.FORMS[id]
	var step := form_level(save, id) - int(data["base"])
	return int(data["costs"][step]) if step >= 0 and step < data["costs"].size() else -1


static func buy_form(save: Save, id: String) -> bool:
	var cost := form_cost(save, id)
	if cost < 0 or not save.spend("antimatter", cost):
		return false
	save.data["forms"][id] = form_level(save, id) + 1
	return true


## 함께할 때 고른 모험가는 혼자일 때 고른 사람과 다를 수 있다. 그 모험가의 것으로 따로 적어 둔다
static func equip_form(save: Save, id: String) -> bool:
	if form_level(save, id) <= 0:
		return false
	if Heroes.FORMS[id]["hero"] == save.data["hero"]:
		save.data["form"] = id
	else:
		save.data["form_by"][Heroes.FORMS[id]["hero"]] = id
	return true


## 이 모험가가 쓸 장비 형태
static func form_of(save: Save, hero: String) -> String:
	return save.data["form"] if hero == save.data["hero"] else save.data["form_by"].get(hero, Heroes.ALL[hero]["forms"][0])


## 처음 형태는 값 없이 쓴다
static func open_first(save: Save, hero: String) -> void:
	var first: String = Heroes.ALL[hero]["forms"][0]
	save.data["forms"][first] = maxi(form_level(save, first), int(Heroes.FORMS[first]["base"]))


## 지금 출발할 수 있는 모험가. 리샤는 처음부터, 나머지는 의뢰서를 받아 합류한 뒤에
static func heroes(save: Save) -> Array[String]:
	var out: Array[String] = []
	for id: String in Heroes.ALL:
		if id == "lisha" or Companions.joined(save, id) or save.data["settings"]["open_all"]:
			out.append(id)
	return out


## 다음에 출발할 모험가를 바꾼다. 장비 형태는 모험가마다 마지막에 쓰던 것으로 돌아온다
static func pick_hero(save: Save, id: String) -> bool:
	if not id in heroes(save):
		return false
	save.data["form_by"][save.data["hero"]] = save.data["form"]
	save.data["hero"] = id
	open_first(save, id)
	save.data["form"] = save.data["form_by"].get(id, Heroes.ALL[id]["forms"][0])
	return true


# --- 계약 ---

## 보통 탐사의 계약은 첫 승리 뒤에, 보스 러시의 계약은 보스 러시를 한 번 완주한 뒤에 열린다
static func contracts_open(save: Save, rush: bool = false) -> bool:
	return not save.data["rush"]["clears"].is_empty() if rush else int(save.data["stats"]["wins"]) > 0


static func contract_max(save: Save, id: String) -> int:
	var data: Dictionary = Contracts.every()[id]
	var top: int = data["heat"].size()
	if data.has("work") and not Works.owned(save, data["work"]):
		top -= 1
	return top


static func set_contract(save: Save, id: String, level: int) -> bool:
	var rush := Contracts.RUSH_ALL.has(id)
	if not contracts_open(save, rush) or level < 0 or level > contract_max(save, id):
		return false
	save.data["rush_contracts" if rush else "contracts"][id] = level
	return true


static func heat(save: Save, rush: bool = false) -> int:
	return Contracts.heat_of(save.data["rush_contracts" if rush else "contracts"])


# --- 물건과 선물 ---

## 이 인물에게서 다음에 받을 물건. 다 받았으면 ""
static func next_keepsake(save: Save, who: String) -> String:
	for id: String in Keepsakes.ALL:
		if Keepsakes.ALL[id]["giver"] == who and not save.data["keepsakes"].has(id):
			return id
	return ""


## 원두 하나로 물건을 받고, 다 받은 뒤에도 호감도가 가득 찰 때까지 선물할 수 있다. 흑령회 상인은 물건만 준다
static func gift_kind(save: Save, who: String) -> String:
	return "beans" if next_keepsake(save, who) != "" or (Companions.AIDS.has(who) and Companions.points(save, who) < Companions.most()) else ""


## 선물한다. 했으면 true. 받은 물건은 next_keepsake를 먼저 읽어 알 수 있다
## fine이면 특급 원두: 물건은 받지 않고 호감도가 FINE_GIFT만큼 오른다
static func gift(save: Save, who: String, fine: bool = false) -> bool:
	if fine:
		if not can_gift_fine(save, who) or not save.spend("fine_beans", 1):
			return false
		save.data["bonds"][who] = int(save.data["bonds"].get(who, 0)) + FINE_GIFT
		return true
	var money := gift_kind(save, who)
	if money == "":
		return false
	var item := next_keepsake(save, who)
	if not save.spend(money, 1):
		return false
	if item != "":
		save.data["keepsakes"][item] = {"battles": 0, "level": 1}
	save.data["bonds"][who] = int(save.data["bonds"].get(who, 0)) + 1
	return true


const FINE_GIFT := 4


static func can_gift_fine(save: Save, who: String) -> bool:
	return Companions.AIDS.has(who) and Companions.points(save, who) < Companions.most()


static func equip_keepsake(save: Save, id: String) -> bool:
	if id != "" and not save.data["keepsakes"].has(id):
		return false
	save.data["keepsake"] = id
	return true


## 다음 등급까지의 전투 수. 끝까지 올랐으면 더 세지 않는다
static func rank_text(item: Dictionary) -> String:
	var level := int(item.get("level", 1))
	return "MAX" if level > Keepsakes.RANK_BATTLES.size() else "전투 %d/%d" % [int(item.get("battles", 0)), Keepsakes.RANK_BATTLES[level - 1]]


static func rank_for(battles: int) -> int:
	var rank := 1
	for need: int in Keepsakes.RANK_BATTLES:
		if battles >= need:
			rank += 1
	return rank


## 전투 하나를 끝냈다: 지닌 물건의 전투 수
static func encounter(save: Save, state: RunState) -> void:
	for entry in state.mods.of_source("keepsake"):
		var item: Dictionary = save.data["keepsakes"].get(entry["id"], {})
		if item.is_empty():
			continue
		item["battles"] = int(item.get("battles", 0)) + 1
		item["level"] = maxi(int(item.get("level", 1)), rank_for(item["battles"]))
		entry["level"] = item["level"]


## 지닌 계열 물건이 아직 힘을 쓰지 않았으면 그 계열
static func gift_line(state: RunState) -> String:
	for entry in state.mods.of_source("keepsake"):
		var line: String = entry["data"].get("line", "")
		if line != "" and not state.used.has(entry["id"]) and Offers.has_offer(state, line):
			return line
	return ""


## 효과가 잠깐 쓰는 보정. 비우면 떼기만 한다
static func set_bonus(mods: Mods, key: String, stats: Array) -> void:
	mods.detach("keepsake_bonus", key)
	if not stats.is_empty():
		mods.attach_data("keepsake_bonus", key, {"stats": stats})


# --- 도움 모드 ---

static func assist_reduction(save: Save) -> float:
	if not save.rule("assist"):
		return 0.0
	return minf(ASSIST_BASE + ASSIST_STEP * int(save.data["assist_deaths"]), ASSIST_MAX)


## 구역에 들어갈 때 공사와 도움 모드의 보정을 새로 붙인다. 저장 파일에서 되살리지 않고 늘 지금 설정을 따른다
static func attach_ship_mods(save: Save, state: RunState) -> void:
	state.mods.detach_source("works")
	state.mods.detach_source("assist")
	Companions.attach_aids(save, state.mods)
	Honors.attach(save, state.mods, Rush.on(state))
	var works := Works.mod_data(save)
	var extra_hp := int(state.used.get("works_hp", 0))
	if extra_hp > 0:
		works.get_or_add("name", "탐사선 공사")
		works.get_or_add("stats", []).append({"stat": "max_hp", "flat": extra_hp})
	if not works.is_empty():
		state.mods.attach_data("works", "works", works)
	var cut := assist_reduction(save)
	if cut > 0.0:
		state.mods.attach_data("assist", "assist", {"name": "도움 모드", "stats": [{"stat": "damage_taken", "mul": 1.0 - cut}]})


# --- 판의 끝 ---

## 이번 탐사의 원두가 최저 획득량보다 적으면 채워 준다. 채운 수를 돌려준다
static func fill_beans(save: Save, state: RunState) -> int:
	var bosses: int = state.record.get("bosses", []).size()
	if bosses == 0 and state.number < RunRules.BEAN_ROOMS:
		return 0
	var more := maxi(RunRules.BEANS_LEAST + bosses - int(state.record.get("beans", 0)), 0)
	save.gain("beans", more)
	state.record["bean_pay"] = more
	return more


## 전투 시간 14분, 받은 피해 800: 도전 목표의 기준
const SWIFT_TIME := 14.0 * 60.0
const TOUGH_TAKEN := 800.0


## 도전 목표가 읽는 기록들. 다시 재지 못하는 것은 가장 좋았던 값만 남긴다
static func note_feats(save: Save, state: RunState, won: bool) -> void:
	var totals: Dictionary = save.data["totals"]
	var record := state.record
	var raise_to := func(key: String, value: int) -> void: totals[key] = maxi(int(totals.get(key, 0)), value)
	raise_to.call("flawless", int(record.get("perfects", 0)))
	raise_to.call("rush", int(Peak.of(record)["rush"]))
	raise_to.call("chain", int(Peak.of(record)["chain"]))
	for region: int in record.get("clean", []):
		totals.get_or_add("clean", {})[region] = true
	if not won:
		return
	var best: Dictionary = totals.get_or_add("hero_heat", {})
	best[state.hero] = maxi(int(best.get(state.hero, 0)), state.heat)
	# 도중에 합류한 사람은 처음부터 끝까지 해낸 것이 아니다
	if record.get("late", false):
		return
	if float(record["time"]) <= SWIFT_TIME:
		raise_to.call("swift", 1)
	if float(record["taken"]) <= TOUGH_TAKEN:
		raise_to.call("tough", 1)
	if state.heat >= 6 and not record.get("revived", false):
		raise_to.call("steady", 1)
	if not record.get("bought", false):
		raise_to.call("frugal", 1)
	if state.heat >= 4 and state.kits.size() > 1:
		raise_to.call("together", 1)


## 이 모험가로 빛의 근원에 도달한 가장 높은 위험도. 아직이면 -1
static func hero_best(save: Save, hero: String) -> int:
	return int(save.data["totals"].get("hero_heat", {}).get(hero, -1))


## 이 모험가로 보스 러시를 완주한 가장 높은 위험도. 아직이면 -1. 보통 탐사의 기록과 섞이지 않는다
static func rush_best(save: Save, hero: String) -> int:
	return int(save.data["rush"]["heats"].get(hero, 0 if save.data["rush"]["clears"].has(hero) else -1))


static func finish_run(save: Save, state: RunState, won: bool) -> void:
	note_feats(save, state, won)
	fill_beans(save, state)
	var totals: Dictionary = save.data["totals"]
	totals["kills"] = int(totals.get("kills", 0)) + int(state.record.get("kills", 0))
	for region: int in state.record.get("bosses", []):
		var key := "boss%d" % region
		totals[key] = int(totals.get(key, 0)) + 1
	totals["relics"] = int(totals.get("relics", 0)) + int(state.record.get("picked", 0))
	totals["upgrades"] = int(totals.get("upgrades", 0)) + state.mods.of_source("upgrade").size()
	if Companions.level(save, "bryn") >= 3 and not state.mods.of_source("pact").is_empty() and state.record.get("bosses", []).size() >= 2:
		save.gain("card", 1)
	var lines: Dictionary = totals.get_or_add("lines", {})
	for line: String in state.record.get("lines", []):
		lines[line] = true
	if won:
		state.record["honors"] = Honors.gained(int(totals.get("heat", 0)), state.heat)
		totals["heat"] = maxi(int(totals.get("heat", 0)), state.heat)
		for entry in state.mods.of_source("form"):
			totals.get_or_add("forms_won", {})[entry["id"]] = true
		if not state.mods.find("keepsake", "void_egg").is_empty():
			totals["egg"] = 1
	elif save.rule("assist") and not state.record.get("returned", false):
		save.data["assist_deaths"] += 1


# --- 표준 성장 상태 (run-spec 8절) ---

## 한 판 승률을 재는 상태: 항해 기록기 비용의 약 40%, 물건 2등급, 형태 3단계, 위험도 0.
## 저장하지 않은 Save를 돌려준다. Loadout.new_run(MetaRules.standard_progress(), seed)로 쓴다
static func standard_progress(path: String = "user://standard.json", hero: String = "lisha") -> Save:
	var save := Save.new(path)
	var data := save.data
	data["stats"] = {"runs": 25, "wins": 0, "deaths": 25, "last": {}}
	data["totals"] = {"shard": 8000}
	data["recorder_rows"] = {0: true, 1: true, 2: true, 3: true}
	# A쪽 합 7,550 / 18,800 = 40%
	data["recorder"] = {"blind_spot": 5, "field_aid": 3, "recall_hold": 2, "extra_step": 1, "tag_strike": 5, "quick_hands": 2,
		"travel_fund": 10, "thick_suit": 10, "overlap": 2, "lucky_find": 40, "deep_find": 5, "reroute": 3}
	data["keepsakes"] = {"worn_strap": {"battles": Keepsakes.RANK_BATTLES[0], "level": 2}}
	data["keepsake"] = "worn_strap"
	# 25번 탐사하며 고른 유물: 아홉 명 모두 호감도 3
	for who: String in Portraits.OWN:
		data["helped"][who] = Companions.STEPS[2] * Companions.HELP_EACH
	data["forms"] = {"lisha_basic": int(Heroes.FORMS["lisha_basic"]["base"]) + 3}
	data["form"] = "lisha_basic"
	if hero != "lisha":
		data["settings"]["open_all"] = true
		pick_hero(save, hero)
		data["forms"][data["form"]] = int(Heroes.FORMS[data["form"]]["base"]) + 3
	data["works"] = {"fountain_2": true, "fountain_3": true, "fountain_4": true, "chest_1": true, "keepsake_rest": true}
	return save
