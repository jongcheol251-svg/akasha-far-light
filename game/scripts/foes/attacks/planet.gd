extends FoeAttack
## 거대한 행성: 방의 여덟 방향 가운데 한쪽 끝에 행성 하나가 떨어져 박힌다. 천천히 가라앉다가 터지며 방을 거의 다 덮는다. 떨어진 곳의 반대쪽 끝까지 달아나야 산다.
## crush(떨어질 때 다치는 반지름), damage, blast(터질 때의 피해), band(살 수 있는 끝의 깊이), ease(걸어가는 데 드는 시간에 곱하는 여유)
## 가라앉는 시간은 떨어진 자리에서 가장 가까운 안전한 자리까지 걷는 길로 정하므로, 어디에 서 있었든 걸어서 피할 수 있다

const TONE := Color(1.0, 0.62, 0.28)
const SIZE := 3.4
const FROM := Vector3(-7.0, 26.0, -9.0)
const LEAST := 3.4

var _at: Vector3 = Vector3.ZERO
var _reach: float = 20.0
var _span: float = 5.0
var _safe: Array[Vector3] = []
var _skin: ShaderMaterial
var _ball: Node3D = null
var _heat: ShaderMaterial = null
var _blown: bool = false
var _calling: bool = false


func build() -> void:
	_skin = ShaderMaterial.new()
	_skin.shader = load("res://scripts/look/beats.gdshader")
	_skin.set_shader_parameter("tint", color(1.0))
	add_mark(Shapes.instance(PlaneMesh.new(), _skin))


## 끝까지 남아 있을 바닥인가. 곧 무너질 모서리는 세지 않는다
static func _stands(p: Vector3, inset: float) -> bool:
	if Arena.floor == null:
		return absf(p.x) <= Arena.half.x - inset and absf(p.z) <= Arena.half.y - inset
	return Arena.floor.contains(p, inset) and not Arena.floor.crumbles.any(func(piece: PackedVector2Array) -> bool: return RoomFloor.holds(Vector2(p.x, p.z), piece))


func begin() -> void:
	var game := foe.game
	if Arena.floor != null:
		marks[0].mesh = Arena.floor.mesh()
	else:
		(marks[0].mesh as PlaneMesh).size = Arena.half * 2.0
	var way := TAU * game.fight_rng.randi_range(0, 7) / 8.0
	var out := Vector3(sin(way), 0, cos(way))
	_at = Vector3.ZERO
	for i in 60:
		var spot := out * (Arena.half.length() - 0.5 * i)
		if _stands(spot, 1.2) or Arena.half.length() - 0.5 * i <= 4.0:
			_at = spot
			break
	_plan()
	HazardCry.shout(game, "거대한 행성", TONE, "떨어진 곳의 반대쪽 끝까지 달아나세요")
	game.sfx.play("warn")
	_blown = false
	_lift()
	_point()
	if Look.can_draw():
		_heat = ShaderMaterial.new()
		_heat.shader = load("res://scripts/look/omen.gdshader")
		_ball = Omens.planet(_heat)
		game.add_child(_ball)
		_ball.scale = Vector3.ONE * SIZE
		_ball.position = _at + FROM


## 가까운 안전한 끝을 가리키는 화살표. 보이기만 한다
func _point() -> void:
	if not Look.can_draw() or _safe.is_empty():
		return
	_calling = true
	var game := foe.game
	HazardCry.hold(game, "planet", {"arrows": true, "tone": Color(0.6, 1.0, 0.8), "spots": func() -> Array: return [_nearest(game.me.hero.position)], "inside": func() -> bool: return not in_blast(game.me.hero.position)})


func _hush() -> void:
	if _calling:
		_calling = false
		HazardCry.release(foe.game, "planet")


## 살 수 있는 자리와 가라앉는 시간을 정한다
func _plan() -> void:
	var spots: Array[Vector3] = []
	var far := 0.0
	for x in range(-int(Arena.half.x), int(Arena.half.x) + 1):
		for z in range(-int(Arena.half.y), int(Arena.half.y) + 1):
			var p := Vector3(x, 0, z)
			if _stands(p, 0.9):
				spots.append(p)
				far = maxf(far, Shapes.flat_distance(p, _at))
	_reach = maxf(far - float(spec["band"]), 6.0)
	_safe = spots.filter(func(p: Vector3) -> bool: return Shapes.flat_distance(p, _at) > _reach + 0.6)
	var road := INF
	if not _safe.is_empty():
		road = _walk(_at, _nearest(_at))
	_span = maxf((road if road < INF else far) / Balance.MOVE_SPEED * float(spec["ease"]), LEAST)


static func _walk(from: Vector3, to: Vector3) -> float:
	return Arena.floor.route(from, to, 0.5)["length"] if Arena.floor != null else Shapes.flat_distance(from, to)


func active() -> float:
	return _span * foe.pace + 0.25


func cue_lead() -> float:
	return 0.6


func cue(on: bool) -> void:
	super(on)
	marks[0].material_overlay = null
	_skin.set_shader_parameter("hot", 1.0 if on else 0.0)


