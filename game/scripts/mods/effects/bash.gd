extends ModEffect
## 맞은 적에게 가진 보호막의 ratio배만큼 피해를 더 준다. 보호막은 줄지 않는다


func run(_mods: Mods, entry: Dictionary, spec: Dictionary, ctx: Dictionary) -> void:
	var game: Game = ctx["game"]
	var target := ctx.get("target") as Enemy
	if target == null or target.dead or game.hero.over < 1.0:
		return
	RelicFx.area(game.feedback, look_of(entry, spec), target.position, target.radius + 0.6)
	strike(game, target, game.hero.over * num(spec, "ratio", entry), game.hero.position)
