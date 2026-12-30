extends ModEffect
## 가까운 적 count명을 약화시키고 time초 동안 매혹한다. 보스는 약화만 된다


func run(mods: Mods, entry: Dictionary, spec: Dictionary, ctx: Dictionary) -> void:
	var game: Game = ctx["game"]
	var done: Array = []
	for i in int(spec["count"]):
		var target := nearest(game, game.hero.position, done, num(spec, "radius", entry, 8.0))
		if target == null:
			return
		done.append(target)
		Status.add(game, target, "weak", 0.0)
		(Mods._effect("stun") as ModEffect).run(mods, entry, {"time": spec["time"]}, {"game": game, "target": target})
