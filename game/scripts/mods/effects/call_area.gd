extends "res://scripts/mods/effects/area.gd"
## 지원 요청: 게이지를 모두 쓰면 세기는 full배(기본 3), 넓이는 wide배


func run(mods: Mods, entry: Dictionary, spec: Dictionary, ctx: Dictionary) -> void:
	var scaled := spec.duplicate()
	var power := power_of(spec, ctx)
	for key: String in ["damage", "hit", "power"]:
		if spec.has(key):
			scaled[key] = num(spec, key, entry) * power
	scaled["radius"] = num(spec, "radius", entry, 5.0) * wide_of(spec, ctx)
	scaled["slot"] = "call"
	super.run(mods, entry, scaled, ctx)
