extends ModEffect
## 다음 기본 공격 count번이 반드시 치명타가 된다. e_start에 얻고, 휘두를 때(swing)마다 하나씩 쓴다


func run(mods: Mods, entry: Dictionary, spec: Dictionary, ctx: Dictionary) -> void:
	var memory: Dictionary = entry["memory"]
	var id := "%s.sure" % entry["id"]
	if spec["event"] != "swing":
		memory["left"] = int(num(spec, "count", entry, 2.0))
		mods.detach("temp", id)
		mods.attach_data("temp", id, {"name": entry["data"]["name"], "time": 12.0, "stats": [{"stat": "attack_crit", "flat": 1.0}]})
		(ctx["game"] as Game).feedback.voxel("burst_ring", [1.2], color_of(entry, spec), ctx["game"].hero.position + Vector3(0, 0.9, 0), 0.0, 0.4)
		return
	var left := int(memory.get("left", 0))
	if left < 0 or mods.find("temp", id).is_empty():
		return
	memory["left"] = left - 1
	if left <= 0:
		mods.detach("temp", id)
