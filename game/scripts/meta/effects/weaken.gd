extends ModEffect
## 맞은 적의 이동 속도와 주는 피해를 ratio만큼 낮춘다(적 하나에 한 번)


func run(_mods: Mods, entry: Dictionary, spec: Dictionary, ctx: Dictionary) -> void:
	var target: Enemy = ctx["target"]
	if target.has_meta("weakened"):
		return
	target.set_meta("weakened", true)
	var keep := 1.0 - num(spec, "ratio", entry)
	target.speed *= keep
	target.power *= keep
