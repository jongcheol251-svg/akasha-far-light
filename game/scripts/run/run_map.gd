class_name RunMap
extends RefCounted
## 지역 하나의 갈림길 지도(외우주 제외). 지역에 들어갈 때 한 번 만들어 RunState.map에 저장한다.
## 지도: {boss: 보스 조합 번호, nodes: [{id, row, col, width, kind, skull, blue, mystery, next[]}]}
## row는 지역 안 순번(1부터), next는 다음 층의 id(왼쪽부터). 선끼리 엇갈리지 않는다.
## kind: fight, empty, mid, shop, garden, fountain, story, link, sealed, boss. mystery면 지도에 ?로 보인다

const TRIES := 200
const MAX_DOORS := 3


## wants: {fountain: bool, garden: bool, sealed: bool, gold_chance: float}
static func make(region: int, rng: RandomNumberGenerator, wants: Dictionary) -> Dictionary:
	var data: Dictionary = Regions.ALL[region]
	var map := {}
	for i in TRIES:
		map = _paths(int(data["rooms"]), data["widths"], rng)
		_place_kinds(map, data, rng, wants)
		if _fair(map, wants):
			break
	_paint(map, data, rng, float(wants.get("gold_chance", 0.0)))
	map["boss"] = rng.randi_range(0, data["bosses"].size() - 1)
	return map


# --- 길 ---

static func _paths(rows: int, widths: Array, rng: RandomNumberGenerator) -> Dictionary:
	var nodes: Array = []
	var before: Array = []
	for row in range(1, rows + 1):
		var width := 1 if row == 1 or row >= rows - 1 else rng.randi_range(widths[0], mini(widths[1], MAX_DOORS) if row == 2 else widths[1])
		var here: Array = []
		for col in width:
			here.append(nodes.size())
			nodes.append({"id": nodes.size(), "row": row, "col": col, "width": width, "kind": "fight", "skull": false, "blue": false, "mystery": false, "next": []})
		if not before.is_empty():
			_join(nodes, before, here, rng)
		before = here
	return {"nodes": nodes, "boss": 0}


## 두 층을 왼쪽부터 계단처럼 잇는다. 그래서 선이 엇갈리지 않고 모든 방이 이어진다.
## 문이 하나뿐인 방이 적도록 되도록 두 갈래씩 낸다
static func _join(nodes: Array, from: Array, to: Array, rng: RandomNumberGenerator) -> void:
	var a := 0
	var b := 0
	nodes[from[0]]["next"].append(to[0])
	while a < from.size() - 1 or b < to.size() - 1:
		var left_a := from.size() - 1 - a
		var left_b := to.size() - 1 - b
		var full: bool = nodes[from[a]]["next"].size() >= MAX_DOORS
		if left_a > 0 and left_b > 0 and (full or rng.randf() < RunRules.MAP_STRAIGHT):
			a += 1
			b += 1
		elif left_a > 0 and (left_b == 0 or (left_b <= 3 * left_a - 1 and rng.randf() < (0.1 if nodes[from[a]]["next"].size() < 2 else 0.85))):
			a += 1
		else:
			b += 1
		nodes[from[a]]["next"].append(to[b])


# --- 방의 종류 ---

## 아무 길이나 골랐을 때 그 방을 지날 확률
static func chances(map: Dictionary) -> Array[float]:
	var out: Array[float] = []
	out.resize(map["nodes"].size())
	out.fill(0.0)
	out[0] = 1.0
	for node: Dictionary in map["nodes"]:
		for next: int in node["next"]:
			out[next] += out[node["id"]] / node["next"].size()
	return out


static func _place_kinds(map: Dictionary, data: Dictionary, rng: RandomNumberGenerator, wants: Dictionary) -> void:
	var nodes: Array = map["nodes"]
	var rows: int = data["rooms"]
	nodes[-1]["kind"] = "boss"
	nodes[-2]["kind"] = "shop"
	if data["first_empty"]:
		nodes[0]["kind"] = "empty"
	var chance := chances(map)
	@warning_ignore("integer_division")
	var middle := rows / 2
	_spread(map, "shop", _free(map, middle - 1, middle + 1), RunRules.MAP_SHOPS, chance, rng)
	_one(map, "garden", 3, rng, wants.get("garden", false))
	_one(map, "fountain", 3, rng, wants.get("fountain", false))
	for kind: String in ["story", "sealed" if wants.get("sealed", false) and rng.randf() < 0.5 else "link"]:
		var id := _one(map, kind, 3, rng, true)
		if id >= 0:
			nodes[id]["mystery"] = true
	_spread(map, "mid", _free(map, 4, rows - 2), RunRules.MAP_MIDS, chance, rng)


