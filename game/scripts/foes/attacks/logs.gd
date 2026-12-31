extends FoeAttack
## 통나무 굴리기: 한쪽 벽에서 방의 너비만 한 통나무가 굴러온다. 빈틈으로 비켜서거나 대쉬로 넘는다. 막을 수 없다.
## look(굴러오는 것: log 통나무, stag 사슴 떼, crab 새끼 게 떼), mix(통나무마다 다른 벽에서 온다), count(잇달아), beat(다음 것까지), speed, gap(빈틈의 너비). 빈틈의 자리는 굴러오기 전에 바닥으로 보여 준다

var _fired: int = 0
var _dir: Vector3 = Vector3.RIGHT
var _side: Vector3 = Vector3.BACK
var _hole: float = 0.0
var _way: float = 1.0


func build() -> void:
	for i in 2:
		add_filling(1.0, 0.5)


func begin() -> void:
	_fired = 0
	_dir = wall_dir(foe.position)
	if spec.get("mix", false):
		_turn()
	_side = Vector3(-_dir.z, 0, _dir.x)
	_way = 1.0 if foe.game.fight_rng.randf() < 0.5 else -1.0
	_choose(foe.game.hero.position.dot(_side))


## 앞의 것과 다른 벽을 고른다. 직각으로 꺾이면 앞의 빈틈을 따라 걸어서 다음 빈틈에 닿는다
func _turn() -> void:
	var from := _dir
	while _dir == from:
		_dir = [Vector3.RIGHT, Vector3.LEFT, Vector3.BACK, Vector3.FORWARD][foe.game.fight_rng.randi_range(0, 3)]
	_side = Vector3(-_dir.z, 0, _dir.x)


## 다음 빈틈은 지금 자리에서 걸어서 닿을 만큼 옆이다. 벽에 막히면 반대로 간다
func _choose(near: float) -> void:
	var edge := cross_half(_dir) - float(spec["gap"]) * 0.5 - 0.8
	var next := near + _way * foe.game.fight_rng.randf_range(2.6, 4.4)
	if absf(next) > edge:
		_way = -_way
		next = near + _way * foe.game.fight_rng.randf_range(2.6, 4.4)
	_hole = clampf(next, -edge, edge)
	var wide := cross_half(_dir)
	for i in 2:
		var long := (_hole - float(spec["gap"]) * 0.5) + wide if i == 0 else wide - (_hole + float(spec["gap"]) * 0.5)
		for k in 2:
			resize(marks[i * 2 + k], maxf(long, 0.1))


func place_marks(progress: float) -> void:
	var deep := along_half(_dir)
	var wide := cross_half(_dir)
	var half: float = float(spec["gap"]) * 0.5
	place_band(0, -_dir * deep + _side * (_hole - half - wide) * 0.5, _dir, deep * 2.0, progress)
	place_band(1, -_dir * deep + _side * (_hole + half + wide) * 0.5, _dir, deep * 2.0, progress)


func cue_lead() -> float:
	return 0.0


func _beat() -> float:
	return float(spec.get("beat", 1.6)) * foe.pace


func active() -> float:
	return _beat() * (int(spec.get("count", 1)) - 1) + 0.1


func fire() -> void:
	_send()


func during(_delta: float) -> void:
	if _fired >= int(spec.get("count", 1)):
		return
	var left := _beat() * _fired - foe.attack_time
	show_mark(1.0 - clampf(left / _beat(), 0.0, 1.0))
	if left <= Balance.EPS:
		_send()


func _send() -> void:
	stop()
	_fired += 1
	var wall := RollingWall.new()
	wall.kind = spec.get("look", "log")
	wall.damage = float(spec["damage"]) * foe.power
	wall.speed = spec.get("speed", 7.0)
	wall.width = 1.0
	wall.dir = _dir
	wall.gaps = [Vector2(_hole, float(spec["gap"]) * 0.5)]
	wall.attacker = foe
	foe.game.add_child(wall)
	wall.setup(foe.game, Vector3.ZERO)
	foe.game.rings.append(wall)
	foe.game.sfx.play("shock")
	foe.game.feedback.shake(0.18, 0.2)
	if _fired < int(spec.get("count", 1)):
		if spec.get("mix", false):
			var before := _dir
			_turn()
			# 마주 오는 것의 옆은 뒤집힌다
			_choose(-_hole if _dir == -before else foe.game.hero.position.dot(_side))
		else:
			_choose(_hole)


func refuge(p: Vector3) -> Vector3:
	# 굴러오는 것이 아직 지나가지 않았으면 그것부터 피한다
	if _fired >= int(spec.get("count", 1)) or foe.game.rings.any(func(r: ShockRing) -> bool: return not r.passed and r.ahead(p, 0.0) > -1.8) or absf(p.dot(_side) - _hole) < float(spec["gap"]) * 0.5 - 0.5:
		return Vector3.INF
	return p + _side * (_hole - p.dot(_side))
