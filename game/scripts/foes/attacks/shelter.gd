extends FoeAttack
## 주변의 다른 적에게 얇은 보호막. radius, amount

const BarrierMark := preload("res://scripts/foes/barrier_mark.gd")


func build() -> void:
	add_mark(Shapes.sector(foe.radius + 1.2, 360.0, Color(0.4, 0.85, 1.0, 0.6), foe.radius + 0.8))


func place_marks(progress: float) -> void:
	marks[0].scale = Vector3(progress, 1, progress)


func _targets() -> Array[Enemy]:
	var out: Array[Enemy] = []
	for enemy: Enemy in foe.game.enemies:
		if enemy != foe and not enemy.dead and not enemy.is_boss and enemy.barrier <= 0.0 \
				and Shapes.flat_distance(foe.position, enemy.position) <= spec["radius"]:
			out.append(enemy)
	return out


func usable() -> bool:
	return super.usable() and not _targets().is_empty()


func fire() -> void:
	stop()
	for enemy in _targets():
		enemy.barrier = spec["amount"]
		var mark := BarrierMark.new()
		mark.setup(enemy)
		enemy.add_child(mark)
	foe.game.sfx.play("effect")
