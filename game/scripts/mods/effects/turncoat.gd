extends ModEffect
## 초월(브린): 매혹된 적이 저마다 가까운 다른 적을 때린다(hit). 약화된 보스는 가시에 찔린다

const REACH := 9.0


func run(_mods: Mods, entry: Dictionary, spec: Dictionary, ctx: Dictionary) -> void:
	var game: Game = ctx["game"]
	for enemy: Enemy in game.enemies.duplicate():
		if enemy.dead or not enemy.targetable:
			continue
		if enemy.is_boss:
			if enemy.statuses.has("weak"):
				RelicFx.area(game.feedback, "mirage", enemy.position, enemy.radius + 0.4)
				strike(game, enemy, damage_of(spec, entry) * 0.6, enemy.position)
			continue
		if enemy.charm <= 0.0:
			continue
		var prey := nearest(game, enemy.position, [enemy], REACH)
		if prey != null:
			RelicFx.dart(game.feedback, "mirage", enemy.position, prey.position)
			strike(game, prey, damage_of(spec, entry), enemy.position)
