extends MetaScreen
## 함께할 때는 파티에서 고른 모험가의 형태를 보여 준다


func who() -> String:
	return app.link.hero() if app.link != null and app.link.together() else save.data["hero"]


func title_text() -> String:
	return "장비 형태 · %s" % Heroes.ALL[who()]["name"]


func money_ids() -> Array:
	return ["antimatter"]


## 지금의 효과와 강화하면 바뀌는 수치. 아직 강화하지 않은 기본 장비는 무엇이 생기는지 따로 적는다
static func told(data: Dictionary, level: int, more: bool) -> String:
	var now := {"level": maxi(level, 1)}
	if level < 1 or not more:
		return Mods.describe(data, now)
	var next := {"level": level + 1}
	var out := Mods.describe(data, now, next)
	return out if out != data.get("zero", "") else out + "\n강화하면: " + Mods.describe(data, next)


func fill() -> void:
	MetaRules.open_first(save, who())
	for id: String in Heroes.FORMS:
		var data: Dictionary = Heroes.FORMS[id]
		if data["hero"] != who():
			continue
		var level := MetaRules.form_level(save, id)
		var rank := MetaRules.form_rank(save, id)
		var cost := MetaRules.form_cost(save, id)
		var buy := "최대" if cost < 0 else "%s: %d" % ["열기" if level == 0 else "강화", cost]
		var on: bool = MetaRules.form_of(save, who()) == id
		row("%s  %s%s" % [data["name"], "잠김" if level == 0 else "강화 %d/5" % rank, "  [사용 중]" if on else ""],
			told(data, level, cost >= 0), [
				[buy, cost >= 0 and save.data["money"]["antimatter"] >= cost, func() -> void:
					MetaRules.buy_form(save, id)
					changed()],
				["사용", level > 0 and not on, func() -> void:
					MetaRules.equip_form(save, id)
					changed()]], Chart.TITLE if on else Color.WHITE)
