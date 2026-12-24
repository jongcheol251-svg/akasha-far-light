extends ModEffect
## 리샤가 보는 쪽(앞 반원)에서 온 피해는 front만큼 줄고, 뒤에서 온 피해는 back만큼 는다


func run(_mods: Mods, entry: Dictionary, spec: Dictionary, ctx: Dictionary) -> void:
	var lisha := (ctx["game"] as Game).lisha
	var hit: Combat.Hit = ctx["hit"]
	var from := Shapes.flat_dir(lisha.position, hit.source, lisha.facing)
	if lisha.facing.angle_to(from) <= PI * 0.5:
		hit.amount *= 1.0 - num(spec, "front", entry)
	else:
		hit.amount *= 1.0 + num(spec, "back", entry)