## 예고하는 동안에는 떨어질 자리를, 박힌 뒤에는 터질 넓이를 칠한다. 터질 넓이는 처음부터 옅게 보인다
func place_marks(progress: float) -> void:
	marks[0].position = Vector3(-foe.position.x, 0.045 - foe.position.y, -foe.position.z)
	_skin.set_shader_parameter("middle", Vector2(_at.x, _at.z))
	_skin.set_shader_parameter("turn", 0.0)
	_skin.set_shader_parameter("kind", 0)
	_skin.set_shader_parameter("args", Vector4(0.0, float(spec["crush"]) if foe.attack == Enemy.Attack.WINDUP else _reach, 0, 0))
	_skin.set_shader_parameter("next_kind", 0 if foe.attack == Enemy.Attack.WINDUP else -1)
	_skin.set_shader_parameter("next_args", Vector4(0.0, _reach, 0, 0))
	_skin.set_shader_parameter("progress", progress)
	if is_instance_valid(_ball) and foe.attack == Enemy.Attack.WINDUP:
		_ball.position = _at + FROM * (1.0 - progress * progress) + Vector3(0, SIZE * 0.45, 0)
		_ball.rotation = Vector3(progress * 2.0, progress, 0)


## 바닥에 박힌다
func fire() -> void:
	stop()
	var game := foe.game
	game.each(func() -> void:
		if Shapes.flat_distance(game.hero.position, _at) < float(spec["crush"]):
			hurt(_at))
	game.feedback.shake(0.7, 0.6)
	game.sfx.play("shock")
	game.feedback.plainly(game.feedback.shockwave.bind(_at, 6.0, TONE))
	Plume.scatter(game, _at + Vector3(0, 0.6, 0), 46, 1.8, Color(0.5, 0.42, 0.5), 7.0, 0.26)


func during(_delta: float) -> void:
	if _blown:
		return
	var whole := _span * foe.pace
	var gone := clampf(foe.attack_time / whole, 0.0, 1.0)
	show_mark(gone)
	cue(whole - foe.attack_time <= cue_lead() * foe.pace)
	if is_instance_valid(_ball):
		var shake := Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * 0.14 * gone * Feedback.shake_scale
		_ball.position = _at + Vector3(0, lerpf(SIZE * 0.45, -SIZE * 0.4, gone), 0) + shake
		_heat.set_shader_parameter("heat", gone)
		for part: MeshInstance3D in _ball.get_meta("shards", []):
			part.position = part.get_meta("home") + part.get_meta("way") * Omens.GAP * gone * gone
		if foe.game.feedback.calm("planet", lerpf(0.5, 0.14, gone)):
			Plume.scatter(foe.game, _at + Vector3(0, 0.4, 0), 10, SIZE * 0.7, TONE, 4.0, 0.2)
	if gone >= 1.0:
		_blow()


## 행성이 터진다
func _blow() -> void:
	_blown = true
	_hush()
	var game := foe.game
	stop()
	game.each(func() -> void:
		if in_blast(game.hero.position):
			game.combat.apply(game.hero, float(spec["blast"]), "hurt", _at, foe, ["melee", "unblockable"] as Array[String]))
	game.feedback.shake(1.0, 0.9)
	game.feedback.flare(_at + Vector3(0, 2.0, 0), TONE, 20.0, 5.0)
	game.feedback.plainly(game.feedback.shockwave.bind(_at, _reach, TONE))
	game.sfx.play("shock")
	StrikeLine.fill(game, in_blast, StrikeLine.style_of(foe, spec))


## 막이 끊기거나 터지면 행성도 사라진다
func stop() -> void:
	super()
	if is_instance_valid(_ball) and (_blown or foe.attack != Enemy.Attack.ACTIVE):
		_lift()


func quit() -> void:
	super()
	_hush()
	_lift()


func _lift() -> void:
	if not is_instance_valid(_ball):
		_ball = null
		return
	if _blown:
		Omens.break_up(foe.game, _ball)
	else:
		_ball.queue_free()
	_ball = null


func in_blast(p: Vector3) -> bool:
	return Shapes.flat_distance(p, _at) <= _reach


func lands_in() -> float:
	if _blown or not in_blast(foe.game.hero.position):
		return INF
	return _left() + _span * foe.pace - (foe.attack_time if foe.attack == Enemy.Attack.ACTIVE else 0.0)


func _nearest(p: Vector3) -> Vector3:
	var best := _safe[0]
	var least := INF
	for at in _safe:
		# 곧은 거리가 이미 더 멀면 길을 찾지 않는다
		if Shapes.flat_distance(p, at) >= least:
			continue
		var far := _walk(p, at)
		if far < least:
			least = far
			best = at
	return best


## 가장 가까운 안전한 끝으로 가는 길의 다음 모퉁이
func refuge(p: Vector3) -> Vector3:
	if _blown or Shapes.flat_distance(p, _at) > _reach + 0.5 or _safe.is_empty():
		return Vector3.INF
	var best := _nearest(p)
	var goal: Vector3 = Arena.floor.route(p, best, 0.5)["goal"] if Arena.floor != null else best
	# 길목에 보스가 서 있으면 옆으로 돌아간다
	var body := Vector3(foe.position.x, p.y, foe.position.z)
	var wide := foe.radius + foe.game.hero.radius
	if Geometry3D.get_closest_point_to_segment(body, p, goal).distance_to(body) < wide:
		var along := Shapes.flat_dir(p, goal, Vector3.BACK)
		var aside := Vector3(along.z, 0, -along.x)
		return body + aside * (wide + 0.5) * (1.0 if aside.dot(p - body) >= 0.0 else -1.0)
	return goal