static func _free(map: Dictionary, from: int, to: int) -> Array:
	return map["nodes"].filter(func(n: Dictionary) -> bool: return n["kind"] == "fight" and n["row"] >= from and n["row"] <= to).map(func(n: Dictionary) -> int: return n["id"])


static func _one(map: Dictionary, kind: String, from: int, rng: RandomNumberGenerator, wanted: bool) -> int:
	var free := _free(map, from, map["nodes"][-1]["row"] - 2)
	if not wanted or free.is_empty():
		return -1
	var id: int = free[rng.randi_range(0, free.size() - 1)]
	map["nodes"][id]["kind"] = kind
	return id


## 한 판에 만나는 평균 횟수가 target이 되도록 여러 방에 나눠 놓는다. 같은 종류가 잇달아 나오지 않는다
static func _spread(map: Dictionary, kind: String, free: Array, target: float, chance: Array[float], rng: RandomNumberGenerator) -> void:
	var nodes: Array = map["nodes"]
	while target > 0.0 and not free.is_empty():
		var id: int = free.pop_at(rng.randi_range(0, free.size() - 1))
		var close: bool = nodes[id]["next"].any(func(n: int) -> bool: return nodes[n]["kind"] == kind) \
			or nodes.any(func(n: Dictionary) -> bool: return n["kind"] == kind and n["next"].has(id))
		if close:
			continue
		if chance[id] > target and rng.randf() > target / chance[id]:
			return
		nodes[id]["kind"] = kind
		target -= chance[id]


## 중간 보스를 피하는 길이 있고, 있어야 할 방이 다 있다
static func _fair(map: Dictionary, wants: Dictionary) -> bool:
	var nodes: Array = map["nodes"]
	var kinds := nodes.map(func(n: Dictionary) -> String: return n["kind"])
	for kind: String in ["garden", "fountain"]:
		if wants.get(kind, false) and not kinds.has(kind):
			return false
	if not kinds.has("mid") or not kinds.has("story") or kinds.count("shop") < 2:
		return false
	var open := {0: true}
	for node: Dictionary in nodes:
		if open.has(node["id"]):
			for next: int in node["next"]:
				if nodes[next]["kind"] != "mid":
					open[next] = true
	return open.has(nodes.size() - 1)


## 전투 방의 해골과 보상 색
static func _paint(map: Dictionary, data: Dictionary, rng: RandomNumberGenerator, gold_chance: float) -> void:
	var nodes: Array = map["nodes"]
	# 거기까지 파란 보상이 몇 번 이어졌는가(가장 짧은 길)
	var streaks := {0: 0}
	for node: Dictionary in nodes:
		var streak: int = streaks[node["id"]]
		if node["kind"] == "fight" and node["id"] > 0:
			node["skull"] = node["row"] >= 5 and rng.randf() < RunRules.SKULL_CHANCE
			node["blue"] = rng.randf() < float(data["blue"]) * pow(RunRules.BLUE_STREAK, streak) - gold_chance
			streak = streak + 1 if node["blue"] else 0
		for next: int in node["next"]:
			streaks[next] = mini(streaks.get(next, 99), streak)


# --- 묻기 ---

## from에서 to까지 갈 수 있는가(같은 방이면 참)
static func reaches(map: Dictionary, from: int, to: int) -> bool:
	return reach(map, from).has(to)


## from에서 갈 수 있는 모든 방(자신 포함)
static func reach(map: Dictionary, from: int) -> Dictionary:
	var out := {from: true}
	for node: Dictionary in map["nodes"]:
		if out.has(node["id"]):
			for next: int in node["next"]:
				out[next] = true
	return out


## 층은 아는데 방을 모를 때(예전 저장, 시험)
static func find(map: Dictionary, row: int, kind: String) -> int:
	var here: Array = map["nodes"].filter(func(n: Dictionary) -> bool: return n["row"] == clampi(row, 1, map["nodes"][-1]["row"]))
	for node: Dictionary in here:
		if node["kind"] == kind:
			return node["id"]
	return here[0]["id"]


static func icon(node: Dictionary) -> String:
	if node["mystery"]:
		return "mystery"
	return "skull" if node["skull"] else node["kind"]
