extends ModEffect
## 초월(로빈): 곁의 정령이 스스로 가까운 적에게 날아든다. hit, radius, stacks(정령꼬임). 겉모습은 look/aura.gd

const REACH := 11.0


func run(_mods: Mods, entry: Dictionary, spec: Dictionary, ctx: Dictionary) -> void:
	var game: Game = ctx["game"]
	var prey := nearest(game, game.hero.position, [], REACH)
	if prey == null:
		return
	var at := prey.position
	RelicFx.dart(game.feedback, "frost", game.hero.position + Aura.PERCH, at)
	RelicFx.area(game.feedback, "frost", at, num(spec, "radius", entry, 2.2))
	for enemy in enemies_in(game, at, num(spec, "radius", entry, 2.2)):
		strike(game, enemy, damage_of(spec, entry), at)
		Status.add(game, enemy, "chill", 0.0, int(num(spec, "stacks", entry, 1.0)))
