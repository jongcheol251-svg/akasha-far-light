extends ModEffect
## time초 동안 적의 눈에 띄지 않는다. 적은 숨은 자리를 계속 본다. 공격하면 드러난다


func run(_mods: Mods, entry: Dictionary, spec: Dictionary, ctx: Dictionary) -> void:
	(ctx["game"].hero as Hero).hide_for(num(spec, "time", entry))
