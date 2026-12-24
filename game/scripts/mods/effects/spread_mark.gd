extends ModEffect
## 맞은 적이 아닌 가까운 적 하나에게 상태를 건다. status


func run(_mods: Mods, _entry: Dictionary, spec: Dictionary, ctx: Dictionary) -> void:
	var game: Game = ctx["game"]
	var from := ctx.get("target") as Enemy
	if from != null:
		var next := nearest(game, from.position, [from])
		if next != null:
			Status.add(game, next, spec["status"], 0.0)
