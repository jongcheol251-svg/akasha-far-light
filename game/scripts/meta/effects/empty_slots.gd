extends ModEffect
## 유물이 없는 칸(공격, 특수, 마법)의 피해 +add


func run(mods: Mods, entry: Dictionary, spec: Dictionary, ctx: Dictionary) -> void:
	var director := (ctx["game"] as Game).host as RunDirector
	if director == null:
		return
	var stats: Array = []
	for slot: String in ["attack", "q", "magic"]:
		if Offers.in_slot(director.state, slot).is_empty():
			stats.append({"stat": slot + "_damage", "add": num(spec, "add", entry)})
	MetaRules.set_bonus(mods, entry["id"], stats)
