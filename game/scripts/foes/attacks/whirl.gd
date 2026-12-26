extends FoeAttack
## 무기를 휘두르며 돌아 쫓아온다. 끝나면 어지러워 잠시 멈춘다. range, speed, again(다시 맞는 간격), dizzy(끝난 뒤 멈추는 시간)

const SWISH := 0.22

var _wait: Dictionary = {}
var _swish: float = 0.0
var _spin: float = 0.0


func build() -> void:
	var reach: float = spec["range"] + Balance.LISHA_RADIUS
	add_mark(Shapes.sector(reach, 360.0, color(0.18)))
	add_mark(Shapes.sector(reach, 360.0, color(0.5))).position.y = 0.05


func place_marks(progress: float) -> void:
	marks[1].scale = Vector3(progress, 1, progress)


func fire() -> void:
	_wait.clear()
	_swish = 0.0


func during(delta: float) -> void:
	var to := Shapes.flat_dir(foe.position, foe.game.hero.position, foe.attack_dir)
	# 방향을 곧바로 꺾지 못하므로 옆으로 돌면 벗어난다
	foe.attack_dir = foe.attack_dir.slerp(to, minf(2.6 * delta, 1.0)).normalized() if foe.attack_dir.dot(to) > -0.98 else to
	if Shapes.flat_distance(foe.position, foe.game.hero.position) > foe.radius + foe.game.hero.radius + 0.4:
		foe.position = foe.game.terrain.keep(foe.position, Shapes.clamp_room(foe.position + foe.attack_dir * float(spec["speed"]) * delta, foe.radius))
	_spin += delta * 16.0
	foe.body.rotation.y = _spin
	show_mark(1.0)
	_swish -= delta
	if _swish <= 0.0:
		_swish = SWISH
		if Voxel.ready():
			foe.game.feedback.slash(foe.position, Vector3(sin(_spin), 0, cos(_spin)), 1, float(spec["range"]) + 0.3, 200.0, color(1.0))
	foe.game.each(_cut.bind(delta))
	if foe.attack_time >= active() - Balance.EPS and spec.has("dizzy"):
		foe.cancel_attack(spec.get("interval", 1.5))
		foe.stun = maxf(foe.stun, spec["dizzy"])


func _cut(delta: float) -> void:
	var who := foe.game.hero
	_wait[who] = float(_wait.get(who, 0.0)) - delta
	if _wait[who] <= 0.0 and touches(foe.position, spec["range"]) and hurt(foe.position) != "ignored":
		_wait[who] = spec.get("again", 0.7)


func lands_in() -> float:
	return _left() if touches(foe.position, spec["range"]) and foe.attack == Enemy.Attack.WINDUP else INF


## 곧장 물러나면 따라잡히므로 비스듬히 빠진다
func refuge(p: Vector3) -> Vector3:
	if Shapes.flat_distance(foe.position, p) > float(spec["range"]) + 1.3:
		return Vector3.INF
	return p + Shapes.flat_dir(foe.position, p, Vector3.RIGHT).rotated(Vector3.UP, 0.6) * 3.0
