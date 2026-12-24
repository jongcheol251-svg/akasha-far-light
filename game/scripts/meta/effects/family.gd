extends ModEffect
## 유물을 가진 계열 수 × add만큼 피해


func run(mods: Mods, entry: Dictionary, spec: Dictionary, ctx: Dictionary) -> void:
	var director := (ctx["game"] as Game).host as RunDirector
	if director == null:
		return
	var count := Offers.met_lines(director.state).size()
	var stats: Array = [] if count == 0 else [{"stat": "damage", "add": num(spec, "add", entry) * count}]
	MetaRules.set_bonus(mods, entry["id"], stats)
