extends ModEffect
## 가까운 적에게 쏘는 추적 화살. count, damage/hit, crit, other(맞은 적은 제외), slot
## 적이 count보다 적으면 같은 적에게 나눠 쏜다(other는 제외)


func run(mods: Mods, entry: Dictionary, spec: Dictionary, ctx: Dictionary) -> void:
	var game: Game = ctx["game"]
	var lisha := game.lisha.position
	var skip: Array = [ctx.get("target")] if spec.get("other", false) else []
	var count := int(num(spec, "count", entry, 1.0) * power_of(spec, ctx))
	var done: Array = skip.duplicate()
	for i in count:
		var target := nearest(game, lisha, done)
		if target == null:
			done = skip.duplicate()
			target = nearest(game, lisha, done)
		if target == null:
			return
		done.append(target)
		var amount := damage_of(spec, entry)
		var chance := num(spec, "crit", entry)
		if chance > 0.0 and mods.rng.randf() < chance:
			amount *= mods.stat("crit_damage", Mods.CRIT, {"target": target})
		game.feedback.line(lisha, target.position, color_of(entry, spec))
		strike(game, target, amount, lisha, spec.get("slot", ""), "arrow")
