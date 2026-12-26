extends FoeAttack
## 같은 편과 자신을 잇는 빛줄기. 한쪽을 쓰러뜨리면 끊어진다. kind(이을 적. 없으면 같은 종류), reach(이을 수 있는 거리), most(잇는 수),
## width(반폭), again(다시 맞는 간격), drift(모험가 쪽으로 밀고 오는 빠르기),
## tone(빛줄기의 색), style(bolt 번개, cord 사슬. 없으면 곧은 광선)

const MOST := 3

var _wait: Dictionary = {}
var _nodes: Array[Enemy] = []
var _rays: Array[Voxel] = []
var _crackle: float = 0.0


func build() -> void:
	for i in MOST:
		add_filling(float(spec["width"]) * 2.0)


func _partners() -> Array[Enemy]:
	var want: String = spec.get("kind", foe.kind)
	var out: Array[Enemy] = foe.game.enemies.filter(func(e: Enemy) -> bool:
		return e != foe and e.kind == want and not e.dead and e.targetable and Shapes.flat_distance(e.position, foe.position) <= float(spec.get("reach", 9.0)))
	out.sort_custom(func(a: Enemy, b: Enemy) -> bool: return a.position.distance_squared_to(foe.position) < b.position.distance_squared_to(foe.position))
	return out.slice(0, mini(spec.get("most", 1), MOST))


## 빛줄기는 한 번에 한 묶음만 켜진다
func usable() -> bool:
	return super.usable() and not _partners().is_empty() and not foe.game.enemies.any(func(e: Enemy) -> bool:
		return e != foe and e is Foe and e.is_attacking() and (e as Foe).current != null and (e as Foe).current.spec["type"] == "link")


func begin() -> void:
	_wait.clear()
	_nodes = [foe]
	_nodes.append_array(_partners())


## 지금 이어진 선들의 양 끝
func _lines() -> Array[Array]:
	_nodes = _nodes.filter(func(e: Variant) -> bool: return is_instance_valid(e) and not e.dead)
	var out: Array[Array] = []
	for i in range(1, _nodes.size()):
		out.append([_flat(_nodes[i - 1].position), _flat(_nodes[i].position)])
	return out


static func _flat(p: Vector3) -> Vector3:
	return Vector3(p.x, 0, p.z)


func place_marks(progress: float) -> void:
	var lines := _lines()
	for i in MOST:
		for k in 2:
			var mark := marks[i * 2 + k]
			mark.visible = i < lines.size()
			if mark.visible:
				var way: Vector3 = lines[i][1] - lines[i][0]
				place_strip(mark, way.normalized(), way.length() * (1.0 if k == 0 else clampf(progress, 0.01, 1.0)))
				mark.position += lines[i][0] - _flat(foe.position) + Vector3(0, 0.02 * k, 0)


func fire() -> void:
	show_mark(1.0)
	foe.game.sfx.play("ring")


func flare() -> void:
	_crackle = 0.0
	while _rays.size() < MOST and not spec.has("style"):
		var ray := Voxel.steady("beam", [spec["width"], 24.0], spec.get("tone", color(1.0)))
		foe.add_child(ray)
		_rays.append(ray)
	_aim_rays()


func _aim_rays() -> void:
	var lines := _lines()
	for i in _rays.size():
		_rays[i].visible = i < lines.size()
		if _rays[i].visible:
			var way: Vector3 = lines[i][1] - lines[i][0]
			_rays[i].position = lines[i][0] - _flat(foe.position)
			_rays[i].rotation.y = Shapes.yaw(way.normalized())
			_rays[i].set_instance_shader_parameter("clip", minf(way.length(), 24.0))


func stop() -> void:
	super.stop()
	for ray in _rays:
		ray.visible = false


func during(delta: float) -> void:
	var lines := _lines()
	if lines.is_empty():
		# 상대가 쓰러지면 곧바로 멎는다
		stop()
		foe.attack_time = active()
		return
	var drift: float = spec.get("drift", 0.0)
	if drift > 0.0:
		var hero := _flat(foe.game.hero.position)
		var near := Geometry3D.get_closest_point_to_segment(hero, lines[0][0], lines[0][1])
		foe.position = foe.game.terrain.keep(foe.position, Shapes.clamp_room(foe.position + Shapes.flat_dir(near, hero, Vector3.ZERO) * drift * delta, foe.radius))
	show_mark(1.0)
	_aim_rays()
	_crackle -= delta
	if _crackle <= 0.0 and spec.has("style") and Voxel.ready():
		_crackle = 0.12
		for line in lines:
			foe.game.feedback.line(line[0], line[1], spec["tone"], spec["style"])
	foe.game.each(_burn.bind(delta))


## 가장 가까운 선 위의 자리. 닿지 않으면 INF
func _near(p: Vector3, more: float) -> Vector3:
	for line in _lines():
		var at := Geometry3D.get_closest_point_to_segment(_flat(p), line[0], line[1])
		if Shapes.flat_distance(at, p) <= float(spec["width"]) + more:
			return at
	return Vector3.INF


func _burn(delta: float) -> void:
	var who := foe.game.hero
	_wait[who] = float(_wait.get(who, 0.0)) - delta
	if _wait[who] <= 0.0 and _near(who.position, who.radius) != Vector3.INF:
		if hurt(foe.position, "projectile") != "ignored":
			_wait[who] = spec.get("again", 0.8)


func lands_in() -> float:
	return _left() if foe.attack == Enemy.Attack.WINDUP and _near(foe.game.hero.position, foe.game.hero.radius) != Vector3.INF else INF


func refuge(p: Vector3) -> Vector3:
	var at := _near(p, foe.game.hero.radius + 0.35)
	return Vector3.INF if at == Vector3.INF else p + Shapes.flat_dir(at, p, foe.attack_dir.rotated(Vector3.UP, PI * 0.5)) * 2.0
