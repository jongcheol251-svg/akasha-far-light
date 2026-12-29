extends ModEffect
## 조건을 채운 전투를 세어 per × 횟수만큼 보정. mode: clean(다치지 않음), fast(limit초 안), close(체력이 limit 비율 아래인 채로). stats: [[이름, add|flat]]


func run(mods: Mods, entry: Dictionary, spec: Dictionary, ctx: Dictionary) -> void:
	var memory: Dictionary = entry["memory"]
	if not ctx.has("hurt"):  # room_start
		memory["start"] = mods.clock
	elif (spec["mode"] == "clean" and not ctx["hurt"]) or (spec["mode"] == "fast" and mods.clock - float(memory.get("start", 0.0)) <= float(spec["limit"])) \
			or (spec["mode"] == "close" and ctx["game"].hero.hp < ctx["game"].hero.max_hp() * float(spec["limit"])):
		memory["count"] = int(memory.get("count", 0)) + 1
	var count := int(memory.get("count", 0))
	var stats: Array = []
	if count > 0:
		for item: Array in spec["stats"]:
			stats.append({"stat": item[0], item[1]: num(spec, "per", entry) * count})
	MetaRules.set_bonus(mods, entry["id"], stats)
