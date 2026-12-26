extends FoeAttack
## 낙인: 사람마다 발밑에 표시가 따라다니다가, 굳은 뒤 그 자리에서 터지며 네 갈래로 불길이 번진다. radius, count(한 갈래의 수), gap, step, plume
## 굳은 다음에 비켜서면 피한다. 여럿이면 저마다 떨어져 있어야 서로의 불길에 닿지 않는다

const ARMS := 4

var _at: Array[Vector3] = []


func build() -> void:
	for i in 4:
		add_mark(Warn.area(spec["radius"], 360.0, color(1.0), false))
		add_mark(Warn.area(spec["radius"], 360.0, color(1.0), true))
		for k in 2:
			add_mark(Warn.strip(float(spec.get("arm", 0.8)) * 2.0, color(1.0), false, 0.7))


func begin() -> void:
	_find()


func aim() -> void:
	_find()


func _find() -> void:
	_at.clear()
	for who in foe.game.seats:
		if not who.hero.dead and _at.size() < 4:
			_at.append(Vector3(who.hero.position.x, 0, who.hero.position.z))


func _reach() -> float:
	return float(spec["radius"]) + float(spec["gap"]) * int(spec["count"])


func place_marks(progress: float) -> void:
	for i in 4:
		for k in 4:
			var mark := marks[i * 4 + k]
			mark.visible = i < _at.size()
			if not mark.visible:
				continue
			var local := _at[i] - Vector3(foe.position.x, 0, foe.position.z)
			if k < 2:
				mark.position = local + Vector3(0, 0.05 + 0.02 * k, 0)
				if k == 1:
					mark.scale = Vector3(progress, 1, progress)
			else:
				mark.position = local + Vector3(0, 0.045, 0)
				mark.rotation.y = PI * 0.5 * (k - 2)
				mark.scale = Vector3(1, 1, _reach() * 2.0)


func lands_in() -> float:
	return _left() if _at.any(func(at: Vector3) -> bool: return touches(at, spec["radius"])) else INF


func refuge(p: Vector3) -> Vector3:
	if foe.attack != Enemy.Attack.WINDUP or _left() > aim_lock():
		return Vector3.INF
	for at in _at:
		var off := Vector3(p.x - at.x, 0, p.z - at.z)
		if off.length() < float(spec["radius"]) + 0.6:
			# 불길이 번지지 않는 비스듬한 쪽으로
			var way := Vector3(signf(off.x) if off.x != 0.0 else 1.0, 0, signf(off.z) if off.z != 0.0 else 1.0).normalized()
			return Arena.clamp_walls(at + way * (float(spec["radius"]) + 1.0), 0.6)
	return Vector3.INF


func fire() -> void:
	stop()
	var game := foe.game
	game.each(func() -> void:
		if _at.any(func(at: Vector3) -> bool: return touches(at, spec["radius"])):
			hurt(foe.position))
	for at in _at:
		for arm in ARMS:
			var way := Vector3.BACK.rotated(Vector3.UP, TAU * arm / ARMS)
			for i in int(spec["count"]):
				var spot := at + way * (float(spec["radius"]) + float(spec["gap"]) * (i + 0.4))
				if Shapes.flat_distance(Arena.clamp_walls(spot, 0.0), spot) > 0.1:
					break
				game.add_zone(spot, {"radius": spec.get("arm", 0.8), "damage": float(spec["damage"]) * 0.7, "delay": 0.45 + i * float(spec["step"]), "warn": 0.45, "lisha": true, "tags": ["melee", "march", "fire"],
					"color": Color(1.0, 0.1, 0.1), "plume": spec.get("plume", Color(1.0, 0.7, 0.3, 0.85)), "bare": true, "from": at, "attacker": foe})
	game.feedback.shake(0.3, 0.25)
	game.sfx.play("shock")


func flare() -> void:
	for at in _at:
		foe.game.feedback.puff(at, float(spec["radius"]), color(1.0))
		foe.game.feedback.area(at, spec["radius"], Color(1.0, 0.75, 0.35))
