class_name Loadout
extends RefCounted
## 판 밖 성장을 한 판에 싣는다: 기록기, 물건, 장비 형태, 계약. 공사와 도움 모드는 MetaRules.attach_ship_mods가 구역마다 붙인다.


## hero: 함께할 때 고른 모험가. 아직 합류하지 않은 모험가도 고를 수 있다
## contracts: 함께할 때 모두가 따르는 방장의 계약. pinned: 함께할 때 방장이 고정한 조력자
static func new_run(save: Save, seed_value: int, hero: String = "", contracts: Variant = null, pinned: Variant = null) -> RunState:
	var state := RunState.new()
	state.kit.save = save
	state.hero = hero if hero != "" else (save.data["hero"] if save.data["hero"] in MetaRules.heroes(save) else "lisha")
	state.start(seed_value, pinned if pinned is String else Companions.pinned(save))
	var data := save.data
	var pledged: Dictionary = contracts if contracts is Dictionary else data["contracts"]
	var known := Contracts.table(Contracts.is_rush(pledged))
	if Contracts.is_rush(pledged):
		state.rush = Rush.fresh()
	# 계약 '정기 점검'은 기록기를 아래 줄부터 끈다
	var rows := 12
	for id: String in pledged:
		if known.has(id):
			rows -= int(known[id].get("disable_rows", 0)) * int(pledged[id])
	for id: String in data["recorder"]:
		if data["recorder"][id] > 0 and RecorderData.ALL.has(id) and is_on(save, id) and RecorderData.ALL[id]["row"] <= rows:
			state.mods.attach("recorder", id, {"level": data["recorder"][id]})
	var form := MetaRules.form_of(save, state.hero)
	if Heroes.FORMS.has(form) and Heroes.FORMS[form]["hero"] == state.hero:
		state.mods.attach("form", form, {"level": data["forms"].get(form, 1 if hero == "" else int(Heroes.FORMS[form]["base"]))})
	for id: String in pledged:
		var level := int(pledged[id])
		if level > 0 and known.has(id):
			state.mods.attach("contract", id, {"level": level})
			for i in level:
				state.heat += int(known[id]["heat"][i])
	put_keepsake(save, state)
	Honors.attach(save, state.mods, Rush.on(state))
	Cafe.load_out(save, state)
	Bench.load_out(save, state)
	state.credits += int(state.mods.stat("start_credits", 0.0))
	state.revives = int(state.mods.stat("start_revives", 0.0))
	state.revives_max = state.revives
	Companions.load_out(save, state)
	state.dice = int(state.mods.stat("start_dice", 0.0))
	state.pick_dice = int(state.mods.stat("start_pick_dice", 0.0))
	return state


## 같은 줄의 A와 B 가운데 켠 쪽(기본 A)
static func is_on(save: Save, id: String) -> bool:
	var line: Dictionary = RecorderData.ALL[id]
	return save.data["recorder_side"].get(line["row"], "A") == line["side"]


## 이번 탐사에서 이미 놓은 물건인가
static func left_behind(state: RunState, id: String) -> bool:
	return state.used.has("left_" + id)


## 물건은 한 번에 하나. 휴식 구역에서 바꿀 때도 이것을 부른다
static func put_keepsake(save: Save, state: RunState) -> void:
	var id: String = save.data["keepsake"]
	# 놓은 물건은 이번 탐사에서 다시 지닐 수 없다
	for entry in state.mods.of_source("keepsake"):
		if entry["id"] != id:
			state.used["left_" + entry["id"]] = true
	state.mods.detach_source("keepsake")
	state.mods.detach_source("keepsake_bonus")
	if not Keepsakes.ALL.has(id):
		return
	var level: int = save.data["keepsakes"].get(id, {}).get("level", 1)
	state.mods.attach("keepsake", id, {"level": level})
	# 지니는 순간 받는 것은 판마다 한 번
	var data: Dictionary = Keepsakes.ALL[id]
	if data.has("equip_credits") and not state.used.has(id):
		state.used[id] = true
		state.credits += int(data["equip_credits"][level - 1])
