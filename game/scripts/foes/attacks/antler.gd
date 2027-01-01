extends FoeAttack
## 뿔이 자라는 길: 보스의 발밑에서 모험가 쪽으로 땅속의 뿔이 뻗고, 마디마다 꺾이고 갈라지며 프랙탈처럼 퍼진다.
## 다음 마디는 앞 마디가 솟는 순간에야 보인다. 어디로 꺾일지 미리 알 수 없고, 가지 하나는 언제나 모험가 쪽으로 꺾인다.
## rounds(되풀이), trunks(한 번에 뻗는 줄기), long(마디의 길이들), fork와 loose(꺾이는 각도와 그 들쭉날쭉함), turn(모험가 쪽으로 꺾이는 최대 각도),
## most(한 줄기에서 한꺼번에 자라는 가지의 수), width(반폭), lead(보이고 나서 첫 마디가 솟기까지), step(다음 마디까지)

const REST := 0.55
const BONE := Color(0.72, 0.92, 0.78)

## 지금 땅속에서 자라는 마디들: {from, to, dir, trunk}
var _limbs: Array[Dictionary] = []
var _round: int = -1
var _level: int = 0
## 모험가 id → 이번에 골라 둔 피할 자리(자동 플레이가 읽는다)
var _spots: Dictionary = {}


func _levels() -> int:
	return (spec["long"] as Array).size()


func build() -> void:
	for i in int(spec.get("trunks", 1)) * int(spec["most"]):
		add_filling(float(spec["width"]) * 2.0)


func begin() -> void:
	_round = -1
	_limbs.clear()
	_open(0)
	HazardCry.shout(foe.game, "뿔이 자라는 길", BONE, "솟을 때마다 가지가 새로 꺾입니다. 보이는 가지에서 비켜서세요")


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


## n번째 줄기가 쫓는 사람의 자리
func _prey(n: int) -> Vector3:
	var at: Array[Vector3] = []
	foe.game.each(func() -> void: at.append(foe.game.hero.position))
	return at[n % at.size()] if not at.is_empty() else foe.game.hero.position


func _open(n: int) -> void:
	_round = n
	_level = 0
	_limbs.clear()
	_spots.clear()
	var root := Vector3(foe.position.x, 0, foe.position.z)
	var dir := Shapes.flat_dir(root, _prey(n), Vector3.BACK)
	var many := int(spec.get("trunks", 1))
	for i in many:
		_sprout(root, dir.rotated(Vector3.UP, TAU * i / many), i)
	foe.game.sfx.play("ring")


func _sprout(from: Vector3, dir: Vector3, trunk: int) -> void:
	_limbs.append({"from": from, "to": from + dir * float(spec["long"][_level]), "dir": dir, "trunk": trunk})


## 방금 솟은 마디의 끝마다 꺾이고 갈라진다. 모험가에게 가장 가까운 끝은 모험가 쪽으로 꺾인다
func _branch() -> void:
	var was := _limbs.duplicate()
	_limbs.clear()
	_spots.clear()
	var rng := foe.game.fight_rng
	for trunk in int(spec.get("trunks", 1)):
		var tips := was.filter(func(limb: Dictionary) -> bool: return limb["trunk"] == trunk and Shapes.flat_distance(Arena.clamp_point(limb["to"], 0.0), limb["to"]) < 0.3)
		if tips.is_empty():
			continue
		var goal := _prey(_round + trunk)
		tips.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return Shapes.flat_distance(a["to"], goal) < Shapes.flat_distance(b["to"], goal))
		# 갈라질 수 있는 만큼만 갈라지고, 나머지는 꺾이기만 한다
		var spare := int(spec["most"]) - tips.size()
		for i in mini(tips.size(), int(spec["most"])):
			var dir: Vector3 = tips[i]["dir"]
			var side := 1.0 if rng.randf() < 0.5 else -1.0
			var bend := deg_to_rad(float(spec["fork"]) + rng.randf_range(-1.0, 1.0) * float(spec["loose"])) * side
			if i == 0:
				var most := deg_to_rad(float(spec["turn"]))
				bend = clampf(dir.signed_angle_to(Shapes.flat_dir(tips[i]["to"], goal, dir), Vector3.UP), -most, most)
				side = 1.0 if bend >= 0.0 else -1.0
			_sprout(tips[i]["to"], dir.rotated(Vector3.UP, bend), trunk)
			if spare > 0:
				spare -= 1
				_sprout(tips[i]["to"], dir.rotated(Vector3.UP, minf(bend * side, 0.35) * side - deg_to_rad(float(spec["fork"]) * 1.5 + rng.randf() * float(spec["loose"])) * side), trunk)


## 지금 보이는 마디가 솟기까지
func _due() -> float:
	return _span() * _round + windup() + _step() * _level - _clock()


func place_marks(_progress: float) -> void:
	var full := windup() if _level == 0 else _step()
	for i in int(marks.size() * 0.5):
		var on := i < _limbs.size()
		for k in 2:
			marks[i * 2 + k].visible = on
		if not on:
			continue
		place_band(i, _limbs[i]["from"], _limbs[i]["dir"], Shapes.flat_distance(_limbs[i]["from"], _limbs[i]["to"]), 1.0 - clampf(_due() / full, 0.0, 1.0))
		for k in 2:
			marks[i * 2 + k].material_overlay = glow() if _due() <= 0.16 * foe.pace else null


func fire() -> void:
	_rise()


func during(_delta: float) -> void:
	if _level >= _levels():
		if _round + 1 < int(spec["rounds"]) and _clock() >= _span() * (_round + 1) - Balance.EPS:
			_open(_round + 1)
		else:
			return
	place_marks(0.0)
	if _due() <= Balance.EPS:
		_rise()


func _rise() -> void:
	var game := foe.game
	game.each(func() -> void:
		if _limbs.any(func(limb: Dictionary) -> bool: return _off(limb, game.hero.position) <= float(spec["width"]) + game.hero.radius * 0.6):
			hurt(foe.position))
	game.feedback.shake(0.2, 0.16)
	game.sfx.play("shock")
	if Voxel.ready():
		for limb: Dictionary in _limbs:
			StrikeLine.strike(game, limb["from"], limb["to"], spec["width"], "earth", BONE, 1.25)
			# 꺾인 모양이 보이도록 한동안 서 있는다
			Tine.raise(game, limb["from"], limb["to"], 1.1)
	_level += 1
	if _level < _levels():
		_branch()
		place_marks(0.0)
	else:
		_limbs.clear()
		stop()


static func _off(limb: Dictionary, p: Vector3) -> float:
	var flat := Vector3(p.x, 0, p.z)
	return Geometry3D.get_closest_point_to_segment(flat, limb["from"], limb["to"]).distance_to(flat)


func _danger(at: Vector3) -> bool:
	return _limbs.any(func(limb: Dictionary) -> bool: return _off(limb, at) <= float(spec["width"]) + 0.2)


func beat_no() -> int:
	return _round * 20 + _level


func lands_in() -> float:
	var p := foe.game.hero.position
	return maxf(_due(), 0.0) if _limbs.any(func(limb: Dictionary) -> bool: return _off(limb, p) <= float(spec["width"]) + foe.game.hero.radius) else INF


func refuge(p: Vector3) -> Vector3:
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
	static func raise(game: Game, from: Vector3, to: Vector3, stay: float = 0.35) -> void:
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
		move.tween_interval(stay)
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
