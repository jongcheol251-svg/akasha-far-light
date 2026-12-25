extends ModEffect
## 저주: 리샤의 체력을 amount 깎는다(쓰러지지는 않는다)


func run(_mods: Mods, entry: Dictionary, spec: Dictionary, ctx: Dictionary) -> void:
	var lisha: Hero = ctx["game"].hero
	lisha.hp = maxf(lisha.hp - num(spec, "amount", entry), minf(lisha.hp, 1.0))
	if lisha.flash <= 0.0:
		lisha.start_flash(Color(0.75, 0.3, 1.0), 0.1)
	ctx["game"].feedback.area(lisha.position, 0.8, color_of(entry, spec))
