extends ModEffect
## 맞은 적에게 상태 이상. status, power(고정 피해), stacks, who(attacker면 때린 적에게)


func run(_mods: Mods, entry: Dictionary, spec: Dictionary, ctx: Dictionary) -> void:
	var target := ctx.get("attacker" if spec.get("who", "") == "attacker" else "target") as Enemy
	if target != null:
		Status.add(ctx["game"], target, spec["status"], flat(spec, "power", entry), int(num(spec, "stacks", entry, 1.0)))
