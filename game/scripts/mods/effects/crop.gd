extends ModEffect
## every번째 전투마다 유물 count개의 등급을 올린다


func run(mods: Mods, entry: Dictionary, spec: Dictionary, ctx: Dictionary) -> void:
	var memory: Dictionary = entry["memory"]
	memory["rooms"] = int(memory.get("rooms", 0)) + 1
	if memory["rooms"] % int(spec.get("every", 3)) != 0:
		return
	var pool := mods.of_source("relic").filter(func(e: Dictionary) -> bool:
		return e["rarity"] < 2 and e["data"].get("tier", 1) < 3 and e["data"].get("line", "") != "far" and e["id"] != entry["id"])
	var game := ctx.get("game") as Game
	var director: RunDirector = game.host as RunDirector if game != null else null
	var held: Array = director.deck() if director != null else []
	var risen: Array = []
	for i in mini(int(num(spec, "count", entry, 1.0)), pool.size()):
		var item: Dictionary = pool.pop_at(mods.rng.randi_range(0, pool.size() - 1))
		item["rarity"] += 1
		risen.append([item, "rarity", item["rarity"] - 1, item["rarity"]])
	if director != null:
		director.show_rise(held, risen)
