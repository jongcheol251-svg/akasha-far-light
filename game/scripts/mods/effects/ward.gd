extends ModEffect
## 지원 요청: time초 무적(게이지가 가득이면 full배)


func run(_mods: Mods, entry: Dictionary, spec: Dictionary, ctx: Dictionary) -> void:
	var lisha: Hero = ctx["game"].hero
	lisha.invuln = maxf(lisha.invuln, num(spec, "time", entry, 1.5) * power_of(spec, ctx))
	var feedback: Feedback = ctx["game"].feedback
	RelicFx.area(feedback, look_of(entry, spec), lisha.position, 2.6, lisha.facing, 360.0, true)
	feedback.voxel("dome", [1.3], color_of(entry, spec), lisha.position + Vector3(0, 0.7, 0), 0.0, 1.0)
