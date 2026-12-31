extends FoeAttack
## 방을 가로지르는 나란한 줄. 줄 사이로 비켜서거나 대쉬로 넘긴다. 다음 번에는 앞에서 비어 있던 곳에 떨어진다.
## width(반폭), step(줄과 줄 사이), count(잇달아 몇 번), beat(다음 번까지), turn(번마다 더 도는 각도)

const LINES := 9
const REACH := 22

## 이번에 이미 떨어진 줄의 수
var fallen: int = 0
var _base: Vector3 = Vector3.ZERO
var _dir: Vector3 = Vector3.FORWARD
var _side: Vector3 = Vector3.RIGHT
var _shift: float = 0.0
## 줄마다 [시작, 끝]. 방 밖의 줄은 비어 있다
var _lines: Array[Array] = []


func build() -> void:
	for i in LINES:
		# 여럿이 바닥을 덮으므로 다른 띠보다 옅다
		add_filling(float(spec["width"]) * 2.0, 0.7)


## 처음 줄 하나는 모험가가 선 곳을 지난다. 예고가 시작되면 옮기지 않는다
func begin() -> void:
	fallen = 0
	_base = Vector3(foe.game.hero.position.x, 0, foe.game.hero.position.z)
	_lay()


func _lay() -> void:
	_dir = foe.attack_dir.rotated(Vector3.UP, deg_to_rad(spec.get("turn", 0.0)) * fallen)
	_side = Vector3(-_dir.z, 0, _dir.x)
	_shift = float(spec["step"]) * 0.5 * (fallen % 2)
	_lines.clear()
	for i in LINES:
		@warning_ignore("integer_division")
		var middle := _base + _side * (float(spec["step"]) * (i - LINES / 2) + _shift)
		var from := INF
		var to := -INF
		for t in range(-REACH, REACH + 1):
			var at := middle + _dir * t
			if Shapes.flat_distance(Arena.clamp_walls(at, 0.0), at) < 0.05:
				from = minf(from, t)
				to = maxf(to, t)
		_lines.append([middle + _dir * from, middle + _dir * to] if to > from else [])


func place_marks(progress: float) -> void:
	for i in LINES:
		var line := _lines[i]
		for k in 2:
			var mark := marks[i * 2 + k]
			mark.visible = not line.is_empty()
			if line.is_empty():
				continue
			var long: float = (line[1] - line[0]).length() * (1.0 if k == 0 else clampf(progress, 0.01, 1.0))
			place_strip(mark, _dir, long)
			mark.position += line[0] - Vector3(foe.position.x, 0, foe.position.z) + Vector3(0, 0.02 * k, 0)


func active() -> float:
	return super.active() + _beat() * (int(spec.get("count", 1)) - 1)


func _beat() -> float:
	return float(spec.get("beat", 1.0)) * foe.pace


func fire() -> void:
	_burst()


func during(_delta: float) -> void:
	if fallen >= int(spec.get("count", 1)):
		return
	var left := _beat() * fallen - foe.attack_time
	show_mark(1.0 - clampf(left / _beat(), 0.0, 1.0))
	if purple():
		cue(left <= cue_lead() * foe.pace)
	if left <= Balance.EPS:
		_burst()


func _burst() -> void:
	stop()
	foe.game.each(_strike)
	if Voxel.ready():
		for line in _lines:
			if not line.is_empty():
				StrikeLine.strike(foe.game, line[0], line[1], spec["width"], StrikeLine.style_of(foe, spec))
		foe.game.feedback.shake(0.24, 0.22)
	foe.game.sfx.play("shock")
	fallen += 1
	if fallen < int(spec.get("count", 1)):
		_lay()


## 가장 가까운 줄에서 옆으로 얼마나 떨어져 있는가
func _aside(p: Vector3) -> float:
	var step: float = spec["step"]
	return fposmod((p - _base).dot(_side) - _shift + step * 0.5, step) - step * 0.5


func _under(p: Vector3, more: float) -> bool:
	return absf(_aside(p)) <= float(spec["width"]) + more


func _strike() -> void:
	if _under(foe.game.hero.position, foe.game.hero.radius):
		hurt(foe.position)


func lands_in() -> float:
	if fallen >= int(spec.get("count", 1)) or not _under(foe.game.hero.position, foe.game.hero.radius):
		return INF
	return _left() if foe.attack == Enemy.Attack.WINDUP else _beat() * fallen - foe.attack_time


func refuge(p: Vector3) -> Vector3:
	if fallen >= int(spec.get("count", 1)) or not _under(p, foe.game.hero.radius + 0.1):
		return Vector3.INF
	var off := _aside(p)
	return p + _side * ((1.0 if off >= 0.0 else -1.0) * float(spec["step"]) * 0.5 - off)
