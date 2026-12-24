extends ModEffect
## 맞은 뒤의 무적을 time초로 늘린다


func run(_mods: Mods, entry: Dictionary, spec: Dictionary, ctx: Dictionary) -> void:
	var lisha := (ctx["game"] as Game).lisha
	lisha.invuln = maxf(lisha.invuln, num(spec, "time", entry))
