extends ModEffect
## 가까운 적 탄을 튕겨 낸다: 탄을 없애고 가까운 적에게 damage를 준다. radius. 수치 reflect_damage


func run(mods: Mods, entry: Dictionary, spec: Dictionary, ctx: Dictionary) -> void:
	var game: Game = ctx["game"]
	var radius := num(spec, "radius", entry, 3.0)
	game.feedback.hoop(game.hero.position, radius, color_of(entry, spec))
	turn_back(game, mods, entry, spec, game.hero.position, radius)


## at의 둘레 radius 안에 있는 탄환을 모두 튕겨 내고, 튕겨 낸 수를 돌려준다
func turn_back(game: Game, mods: Mods, entry: Dictionary, spec: Dictionary, at: Vector3, radius: float) -> int:
	var count := 0
	for shot: Projectile in game.projectiles.duplicate():
		if shot.done or Shapes.flat_distance(at, shot.position) > radius:
			continue
		shot.done = true
		game.projectiles.erase(shot)
		shot.queue_free()
		count += 1
		var target := nearest(game, at)
		if target == null:
			continue
		game.feedback.voxel("bulwark", [1.6, 90.0], color_of(entry, spec), at, Shapes.yaw(Shapes.flat_dir(at, shot.position, Vector3.BACK)), 0.4)
		send_back(game, mods, entry, spec, at, target)
	return count


## 튕겨 낸 탄환 하나가 target에게 꽂힌다. 수치 reflect_burst가 있으면 그 둘레에도 그 비율만큼 피해를 준다
func send_back(game: Game, mods: Mods, entry: Dictionary, spec: Dictionary, at: Vector3, target: Enemy) -> void:
	var amount := mods.stat("reflect_damage", num(spec, "damage", entry, 12.0))
	game.feedback.line(at, target.position, color_of(entry, spec))
	strike(game, target, amount, at, spec.get("slot", ""), "reflect")
	var burst := mods.stat("reflect_burst", 0.0)
	if burst > 0.0:
		RelicFx.area(game.feedback, "bond", target.position, 2.2)
		for other in enemies_in(game, target.position, 2.2):
			if other != target:
				strike(game, other, amount * burst, target.position, "", "reflect")
	game.event("deflect", {"target": target, "pos": target.position})
