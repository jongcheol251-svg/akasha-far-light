extends FoeAttack
## 뿔이 자라는 길: 보스의 발밑에서 모험가 쪽으로 땅속의 뿔이 줄기를 뻗고, 갈래마다 둘로 갈라지며 자란다. 자란 차례대로 솟아오르므로 가지와 가지 사이에 선다.
## rounds(되풀이), trunks(한 번에 뻗는 줄기), long(줄기와 가지의 길이들), fork(갈라지는 각도), width(반폭), lead(보이고 나서 첫 줄기가 솟기까지), step(다음 마디까지)

const REST := 0.55
const BONE := Color(0.72, 0.92, 0.78)

## {from, to, dir, level}
var _limbs: Array[Dictionary] = []
var _round: int = -1
var _level: int = 0
## 모험가 id → 이번에 골라 둔 피할 자리(자동 플레이가 읽는다)
var _spots: Dictionary = {}


func _levels() -> int:
	return (spec["long"] as Array).size()


func build() -> void:
	for i in int(spec.get("trunks", 1)) * (int(pow(2, _levels())) - 1):
		add_filling(float(spec["width"]) * 2.0)


func begin() -> void:
	_round = -1
	_limbs.clear()
	_open(0)
	HazardCry.shout(foe.game, "뿔이 자라는 길", BONE, "갈라지는 가지와 가지 사이에 서세요")


func windup() -> float:
	return float(spec["lead"]) * foe.rush()


func _step() -> float:
	return float(spec["step"]) * foe.pace


## 한 번 뻗어서 다 솟고, 다음 것이 보이기까지
func _span() -> float:
	return windup() + _step() * (_levels() - 1) + REST * foe.pace


func active() -> float:
	return _span() * int(spec["rounds"]) - windup()


func _clock() -> float:
	return foe.attack_time if foe.attack == Enemy.Attack.WINDUP else windup() + foe.attack_time


func cue(_on: bool) -> void:
	pass


func _open(n: int) -> void:
	_round = n
	_level = 0
	_limbs.clear()
	_spots.clear()
	var game := foe.game
	var root := Vector3(foe.position.x, 0, foe.position.z)
	var goal := game.hero.position
	if game.seats.size() > 1:
		var at: Array = []
		game.each(func() -> void: at.append(game.hero.position))
		goal = at[n % at.size()]
	var dir := Shapes.flat_dir(root, goal, Vector3.BACK)
	# 모험가는 늘 어느 가지의 길 위에 선다
	dir = dir.rotated(Vector3.UP, -_lean(Shapes.flat_distance(root, goal)))
	for i in int(spec.get("trunks", 1)):
		_grow(root, dir.rotated(Vector3.UP, TAU * i / int(spec.get("trunks", 1))), 0)
	game.sfx.play("ring")


## 갈래마다 한쪽을 골라 따라갔을 때, 뿌리에서 far만큼 떨어진 곳이 줄기에서 벗어난 각도
func _lean(far: float) -> float:
	var at := Vector3.ZERO
	var dir := Vector3.BACK
	for level in _levels():
		for i in 20:
			at += dir * float(spec["long"][level]) / 20.0
			if at.length() >= far:
				return Shapes.yaw(at.normalized())
		dir = dir.rotated(Vector3.UP, deg_to_rad(float(spec["fork"])) * (1.0 if foe.game.fight_rng.randf() < 0.5 else -1.0))
	return Shapes.yaw(at.normalized())


func _grow(from: Vector3, dir: Vector3, level: int) -> void:
	var to := from + dir * float(spec["long"][level])
	_limbs.append({"from": from, "to": to, "dir": dir, "level": level})
	if level + 1 < _levels():
		for side: float in [-1.0, 1.0]:
			_grow(to, dir.rotated(Vector3.UP, deg_to_rad(float(spec["fork"])) * side), level + 1)


## 이 마디가 솟기까지
func _due(level: int) -> float:
	return _span() * _round + windup() + _step() * level - _clock()


func place_marks(_progress: float) -> void:
	for i in int(marks.size() * 0.5):
		var on := i < _limbs.size() and int(_limbs[i]["level"]) >= _level
		for k in 2:
			marks[i * 2 + k].visible = on
		if not on:
			continue
		var limb := _limbs[i]
		var long: float = spec["long"][limb["level"]]
		var full := windup() + _step() * int(limb["level"])
		place_band(i, limb["from"], limb["dir"], long, 1.0 - clampf(_due(limb["level"]) / full, 0.0, 1.0))
		for k in 2:
			marks[i * 2 + k].material_overlay = glow() if _due(limb["level"]) <= PURPLE_CUE * foe.pace else null


