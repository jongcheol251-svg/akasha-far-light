extends ModEffect
## 유물 레벨이 오를 때마다 1 더 올린다(tick)


func run(mods: Mods, entry: Dictionary, _spec: Dictionary, ctx: Dictionary) -> void:
	var seen: Dictionary = entry["memory"]
	for item in mods.of_source("relic"):
		if seen.has(item["id"]) and item["level"] > seen[item["id"]]:
			item["level"] += 1
			var game := ctx.get("game") as Game
			if game != null and game.seat == game.me:
				RiseCards.bump(game, item["id"], item["level"])
		seen[item["id"]] = item["level"]
