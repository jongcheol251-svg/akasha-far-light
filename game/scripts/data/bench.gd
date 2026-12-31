class_name Bench
extends RefCounted
## 장비 정비대: 떠나기 전에 부품을 내고 지금 모험가의 개조 부품 하나를 골라 붙인다. 붙인 것은 그 모험가가 다음 탐사를 떠날 때 함께 나간다.
## 탐사에서 얻은 것과 똑같은 개조 부품이라, 한 탐사에 붙일 수 있는 수(RunRules.UPGRADE_MAX)에 들어간다

const PRICE := {"part": 90}


## 이 모험가가 고를 수 있는 것. 함께할 때만 듣는 부품은 혼자 떠나면 헛것이 되므로 놓지 않는다
static func options(hero: String) -> Array:
	return Upgrades.ALL.keys().filter(func(id: String) -> bool: return Upgrades.ALL[id]["hero"] == hero and not Upgrades.ALL[id].get("party", false))


## 맡겨 둔 것. 없으면 빈 글
static func chosen(save: Save, hero: String) -> String:
	var id := str(save.data["bench"].get(hero, ""))
	return id if id in options(hero) else ""


static func can_order(save: Save, hero: String, id: String) -> bool:
	return Works.owned(save, "bench") and chosen(save, hero) == "" and id in options(hero) and Cafe.can_pay(save, PRICE)


## 하나를 맡긴다. 이미 맡겼으면 바꿀 수 없다
static func order(save: Save, hero: String, id: String) -> bool:
	if not can_order(save, hero, id) or not Cafe.pay(save, PRICE):
		return false
	save.data["bench"][hero] = id
	return true


## 새 판에 붙이고 비운다. 다른 모험가의 것은 그대로 남는다
static func load_out(save: Save, state: RunState) -> void:
	var id := chosen(save, state.hero)
	if id != "":
		state.mods.attach("upgrade", id)
	save.data["bench"].erase(state.hero)
