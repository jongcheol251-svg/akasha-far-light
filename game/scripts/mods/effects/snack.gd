extends ModEffect
## 쓸 때마다 매운맛, 단맛, 짠맛을 차례로 한 입 먹는다. power(피해), heal(회복), guard(받는 피해), time

const BITES := ["매운 한 입!", "달콤한 한 입!", "짭짤한 한 입!"]


func run(mods: Mods, entry: Dictionary, spec: Dictionary, ctx: Dictionary) -> void:
	var game: Game = ctx["game"]
	var memory: Dictionary = entry["memory"]
	var turn := int(memory.get("turn", 0)) % 3
	memory["turn"] = turn + 1
	game.hero.say(BITES[turn], color_of(entry, spec).lightened(0.2), 20)
	RelicFx.area(game.feedback, look_of(entry, spec), game.hero.position, 1.4)
	if turn == 1:
		game.hero.heal(num(spec, "heal", entry))
		return
	var id := "%s.bite%d" % [entry["id"], turn]
	mods.detach("temp", id)
	var stat := {"stat": "damage", "add": num(spec, "power", entry)} if turn == 0 else {"stat": "damage_taken", "add": -num(spec, "guard", entry)}
	mods.attach_data("temp", id, {"name": entry["data"]["name"], "time": float(spec["time"]), "stats": [stat]})
