extends ModEffect
## 막거나 맞은 피해를 모아 둔다. need만큼 모이면 다음에 때린 자리에서 모은 피해의 ratio배가 radius만큼 터진다. most까지 모인다


func run(_mods: Mods, entry: Dictionary, spec: Dictionary, ctx: Dictionary) -> void:
	var game: Game = ctx["game"]
	var memory: Dictionary = entry["memory"]
	var held := float(memory.get("held", 0.0))
	var need := float(spec["need"])
	if spec["event"] != "hit":
		var more := float(ctx.get("amount", ctx.get("dealt", 0.0)))
		memory["held"] = minf(held + more, float(spec["most"]))
		if held < need and memory["held"] >= need:
			game.hero.say("되갚을 힘이 모였다!", color_of(entry, spec).lightened(0.2), 18)
			game.feedback.voxel("dome", [1.1], color_of(entry, spec), game.hero.position + Vector3(0, 0.7, 0), 0.0, 0.6)
		return
	var target := ctx.get("target") as Enemy
	if held < need or target == null:
		return
	memory["held"] = 0.0
	var at := target.position
	var radius := num(spec, "radius", entry, 3.0)
	RelicFx.area(game.feedback, look_of(entry, spec), at, radius, game.hero.facing, 360.0, true)
	game.sfx.play("shock")
	for enemy in enemies_in(game, at, radius):
		strike(game, enemy, held * num(spec, "ratio", entry), game.hero.position)
