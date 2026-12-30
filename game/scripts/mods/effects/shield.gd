extends ModEffect
## 보호막을 amount만큼 얻는다. time이 있으면 그동안 다치지 않는다. quiet면 이펙트를 그리지 않는다


func run(_mods: Mods, entry: Dictionary, spec: Dictionary, ctx: Dictionary) -> void:
	var game: Game = ctx["game"]
	game.hero.gain_over(num(spec, "amount", entry))
	if spec.has("time"):
		game.hero.invuln = maxf(game.hero.invuln, num(spec, "time", entry))
	if not spec.get("quiet", false):
		game.feedback.voxel("dome", [1.1], color_of(entry, spec), game.hero.position + Vector3(0, 0.7, 0), 0.0, 0.7)
