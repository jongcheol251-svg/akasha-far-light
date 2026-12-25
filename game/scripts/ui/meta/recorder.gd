extends MetaScreen


func title_text() -> String:
	return "항해 기록기"


func money_ids() -> Array:
	return ["shard", "card"]


func note_text() -> String:
	if MetaRules.side_b_open(save):
		return "줄마다 A와 B 가운데 하나만 켤 수 있습니다."
	return "기록 조각을 모두 %d개 모으면 B 쪽도 열립니다. (지금까지 %d개)" % [RecorderData.SIDE_B_SHARDS, int(save.data["totals"].get("shard", 0))]


func fill() -> void:
	for i in RecorderData.ROW_GROUPS.size():
		var group: Array = RecorderData.ROW_GROUPS[i]
		if not save.data["recorder_rows"].has(i):
			var can: bool = save.data["money"]["card"] >= group[2] and (i == 0 or save.data["recorder_rows"].has(i - 1))
			row("%d~%d번 줄 잠김" % [group[0], group[1]], "", [["열기: 카드 %d" % group[2], can, func() -> void:
				MetaRules.open_rows(save, i)
				changed()]], DIM)
	var back := MetaRules.recorder_spent(save)
	row("모두 초기화", "지금까지 쓴 기록 조각 %d개를 모두 돌려받습니다." % back, [["카드 %d" % RecorderData.RESET_CARDS, back > 0 and save.data["money"]["card"] >= RecorderData.RESET_CARDS,
		func() -> void:
			MetaRules.reset_recorder(save)
			changed()]])
	for id: String in RecorderData.ALL:
		_line(id)


func _line(id: String) -> void:
	var data: Dictionary = RecorderData.ALL[id]
	var level := int(save.data["recorder"].get(id, 0))
	var top: int = data["costs"].size()
	var on: bool = Loadout.is_on(save, id)
	var usable := MetaRules.recorder_usable(save, id)
	var cost := MetaRules.recorder_cost(save, id)
	var buy := "최대" if cost < 0 else "올리기: %d" % cost
	var detail := "%s: %s" % ["지금" if level > 0 else "1단계", Mods.describe(data, {"level": maxi(level, 1)})]
	row("%d%s  %s  %d/%d%s" % [data["row"], data["side"], data["name"], level, top, "  [켜짐]" if on else ""], detail, [
		[buy, usable and cost >= 0 and save.data["money"]["shard"] >= cost, func() -> void:
			MetaRules.buy_recorder(save, id)
			changed()],
		["켜기", usable and not on, func() -> void:
			MetaRules.set_side(save, data["row"], data["side"])
			changed()]], Color.WHITE if on and usable else DIM)
