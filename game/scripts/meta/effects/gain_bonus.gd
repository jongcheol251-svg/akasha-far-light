extends ModEffect
## 공사의 덤. currency가 있으면 그 재화를 얻을 때만. give: credits, dice, max_hp, level(무작위 유물 레벨)


func run(_mods: Mods, entry: Dictionary, spec: Dictionary, ctx: Dictionary) -> void:
	if spec.has("currency") and ctx["currency"] != spec["currency"]:
		return
	var game: Game = ctx["game"]
	var director := game.host as RunDirector
	if director == null:
		return
	var amount := int(num(spec, "amount", entry))
	match spec["give"]:
		"credits":
			director.state.credits += amount
		"dice":
			director.state.dice += amount
		"max_hp":
			# 판의 상태에 적어 두고, 이어해도 되살아나게 works 보정에 싣는다
			director.state.used["works_hp"] = int(director.state.used.get("works_hp", 0)) + amount
			director.change_mods(func() -> void: MetaRules.attach_ship_mods(director.save, director.state))
		"level":
			director.give({"type": "resonance", "amount": amount, "random": true}, Callable())
