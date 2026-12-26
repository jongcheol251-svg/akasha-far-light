extends ModEffect
## 맞은 적(보스 제외)을 time초 멈춰 세운다


func run(_mods: Mods, entry: Dictionary, spec: Dictionary, ctx: Dictionary) -> void:
	var game: Game = ctx["game"]
	var targets: Array = [ctx.get("target")]
	if spec.has("radius"):
		targets = enemies_in(game, game.hero.position, num(spec, "radius", entry) * wide_of(spec, ctx))
	for target: Variant in targets:
		var enemy := target as Enemy
		if enemy != null and not enemy.dead and not enemy.is_boss:
			enemy.stun = maxf(enemy.stun, num(spec, "time", entry, 1.0) * power_of(spec, ctx))
			enemy.cancel_attack(1.0)
			RelicFx.area(game.feedback, look_of(entry, spec), enemy.position, enemy.radius + 0.4)
