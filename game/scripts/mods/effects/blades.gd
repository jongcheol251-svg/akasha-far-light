extends ModEffect
## 초월(백하): 기본 공격이 맞을 때마다 검을 한 자루 모으고(hit), 등 뒤에 띄워 두었다가(tick), Q를 쓰면 모두 날린다(throw). most, hit, crit


func run(mods: Mods, entry: Dictionary, spec: Dictionary, ctx: Dictionary) -> void:
	var game: Game = ctx["game"]
	var memory: Dictionary = entry["memory"]
	var held := int(memory.get("held", 0))
	match String(spec["event"]):
		"hit":
			memory["held"] = mini(held + 1, int(num(spec, "most", entry, 12.0)))
		"tick":
			if held > 0 and game.feedback.calm("beads", 0.12):
				game.feedback.voxel("beads", [held], color_of(entry, spec), game.hero.position + Vector3(0, 0.6, 0), fmod(mods.clock * 1.4, TAU), 0.16)
		"throw":
			if held <= 0 or nearest(game, game.hero.position) == null:
				return
			memory["held"] = 0
			Mods._effect("arrows").run(mods, entry, {"event": "throw", "do": "arrows", "count": held, "hit": spec["hit"], "crit": spec["crit"], "row": held > 3}, {"game": game, "pos": game.hero.position})
