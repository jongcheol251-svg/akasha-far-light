extends MetaScreen


func title_text() -> String:
	return "탐사선 공사"


func money_ids() -> Array:
	return ["part", "floatstone"]


func fill() -> void:
	for id: String in Works.ALL:
		var data: Dictionary = Works.ALL[id]
		var done := Works.owned(save, id)
		var detail: String = data["desc"]
		var needs: String = data.get("needs", "")
		if not done and needs != "" and not Works.owned(save, needs):
			detail += "  ('%s'을(를) 먼저 마쳐야 합니다)" % Works.ALL[needs]["name"]
		row(data["name"], detail, [["완료" if done else cost_text(data["cost"]), Works.can_build(save, id), func() -> void:
			Works.build(save, id)
			changed()]], Color(0.65, 0.85, 0.6) if done else Color.WHITE)
