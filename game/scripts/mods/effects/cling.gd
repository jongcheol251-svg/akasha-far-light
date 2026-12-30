extends ModEffect
## 쓰러질 피해를 받으면(death) time초 동안 쓰러지지 않고 버틴다. 버티는 동안(hit, effect_hit) 준 피해의 ratio배만큼 체력을 되찾고, upto에서 멈춘다


func run(mods: Mods, entry: Dictionary, spec: Dictionary, ctx: Dictionary) -> void:
	var game: Game = ctx["game"]
	var hero: Hero = game.hero
	var memory: Dictionary = entry["memory"]
	if spec["event"] == "death":
		if ctx["revive"] > 0.0:
			return
		ctx["revive"] = 1.0
		var time := num(spec, "time", entry, 4.0)
		memory["until"] = mods.clock + time
		mods.detach("temp", "cling")
		mods.attach_data("temp", "cling", {"name": entry["data"]["name"], "time": time, "stats": [{"stat": "damage_taken", "mul": 0.0}]})
		hero.say("아직 놓지 않았다!", color_of(entry, spec).lightened(0.2), 24)
		RelicFx.area(game.feedback, "bond", hero.position, 3.0, hero.facing, 360.0, true)
		return
	# 저장했다 이어하면 시계가 처음부터 다시 간다
	var left := float(memory.get("until", 0.0)) - mods.clock
	if left <= 0.0 or left > 30.0:
		return
	var most := hero.max_hp() * num(spec, "upto", entry)
	if hero.hp < most:
		hero.heal(minf(float(ctx.get("dealt", 0.0)) * num(spec, "ratio", entry), most - hero.hp))
