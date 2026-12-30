extends ModEffect
## 가까이 온 탄환을 most개까지 붙잡아 몸 둘레에 돌리고(tick), 기본 공격을 휘두르면(swing) 하나씩 되돌려 보낸다. gap초에 하나씩 붙잡는다

const REACH := 1.9


func run(mods: Mods, entry: Dictionary, spec: Dictionary, ctx: Dictionary) -> void:
	var game: Game = ctx["game"]
	var memory: Dictionary = entry["memory"]
	var held := int(memory.get("held", 0))
	var at := game.hero.position
	if spec["event"] == "swing":
		var target := nearest(game, at, [], 14.0)
		if held > 0 and target != null:
			memory["held"] = held - 1
			(Mods._effect("deflect") as ModEffect).call("send_back", game, mods, entry, {}, at, target)
		return
	if held > 0 and game.feedback.calm("beads", 0.12):
		game.feedback.voxel("beads", [held], color_of(entry, spec), at, fmod(mods.clock * 3.0, TAU), 0.16)
	if held >= int(num(spec, "most", entry, 2.0)) or mods.clock < float(memory.get("next", 0.0)) and float(memory["next"]) - mods.clock < 10.0:
		return
	for shot: Projectile in game.projectiles.duplicate():
		if shot.done or Shapes.flat_distance(at, shot.position) > REACH:
			continue
		shot.done = true
		game.projectiles.erase(shot)
		shot.queue_free()
		memory["held"] = held + 1
		memory["next"] = mods.clock + float(spec["gap"])
		game.sfx.play("catch")
		return
