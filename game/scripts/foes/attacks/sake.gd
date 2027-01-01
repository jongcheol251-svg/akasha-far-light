extends FoeAttack
## 술독과 불: 술독을 잇달아 내던져 술 웅덩이를 만들고 불을 뿜는다. 불은 가까운 웅덩이부터 차례로 옮겨붙어 터진다.
## 먼저 터진 자리는 비므로, 불이 오는 차례를 보고 이미 터진 쪽으로 옮겨 간다. count(술독 수), radius(웅덩이), lead(던진 뒤 첫 불이 붙기까지), step(옮겨붙는 간격)

const TONE := Color(1.0, 0.62, 0.25)


func build() -> void:
	add_mark(Shapes.sector(foe.radius + 0.7, 360.0, Color(color(1.0), 0.7), foe.radius + 0.35))


func begin() -> void:
	HazardCry.shout(foe.game, "술독과 불", TONE, "불은 가까운 웅덩이부터 차례로 옮겨붙습니다. 먼저 터진 자리로 옮기세요")


func place_marks(progress: float) -> void:
	marks[0].scale = Vector3(progress, 1, progress)


func active() -> float:
	return (float(spec["lead"]) + float(spec["step"]) * int(spec["count"])) * foe.rush()


func fire() -> void:
	stop()
	var game := foe.game
	var size: float = spec["radius"]
	var spots: Array[Vector3] = []
	game.each(func() -> void: spots.append(Arena.clamp_walls(game.hero.position, 0.0)))
	var around := spots.duplicate()
	for n in 60:
		if spots.size() >= int(spec["count"]):
			break
		var from: Vector3 = around[n % around.size()]
		var way := game.fight_rng.randf() * TAU
		var at := Arena.clamp_walls(from + Vector3(sin(way), 0, cos(way)) * (size * 1.3 + 4.5 * game.fight_rng.randf()), 0.3)
		if not spots.any(func(p: Vector3) -> bool: return Shapes.flat_distance(p, at) < size * 1.35):
			spots.append(at)
	# 불은 보스에서 시작해 가까운 것으로 옮겨 간다
	var last := foe.position
	var total := spots.size()
	for i in total:
		var next := spots[0]
		for at in spots:
			if Shapes.flat_distance(at, last) < Shapes.flat_distance(next, last):
				next = at
		spots.erase(next)
		var due := maxf(float(spec["lead"]) + float(spec["step"]) * i, FUSE_MIN) * foe.rush()
		next.y = 0.0
		game.add_zone(next, {"radius": size, "damage": spec["damage"], "delay": due, "warn": due, "lisha": true, "tags": ["melee", "unblockable"], "color": color(1.0), "attacker": foe, "plume": Color(1.0, 0.5, 0.15, 0.9)})
		if Look.can_draw():
			Jar.throw(game, foe.position + Vector3(0, 2.4, 0), next, size, due, last if i > 0 else next)
		last = next
	game.sfx.play("swish")


func flare() -> void:
	foe.game.feedback.puff(foe.position + Vector3(0, 1.8, 0) + foe.facing_dir() * 1.2 if foe.has_method("facing_dir") else foe.position + Vector3(0, 1.8, 0), 2.0, TONE)


## 날아가 깨지는 술독과 그 웅덩이, 앞 웅덩이에서 번져 오는 불꽃. 보이기만 한다
class Jar extends Node3D:
	static func throw(game: Game, from: Vector3, to: Vector3, size: float, due: float, before: Vector3) -> void:
		var out := Jar.new()
		game.add_child(out)
		out.position = to
		var pool := Shapes.sector(size, 360.0, Color(0.95, 0.78, 0.45, 0.3))
		pool.position.y = 0.03
		pool.scale = Vector3.ONE * 0.05
		out.add_child(pool)
		var pot := MapParts.extra("akitsu", "prop_sake_jar")
		if pot == null:
			pot = Node3D.new()
			pot.add_child(Shapes.sphere(0.5, Color(0.45, 0.24, 0.16)))
			pot.add_child(Shapes.cylinder(0.24, 0.3, Color(0.6, 0.35, 0.22), Vector3(0, 0.5, 0)))
			pot.add_child(Shapes.cylinder(0.3, 0.12, Color(0.85, 0.2, 0.16), Vector3(0, 0.62, 0)))
		out.add_child(pot)
		var shards := MapParts.extra("akitsu", "prop_sake_shards")
		if shards != null:
			shards.visible = false
			out.add_child(shards)
		var start := from - to
		var fly := out.create_tween()
		fly.tween_method(func(t: float) -> void:
			pot.position = start.lerp(Vector3(0, 0.3, 0), t) + Vector3(0, 3.0 * sin(t * PI), 0)
			pot.rotation.x = t * 9.0, 0.0, 1.0, 0.45)
		fly.tween_callback(func() -> void:
			pot.visible = false
			if shards != null:
				shards.visible = true
			Plume.scatter(game, to + Vector3(0, 0.4, 0), 16, 0.5, Color(0.6, 0.35, 0.22), 4.5, 0.16))
		fly.tween_property(pool, "scale", Vector3.ONE, 0.18)
		if before != to:
			fly.tween_interval(maxf(due - 0.45 - 0.18 - 0.3, 0.01))
			fly.tween_callback(func() -> void: StrikeLine.strike(game, before, to, 0.22, "shell", Color(1.0, 0.55, 0.2), 0.5))
		else:
			fly.tween_interval(maxf(due - 0.93, 0.01))
		fly.tween_interval(0.3)
		fly.tween_callback(out.queue_free)
