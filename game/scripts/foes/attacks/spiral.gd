extends "res://scripts/foes/attacks/gravity.gd"
## 사건의 지평선: 검은 구멍에서 뻗은 나선 팔이 방을 훑으며 돈다. 팔과 팔 사이에서 함께 걷되, 가운데로 끌려 들어가지 않게 버틴다. 몇 번 거꾸로 돈다.
## arms, width(팔의 반폭), bend(바깥으로 갈수록 휘는 정도), turns([[초당 도는 각도, 초], …]), core(가운데의 위험한 반지름)

const TONE := Color(0.66, 0.36, 1.0)
const FAR := 19.0
const EASE := 0.45

var _turn: float = 0.0
var _wheel: Node3D = null


func length() -> float:
	var out := 0.0
	for part: Array in spec["turns"]:
		out += float(part[1])
	return out


func compose() -> void:
	_turn = spin()
	if not Look.can_draw():
		return
	_wheel = Node3D.new()
	foe.game.add_child(_wheel)
	_wheel.position = _middle
	for i in int(spec["arms"]):
		for layer in 2:
			var points := PackedVector3Array()
			for k in 48:
				var far := lerpf(float(spec["core"]), FAR, k / 47.0)
				points.append(way(TAU * i / int(spec["arms"]) + float(spec["bend"]) * far) * far + Vector3(0, 0.06 + 0.02 * layer, 0))
			_wheel.add_child(Wraith.ribbon(points, float(spec["width"]) * (1.0 if layer == 0 else 0.45), Color(color(1.0), 0.5) if layer == 0 else Color(0.95, 0.8, 1.0, 0.75)))


## 돌기 시작하고 지금까지 돈 각도. 방향이 바뀌는 곳에서는 천천히 멈췄다가 돈다
func _angle(when: float) -> float:
	var t := when - float(spec["lead"])
	var out := 0.0
	for part: Array in spec["turns"]:
		if t <= 0.0:
			break
		var span := float(part[1])
		var gone := minf(t, span)
		# 처음과 끝의 EASE초는 빠르기가 고르게 오르내린다
		var eased := 0.0
		eased += pow(minf(gone, EASE), 2.0) / (2.0 * EASE)
		eased += clampf(gone - EASE, 0.0, span - EASE * 2.0)
		if gone > span - EASE:
			var tail := gone - (span - EASE)
			eased += tail - tail * tail / (2.0 * EASE)
		out += deg_to_rad(float(part[0])) * eased
		t -= span
	return _turn + out


func write(t: float) -> void:
	super(t)
	if is_instance_valid(_wheel):
		_wheel.rotation.y = _angle(t)
		_wheel.scale = Vector3.ONE * smoothstep(0.0, 0.5, t)
		if foe.game.feedback.calm("spiral", 0.12) and t > float(spec["lead"]):
			var far := randf_range(3.0, 11.0)
			var dir := way(_angle(t) + TAU * randi_range(0, int(spec["arms"]) - 1) / int(spec["arms"]) + float(spec["bend"]) * far)
			Plume.scatter(foe.game, _middle + dir * far + Vector3(0, 0.2, 0), 7, 0.5, TONE, 4.0, 0.18)


func burns(p: Vector3, room: float, when: float) -> bool:
	if when < float(spec["lead"]) or when > finish():
		return false
	var to := Vector2(p.x - _middle.x, p.z - _middle.z)
	var far := to.length()
	if far <= float(spec["core"]) + room * 0.5:
		return true
	var part := TAU / int(spec["arms"])
	var off := fposmod(atan2(to.x, to.y) - _angle(when) - float(spec["bend"]) * far + part * 0.5, part) - part * 0.5
	return absf(off) * far / sqrt(1.0 + pow(float(spec["bend"]) * far, 2.0)) <= float(spec["width"]) + room


func tells() -> bool:
	return now() > 0.0


func _wipe() -> void:
	super()
	if is_instance_valid(_wheel):
		_wheel.queue_free()
	_wheel = null
