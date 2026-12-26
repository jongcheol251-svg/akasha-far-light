extends ModEffect
## 상태 이상이 걸리면 가까운 다른 적에게도 옮긴다


func run(_mods: Mods, entry: Dictionary, spec: Dictionary, ctx: Dictionary) -> void:
	var game: Game = ctx["game"]
	var from := ctx.get("target") as Enemy
	if from == null or not from.statuses.has(ctx["status"]):
		return
	var next := nearest(game, from.position, [from], num(spec, "range", entry, 4.0))
	if next != null:
		RelicFx.dart(game.feedback, look_of(entry, spec), from.position, next.position)
		Status.add(game, next, ctx["status"], from.statuses[ctx["status"]]["power"])
