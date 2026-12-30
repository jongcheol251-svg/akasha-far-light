extends ModEffect
## 맞아서 잃은 체력의 ratio만큼을, window초 안에 적을 때려 되찾는다. 한 번 때릴 때마다 그 4분의 1씩


func run(mods: Mods, entry: Dictionary, spec: Dictionary, ctx: Dictionary) -> void:
	var memory: Dictionary = entry["memory"]
	if spec["event"] == "hurt":
		var back := float(ctx.get("dealt", 0.0)) * num(spec, "ratio", entry)
		var old := float(memory.get("left", 0.0)) if mods.clock - float(memory.get("at", -99.0)) <= float(spec["window"]) else 0.0
		memory["left"] = old + back
		memory["bite"] = memory["left"] / 4.0
		memory["at"] = mods.clock
		return
	var left := float(memory.get("left", 0.0))
	if left <= 0.0 or mods.clock < float(memory["at"]) or mods.clock - float(memory["at"]) > float(spec["window"]) + Balance.EPS:
		return
	var bite := minf(float(memory["bite"]), left)
	memory["left"] = left - bite
	ctx["game"].hero.heal(bite)
