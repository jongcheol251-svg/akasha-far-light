extends ModEffect
## 맞은 적을 밀쳐낸다. push(거리), damage/hit(덧붙는 피해), quiet(다른 효과를 부르지 않음)


func run(_mods: Mods, entry: Dictionary, spec: Dictionary, ctx: Dictionary) -> void:
	var game: Game = ctx["game"]
	var target := ctx.get("target") as Enemy
	if target == null or target.dead:
		return
	if not spec.get("quiet", false) and game.feedback.calm("shove", 0.12):
		var way := Shapes.flat_dir(game.hero.position, target.position, game.hero.facing)
		RelicFx.area(game.feedback, look_of(entry, spec), target.position - way * 1.0, 2.4, way, 90.0)
	if damage_of(spec, entry) > 0.0:
		strike(game, target, damage_of(spec, entry), game.hero.position, "", "wave")
	shove(game, target, game.hero.position, num(spec, "push", entry, SHOVE_DISTANCE), spec.get("quiet", false))
