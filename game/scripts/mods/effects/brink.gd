extends ModEffect
## 잃은 체력의 비율만큼 모든 피해를 올린다. 체력이 바닥이면 most(tick)


func run(mods: Mods, entry: Dictionary, spec: Dictionary, ctx: Dictionary) -> void:
	var hero: Hero = ctx["game"].hero
	# 5% 단위로만 바꾼다. 매 틱 새로 붙이지 않는다
	var lost := snappedf(clampf(1.0 - hero.hp / hero.max_hp(), 0.0, 1.0), 0.05)
	var bonus := lost * num(spec, "most", entry)
	var id := "%s.brink" % entry["id"]
	if absf(float(mods.find("temp", id).get("memory", {}).get("bonus", 0.0)) - bonus) < 0.001:
		return
	mods.detach("temp", id)
	if bonus > 0.0:
		mods.attach_data("temp", id, {"stats": [{"stat": "damage", "add": bonus}]}, {"memory": {"bonus": bonus}})
