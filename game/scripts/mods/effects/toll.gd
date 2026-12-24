extends ModEffect
## 저주: 리샤의 체력을 amount 깎는다(쓰러지지는 않는다)


func run(_mods: Mods, entry: Dictionary, spec: Dictionary, ctx: Dictionary) -> void:
	var lisha: Lisha = ctx["game"].lisha
	lisha.hp = maxf(lisha.hp - num(spec, "amount", entry), minf(lisha.hp, 1.0))
	ctx["game"].feedback.area(lisha.position, 0.8, color_of(entry, spec))
