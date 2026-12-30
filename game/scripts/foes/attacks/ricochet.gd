extends FoeAttack
## 튕기는 도끼: 던진 도끼가 벽과 기둥에 부딪히며 정해진 길을 난다. 길은 던지기 전에 바닥에 모두 보인다. 막을 수 있다.
## legs(꺾이는 구간의 수), speed, width(반폭), reach(날아가는 거리), breaks(튕긴 기둥을 부순다)

const STEP := 0.2

var _turns: PackedVector3Array = []
var _axe: Posts
var _leg: int = 0


func build() -> void:
	for i in int(spec["legs"]):
		add_filling(float(spec["width"]) * 2.0, 0.85)
	_axe = Posts.make(BoxMesh.new(), 4)
	for i in 4:
		_axe.paint(i, [Color(0.45, 0.28, 0.16), Color(0.86, 0.88, 0.95), Color(0.86, 0.88, 0.95), Color(0.9, 0.3, 0.45)][i])
	foe.add_child(_axe)


func begin() -> void:
	_plan()


func aim() -> void:
	_plan()


## 벽에 닿을 때마다 꺾인 길을 미리 잰다
func _plan() -> void:
	var at := Vector3(foe.position.x, 0, foe.position.z)
	var way := foe.attack_dir
	_turns = [at]
	var left: float = spec["reach"]
	while _turns.size() <= int(spec["legs"]) and left > 0.0:
		var next := at + way * STEP
		var pillar := Arena.touching(next, 0.35)
		if pillar >= 0 and Shapes.flat_distance(at, _turns[-1]) > 0.5:
			way = way.bounce(Shapes.flat_dir(Vector3(Arena.pillars[pillar].x, 0, Arena.pillars[pillar].z), at, -way))
			_turns.append(at)
		elif pillar < 0 and Shapes.flat_distance(Arena.clamp_walls(next, 0.5), next) > 0.01:
			var back := Arena.clamp_walls(next, 0.5) - next
			back.y = 0.0
			way = way.bounce(back.normalized())
			_turns.append(at)
			if way.dot(back) <= 0.0:
				way = back.normalized()
		else:
			at = next
		left -= STEP
	if Shapes.flat_distance(at, _turns[-1]) > 0.5 and _turns.size() <= int(spec["legs"]):
		_turns.append(at)


func _long() -> float:
	var out := 0.0
	for i in range(1, _turns.size()):
		out += _turns[i].distance_to(_turns[i - 1])
	return out


func active() -> float:
	return maxf(_long() / float(spec["speed"]), 0.1)


func place_marks(progress: float) -> void:
	for i in int(spec["legs"]):
		var there := i + 1 < _turns.size()
		for k in 2:
			marks[i * 2 + k].visible = there
		if there:
			# 앞 구간부터 차례로 차오른다
			place_band(i, _turns[i], Shapes.flat_dir(_turns[i], _turns[i + 1], Vector3.BACK), _turns[i].distance_to(_turns[i + 1]), clampf(progress * int(spec["legs"]) - i, 0.0, 1.0))


func stop() -> void:
	super()
	if _axe != null:
		_axe.clear()


func fire() -> void:
	_leg = 0
	foe.game.sfx.play("throw")


## [자리, 구간]
func _where(time: float) -> Array:
	var left := time * float(spec["speed"])
	for i in range(1, _turns.size()):
		var long := _turns[i].distance_to(_turns[i - 1])
		if left <= long:
			return [_turns[i - 1].lerp(_turns[i], left / maxf(long, 0.01)), i]
		left -= long
	return [_turns[-1], _turns.size() - 1]


func during(_delta: float) -> void:
	var now := _where(foe.attack_time)
	if now[1] != _leg:
		_leg = now[1]
		_met.clear()
		if _leg > 1:
			foe.game.sfx.play("block")
			foe.game.feedback.spark(_turns[_leg - 1] + Vector3(0, 0.9, 0), Color(1.0, 0.8, 0.5))
			if spec.get("breaks", false):
				foe.game.terrain.break_pillar(Arena.touching(_turns[_leg - 1], 0.35 + STEP * 1.5))
	show_mark(1.0)
	for i in int(spec["legs"]):
		marks[i * 2 + 1].visible = false
		marks[i * 2].visible = i + 1 >= _leg and i + 1 < _turns.size()
	var at: Vector3 = now[0] + Vector3(0, 0.9, 0)
	var spin := Basis(Vector3.UP, foe.attack_time * 22.0)
	_axe.put_basis(0, spin.scaled_local(Vector3(0.16, 0.16, 1.9)), at)
	_axe.put_basis(1, spin.scaled_local(Vector3(0.95, 0.12, 0.6)), at + spin * Vector3(0.3, 0, 0.75))
	_axe.put_basis(2, spin.scaled_local(Vector3(0.95, 0.12, 0.6)), at + spin * Vector3(-0.3, 0, -0.75))
	_axe.put_basis(3, spin.scaled_local(Vector3(0.24, 0.24, 0.24)), at)
	foe.game.each(func() -> void:
		if not met() and touches(now[0], float(spec["width"]) + 0.1):
			hurt_once(now[0]))


## 날아오는 길에서 가장 먼저 닿는 때
func lands_in() -> float:
	var who := foe.game.hero
	var base := foe.attack_time if foe.attack == Enemy.Attack.ACTIVE else 0.0
	for i in 12:
		if touches(_where(base + i * 0.1)[0], float(spec["width"]) + 0.2):
			return _left() + i * 0.1
	return INF


## 이어질 길에서 옆으로 비켜선다
func refuge(p: Vector3) -> Vector3:
	if foe.attack == Enemy.Attack.WINDUP and _left() > aim_lock():
		return Vector3.INF
	var base := foe.attack_time if foe.attack == Enemy.Attack.ACTIVE else 0.0
	for i in 10:
		var now := _where(base + i * 0.12)
		if Shapes.flat_distance(now[0], p) < float(spec["width"]) + 0.9:
			var way := Shapes.flat_dir(_turns[now[1] - 1], _turns[now[1]], Vector3.BACK)
			var side := Vector3(-way.z, 0, way.x)
			return p + side * (1.8 if (p - now[0]).dot(side) >= 0.0 else -1.8)
	return Vector3.INF
