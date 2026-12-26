extends FoeAttack
## 빛의 감옥: 모험가를 둘러싼 창살이 조여들고, 다 조이면 가운데가 터진다. 돌고 있는 빈틈으로 빠져나가거나 대쉬로 창살을 넘는다. 막을 수 없다.
## radius(처음 크기), inner(다 조인 크기), gap(빈틈의 각도), spin(빈틈이 1초에 도는 각도)

const BARS := 44

var _at: Vector3 = Vector3.ZERO
var _turn: float = 0.0
var _way: float = 1.0
var _bars: Posts


func build() -> void:
	add_area(spec["inner"], 360.0)
	add_mark(Warn.area(spec["radius"], 360.0, color(1.0), false, 0.35))
	_bars = Posts.make(BoxMesh.new(), BARS * 2, 1.0)
	for i in BARS * 2:
		_bars.paint(i, Color(1.0, 0.86, 0.5) if i < BARS else Color(0.8, 0.45, 1.0))
	foe.add_child(_bars)


func begin() -> void:
	_turn = foe.game.fight_rng.randf() * TAU
	_way = 1.0 if foe.game.fight_rng.randf() < 0.5 else -1.0
	aim()


func aim() -> void:
	_at = Vector3(foe.game.hero.position.x, 0, foe.game.hero.position.z)


func stop() -> void:
	super()
	if _bars != null:
		_bars.clear()


func size_now() -> float:
	if foe.attack != Enemy.Attack.ACTIVE:
		return spec["radius"]
	return lerpf(spec["radius"], spec["inner"], clampf(foe.attack_time / active(), 0.0, 1.0))


func place_marks(progress: float) -> void:
	var local := _at - Vector3(foe.position.x, 0, foe.position.z)
	for i in 3:
		marks[i].position = local + Vector3(0, 0.05 + 0.01 * i, 0)
	marks[1].scale = Vector3(progress, 1, progress)
	marks[2].visible = foe.attack == Enemy.Attack.WINDUP
	_draw_bars(size_now(), progress if foe.attack == Enemy.Attack.WINDUP else 1.0)


## 창살. 예고하는 동안 바닥에서 솟고, 빈틈의 두 끝은 더 높아 멀리서도 보인다
func _draw_bars(r: float, up: float) -> void:
	for i in BARS:
		var turn := TAU * i / BARS
		if _open(turn):
			_bars.hide_one(i)
			_bars.hide_one(BARS + i)
			continue
		var edge := _open(turn + TAU / BARS) or _open(turn - TAU / BARS)
		var tall := maxf((2.6 if edge else 1.7) * up, 0.05)
		var at := _at + Vector3(sin(turn), 0, cos(turn)) * r
		_bars.put(i, at + Vector3(0, tall * 0.5, 0), Vector3(0.2 if edge else 0.13, tall, 0.13), turn)
		_bars.put(BARS + i, at + Vector3(0, 0.1, 0), Vector3(TAU * r / BARS * 0.9, 0.1, 0.22), turn)


func _open(turn: float) -> bool:
	return absf(angle_difference(turn, _turn)) < deg_to_rad(float(spec["gap"])) * 0.5


## 예고가 끝날 때가 아니라 다 조이기 직전에 '지금 대쉬'가 켜진다
func cue_lead() -> float:
	return 0.0


func fire() -> void:
	foe.game.sfx.play("ring")


func during(delta: float) -> void:
	_turn += deg_to_rad(float(spec.get("spin", 24.0))) * _way * delta
	var left := active() - foe.attack_time
	show_mark(1.0 - clampf(left / active(), 0.0, 1.0))
	cue(left <= PURPLE_CUE * foe.pace)
	foe.game.each(_touch)
	if left <= Balance.EPS:
		foe.game.each(func() -> void:
			if touches(_at, spec["inner"]):
				hurt_once(_at))
		foe.game.feedback.shake(0.3, 0.25)
		foe.game.sfx.play("shock")
		if Voxel.ready():
			foe.game.feedback.puff(_at, float(spec["inner"]) * 1.3, Color(1.0, 0.8, 0.45))
			foe.game.feedback.area(_at, float(spec["inner"]) + 0.6, Color(1.0, 0.75, 0.35))
		stop()


func _touch() -> void:
	var who := foe.game.hero
	if met() or _open(Shapes.yaw(Shapes.flat_dir(_at, who.position, Vector3.BACK))):
		return
	if absf(Shapes.flat_distance(_at, who.position) - size_now()) < who.radius + 0.1:
		hurt_once(_at)


func lands_in() -> float:
	return active() - foe.attack_time if foe.attack == Enemy.Attack.ACTIVE and touches(_at, spec["inner"]) else INF


## 빈틈을 지나 바깥으로
func refuge(p: Vector3) -> Vector3:
	var r := size_now()
	if Shapes.flat_distance(_at, p) > r + 0.6 or (foe.attack == Enemy.Attack.WINDUP and _left() > aim_lock()):
		return Vector3.INF
	return _at + Vector3(sin(_turn), 0, cos(_turn)) * (r + 1.4)
