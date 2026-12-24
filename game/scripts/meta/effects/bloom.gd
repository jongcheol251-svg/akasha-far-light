extends ModEffect
## 전투 every번마다 무작위 유물 하나의 레벨 +1


func run(_mods: Mods, entry: Dictionary, spec: Dictionary, ctx: Dictionary) -> void:
	var director := (ctx["game"] as Game).host as RunDirector
	if director == null:
		return
	var count := int(entry["memory"].get("count", 0)) + 1
	if count >= int(num(spec, "every", entry)):
		count = 0
		director.give({"type": "resonance", "amount": 1, "random": true}, Callable())
	entry["memory"]["count"] = count
