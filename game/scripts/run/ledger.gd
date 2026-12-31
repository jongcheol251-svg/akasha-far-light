class_name Ledger
extends RefCounted
## 결산 창의 장부: 어느 기술과 어느 유물이 피해를 얼마나 냈는가. 사람마다 판의 기록(record["book"])에 쌓고 판과 함께 저장한다.
## 열쇠는 "slot:attack"(내 기술), "relic:storm_attack"(유물), "upgrade:..."(개조)처럼 "종류:이름"이다.
## 유물이 스스로 낸 피해는 그 유물의 것이다. 피해를 키우는 유물은, 키운 만큼을 키운 힘에 따라 나눠 갖는다.
## 규칙에는 영향이 없다

const SLOTS: Array[String] = ["attack", "q", "magic", "e", "dash", "call", "etc"]


static func blank() -> Dictionary:
	return {"dealt": {}, "mend": {}, "uses": {}, "found": []}


## 옛 저장에는 장부가 없다
static func of(record: Dictionary) -> Dictionary:
	return record.get_or_add("book", blank())


## 유물, 공명, 각성, 개조처럼 이번 판에 모은 것인가
static func is_own(key: String) -> bool:
	return key.get_slice(":", 0) in ["relic", "resonance", "step", "awaken", "zenith", "upgrade"]


## 열쇠의 이름과 색, 그림: {name, line, icon}
static func about(key: String, hero: String) -> Dictionary:
	var kind := key.get_slice(":", 0)
	var id := key.get_slice(":", 1)
	var data := Catalog.find(kind, id)
	if kind == "slot" or not data.has("name"):
		return {"name": ResultScreen.skill_name(hero, id), "line": "", "icon": ResultScreen.skill_art(hero, id), "color": Portraits.color(hero)}
	if kind == "upgrade":
		return {"name": data["name"], "line": "", "icon": ResultScreen.skill_art(hero, ""), "color": Portraits.color(hero)}
	return {"name": data["name"], "line": data.get("line", ""), "icon": Offers.icon(hero, data) if kind == "relic" else "" if data.has("line") else ResultScreen.skill_art(hero, ""), "color": Links.color(data) if data.has("line") else Portraits.color(hero)}


## 결산에 보일 공명과 각성: [{source, id, data, dealt, mend, uses}]
static func links(kit: Kit) -> Array[Dictionary]:
	var book := of(kit.record)
	var out: Array[Dictionary] = []
	# 조력 단계는 피해를 준 것만 적는다
	var keys: Array = kit.record.get("links", []) + book["dealt"].keys().filter(func(key: String) -> bool: return key.begins_with("step:") and book["dealt"][key] >= 1.0)
	for key: String in keys:
		var data := Links.find(key.get_slice(":", 0), key.get_slice(":", 1))
		if not data.is_empty():
			out.append({"source": key.get_slice(":", 0), "id": key.get_slice(":", 1), "data": data, "dealt": float(book["dealt"].get(key, 0.0)), "mend": float(book["mend"].get(key, 0.0)), "uses": int(book["uses"].get(key, 0))})
	return out


static func add(book: Dictionary, kind: String, key: String, amount: float) -> void:
	book[kind][key] = float(book[kind].get(key, 0.0)) + amount


## 한 번의 타격을 나눠 적는다. lifts: 피해를 키운 것 → 키운 힘(배율의 로그)
static func split(book: Dictionary, base: String, dealt: float, lifts: Dictionary) -> void:
	var sum := 0.0
	for key: String in lifts:
		sum += lifts[key]
	var rest := dealt
	if sum > 0.0001:
		var gain := dealt * (1.0 - exp(-sum))
		rest -= gain
		for key: String in lifts:
			# 유물이 아닌 것(기록기, 호감도, 물건)이 키운 몫은 원래 공격에 남는다
			var share: float = gain * lifts[key] / sum
			add(book, "dealt", key if is_own(key) else base, share)
	add(book, "dealt", base, rest)


static func total(book: Dictionary, kind: String = "dealt", start: String = "") -> float:
	var out := 0.0
	for key: String in book[kind]:
		if key.begins_with(start):
			out += float(book[kind][key])
	return out


## 결산에 보일 유물: [{id, data, held, rarity, level, dealt, mend, uses}]. 피해, 회복, 발동 수가 많은 차례
static func relics(kit: Kit) -> Array[Dictionary]:
	var book := of(kit.record)
	var ids: Array = book["found"].duplicate()
	for entry in kit.mods.of_source("relic"):
		if not entry["id"] in ids:
			ids.append(entry["id"])
	var out: Array[Dictionary] = []
	for id: String in ids:
		if not Relics.ALL.has(id):
			continue
		var entry := kit.mods.find("relic", id)
		var key := "relic:" + id
		out.append({"id": id, "data": Relics.ALL[id], "held": not entry.is_empty(), "rarity": entry.get("rarity", 0), "level": entry.get("level", 1),
			"dealt": float(book["dealt"].get(key, 0.0)), "mend": float(book["mend"].get(key, 0.0)), "uses": int(book["uses"].get(key, 0))})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		for field: String in ["dealt", "mend", "uses"]:
			if not is_equal_approx(a[field], b[field]):
				return a[field] > b[field]
		return a["id"] < b["id"])
	return out
