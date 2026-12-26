class_name WaterSnake
extends ShockRing
## 바닥을 기어 쫓아오는 물뱀. 몸이 머리가 지난 길을 따라온다. 급히 꺾지 못하므로 옆으로 돌면 지나친다. 막을 수 있다

const BODY := 13
const SPACE := 0.42
const FAT := 0.5

var dir: Vector3 = Vector3.BACK
var life: float = 4.5
## 1초에 꺾을 수 있는 각도
var bend: float = 95.0
var again: float = 0.9
var target: Hero = null
var _path: PackedVector3Array = []
var _wait: Dictionary = {}
var _age: float = 0.0
var _skin: Posts


func setup(owner_game: Game, center: Vector3) -> void:
	game = owner_game
	position = Vector3(center.x, 0, center.z)
	_path = [position]
	_mesh = Shapes.sector(FAT + 0.25, 360.0, Color(1.0, 0.1, 0.1, 0.5))
	_mesh.position.y = 0.06
	add_child(_mesh)
	_skin = Posts.make(BoxMesh.new(), BODY * 2 + 3, 1.0)
	for i in BODY:
		_skin.paint(i, Color(0.2, 0.62, 0.85) if i % 2 else Color(0.12, 0.45, 0.74))
		_skin.paint(BODY + i, Color(0.75, 0.96, 1.0))
	for i in 3:
		_skin.paint(BODY * 2 + i, Color(1.0, 0.9, 0.3) if i < 2 else Color(0.85, 1.0, 1.0))
	add_child(_skin)
	_draw_body()


func tick(delta: float) -> void:
	_age += delta
	if target == null or not is_instance_valid(target) or target.dead:
		target = game.hero
	var to := Shapes.flat_dir(position, target.position, dir)
	var turn := clampf(dir.signed_angle_to(to, Vector3.UP), -deg_to_rad(bend) * delta, deg_to_rad(bend) * delta)
	dir = dir.rotated(Vector3.UP, turn).normalized()
	var next := position + dir * speed * delta
	var kept := Arena.clamp_point(next, FAT)
	if Shapes.flat_distance(kept, next) > 0.01:
		# 벽이나 기둥에 닿으면 미끄러지며 돌아선다
		dir = Shapes.flat_dir(position, kept, -dir)
	position = Vector3(kept.x, 0, kept.z)
	_path.append(position)
	if _path.size() > 400:
		_path = _path.slice(200)
	_draw_body()
	game.each(_bite.bind(delta))
	done = _age >= life


## 머리에서 along만큼 뒤의 자리
func _back(along: float) -> Vector3:
	var left := along
	for i in range(_path.size() - 1, 0, -1):
		var step := _path[i].distance_to(_path[i - 1])
		if step >= left and step > 0.0:
			return _path[i].lerp(_path[i - 1], left / step)
		left -= step
	return _path[0]


func _draw_body() -> void:
	var fade := clampf(minf(_age / 0.35, (life - _age) / 0.4), 0.05, 1.0)
	for i in BODY:
		var at := _back(i * SPACE)
		var fat := FAT * (1.25 if i == 0 else 1.0 - 0.055 * i) * fade
		var high := 0.42 + 0.16 * sin(_age * 9.0 - i * 0.9) + (0.35 if i == 0 else 0.0)
		var turn := Shapes.yaw(Shapes.flat_dir(_back((i + 1) * SPACE), at, dir))
		_skin.put(i, at + Vector3(0, high * fade, 0), Vector3(fat * 1.5, fat * 1.4, SPACE * 1.25), turn)
		_skin.put(BODY + i, at + Vector3(0, high * fade + fat * 0.75, 0), Vector3(fat * 0.4, fat * 0.35, SPACE * 0.9), turn)
	var side := Vector3(-dir.z, 0, dir.x)
	for i in 2:
		_skin.put(BODY * 2 + i, position + dir * 0.34 + side * (0.24 if i else -0.24) + Vector3(0, 1.05 * fade, 0), Vector3.ONE * 0.15 * fade, Shapes.yaw(dir))
	_skin.put(BODY * 2 + 2, position + dir * 0.55 + Vector3(0, 0.6 * fade, 0), Vector3(0.5, 0.16, 0.3) * fade, Shapes.yaw(dir))


func _near(p: Vector3, radius: float) -> bool:
	for i in BODY:
		if Shapes.flat_distance(_back(i * SPACE), p) <= FAT * 0.8 + radius:
			return true
	return false


func _bite(delta: float) -> void:
	var who := game.hero
	_wait[who] = float(_wait.get(who, 0.0)) - delta
	if _wait[who] > 0.0 or _age < 0.3 or not _near(who.position, who.radius):
		return
	var tags_list: Array[String] = ["melee"]
	if game.combat.apply(who, damage, "hurt", position, attacker, tags_list) != "ignored":
		_wait[who] = again


func ahead(p: Vector3, radius: float) -> float:
	return Shapes.flat_distance(position, p) - FAT - radius


func refuge(p: Vector3) -> Vector3:
	if ahead(p, 0.0) > 2.6 or dir.dot(Shapes.flat_dir(position, p, dir)) < 0.0:
		return Vector3.INF
	var side := Vector3(-dir.z, 0, dir.x)
	return p + side * (2.5 if (p - position).dot(side) >= 0.0 else -2.5)
