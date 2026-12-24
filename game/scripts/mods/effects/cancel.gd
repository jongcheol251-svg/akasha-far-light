extends ModEffect
## 받을 피해 하나를 없앤다(before_hurt)


func run(_mods: Mods, entry: Dictionary, spec: Dictionary, ctx: Dictionary) -> void:
	ctx["cancel"] = true
	ctx["game"].feedback.area(ctx["game"].lisha.position, 1.2, color_of(entry, spec))
