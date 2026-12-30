extends ModEffect
## radius 안에서 status에 걸린 적 하나마다 체력을 amount씩 회복한다. most명까지


func run(_mods: Mods, entry: Dictionary, spec: Dictionary, ctx: Dictionary) -> void:
	var game: Game = ctx["game"]
	var count := 0
	for enemy in enemies_in(game, game.hero.position, num(spec, "radius", entry, 8.0)):
		if enemy.statuses.has(spec["status"]) and count < int(spec["most"]):
			count += 1
			RelicFx.area(game.feedback, look_of(entry, spec), enemy.position, enemy.radius + 0.6)
	if count > 0:
		game.hero.heal(count * num(spec, "amount", entry))
