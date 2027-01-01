extends ModEffect
## 장판. kind(rift 칼날, mist 안개, frost 광선, storm, orb), at(target), ahead(앞으로 거리), radius, hit/damage,
## interval, time, count, status, power, slot, speed(앞으로 나아감), pull(끌어당김), wave(끝날 때 밀쳐 내는 물결의 고정 피해)
## 보정: 칼날은 rift_radius, rift_time, rift_ramp, rift_seek, rift_pull, rift_chill. 마법은 magic_time, magic_seek

const Field := preload("res://scripts/mods/field.gd")


func run(mods: Mods, entry: Dictionary, spec: Dictionary, ctx: Dictionary) -> void:
	var game: Game = ctx["game"]
	var lisha := game.hero
	var kind: String = spec.get("kind", "")
	var way := aim_of(game, spec, ctx)
	var at: Vector3 = lisha.position + way * num(spec, "ahead", entry)
	if spec.get("at", "") == "target":
		at = ctx.get("pos", at)
	# 막지 않고 공격하다 나간 막기 유물은 멀리 쏘는 사람의 것도 맞은 적에게 닿는다(Hero.press_on)
	if ctx.has("sham") and ctx.get("attacker") is Enemy and Shapes.flat_distance(ctx["attacker"].position, at) > num(spec, "radius", entry, 1.5):
		at = ctx["attacker"].position
	var slot: String = spec.get("slot", "")
	var radius := num(spec, "radius", entry, 1.5)
	var time := num(spec, "time", entry, 1.0)
	var data := {"damage": damage_of(spec, entry) * power_of(spec, ctx), "interval": spec.get("interval", 0.25), "foes": true,
		"tags": [kind] if slot == "" else [slot, kind], "color": color_of(entry, spec), "line": look_of(entry, spec), "kind": kind, "way": way}
	if kind == "rift":
		radius = mods.stat("rift_radius", radius)
		time += mods.stat("rift_time", 0.0)
		data["ramp"] = mods.stat("rift_ramp", 0.0) * Mods.FLAT_SCALE
		data["seek"] = mods.stat("rift_seek", 0.0) > 0.0
		data["pull"] = mods.stat("rift_pull", 0.0) > 0.0
		if mods.stat("rift_chill", 0.0) > 0.0:
			data["status"] = {"id": "chill", "power": 0.0}
	if data["line"] == "debt":
		data["color"] = RelicFx.FIST
	if slot == "magic":
		time += mods.stat("magic_time", 0.0)
		data["seek"] = data.get("seek", false) or mods.stat("magic_seek", 0.0) > 0.0
	if kind == "mist":
		data["mist"] = true
	if spec.get("pull", false):
		data["pull"] = true
	if spec.has("wave"):
		data["wave"] = flat(spec, "wave", entry)
	if spec.has("status"):
		data["status"] = {"id": spec["status"], "power": flat(spec, "power", entry)}
	# 안개처럼 피해도 상태도 없는 장판은 적을 건드리지 않는다
	data["foes"] = data["damage"] > 0.0 or data.has("status")
	data["radius"] = radius * wide_of(spec, ctx)
	# 박자 수가 시간/간격과 같도록 마지막 박자 직전에 끝낸다
	data["time"] = time * (float(spec.get("full_time", 1.0)) if ctx.get("charge", 1) >= 4 else 1.0) - 0.02
	data["follow"] = spec.get("follow", false)
	data["move"] = way * num(spec, "speed", entry)
	var count := int(num(spec, "count", entry, 1.0))
	for i in count:
		var zone := Field.new()
		game.add_child(zone)
		var side := way.rotated(Vector3.UP, PI * 0.5) * (i - (count - 1) * 0.5) * radius * 1.5
		zone.setup(game, at + side, data.duplicate(true))
		game.zones.append(zone)
	if kind == "mist":
		game.event("mist", {"pos": at})
