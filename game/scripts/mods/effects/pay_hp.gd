extends ModEffect
## 대가로 체력을 낸다. amount. 이 대가로 쓰러지지는 않는다


func run(_mods: Mods, entry: Dictionary, spec: Dictionary, ctx: Dictionary) -> void:
	var lisha: Lisha = ctx["game"].lisha
	lisha.hp = maxf(lisha.hp - num(spec, "amount", entry), minf(lisha.hp, 1.0))
