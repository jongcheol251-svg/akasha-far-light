extends MetaScreen


func title_text() -> String:
	return "위험 항로 계약"


func note_text() -> String:
	if not MetaRules.contracts_open(save):
		return "빛의 근원에 한 번 도달하면 열립니다."
	return "위험도 %d / %d     위험도를 올려 지역 보스를 쓰러뜨리면, 위험도마다 한 번씩 특별한 보상을 받습니다. (20까지)" % [MetaRules.heat(save), Contracts.max_heat()]


func fill() -> void:
	var open := MetaRules.contracts_open(save)
	for id: String in Contracts.ALL:
		var data: Dictionary = Contracts.ALL[id]
		var level := int(save.data["contracts"].get(id, 0))
		var top := MetaRules.contract_max(save, id)
		var detail := Mods.describe(data, {"level": maxi(level, 1)})
		var next: String = "" if level >= data["heat"].size() else "  (다음 단계 위험도 +%d)" % data["heat"][level]
		if top < data["heat"].size():
			next += "  마지막 단계는 탐사선 공사를 마쳐야 열립니다."
		row("%s  %d/%d%s" % [data["name"], level, data["heat"].size(), next], detail, [
			["내리기", open and level > 0, _change.bind(id, level - 1)],
			["올리기", open and level < top, _change.bind(id, level + 1)]], Color(1.0, 0.6, 0.55) if level > 0 else Color.WHITE)


func _change(id: String, level: int) -> void:
	MetaRules.set_contract(save, id, level)
	changed()
