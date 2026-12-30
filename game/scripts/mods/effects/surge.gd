extends ModEffect
## 초월(루벨리아): 바라보는 쪽으로 해일을 보낸다. radius, angle, hit, push. 닿은 탄환은 사라진다. 적이 없으면 아끼지 않고 다음 박자를 기다린다


func run(_mods: Mods, entry: Dictionary, spec: Dictionary, ctx: Dictionary) -> void:
	var game: Game = ctx["game"]
	var at := game.hero.position
	var facing := game.hero.facing
	var radius := num(spec, "radius", entry, 15.0)
	var angle := num(spec, "angle", entry, 110.0)
	var struck := enemies_in(game, at, radius, facing, angle)
	if struck.is_empty():
		return
	for ring: float in [0.4, 0.7, 1.0]:
		RelicFx.area(game.feedback, "tide", at, radius * ring, facing, angle, ring == 1.0)
	game.sfx.play("shock")
	for shot: Projectile in game.projectiles.duplicate():
		if not shot.done and Shapes.flat_distance(at, shot.position) <= radius and facing.angle_to(Shapes.flat_dir(at, shot.position, facing)) <= deg_to_rad(angle * 0.5):
			shot.done = true
			game.projectiles.erase(shot)
			shot.queue_free()
	for enemy in struck:
		strike(game, enemy, damage_of(spec, entry), at)
		shove(game, enemy, at, num(spec, "push", entry, 3.0))
