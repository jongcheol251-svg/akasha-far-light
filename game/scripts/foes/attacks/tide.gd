extends FoeAttack
## 해일: 방 밖에서 일어나 방 전체를 가로지르는 물의 벽. 막을 수 없고, 기둥 뒤에 숨거나 대쉬로 통과한다.
## count(잇달아, active 동안), speed. 아주 멀리서 퍼지는 고리로 다루므로 기둥 뒤의 판정은 충격파와 같다

const BACK := 13.0
const GAP := 1.6

var _fired: int = 0
var _dir: Vector3 = Vector3.FORWARD


## 밀려올 쪽을 알리는 넓은 띠
func build() -> void:
	for i in 3:
		add_strip(26.0, 0.4 + 0.15 * i)


func aim() -> void:
	_dir = Shapes.flat_dir(foe.position, Vector3.ZERO, Vector3.BACK)


func begin() -> void:
	aim()


func place_marks(progress: float) -> void:
	for i in marks.size():
		var on := clampf(progress * 3.0 - i, 0.0, 1.0)
		place_strip(marks[i], _dir, 1.6 * on)
		marks[i].position = _dir * (1.0 + 2.2 * i) + Vector3(0, 0.05, 0)


func cue_lead() -> float:
	return 0.0


func active() -> float:
	return maxf(super.active(), GAP * foe.pace * int(spec.get("count", 1)))


func fire() -> void:
	stop()
	_fired = 0
	_send()


func during(_delta: float) -> void:
	if _fired < int(spec.get("count", 1)) and foe.attack_time >= GAP * foe.pace * _fired - Balance.EPS:
		_send()


func _send() -> void:
	_fired += 1
	var ring := ShockRing.new()
	ring.damage = float(spec["damage"]) * foe.power
	ring.speed = spec.get("speed", 9.0)
	ring.start = BACK
	ring.limit = BACK + (Arena.half.x + Arena.half.y) * 1.7
	ring.width = 1.0
	ring.flood = _dir
	foe.game.add_child(ring)
	ring.setup(foe.game, foe.position - _dir * BACK)
	foe.game.rings.append(ring)
	foe.game.sfx.play("ring")
