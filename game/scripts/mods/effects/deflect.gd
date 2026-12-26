extends ModEffect
## 가까운 적 탄을 튕겨 낸다: 탄을 없애고 가까운 적에게 damage를 준다. radius. 수치 reflect_damage


func run(mods: Mods, entry: Dictionary, spec: Dictionary, ctx: Dictionary) -> void:
	var game: Game = ctx["game"]
	var at := game.hero.position
	var radius := num(spec, "radius", entry, 3.0)
	game.feedback.hoop(at, radius, color_of(entry, spec))
	for shot: Projectile in game.projectiles.duplicate():
		if shot.done or Shapes.flat_distance(at, shot.position) > radius:
			continue
		shot.done = true
		game.projectiles.erase(shot)
		shot.queue_free()
		var target := nearest(game, at)
		if target == null:
			continue
		game.feedback.voxel("bulwark", [1.6, 90.0], color_of(entry, spec), at, Shapes.yaw(Shapes.flat_dir(at, shot.position, Vector3.BACK)), 0.4)
		game.feedback.line(at, target.position, color_of(entry, spec))
		strike(game, target, mods.stat("reflect_damage", num(spec, "damage", entry, 12.0)), at, spec.get("slot", ""), "reflect")
		game.event("deflect", {"target": target, "pos": target.position})
