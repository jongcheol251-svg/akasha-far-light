class_name HeroShot
extends Node3D
## 모험가가 쏜 탄, 화살, 던진 것. 모험가의 shots에 들어 있고 Hero.tick_things에서 움직인다.
## spec: speed, range, size(반지름), damage, kind(Balance.FEEDBACK의 키), tags, pierce(더 뚫는 수), color, look(shot, arrow, blade, orb),
##       homing(초당 도는 각도), hit(맞았을 때 Callable(적)), end(끝났을 때 Callable(자리)), arc(포물선 높이)

var game: Game
var spec: Dictionary
var direction: Vector3
var travelled: float = 0.0
var hitstop: float = 0.0
var done: bool = false
var hit_list: Array = []
var _left: int = 0


func setup(owner_game: Game, from: Vector3, dir: Vector3, shot_spec: Dictionary) -> void:
	game = owner_game
	spec = shot_spec
	direction = dir
	position = Vector3(from.x, Balance.AIM_HEIGHT, from.z)
	rotation.y = Shapes.yaw(dir)
	_left = int(spec.get("pierce", 0))
	var tone: Color = spec.get("color", Color(1.0, 0.9, 0.5))
	var size: float = spec.get("size", 0.2)
	if Look.can_draw():
		_dress(tone, size)
		return
	match spec.get("look", "shot"):
		"arrow":
			add_child(Shapes.instance(_box(Vector3(0.07, 0.07, 0.8)), Shapes.material(Color(0.95, 0.92, 0.85), true)))
			add_child(Shapes.instance(_box(Vector3(0.2, 0.12, 0.26)), Shapes.material(tone, true), Vector3(0, 0, 0.42)))
			add_child(Shapes.instance(_box(Vector3(0.05, 0.03, 0.9)), Shapes.material(Color(tone, 0.45), true), Vector3(0, 0, -0.75)))
		"blade":
			add_child(Shapes.instance(_box(Vector3(0.16, 0.05, 1.1)), Shapes.material(tone, true)))
			add_child(Shapes.instance(_box(Vector3(0.36, 0.08, 0.1)), Shapes.material(tone.darkened(0.4), true), Vector3(0, 0, -0.35)))
		"orb":
			var ball := Shapes.sphere(size, tone)
			ball.material_override = Shapes.material(tone, true)
			add_child(ball)
		_:
			add_child(Shapes.instance(_box(Vector3(0.12, 0.1, 0.5)), Shapes.material(tone, true)))
	for child in get_children():
		(child as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _dress(tone: Color, size: float) -> void:
	var look: String = spec.get("look", "shot")
	var plain := Color(tone, 1.0)
	add_child(Voxel.solid(look, [snappedf(size, 0.05), plain] if look == "orb" else [plain]))
	Voxel.trail(self, tone, 0.16 if look == "orb" else 0.09, 14 if look == "orb" else 9, 0.22)


static func _box(size: Vector3) -> BoxMesh:
	var mesh := BoxMesh.new()
	mesh.size = size
	return mesh


func tick(delta: float) -> void:
	if hitstop > Balance.EPS:
		hitstop -= delta
		return
	if spec.has("homing"):
		_steer(delta)
	var reach: float = spec.get("range", 12.0)
	var step := minf(float(spec.get("speed", 24.0)) * delta, reach - travelled)
	var from := position
	position += direction * step
	travelled += step
	if spec.has("arc"):
		position.y = Balance.AIM_HEIGHT + sin(PI * clampf(travelled / reach, 0.0, 1.0)) * float(spec["arc"])
	_damage(from)
	if not done and (travelled >= reach - Balance.EPS or (Arena.outside(position) and not spec.has("arc"))):
		_finish()


func _steer(delta: float) -> void:
	var best: Enemy = null
	for enemy in game.enemies:
		if enemy.targetable and not enemy.dead and not hit_list.has(enemy) and (best == null or Shapes.flat_distance(position, enemy.position) < Shapes.flat_distance(position, best.position)):
			best = enemy
	if best == null:
		return
	var turn := direction.signed_angle_to(Shapes.flat_dir(position, best.position, direction), Vector3.UP)
	var most := deg_to_rad(spec["homing"]) * delta
	direction = direction.rotated(Vector3.UP, clampf(turn, -most, most))
	rotation.y = Shapes.yaw(direction)


func _damage(from: Vector3) -> void:
	var size: float = spec.get("size", 0.2)
	# 가까운 적부터 맞는다
	var near: Array = []
	for enemy: Enemy in game.enemies:
		if not enemy.targetable or enemy.dead or hit_list.has(enemy):
			continue
		var point := Vector3(enemy.position.x, 0, enemy.position.z)
		var closest := Geometry3D.get_closest_point_to_segment(point, Vector3(from.x, 0, from.z), Vector3(position.x, 0, position.z))
		if closest.distance_to(point) <= size + enemy.radius:
			near.append([Shapes.flat_distance(from, enemy.position), enemy])
	near.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for pair: Array in near:
		var enemy: Enemy = pair[1]
		hit_list.append(enemy)
		var tags: Array[String] = []
		tags.assign(spec.get("tags", ["attack"]))
		if float(spec.get("damage", 0.0)) > 0.0:
			game.combat.apply(enemy, spec["damage"], spec.get("kind", "shot"), position - direction, self, tags)
		if spec.has("hit"):
			(spec["hit"] as Callable).call(enemy)
		if _left <= 0:
			_finish()
			return
		_left -= 1


func _finish() -> void:
	done = true
	if spec.has("end"):
		(spec["end"] as Callable).call(Vector3(position.x, 0, position.z))
