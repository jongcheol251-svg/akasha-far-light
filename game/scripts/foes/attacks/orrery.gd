extends "res://scripts/foes/attacks/gravity.gd"
## 중력의 고리: 검은 구멍의 둘레를 별들이 겹겹이 서로 반대로 돈다. 도는 중간에 한 번 방향이 뒤집힌다. 별과 함께 걸으며 틈을 지킨다.
## rings([[반지름, 별의 수, 초당 도는 각도], …]), hold(도는 시간), size(별의 반지름), sway(안팎으로 흔들리는 폭)

const TONES: Array[Color] = [Color(1.0, 0.7, 0.4), Color(0.6, 0.8, 1.0), Color(0.85, 0.5, 1.0), Color(0.5, 1.0, 0.85)]
const TURN := 0.5

var _turns: Array[float] = []
var _orbs: Array[Node3D] = []
var _shades: Array[Node3D] = []


func length() -> float:
	return float(spec["hold"])


func compose() -> void:
	_turns.clear()
	for ring: Array in spec["rings"]:
		_turns.append(spin())
	if not Look.can_draw():
		return
	for n in (spec["rings"] as Array).size():
		for i in int(spec["rings"][n][1]):
			var made := orb(float(spec["size"]), TONES[n % TONES.size()])
			foe.game.add_child(made)
			_orbs.append(made)
			_shades.append(shade(float(spec["size"])))


## 뒤집히기까지 걸어온 시간: 가다가 잠깐 멈추고 거꾸로 간다
func _gone(when: float) -> float:
	var t := maxf(when - float(spec["lead"]), 0.0)
	var half := float(spec["hold"]) * 0.5
	if t < half - TURN * 0.5:
		return t
	var top := half - TURN * 0.5
	return top if t < half + TURN * 0.5 else top - (t - half - TURN * 0.5)


func _place(n: int, i: int, when: float) -> Vector3:
	var ring: Array = spec["rings"][n]
	var far: float = float(ring[0]) + float(spec["sway"]) * sin(maxf(when - float(spec["lead"]), 0.0) * 1.3 + n * 1.9)
	return _middle + way(_turns[n] + TAU * i / int(ring[1]) + deg_to_rad(float(ring[2])) * _gone(when)) * far


func write(t: float) -> void:
	super(t)
	var k := 0
	var grow := smoothstep(0.0, float(spec["lead"]) * 0.7, t)
	for n in (spec["rings"] as Array).size():
		for i in int(spec["rings"][n][1]):
			if k >= _orbs.size():
				return
			var at := _place(n, i, t)
			_orbs[k].position = at + Vector3(0, 0.75, 0)
			_orbs[k].scale = Vector3.ONE * maxf(grow, 0.01)
			_orbs[k].rotation.y = t * 3.0
			_shades[k].position = at + Vector3(0, 0.05, 0)
			k += 1


func burns(p: Vector3, room: float, when: float) -> bool:
	if when < float(spec["lead"]) or when > finish():
		return false
	var far := Shapes.flat_distance(p, _middle)
	for n in (spec["rings"] as Array).size():
		if absf(float(spec["rings"][n][0]) - far) > float(spec["sway"]) + float(spec["size"]) + room:
			continue
		for i in int(spec["rings"][n][1]):
			if Shapes.flat_distance(_place(n, i, when), p) < float(spec["size"]) + room:
				return true
	return false


func tells() -> bool:
	return not _turns.is_empty()


func _wipe() -> void:
	super()
	for node in _orbs + _shades:
		if is_instance_valid(node):
			node.queue_free()
	_orbs.clear()
	_shades.clear()
