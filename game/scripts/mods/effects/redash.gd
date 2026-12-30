extends ModEffect
## 대쉬를 곧바로 다시 쓸 수 있게 한다


func run(_mods: Mods, _entry: Dictionary, _spec: Dictionary, ctx: Dictionary) -> void:
	var dash: Dash = ctx["game"].hero.dash
	dash.used = 0
	dash.cooldown = 0.0
