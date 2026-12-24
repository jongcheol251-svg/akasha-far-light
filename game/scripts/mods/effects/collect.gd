extends ModEffect
## 늦게 터지는 상태(채무)를 지금 터뜨린다. bonus(고정 피해)


func run(_mods: Mods, entry: Dictionary, spec: Dictionary, ctx: Dictionary) -> void:
	var target := ctx.get("target") as Enemy
	if target == null or target.dead or not target.statuses.has("debt"):
		return
	var amount: float = target.statuses["debt"]["power"] + flat(spec, "bonus", entry)
	target.statuses.erase("debt")
	strike(ctx["game"], target, amount, target.position, "", "status")
