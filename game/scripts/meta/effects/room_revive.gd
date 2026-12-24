extends ModEffect
## 구역마다 한 번 다시 일어난다. reset이면 새 구역


func run(_mods: Mods, entry: Dictionary, spec: Dictionary, ctx: Dictionary) -> void:
	if spec.get("reset", false):
		entry["memory"].erase("used")
	elif ctx["revive"] <= 0.0 and not entry["memory"].has("used"):
		entry["memory"]["used"] = true
		ctx["revive"] = (ctx["game"] as Game).lisha.max_hp() * num(spec, "ratio", entry)
