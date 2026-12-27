extends ModEffect
## 맞은 적(보스 제외)을 time초 멈춰 세운다. radius가 있으면 나(at이 target이면 그 적)의 주변. 브린의 유물이면 매혹, 로빈의 유물이면 정령에게 붙들린 모습이 된다


func run(_mods: Mods, entry: Dictionary, spec: Dictionary, ctx: Dictionary) -> void:
	var game: Game = ctx["game"]
	var targets: Array = [ctx.get("target")]
	if spec.has("radius"):
		targets = enemies_in(game, ctx.get("pos", game.hero.position) if spec.get("at", "") == "target" else game.hero.position, num(spec, "radius", entry) * wide_of(spec, ctx))
	for target: Variant in targets:
		var enemy := target as Enemy
		if enemy != null and not enemy.dead and not enemy.is_boss:
			enemy.stun = maxf(enemy.stun, num(spec, "time", entry, 1.0) * power_of(spec, ctx))
			var line: String = entry["data"].get("line", "")
			if line == "mirage":
				enemy.charm = maxf(enemy.charm, enemy.stun)
				game.sfx.play("charm")
			elif line == "frost":
				enemy.frozen = maxf(enemy.frozen, enemy.stun)
			enemy.cancel_attack(1.0)
			RelicFx.area(game.feedback, look_of(entry, spec), enemy.position, enemy.radius + 0.4)
