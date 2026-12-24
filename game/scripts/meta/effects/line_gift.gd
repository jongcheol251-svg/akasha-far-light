extends ModEffect
## 계열 물건: 그 계열 유물을 고를 때까지 희귀 확률을 올린다. 계열을 정하는 일은 Rewards.draw가 한다


func run(mods: Mods, entry: Dictionary, spec: Dictionary, ctx: Dictionary) -> void:
	var director := (ctx["game"] as Game).host as RunDirector
	if director == null:
		return
	if ctx.has("id") and Relics.ALL[ctx["id"]]["line"] == entry["data"]["line"]:  # relic 사건
		director.state.used[entry["id"]] = true
		MetaRules.set_bonus(mods, entry["id"], [])
	elif not ctx.has("id") and not director.state.used.has(entry["id"]):
		MetaRules.set_bonus(mods, entry["id"], [{"stat": "rare_chance", "flat": num(spec, "rare", entry)}])
