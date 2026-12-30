extends ModEffect
## 나를 따라다니며 time초 동안 interval마다 radius 안의 모든 적에게 떨어진다. damage/hit, tag, slot(기본은 call)


func run(_mods: Mods, entry: Dictionary, spec: Dictionary, ctx: Dictionary) -> void:
	var game: Game = ctx["game"]
	var zone := Barrage.new()
	game.add_child(zone)
	var tags := [spec.get("slot", "call")]
	tags.append_array(String(spec.get("tag", "")).split(" ", false))
	zone.setup(game, game.hero.position, {"radius": num(spec, "radius", entry, 14.0), "damage": damage_of(spec, entry), "time": num(spec, "time", entry, 2.0) - 0.02,
		"interval": spec.get("interval", 0.4), "tags": tags, "color": color_of(entry, spec), "line": look_of(entry, spec)})
	game.zones.append(zone)
