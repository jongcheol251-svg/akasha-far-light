extends FoeAttack
## 해일: 한쪽 벽 끝에서 차올라 방 전체를 곧게 가로지르는 물의 벽. 막을 수 없고, 기둥 뒤에 숨거나 대쉬로 통과한다.
## count(잇달아), speed. 예고하는 동안 벽을 따라 물이 솟고, 바닥이 밀려올 쪽으로 차오른다

const GAP := 1.9

var _fired: int = 0
var _dir: Vector3 = Vector3.FORWARD
var _rising: RollingWall = null


func build() -> void:
	add_filling(1.0, 0.34)
	add_filling(1.0, 1.0)


## 적이 선 쪽의 벽에서 맞은편으로. 언제나 벽과 나란하다
func begin() -> void:
	_dir = wall_dir(foe.position)
	_rising = _make()
	HazardCry.shout(foe.game, "해일이 밀려옵니다!", Color(0.45, 0.8, 1.0), "물마루가 닿는 순간 SPACE로 통과하거나 기둥 뒤로 숨으세요")
	for i in 2:
		resize(marks[i], cross_half(_dir) * 2.0)
		resize(marks[2 + i], cross_half(_dir) * 2.0)


func place_marks(progress: float) -> void:
	var deep := along_half(_dir)
	var from := -_dir * deep
	place_band(0, from, _dir, deep * 2.0, progress)
	# 벽을 따라 차오르는 물
	place_band(1, from, _dir, 1.8, progress)
	if _rising != null:
		_rising.swell(0.15 + 0.85 * progress)


func cue_lead() -> float:
	return 0.0


func active() -> float:
	return maxf(super.active(), GAP * foe.pace * (int(spec.get("count", 1)) - 1) + 0.1)


func fire() -> void:
	var first := _rising
	_rising = null
	stop()
	_fired = 0
	_send(first if first != null else _make())


func stop() -> void:
	super()
	if _rising != null:
		_rising.queue_free()
		_rising = null


func during(_delta: float) -> void:
	if _fired < int(spec.get("count", 1)) and foe.attack_time >= GAP * foe.pace * _fired - Balance.EPS:
		_send(_make())


func _make() -> RollingWall:
	var wall := RollingWall.new()
	wall.damage = float(spec["damage"]) * foe.power
	wall.speed = spec.get("speed", 6.5)
	wall.width = 1.0
	wall.dir = _dir
	foe.game.add_child(wall)
	wall.setup(foe.game, Vector3.ZERO)
	return wall


func _send(wall: RollingWall) -> void:
	_fired += 1
	wall.swell(1.0)
	foe.game.rings.append(wall)
	foe.game.sfx.play("ring")
