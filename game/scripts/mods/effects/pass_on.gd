extends ModEffect
## 터진 상태 이상의 피해를 ratio배로 줄여 가까운 다른 적 count명에게 새로 건다. 너무 작아지면 그친다

const LEAST := 2.0


func run(_mods: Mods, entry: Dictionary, spec: Dictionary, ctx: Dictionary) -> void:
	var game: Game = ctx["game"]
	var from := ctx.get("target") as Enemy
	var power := float(ctx.get("power", 0.0)) * num(spec, "ratio", entry, 0.5)
	if from == null or power < LEAST:
		return
	var done: Array = [from]
	for i in int(num(spec, "count", entry, 1.0)):
		var next := nearest(game, from.position, done, num(spec, "range", entry, 5.0))
		if next == null:
			return
		done.append(next)
		RelicFx.dart(game.feedback, look_of(entry, spec), from.position, next.position)
		Status.add(game, next, ctx["status"], power)
