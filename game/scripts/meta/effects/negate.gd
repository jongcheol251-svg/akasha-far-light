extends ModEffect
## 적이 처음 단계번의 공격을 막는다. 아주 큰 보호막(barrier)을 씌우고 맞은 수를 세어 벗긴다

const WALL := 1.0e9


func run(_mods: Mods, entry: Dictionary, _spec: Dictionary, ctx: Dictionary) -> void:
	var target: Enemy = ctx["target"]
	if not ctx.has("hit"):  # spawn
		target.set_meta("negate", int(entry["level"]))
		target.set_meta("negate_barrier", target.barrier)
		target.barrier = WALL
		return
	if not target.has_meta("negate"):
		return
	var left := int(target.get_meta("negate")) - 1
	if left > 0:
		target.set_meta("negate", left)
	else:
		target.barrier = float(target.get_meta("negate_barrier"))
		target.remove_meta("negate")
