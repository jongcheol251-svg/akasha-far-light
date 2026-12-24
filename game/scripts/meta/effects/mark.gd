extends ModEffect
## 적에게 표식을 남긴다. time: 표식 남기기, check: 표식이 있으면 준 피해의 ratio만큼 추가 피해, reset: 새 구역


func run(mods: Mods, entry: Dictionary, spec: Dictionary, ctx: Dictionary) -> void:
	if spec.get("reset", false):
		entry["memory"].clear()
		return
	var target: Enemy = ctx["target"]
	var key := target.get_instance_id()
	if spec.has("time"):
		entry["memory"][key] = mods.clock + float(spec["time"])
	elif spec.get("check", false) and entry["memory"].get(key, -1.0) >= mods.clock and not target.dead:
		strike(ctx["game"], target, ctx["dealt"] * num(spec, "ratio", entry), ctx["pos"])
