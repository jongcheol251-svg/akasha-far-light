extends ModEffect
## 가진 보호막을 모두 터뜨린다. radius 안의 적에게 hit(고정 피해)에 보호막의 ratio배를 더해 준다. 리샤의 E처럼 먼저 터뜨린 보호막은 over로 받는다


func run(_mods: Mods, entry: Dictionary, spec: Dictionary, ctx: Dictionary) -> void:
	var game: Game = ctx["game"]
	var hero: Hero = game.hero
	var radius := num(spec, "radius", entry, 4.0)
	var amount := damage_of(spec, entry) + maxf(hero.over, float(ctx.get("over", 0.0))) * num(spec, "ratio", entry)
	hero.over = 0.0
	RelicFx.area(game.feedback, look_of(entry, spec), hero.position, radius, hero.facing, 360.0, true)
	game.sfx.play("shock")
	for enemy in enemies_in(game, hero.position, radius):
		strike(game, enemy, amount, hero.position, spec.get("slot", ""))
