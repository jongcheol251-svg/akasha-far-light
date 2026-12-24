extends ModEffect
## 머무는 방패가 interval마다 radius 안의 적을 때린다


func run(mods: Mods, entry: Dictionary, spec: Dictionary, ctx: Dictionary) -> void:
	var game: Game = ctx["game"]
	if game.shield.state != Shield.State.HOVER or float(entry["memory"].get("ready", 0.0)) > mods.clock:
		return
	entry["memory"]["ready"] = mods.clock + float(spec["interval"]) - Balance.EPS
	var at := Vector3(game.shield.position.x, 0, game.shield.position.z)
	var radius := num(spec, "radius", entry)
	game.feedback.area(at, radius, Color(1.0, 0.95, 0.4, 0.35), Vector3.FORWARD, 360.0)
	for enemy in enemies_in(game, at, radius):
		strike(game, enemy, flat(spec, "damage", entry), at, "q")
