extends ModEffect
## 초월(보든): time초 동안 모든 적을 느리게 한다. 탄환은 slow_shots가 맡는다


func run(_mods: Mods, entry: Dictionary, spec: Dictionary, ctx: Dictionary) -> void:
	var game: Game = ctx["game"]
	game.feedback.hoop(game.hero.position, 6.0, color_of(entry, spec))
	game.sfx.play("resonate")
	for enemy in enemies_in(game, game.hero.position, 60.0):
		Status.add(game, enemy, "late", 0.0)
		enemy.statuses["late"]["time"] = num(spec, "time", entry, 2.5)
