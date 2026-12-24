extends FoeAttack
## 퍼지는 고리(막기 불가). count(잇달아, active 동안), speed, limit(끝 반지름), width

var _fired: int = 0


func build() -> void:
	add_mark(Shapes.sector(foe.radius + 0.9, 360.0, Color(0.65, 0.2, 1.0, 0.6), foe.radius + 0.3))


func place_marks(progress: float) -> void:
	marks[0].scale = Vector3(progress, 1, progress)


func fire() -> void:
	stop()
	_fired = 0
	_emit()


func during(_delta: float) -> void:
	var total: int = spec.get("count", 1)
	while _fired < total and foe.attack_time >= spec["active"] * _fired / total:
		_emit()


func _emit() -> void:
	_fired += 1
	var ring := ShockRing.new()
	# 고리는 만든 적이 사라져도 남으므로 attacker를 넘기지 않고 세기만 싣는다
	ring.damage = spec["damage"] * foe.power
	ring.speed = spec.get("speed", ring.speed)
	ring.limit = spec.get("limit", ring.limit)
	ring.width = spec.get("width", ring.width)
	foe.game.add_child(ring)
	ring.setup(foe.game, foe.position)
	foe.game.rings.append(ring)
	foe.game.sfx.play("ring")
