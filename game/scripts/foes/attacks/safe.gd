extends FoeAttack
## 방 전체를 때린다. 밝은 원 안에 서 있으면 다치지 않는다. count(원의 수), radius(원의 크기)
## 첫 원은 언제나 걸어서 닿을 만큼 가까이 생긴다

const LIGHT := Color(0.45, 1.0, 0.85)

var _spots: Array[Vector3] = []
## 밝은 원을 감싸는 빛의 장막과 오르는 조각, "안전" 글씨. 화면이 있을 때만
var _domes: Array[Node3D] = []


func build() -> void:
	add_mark(Shapes.instance(PlaneMesh.new(), Shapes.material(color(0.26), true)))
	for i in int(spec.get("count", 2)):
		add_mark(Shapes.sector(spec["radius"], 360.0, Color(LIGHT, 0.95), float(spec["radius"]) - 0.16))
		add_mark(Shapes.sector(spec["radius"], 360.0, Color(LIGHT, 0.45)))


func _dome() -> Node3D:
	var out := Node3D.new()
	foe.game.add_child(out)
	var size: float = spec["radius"]
	var veil := CylinderMesh.new()
	veil.top_radius = size
	veil.bottom_radius = size
	veil.height = 1.7
	veil.cap_top = false
	veil.cap_bottom = false
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.albedo_color = Color(LIGHT, 0.2)
	Shapes.keep(mat)
	out.add_child(Shapes.instance(veil, mat, Vector3(0, 0.85, 0)))
	var rise := Plume.cubes(out, 30, 1.1, size * 0.8, LIGHT, 1.2, 2.6, 0.13)
	rise.gravity = Vector3.ZERO
	var word := Label3D.new()
	word.text = "안전"
	word.font = Chart.strong()
	word.font_size = 72
	word.pixel_size = 0.011
	word.outline_size = 18
	word.modulate = LIGHT.lightened(0.4)
	word.outline_modulate = Color(0.02, 0.12, 0.12)
	word.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	word.no_depth_test = true
	word.position.y = 2.5
	out.add_child(word)
	return out


func _exit_domes() -> void:
	for dome in _domes:
		if is_instance_valid(dome):
			dome.queue_free()
	_domes.clear()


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
			var dome := _dome()
			dome.position = at
			_domes.append(dome)


func place_marks(progress: float) -> void:
	var back := -Vector3(foe.position.x, 0, foe.position.z)
	marks[0].position = back + Vector3(0, 0.045, 0)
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
	stop()
	foe.game.each(func() -> void:
		if not inside(foe.game.hero.position):
			hurt(foe.position))
	foe.game.feedback.shake(0.35, 0.3)
	foe.game.sfx.play("shock")


func flare() -> void:
	for i in 10:
		var at := foe.position + Vector3(sin(i * TAU / 10.0), 0, cos(i * TAU / 10.0)) * (2.5 + 2.5 * (i % 3))
		at = Arena.clamp_walls(at, 0.5)
		if not inside(at):
			foe.game.feedback.puff(at, 1.8, color(1.0))
	for at in _spots:
		foe.game.feedback.area(at, spec["radius"], LIGHT)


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
