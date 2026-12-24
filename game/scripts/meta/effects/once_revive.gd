extends ModEffect
## 판마다 한 번 정해진 체력으로 다시 일어난다(물건을 바꿔도 다시 차지 않는다)


func run(_mods: Mods, entry: Dictionary, spec: Dictionary, ctx: Dictionary) -> void:
	var director := (ctx["game"] as Game).host as RunDirector
	if director == null or ctx["revive"] > 0.0 or director.state.used.has("revive:" + entry["id"]):
		return
	director.state.used["revive:" + entry["id"]] = true
	ctx["revive"] = num(spec, "hp", entry)
