extends ModEffect
## 방벽: time초 동안 radius 안으로 들어온 탄환을 튕겨 낸다. follow면 나를 따라다니고, 아니면 from(대쉬를 시작한 자리)이나 내 자리에 남는다


func run(mods: Mods, entry: Dictionary, spec: Dictionary, ctx: Dictionary) -> void:
	var game: Game = ctx["game"]
	var wall := Rampart.new()
	game.add_child(wall)
	var at: Vector3 = ctx.get("from", game.hero.position) if not spec.get("follow", false) else game.hero.position
	wall.setup(game, at, {"radius": num(spec, "radius", entry, 2.0), "time": num(spec, "time", entry, 2.0), "follow": spec.get("follow", false), "color": color_of(entry, spec)})
	wall.turn = func(center: Vector3, radius: float) -> void:
		(Mods._effect("deflect") as ModEffect).call("turn_back", game, mods, entry, {}, center, radius)
	game.zones.append(wall)
