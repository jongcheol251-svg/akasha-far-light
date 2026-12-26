extends FoeAttack
## 모험가의 자리에 작은 별을 던진다. 별은 둘레를 끌어당기다 터진다(gimmicks/well.gd). damage


func build() -> void:
	add_mark(Shapes.sector(foe.radius + 0.7, 360.0, Color(color(1.0), 0.7), foe.radius + 0.35))


func place_marks(progress: float) -> void:
	marks[0].scale = Vector3(progress, 1, progress)


func usable() -> bool:
	return super.usable() and foe.game.terrain.gimmicks.size() < 4


func fire() -> void:
	stop()
	aimed(func() -> void:
		foe.game.terrain.add_gimmick({"type": "well", "at": Arena.clamp_walls(foe.game.hero.position, 1.0), "first": 0.0, "once": true, "damage": spec["damage"], "tone": spec.get("tone", Color(0.72, 0.5, 1.0)), "attacker": foe}))
	foe.game.sfx.play("ring")
