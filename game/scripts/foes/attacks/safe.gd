extends FoeAttack
## 방 전체를 때린다. 밝은 원 안에 서 있으면 다치지 않는다. count(원의 수), radius(원의 크기)
## 첫 원은 언제나 걸어서 닿을 만큼 가까이 생긴다

var _spots: Array[Vector3] = []
## 지역마다 다른 안전지대의 모습(look/haven.gd)과 조짐(look/omens.gd). 화면이 있을 때만
var _domes: Array[Node3D] = []
var _omens: Omens
var _doom: ShaderMaterial
var _calling: bool = false


func build() -> void:
	add_mark(Shapes.instance(PlaneMesh.new(), Shapes.material(color(0.26), true)))
	var light := Haven.tone(foe.game)
	if Look.can_draw():
		_doom = Haven.doom(foe.game, color(1.0))
		marks[0].material_override = _doom
	for i in int(spec.get("count", 2)):
		add_mark(Shapes.sector(spec["radius"], 360.0, Color(light, 0.95), float(spec["radius"]) - 0.16))
		add_mark(Shapes.sector(spec["radius"], 360.0, Color(light, 0.4)))


func _exit_domes() -> void:
	for dome in _domes:
		if is_instance_valid(dome):
			dome.queue_free()
	_domes.clear()
	if is_instance_valid(_omens):
		_omens.queue_free()
	_omens = null
	if _calling:
		_calling = false
		HazardCry.release(foe.game, "safe")
		Gloom.lift(foe.game)


## 알림판과 화살표, 지역의 조짐. 모두 보이기만 한다
func _call_out() -> void:
	_calling = true
	var game := foe.game
	var total := maxf(_left(), 0.1)
	HazardCry.hold(game, "safe", {"title": spec.get("title", "안전지대로 피하세요!"), "note": "빛나는 원 밖에 있으면 피할 수 없는 공격을 맞습니다", "tone": Haven.tone(game), "sign": "safe",
		"calm": ["안전합니다", "공격이 끝날 때까지 원 안에 머무르세요"],
		"left": func() -> float: return _left() / total, "spots": func() -> Array: return _spots, "inside": func() -> bool: return inside(game.me.hero.position)})
	if Haven.region(game) == "outer":
		var size: float = spec["radius"]
		Gloom.fall(game, 0.62, func() -> Array: return _spots.map(func(at: Vector3) -> Array: return [at, size + 2.0]) + [[game.me.hero.position, 2.6]], total * 0.7, Color(0.015, 0.01, 0.07))


## 신호가 켜져도 안전한 원이 묻히지 않게 바닥은 번쩍이지 않는다(위험한 바닥은 스스로 빠르게 깜박인다)
func cue(on: bool) -> void:
	super(on)
	if _doom != null:
		marks[0].material_overlay = null


func stop() -> void:
	super()
	_exit_domes()


func begin() -> void:
	if Arena.floor != null:
		marks[0].mesh = Arena.floor.mesh()
	else:
		(marks[0].mesh as PlaneMesh).size = Arena.half * 2.0
	_spots.clear()
	var size: float = spec["radius"]
	var game := foe.game
	var from := game.hero.position
	var turn := game.fight_rng.randf() * TAU
	for i in int(spec.get("count", 2)):
		var best := Vector3.INF
		for n in 14:
			var way := turn + TAU * (float(i) / int(spec.get("count", 2)) + n * 0.37)
			var far := size + 1.6 + (0.0 if i == 0 else 3.5) + 0.12 * n
			var at := Arena.clamp_walls(Vector3(from.x + sin(way) * far, 0, from.z + cos(way) * far), size * 0.7)
			at.y = 0.0
			if Shapes.flat_distance(at, from) < size + 0.7 or Arena.touching(at, size * 0.6) >= 0 or Arena.floor != null and not Arena.floor.contains(at, size * 0.4) \
					or _spots.any(func(p: Vector3) -> bool: return p.distance_to(at) < size * 2.0):
				continue
			best = at
			break
		if best != Vector3.INF:
			_spots.append(best)
	if _spots.is_empty():
		_spots.append(Arena.clamp_point(Vector3.ZERO, size))
	_exit_domes()
	if Look.can_draw():
		for at in _spots:
			_domes.append(Haven.make(game, at, size))
		Haven.dig(_doom, _spots, size)
		_omens = Omens.make(game, _spots, size)
		_call_out()


func place_marks(progress: float) -> void:
	var back := -Vector3(foe.position.x, 0, foe.position.z)
	marks[0].position = back + Vector3(0, 0.045, 0)
	if _doom != null:
		_doom.set_shader_parameter("progress", progress)
	if is_instance_valid(_omens):
		_omens.heat = progress * progress
	for i in int(spec.get("count", 2)):
		for k in 2:
			var mark := marks[1 + i * 2 + k]
			mark.visible = i < _spots.size()
			if mark.visible:
				mark.position = back + _spots[i] + Vector3(0, 0.06 + 0.01 * k, 0)
		marks[2 + i * 2].scale = Vector3(progress, 1, progress)


func inside(p: Vector3) -> bool:
	return _spots.any(func(at: Vector3) -> bool: return Shapes.flat_distance(at, p) <= float(spec["radius"]))


func fire() -> void:
	if is_instance_valid(_omens):
		_omens.burst(_spots, spec["radius"], color(1.0))
		_omens = null
	stop()
	foe.game.each(func() -> void:
		if not inside(foe.game.hero.position):
			hurt(foe.position))
	foe.game.feedback.shake(0.35, 0.3)
	foe.game.sfx.play("shock")


func flare() -> void:
	for at in _spots:
		foe.game.feedback.area(at, spec["radius"], Haven.tone(foe.game))


func lands_in() -> float:
	return INF if inside(foe.game.hero.position) else _left()


func refuge(p: Vector3) -> Vector3:
	if foe.attack != Enemy.Attack.WINDUP or inside(p):
		return Vector3.INF
	var best := _spots[0]
	for at in _spots:
		if p.distance_to(at) < p.distance_to(best):
			best = at
	return best
