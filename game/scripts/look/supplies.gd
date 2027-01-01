class_name Supplies
extends RefCounted
## 지역에 들어설 때 그 지역의 적 그림과 맵 부품을 한꺼번에 읽어 잡아 둔다. 적이 처음 나타날 때마다 멈추지 않게 한다.
## 화면이 없는 시험에서는 아무 일도 하지 않는다(Loading.main이 없다)

static var _now: String = ""


## 구역에 들어서기 직전에 부른다. 새 지역이면 덮고 읽는다
static func enter(state: RunState, freeze: bool) -> void:
	if Loading.main == null:
		return
	var key := "%s %s %s" % [state.region, state.map.get("boss", -1), state.room.get("challenge", false)]
	if key == _now and Loading.has("region"):
		Loading.room(freeze)
		return
	_now = key
	Loading.cover(Regions.ALL[state.region]["name"], freeze)
	Loading.fetch("region", paths(state))


## 탐사를 마치면 놓아준다
static func leave() -> void:
	_now = ""
	Loading.let_go("region")


static func paths(state: RunState) -> Array:
	var out: Array = []
	for sheet: String in sheets(state):
		out.append("res://assets/dots/%s.png" % sheet)
	var folder := "res://assets/map/%s/" % Regions.ALL[state.region]["id"]
	for file in ResourceLoader.list_directory(folder):
		if file.get_extension() == "glb":
			out.append(folder + file)
	return out


## 이 지역에서 볼 적의 그림들
static func sheets(state: RunState) -> Array:
	var out := {}
	var data: Dictionary = Regions.ALL[state.region]
	var kinds: Array = EncounterBuilder.pool(state.region, 99)
	var sets: Array = data["bosses"]
	var pick := int(state.map.get("boss", -1))
	for i in sets.size():
		if pick < 0 or i == pick:
			kinds += sets[i]
	if Rush.on(state) and state.room.get("challenge", false):
		kinds += Rush.kinds(state.room)
	var seen := {}
	while not kinds.is_empty():
		var kind: String = kinds.pop_back()
		if seen.has(kind):
			continue
		seen[kind] = true
		var spec: Dictionary = Foes.ALL.get(kind, Bosses.find(kind) if Bosses.known(kind) else {})
		out[DotActor.sheet_for(kind, spec)] = true
		if spec.has("bare"):
			out[spec["bare"]] = true
		for attack: Dictionary in spec.get("attacks", []):
			if RollingWall.SHEETS.has(attack.get("look", "")):
				out[RollingWall.SHEETS[attack["look"]][0]] = true
		if spec.has("ghost"):
			kinds.append(spec["ghost"])
		for bar: Dictionary in [spec] + spec.get("bars", []):
			out[bar.get("sheet", kind)] = true
			for phase: Dictionary in bar.get("phases", []):
				kinds += phase.get("summon", {}).keys()
	for item: Variant in data["mids"]:
		for kind: String in item if item is Array else [item]:
			out[DotActor.sheet_for(kind, Foes.find(kind, true))] = true
	return out.keys().filter(func(sheet: String) -> bool: return DotSheets.ALL.has(sheet))
