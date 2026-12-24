extends MetaScreen


func title_text() -> String:
	return "목표 목록"


func money_ids() -> Array:
	return Save.CURRENCIES.keys()


func fill() -> void:
	for id: String in Goals.ALL:
		var data: Dictionary = Goals.ALL[id]
		var done: bool = save.data["goals"].has(id)
		var count := mini(Goals.progress(save, id), data["need"])
		row("%s  %d/%d" % [data["name"], data["need"] if done else count, data["need"]], "%s  ·  보상: %s" % [data["desc"], cost_text(data["reward"])],
			[["받음" if done else "보상 받기", Goals.can_claim(save, id), func() -> void:
				Goals.claim(save, id)
				changed()]], Color(0.65, 0.85, 0.6) if done else Color.WHITE)
