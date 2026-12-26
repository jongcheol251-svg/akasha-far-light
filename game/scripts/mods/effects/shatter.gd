extends ModEffect
## 체력이 threshold 아래인 적(보스 제외)을 부수고 주위에 hit


func run(_mods: Mods, entry: Dictionary, spec: Dictionary, ctx: Dictionary) -> void:
	var game: Game = ctx["game"]
	var target := ctx.get("target") as Enemy
	if target == null or target.dead or target.is_boss or target.armor > 0.0 or target.hp / target.max_hp > num(spec, "threshold", entry):
		return
	var at := target.position
	strike(game, target, target.hp + target.barrier, at, "", "shatter")
	RelicFx.area(game.feedback, look_of(entry, spec), at, 3.0)
	for enemy in enemies_in(game, at, 3.0):
		strike(game, enemy, flat(spec, "hit", entry), at, "", "shatter")
