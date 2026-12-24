extends ModEffect
## 방패를 던지면 작은 방패 count개가 함께 날아가며 적을 한 번씩 친다.
## 날아가는 상태는 entry["memory"]에 값으로만 두고(저장에 섞여도 안전), 그림은 game의 자식 노드다

const GROUP := &"extra_shield"
const SPREAD := 14.0  # 도 # 자체
const SIZE := 0.45


func run(_mods: Mods, entry: Dictionary, spec: Dictionary, ctx: Dictionary) -> void:
	var game: Game = ctx["game"]
	var discs: Array = entry["memory"].get_or_add("discs", [])
	if spec.get("reset", false):
		_clear(game, discs)
	elif ctx.has("delta"):
		_fly(game, discs, ctx["delta"])
	else:
		for i in int(num(spec, "count", entry)):
			@warning_ignore("integer_division")
			var turn := deg_to_rad(SPREAD * (i / 2 + 1)) * (1.0 if i % 2 == 0 else -1.0)
			var art := Shapes.rainbow_disc(SIZE)
			art.add_to_group(GROUP)
			art.position = ctx["pos"]
			game.add_child(art)
			discs.append({"pos": ctx["pos"], "dir": (ctx["dir"] as Vector3).rotated(Vector3.UP, turn), "travelled": 0.0, "hit": [], "art": art.get_instance_id()})


func _fly(game: Game, discs: Array, delta: float) -> void:
	for disc: Dictionary in discs.duplicate():
		var from: Vector3 = disc["pos"]
		var step: float = game.mods.stat("throw_speed", Balance.SHIELD_OUT_SPEED) * delta
		var next := Shapes.clamp_room(from + disc["dir"] * step, SIZE)
		disc["pos"] = next
		disc["travelled"] += Shapes.flat_distance(from, next)
		for enemy: Enemy in game.enemies.duplicate():
			if not enemy.targetable or enemy.dead or disc["hit"].has(enemy.get_instance_id()):
				continue
			var point := Vector3(enemy.position.x, next.y, enemy.position.z)
			if Shapes.flat_distance(Geometry3D.get_closest_point_to_segment(point, from, next), point) <= SIZE + enemy.radius:
				disc["hit"].append(enemy.get_instance_id())
				game.combat.apply(enemy, Balance.SHIELD_OUT_DAMAGE, "heavy", from, null, ["q", "throw"])
		var art := instance_from_id(disc["art"]) as Node3D
		if art != null:
			art.position = next
		if disc["travelled"] >= game.mods.stat("throw_range", Balance.SHIELD_RANGE) - Balance.EPS or Shapes.flat_distance(from, next) < step * 0.5:
			if art != null:
				art.queue_free()
			discs.erase(disc)


func _clear(game: Game, discs: Array) -> void:
	discs.clear()
	for child in game.get_children():
		if child.is_in_group(GROUP):
			child.queue_free()
