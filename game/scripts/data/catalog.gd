class_name Catalog
extends RefCounted
## 보정의 출처 이름 → 데이터 표


static func table(source: String) -> Dictionary:
	match source:
		"relic":
			return Relics.ALL
		"upgrade":
			return Upgrades.ALL
		"keepsake":
			return Keepsakes.ALL
		"recorder":
			return RecorderData.ALL
		"contract":
			return Contracts.every()
		"form":
			return Heroes.FORMS
		"vending":
			return Shop.VENDING
		"item":
			return Shop.ITEMS
		"own":
			return Stories.OWN
		"brew":
			return Cafe.BREWS
		"kit":
			return Cafe.KITS
		"resonance":
			return Links.RESONANCE
		"awaken":
			return Links.AWAKEN
		"zenith":
			return Steps.ZENITH
	return {}


static func find(source: String, id: String) -> Dictionary:
	# 계약은 얻는 것과 대가의 짝이라 표가 아니라 그때그때 만든다
	# 조력 단계의 이름은 사람과 차례로 만든다
	if source == "step":
		return Steps.find(id)
	return Pacts.find(id) if source == "pact" else table(source).get(id, {})
