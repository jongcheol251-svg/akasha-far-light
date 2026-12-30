extends ModEffect
## 받을 피해를 없애고(before_hurt), 둘레의 적을 time초 멈춰 세우며 보호막을 amount만큼 얻는다. 탄환을 튕겨 내면(deflect) 다시 차기까지의 시간이 hasten초 줄어든다


func run(mods: Mods, entry: Dictionary, spec: Dictionary, ctx: Dictionary) -> void:
	if spec["event"] == "deflect":
		entry["ready"][0] = float(entry["ready"].get(0, 0.0)) - float(spec["hasten"])
		return
	var game: Game = ctx["game"]
	ctx["cancel"] = true
	RelicFx.area(game.feedback, look_of(entry, spec), game.hero.position, num(spec, "radius", entry, 3.5), game.hero.facing, 360.0, true)
	game.hero.gain_over(num(spec, "amount", entry))
	(Mods._effect("stun") as ModEffect).run(mods, entry, {"radius": spec["radius"], "time": spec["time"]}, {"game": game})
