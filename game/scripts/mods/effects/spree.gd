extends ModEffect
## window초 안에 적 count명을 쓰러뜨리면 몸 둘레 radius에 hit의 피해를 주고, window초 동안 공격이 haste만큼 빨라진다


func run(mods: Mods, entry: Dictionary, spec: Dictionary, ctx: Dictionary) -> void:
	var memory: Dictionary = entry["memory"]
	var window := float(spec["window"])
	var times: Array = memory.get("times", []).filter(func(t: float) -> bool: return mods.clock - t <= window)
	times.append(mods.clock)
	if times.size() < int(spec["count"]):
		memory["times"] = times
		return
	memory["times"] = []
	var game: Game = ctx["game"]
	Mods._effect("area").run(mods, entry, {"do": "area", "radius": spec["radius"], "hit": spec["hit"]}, {"game": game, "pos": game.hero.position})
	var id := "%s.haste" % entry["id"]
	mods.detach("temp", id)
	mods.attach_data("temp", id, {"time": window, "stats": [{"stat": "attack_speed", "add": spec["haste"]}]})
