extends ModEffect
## 막은 피해의 ratio배를 공격한 적에게 되돌린다


func run(_mods: Mods, entry: Dictionary, spec: Dictionary, ctx: Dictionary) -> void:
	var foe: Variant = ctx.get("attacker")
	if is_instance_valid(foe) and foe is Enemy and not foe.dead:
		strike(ctx["game"], foe, float(ctx.get("amount", 0.0)) * num(spec, "ratio", entry, 1.0), ctx["pos"], "", "thorns")
