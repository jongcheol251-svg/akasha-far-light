extends ModEffect
## 이동 속도가 늘어난 비율의 ratio배만큼 모든 피해를 올린다(tick)


func run(mods: Mods, entry: Dictionary, spec: Dictionary, _ctx: Dictionary) -> void:
	var bonus := maxf(mods.stat("move_speed", 1.0) - 1.0, 0.0) * num(spec, "ratio", entry)
	var id := "%s.rush" % entry["id"]
	if absf(float(mods.find("temp", id).get("memory", {}).get("bonus", 0.0)) - bonus) < 0.001:
		return
	mods.detach("temp", id)
	if bonus > 0.0:
		mods.attach_data("temp", id, {"stats": [{"stat": "damage", "add": bonus}]}, {"memory": {"bonus": bonus}})
