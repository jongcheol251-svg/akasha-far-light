extends ModEffect
## 초월(시리우스): 모든 적의 채무를 ratio배로 거둔다. over면 채무가 남은 체력을 넘은 적만. 쌓이게 하는 일은 Status의 debt_hold


func run(_mods: Mods, entry: Dictionary, spec: Dictionary, ctx: Dictionary) -> void:
	var game: Game = ctx["game"]
	for enemy: Enemy in game.enemies.duplicate():
		if enemy.dead or not enemy.targetable or not enemy.statuses.has("debt"):
			continue
		var amount: float = enemy.statuses["debt"]["power"]
		if spec.get("over", false) and amount < enemy.hp + enemy.armor:
			continue
		enemy.statuses.erase("debt")
		RelicFx.area(game.feedback, "debt", enemy.position, enemy.radius + 0.7)
		strike(game, enemy, amount * num(spec, "ratio", entry, 1.0), enemy.position, "", "status")
		game.event("burst", {"target": enemy, "status": "debt", "power": amount, "pos": enemy.position})
