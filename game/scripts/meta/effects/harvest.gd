extends ModEffect
## 쓰러뜨린 적을 세어 every마리마다 per만큼 보정한다(최대 most번). stats: [[이름, add|flat]]. 구역에 들어설 때는 이어하기를 위해 다시 붙이기만 한다


func run(mods: Mods, entry: Dictionary, spec: Dictionary, ctx: Dictionary) -> void:
	var memory: Dictionary = entry["memory"]
	var every := int(spec["every"])
	var kills := int(memory.get("kills", 0))
	if not ctx.has("kind"):
		kills += 1
		memory["kills"] = kills
		if kills % every != 0:
			return
	@warning_ignore("integer_division")
	var steps := mini(kills / every, int(spec["most"]))
	var stats: Array = []
	if steps > 0:
		for item: Array in spec["stats"]:
			stats.append({"stat": item[0], item[1]: num(spec, "per", entry) * steps})
	MetaRules.set_bonus(mods, entry["id"], stats)
