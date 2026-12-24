extends ModEffect
## 맞은 직후(window초) 대쉬하면 잃은 체력의 ratio만큼 되찾는다. hurt와 dash_start에 건다


func run(mods: Mods, entry: Dictionary, spec: Dictionary, ctx: Dictionary) -> void:
	var memory: Dictionary = entry["memory"]
	if spec["event"] == "hurt":
		memory["at"] = mods.clock
		memory["lost"] = float(ctx.get("dealt", 0.0))
	elif memory.get("lost", 0.0) > 0.0 and mods.clock - memory["at"] <= float(spec.get("window", 0.3)) + Balance.EPS:
		ctx["game"].lisha.heal(memory["lost"] * num(spec, "ratio", entry))
		memory["lost"] = 0.0
