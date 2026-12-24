extends ModEffect
## 회복. amount(양), ratio(최대 체력의 비율), upto(이 비율까지만 채움)


func run(_mods: Mods, entry: Dictionary, spec: Dictionary, ctx: Dictionary) -> void:
	var lisha: Lisha = ctx["game"].lisha
	lisha.heal(num(spec, "amount", entry) + num(spec, "ratio", entry) * lisha.max_hp())
	if spec.has("upto"):
		lisha.hp = maxf(lisha.hp, num(spec, "upto", entry) * lisha.max_hp())
