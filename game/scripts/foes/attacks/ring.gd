extends FoeAttack
## 퍼지는 고리(막기 불가). count(잇달아, active 동안), speed, limit(끝 반지름), width

const SHOW := 4.5
const GAP := 1.2
static var BRIGHT: Material = Look.flat(Color(1.0, 1.0, 1.0, 0.95))

var _fired: int = 0


## 바깥 고리가 오므라들어 안쪽 고리와 만나는 순간 터진다
func build() -> void:
	add_mark(Shapes.sector(foe.radius + 0.65, 360.0, Color(0.65, 0.2, 1.0, 0.75), foe.radius + 0.3)).position.y = 0.05
	add_mark(Shapes.sector(1.0, 360.0, Color(0.75, 0.3, 1.0, 0.9))).position.y = 0.06


func place_marks(progress: float) -> void:
	var size := lerpf(SHOW, foe.radius + 0.65, progress)
	marks[1].mesh = Shapes.sector_mesh(size, 360.0, size - 0.35)


## 가까이 있으면 고리가 나오기 전에, 멀리 있으면 고리 자신이 닿기 직전에 빛난다
func cue_lead() -> float:
	var gap := Shapes.flat_distance(foe.position, foe.game.hero.position) - foe.game.hero.radius - Balance.POD["ring_start"]
	return maxf(PURPLE_CUE - maxf(gap, 0.0) / float(spec.get("speed", RING_SPEED)), 0.0)


## 고리는 가늘어서 다른 표시보다 밝게 빛난다
func cue(on: bool) -> void:
	super(on)
	for mark in marks:
		mark.material_overlay = BRIGHT if on else null


func burst() -> void:
	_emit()


func fire() -> void:
	stop()
	_fired = 0
	_emit()


## 잇달아 나오는 고리 사이는 대쉬가 다시 준비될 만큼 벌어진다
func active() -> float:
	var total: int = spec.get("count", 1)
	return super.active() if total == 1 else maxf(super.active(), GAP * foe.pace * total)


func during(_delta: float) -> void:
	var total: int = spec.get("count", 1)
	if _fired >= total:
		return
	# 다음 고리도 처음과 같은 예고와 신호를 준다
	var beat := active() / total
	var left := beat * _fired - foe.attack_time
	show_mark(1.0 - clampf(left / beat, 0.0, 1.0))
	cue(left <= cue_lead() * foe.pace)
	if left <= Balance.EPS:
		stop()
		_emit()


func _emit() -> void:
	_fired += 1
	var ring := ShockRing.new()
	# 고리는 만든 적이 사라져도 남으므로 attacker를 넘기지 않고 세기만 싣는다
	ring.damage = spec["damage"] * foe.power
	ring.speed = spec.get("speed", RING_SPEED)
	ring.limit = spec.get("limit", ring.limit)
	ring.width = spec.get("width", ring.width)
	foe.game.add_child(ring)
	ring.setup(foe.game, foe.position)
	foe.game.rings.append(ring)
	foe.game.sfx.play("ring")
