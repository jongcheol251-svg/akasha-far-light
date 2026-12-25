extends MetaScreen


func title_text() -> String:
	return "장비 형태 · %s" % Heroes.ALL[save.data["hero"]]["name"]


func money_ids() -> Array:
	return ["antimatter"]


func fill() -> void:
	for id: String in Heroes.FORMS:
		var data: Dictionary = Heroes.FORMS[id]
		if data["hero"] != save.data["hero"]:
			continue
		var level := MetaRules.form_level(save, id)
		var rank := MetaRules.form_rank(save, id)
		var cost := MetaRules.form_cost(save, id)
		var buy := "최대" if cost < 0 else "%s: %d" % ["열기" if level == 0 else "강화", cost]
		var on: bool = save.data["form"] == id
		row("%s  %s%s" % [data["name"], "잠김" if level == 0 else "강화 %d/5" % rank, "  [사용 중]" if on else ""],
			Mods.describe(data, {"level": maxi(level, 1)}), [
				[buy, cost >= 0 and save.data["money"]["antimatter"] >= cost, func() -> void:
					MetaRules.buy_form(save, id)
					changed()],
				["사용", level > 0 and not on, func() -> void:
					MetaRules.equip_form(save, id)
					changed()]], Color(1.0, 0.9, 0.55) if on else Color.WHITE)
