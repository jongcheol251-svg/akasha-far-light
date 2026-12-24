extends ModEffect
## 지원 게이지를 amount칸 채운다(upto칸까지). 지원 요청 유물이 있어야 찬다


func run(_mods: Mods, entry: Dictionary, spec: Dictionary, ctx: Dictionary) -> void:
	var host: RoomHost = ctx["game"].host
	if host == null or not "state" in host:
		return
	var state: RunState = host.get("state")
	var upto := float(spec.get("upto", RunRules.CALL_MAX))
	if Offers.in_slot(state, "call").is_empty() or state.call >= upto:
		return
	state.call = minf(state.call + num(spec, "amount", entry), upto)
