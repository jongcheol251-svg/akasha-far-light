extends ModEffect
## 초월(플로레인): 쓰러진 적의 자리에 요리를 남기고(kill, status), 밟으면 먹는다(tick). heal, power(모든 피해). 요리는 LAST초 동안 남는다

const MOST := 6
const LAST := 12.0
const PILE := 5
const REACH := 1.3


func run(mods: Mods, entry: Dictionary, spec: Dictionary, ctx: Dictionary) -> void:
	var game: Game = ctx["game"]
	var memory: Dictionary = entry["memory"]
	var laid: Array = memory.get_or_add("laid", [])
	if spec["event"] != "tick":
		var at: Vector3 = ctx.get("pos", game.hero.position)
		var foe := ctx.get("target") as Enemy
		if foe != null and foe.is_boss and not foe.dead:
			at = foe.position + Shapes.flat_dir(foe.position, game.hero.position, Vector3.BACK) * (foe.radius + 1.8)
		laid.append([Arena.clamp_point(at, 0.6), mods.clock + LAST])
		if laid.size() > MOST:
			laid.pop_front()
		return
	if laid.is_empty():
		return
	var shown := game.feedback.calm("feast", 0.4)
	for dish: Array in laid.duplicate():
		if mods.clock >= float(dish[1]) or Shapes.flat_distance(game.hero.position, dish[0]) > 30.0:
			laid.erase(dish)
			continue
		if shown:
			game.feedback.hoop(dish[0], 0.55, color_of(entry, spec))
			game.feedback.spark(dish[0] + Vector3(0, 0.4, 0), RelicFx.tone("venom"))
		if Shapes.flat_distance(game.hero.position, dish[0]) > REACH:
			continue
		laid.erase(dish)
		game.hero.heal(num(spec, "heal", entry))
		var meal := mods.find("temp", "feast")
		var pile := mini(int(meal["data"]["pile"]) + 1 if not meal.is_empty() else 1, PILE)
		mods.detach("temp", "feast")
		var add := num(spec, "power", entry) * pile
		mods.attach_data("temp", "feast", {"name": entry["data"]["name"], "pile": pile, "time": LAST, "stats": [{"stat": "damage", "add": add}, {"stat": "effect_damage", "add": add}]})
		game.hero.say("%d접시째!" % pile, color_of(entry, spec).lightened(0.3), 18)
		game.sfx.play("sizzle")
