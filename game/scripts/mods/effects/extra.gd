extends ModEffect
## 방금 준 피해의 ratio배를 한 번 더 준다


func run(_mods: Mods, entry: Dictionary, spec: Dictionary, ctx: Dictionary) -> void:
	var target := ctx.get("target") as Enemy
	if target != null and not target.dead:
		strike(ctx["game"], target, float(ctx.get("dealt", 0.0)) * num(spec, "ratio", entry), target.position, "", "extra")
