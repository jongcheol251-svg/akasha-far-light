extends ModEffect
## 초월(루이): 움직인 거리를 모으고(tick), need m가 차면 다음 휘두르기에 radius 안의 모든 적에게 벼락을 떨어뜨린다(hit)


func run(_mods: Mods, entry: Dictionary, spec: Dictionary, ctx: Dictionary) -> void:
	var game: Game = ctx["game"]
	var memory: Dictionary = entry["memory"]
	var need := num(spec, "need", entry, 14.0)
	var at := game.hero.position
	if spec["event"] == "tick":
		var before: Vector3 = memory.get("at", at)
		memory["at"] = at
		if float(memory.get("sum", 0.0)) >= need:
			if game.feedback.calm("stride", 0.35):
				game.feedback.spark(at + Vector3(0, 1.0, 0), RelicFx.tone("storm"))
			return
		# 방을 옮기거나 끌려간 거리는 치지 않는다
		var went := Shapes.flat_distance(before, at)
		memory["sum"] = float(memory.get("sum", 0.0)) + (went if went < 1.5 else 0.0)
		if float(memory["sum"]) >= need:
			game.hero.say("벼락 준비!", color_of(entry, spec).lightened(0.3), 20)
			game.sfx.play("resonate")
		return
	if float(memory.get("sum", 0.0)) < need:
		return
	var struck := enemies_in(game, at, num(spec, "radius", entry, 13.0))
	if struck.is_empty():
		return
	memory["sum"] = 0.0
	game.sfx.play("shock")
	for enemy in struck:
		RelicFx.area(game.feedback, "storm", enemy.position, enemy.radius + 0.9)
		strike(game, enemy, damage_of(spec, entry), at, "", "lightning")
