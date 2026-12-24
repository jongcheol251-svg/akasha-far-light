extends "res://scripts/mods/effects/area.gd"
## 지원 요청: 게이지를 모두 쓰면 full배(기본 3)


func run(mods: Mods, entry: Dictionary, spec: Dictionary, ctx: Dictionary) -> void:
	var scaled := spec.duplicate()
	var power := power_of(spec, ctx)
	for key: String in ["damage", "hit"]:
		if spec.has(key):
			scaled[key] = num(spec, key, entry) * power
	super.run(mods, entry, scaled, ctx)
