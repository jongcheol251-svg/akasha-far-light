extends ModEffect
## currency를 얻으면 그 양의 ratio만큼 회복


func run(_mods: Mods, entry: Dictionary, spec: Dictionary, ctx: Dictionary) -> void:
	if ctx["currency"] == spec["currency"]:
		(ctx["game"] as Game).lisha.heal(num(spec, "ratio", entry) * ctx["amount"])
