extends ModEffect
## 지원 요청: time초 무적(게이지가 가득이면 full배)


func run(_mods: Mods, entry: Dictionary, spec: Dictionary, ctx: Dictionary) -> void:
	var lisha: Lisha = ctx["game"].lisha
	lisha.invuln = maxf(lisha.invuln, num(spec, "time", entry, 1.5) * power_of(spec, ctx))
	ctx["game"].feedback.area(lisha.position, 1.5, color_of(entry, spec))
