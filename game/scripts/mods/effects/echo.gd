extends ModEffect
## 터진 상태 이상을 ratio배 세기로 다시 건다


func run(_mods: Mods, entry: Dictionary, spec: Dictionary, ctx: Dictionary) -> void:
	var target := ctx.get("target") as Enemy
	if target != null and not target.dead:
		Status.add(ctx["game"], target, ctx["status"], ctx["power"] * num(spec, "ratio", entry, 0.5))
