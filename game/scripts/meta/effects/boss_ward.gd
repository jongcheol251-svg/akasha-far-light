extends ModEffect
## 지역 보스전에서 처음 hits번 맞는 공격을 무시한다. reset이면 새 구역


func run(_mods: Mods, entry: Dictionary, spec: Dictionary, ctx: Dictionary) -> void:
	if spec.get("reset", false):
		entry["memory"]["used"] = 0
		return
	var director := (ctx["game"] as Game).host as RunDirector
	if director == null or director.state.room.get("kind", "") != "boss" or ctx["cancel"]:
		return
	if int(entry["memory"].get("used", 0)) < int(num(spec, "hits", entry)):
		entry["memory"]["used"] = int(entry["memory"].get("used", 0)) + 1
		ctx["cancel"] = true
