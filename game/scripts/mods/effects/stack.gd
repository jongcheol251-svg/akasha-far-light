extends ModEffect
## 이 항목의 겹친 수를 amount만큼 바꾼다(최대 max). reset이면 1로 되돌린다


func run(mods: Mods, entry: Dictionary, spec: Dictionary, _ctx: Dictionary) -> void:
	entry["stacks"] = 1 if spec.get("reset", false) else mini(entry["stacks"] + int(num(spec, "amount", entry, 1.0)), spec.get("max", 999))
	mods._rebuild()
