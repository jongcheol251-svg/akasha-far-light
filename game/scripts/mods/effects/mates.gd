extends ModEffect
## 함께할 때만 나오는 개조 부품: 서 있는 동료에게 힘을 나눈다. 나는 받지 않는다.
## who: near(가장 가까운 한 명), far(가장 먼 한 명), weak(체력 비율이 가장 낮은 한 명), all(모두). reach: 이 거리 안의 동료만
## heal(회복), over(보호막), hide(눈에 띄지 않는 초), refund(Q와 E의 대기를 줄이는 초), stats와 time(잠깐 붙는 보정). quiet면 이름을 띄우지 않는다


func run(_mods: Mods, entry: Dictionary, spec: Dictionary, ctx: Dictionary) -> void:
	var giver: Hero = ctx["game"].hero
	for mate in giver.mates(float(spec.get("reach", INF)), spec.get("who", "near")):
		giver.for_mate(mate, func() -> void:
			if spec.has("heal"):
				mate.heal(num(spec, "heal", entry))
			if spec.has("over"):
				mate.gain_over(num(spec, "over", entry))
			if spec.has("hide"):
				mate.hide_for(num(spec, "hide", entry))
			if spec.has("refund"):
				mate.hasten(num(spec, "refund", entry))
			if spec.has("stats"):
				mate.set_boon(entry["id"], spec["stats"], num(spec, "time", entry, 3.0)))
		if not spec.get("quiet", false):
			giver.hand_over(mate, entry["data"]["name"])
