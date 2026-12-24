extends ModEffect
## 판의 재화를 바로 준다. credits, shard, revive. once면 한 번만


func run(_mods: Mods, entry: Dictionary, spec: Dictionary, ctx: Dictionary) -> void:
	var host: RoomHost = ctx["game"].host
	if host == null or not "state" in host or (spec.get("once", false) and entry["memory"].has("done")):
		return
	entry["memory"]["done"] = true
	var state: RunState = host.get("state")
	state.credits += int(num(spec, "credits", entry))
	state.revives += int(num(spec, "revive", entry))
	if spec.has("shard"):
		host.get("save").gain("shard", int(num(spec, "shard", entry)))
