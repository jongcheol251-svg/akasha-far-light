extends FoeAttack
## 달빛 숲길: 숲이 어두워지고 달빛이 드는 원만 안전하다. 원은 보스의 주위를 천천히 돈다. 바깥에 있으면 박자마다 다친다.
## radius(달빛의 크기), hold(이어지는 시간), beat(바깥을 때리는 간격), drift(초당 옮겨 가는 거리), away(보스와의 거리)

const TONE := Color(0.62, 0.86, 1.0)

var _at: Vector3 = Vector3.ZERO
var _turn: float = 0.0
var _way: float = 1.0
var _beaten: int = 0
var _skin: ShaderMaterial


func build() -> void:
	_skin = ShaderMaterial.new()
	_skin.shader = load("res://scripts/look/beats.gdshader")
	_skin.set_shader_parameter("tint", color(1.0))
	add_mark(Shapes.instance(PlaneMesh.new(), _skin))
	add_mark(Shapes.sector(spec["radius"], 360.0, Color(TONE, 0.32)))
	add_mark(Shapes.sector(spec["radius"], 360.0, Color(TONE, 0.95), float(spec["radius"]) - 0.16))


func begin() -> void:
	if Arena.floor != null:
		marks[0].mesh = Arena.floor.mesh()
	else:
		(marks[0].mesh as PlaneMesh).size = Arena.half * 2.0
	_beaten = 0
	_way = 1.0 if foe.game.fight_rng.randf() < 0.5 else -1.0
	# 모험가가 선 쪽에서 시작한다
	_turn = Shapes.yaw(Shapes.flat_dir(foe.position, foe.game.hero.position, Vector3.BACK))
	_place()
	HazardCry.shout(foe.game, "달빛 숲길", TONE, "달빛이 드는 원을 따라 걸으세요")


func _place() -> void:
	_at = Shapes.clamp_room(foe.position + Vector3(sin(_turn), 0, cos(_turn)) * float(spec["away"]), float(spec["radius"]) * 0.5)
	_at.y = 0.0


func active() -> float:
	return float(spec["hold"]) * foe.pace


func _beat() -> float:
	return float(spec["beat"]) * foe.pace


func cue(on: bool) -> void:
	super(on)
	for mark in marks:
		mark.material_overlay = null
	_skin.set_shader_parameter("hot", 0.7 if on else 0.0)


func place_marks(progress: float) -> void:
	var back := -Vector3(foe.position.x, foe.position.y, foe.position.z)
	marks[0].position = back + Vector3(0, 0.045, 0)
	marks[1].position = back + _at + Vector3(0, 0.06, 0)
	marks[2].position = back + _at + Vector3(0, 0.07, 0)
	_skin.set_shader_parameter("middle", Vector2(_at.x, _at.z))
	_skin.set_shader_parameter("kind", 0)
	_skin.set_shader_parameter("args", Vector4(float(spec["radius"]), 60.0, 0, 0))
	_skin.set_shader_parameter("progress", progress)


func inside(p: Vector3, less: float = 0.0) -> bool:
	return Shapes.flat_distance(p, _at) <= float(spec["radius"]) - less


func fire() -> void:
	_strike()


func during(delta: float) -> void:
	_turn += _way * float(spec["drift"]) / float(spec["away"]) * delta / foe.pace
	_place()
	var left := _beat() * _beaten - foe.attack_time
	if left > active() - foe.attack_time:
		show_mark(0.0)
		return
	show_mark(1.0 - clampf(left / _beat(), 0.0, 1.0))
	cue(left <= cue_lead() * foe.pace)
	if left <= Balance.EPS:
		_strike()


func _strike() -> void:
	_beaten += 1
	var game := foe.game
	cue(false)
	game.each(func() -> void:
		if not inside(game.hero.position):
			hurt(foe.position))
	game.sfx.play("ring")
	if Voxel.ready():
		game.feedback.hoop(_at, float(spec["radius"]) + 0.6, TONE)


func lands_in() -> float:
	if inside(foe.game.hero.position):
		return INF
	return _left() if foe.attack == Enemy.Attack.WINDUP else maxf(_beat() * _beaten - foe.attack_time, 0.0)


func refuge(p: Vector3) -> Vector3:
	if inside(p, 0.7):
		return Vector3.INF
	return _at