func fire() -> void:
	_rise()


func during(_delta: float) -> void:
	if _level >= _levels():
		if _round + 1 < int(spec["rounds"]) and _clock() >= _span() * (_round + 1) - Balance.EPS:
			_open(_round + 1)
		else:
			return
	place_marks(0.0)
	if _level < _levels() and _due(_level) <= Balance.EPS:
		_rise()


func _rise() -> void:
	var game := foe.game
	var now := _limbs.filter(func(limb: Dictionary) -> bool: return limb["level"] == _level)
	game.each(func() -> void:
		if now.any(func(limb: Dictionary) -> bool: return _off(limb, game.hero.position) <= float(spec["width"]) + game.hero.radius * 0.6):
			hurt(foe.position))
	_level += 1
	game.feedback.shake(0.22, 0.18)
	game.sfx.play("shock")
	if Voxel.ready():
		for limb: Dictionary in now:
			StrikeLine.strike(game, limb["from"], limb["to"], spec["width"], "earth", BONE, 1.25)
			Tine.raise(game, limb["from"], limb["to"])


static func _off(limb: Dictionary, p: Vector3) -> float:
	var flat := Vector3(p.x, 0, p.z)
	return Geometry3D.get_closest_point_to_segment(flat, limb["from"], limb["to"]).distance_to(flat)


func _danger(at: Vector3) -> bool:
	return _limbs.any(func(limb: Dictionary) -> bool: return int(limb["level"]) >= _level and _off(limb, at) <= float(spec["width"]) + 0.2)


func beat_no() -> int:
	return _round


func lands_in() -> float:
	var out := INF
	for limb in _limbs:
		if int(limb["level"]) >= _level and _off(limb, foe.game.hero.position) <= float(spec["width"]) + foe.game.hero.radius:
			out = minf(out, maxf(_due(limb["level"]), 0.0))
	return out


func refuge(p: Vector3) -> Vector3:
	if _level >= _levels():
		return Vector3.INF
	# 고른 자리를 지킨다. 걸을 때마다 다시 고르면 두 자리 사이에서 머뭇거린다
	var id := foe.game.hero.get_instance_id()
	if _spots.has(id) and not _danger(_spots[id]) and Shapes.flat_distance(_spots[id], p) > 0.15:
		return _spots[id]
	var out := clear_spot(p, _danger)
	if out != Vector3.INF:
		_spots[id] = out
	return out


## 땅에서 솟은 뿔 한 마디. 잠깐 서 있다가 가라앉는다. 보이기만 한다
class Tine extends Node3D:
	static func raise(game: Game, from: Vector3, to: Vector3) -> void:
		var out := Tine.new()
		game.add_child(out)
		var long := Shapes.flat_distance(from, to)
		var dir := Shapes.flat_dir(from, to, Vector3.BACK)
		for i in maxi(int(long / 0.75), 1):
			var made := MapParts.extra("mutulus", "prop_antler_" + "abc"[i % 3])
			var spike := made if made != null else _spike(i)
			out.add_child(spike)
			spike.position = from + dir * (0.4 + 0.75 * i) + dir.rotated(Vector3.UP, PI * 0.5) * (0.3 if i % 2 == 0 else -0.3) + Vector3(0, 0.0 if made != null else 0.6, 0)
			spike.rotation = Vector3(0.28 * (1.0 if i % 2 == 0 else -1.0), Shapes.yaw(dir), 0.2 * (1.0 if i % 2 == 0 else -1.0))
		out.position.y = -1.8
		var move := out.create_tween()
		move.tween_property(out, "position:y", 0.0, 0.1)
		move.tween_interval(0.35)
		move.tween_property(out, "position:y", -2.2, 0.35)
		move.tween_callback(out.queue_free)

	static func _spike(i: int) -> Node3D:
		var out := MeshInstance3D.new()
		var mesh := CylinderMesh.new()
		mesh.top_radius = 0.0
		mesh.bottom_radius = 0.22
		mesh.height = 1.5 + 0.5 * (i % 2)
		mesh.radial_segments = 5
		out.mesh = mesh
		out.material_override = Shapes.material(Color(0.8, 0.9, 0.78).darkened(0.08 * (i % 3)), false)
		return out
