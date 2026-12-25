extends FoeAttack
## 순간 이동(피해 없음). distance(리샤에게서 떨어지는 거리). 도착할 자리를 흰 원으로 알린다

var _to: Vector3 = Vector3.ZERO


func build() -> void:
	add_mark(Shapes.sector(foe.radius + 0.3, 360.0, Color(1.0, 1.0, 1.0, 0.5), foe.radius))


func begin() -> void:
	var game := foe.game
	var turn := game.fight_rng.randf() * TAU
	_to = Shapes.clamp_room(game.hero.position + Vector3(sin(turn), 0, cos(turn)) * float(spec.get("distance", 5.0)), foe.radius)


func place_marks(_progress: float) -> void:
	marks[0].position = Vector3(_to.x - foe.position.x, 0.04, _to.z - foe.position.z)


func fire() -> void:
	stop()
	foe.game.feedback.puff(foe.position, 1.0, Color(0.8, 0.75, 1.0))
	foe.position = _to
	foe.game.feedback.puff(foe.position, 1.0, Color(0.8, 0.75, 1.0))
