extends ModEffect
## 맞은 적을 밀쳐낸다. push(거리), damage/hit(덧붙는 피해), quiet(다른 효과를 부르지 않음)


func run(_mods: Mods, entry: Dictionary, spec: Dictionary, ctx: Dictionary) -> void:
	var game: Game = ctx["game"]
	var target := ctx.get("target") as Enemy
	if target == null or target.dead:
		return
	if damage_of(spec, entry) > 0.0:
		strike(game, target, damage_of(spec, entry), game.lisha.position, "", "wave")
	shove(game, target, game.lisha.position, num(spec, "push", entry, SHOVE_DISTANCE), spec.get("quiet", false))
