extends ModEffect
## 맞은 적에서 가까운 적으로 튀는 번개. damage(고정 피해), jumps, range. 수치 chain_jumps만큼 더 튄다


func run(mods: Mods, entry: Dictionary, spec: Dictionary, ctx: Dictionary) -> void:
	var game: Game = ctx["game"]
	var from := ctx["target"] as Enemy
	var done: Array = [from]
	for i in int(mods.stat("chain_jumps", num(spec, "jumps", entry, 2.0))):
		var next := nearest(game, from.position, done, num(spec, "range", entry, 4.0))
		if next == null:
			return
		game.feedback.line(from.position, next.position, RelicFx.tone("storm"))
		game.feedback.spark(next.position + Vector3(0, 0.8, 0), RelicFx.tone("storm"))
		game.feedback.flare(next.position, RelicFx.tone("storm"), 1.6, 2.4)
		done.append(next)
		strike(game, next, flat(spec, "damage", entry), from.position, spec.get("slot", ""), "lightning")
		from = next
