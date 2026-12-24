extends ModEffect
## kind 구역에 있는 동안만 희귀 확률 +rare


func run(mods: Mods, entry: Dictionary, spec: Dictionary, ctx: Dictionary) -> void:
	var stats: Array = [{"stat": "rare_chance", "flat": num(spec, "rare", entry)}] if ctx["kind"] == spec["kind"] else []
	MetaRules.set_bonus(mods, entry["id"], stats)
