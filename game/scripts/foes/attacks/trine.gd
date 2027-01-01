extends FoeAttack
## 삼각 포위망: 합체를 풀고 세 기체가 모험가를 에워싸 광선으로 삼각형을 잇는다. 바깥은 박자마다 포격당하고, 삼각형은 돌며 좁아진다.
## 안에서는 발밑으로 떨어지는 포탄을 피해 함께 돈다. 끝나면 세 기체가 한가운데로 달려들어 다시 합친다: 가운데에서 벗어난다.
## wide와 tight(가운데에서 꼭짓점까지: 처음과 끝), hold(이어지는 시간), beat(바깥을 치는 간격), spin(초당 도는 각도), away(보스와의 거리), shells(포탄의 간격), crash(합칠 때의 반지름)

const Sortie := preload("res://scripts/foes/attacks/sortie.gd")
const CRASH_LEAD := 1.5
const BEAM := 0.3
const TONE := Color(0.55, 0.8, 1.0)

var _middle: Vector3 = Vector3.ZERO
var _turn: float = 0.0
var _way: float = 1.0
var _beaten: int = 0
var _dropped: int = 0
var _crashed: bool = false
var _skin: ShaderMaterial
var _ships: Array[Node3D] = []
## 모험가 id → 광선에 다시 다칠 수 있는 때
var _burnt: Dictionary = {}


func build() -> void:
	_skin = ShaderMaterial.new()
	_skin.shader = load("res://scripts/look/beats.gdshader")
	_skin.set_shader_parameter("tint", color(1.0))
	add_mark(Shapes.instance(PlaneMesh.new(), _skin))
	for i in 3:
		add_strip(BEAM * 2.0, 0.9)


func begin() -> void:
	var game := foe.game
	if Arena.floor != null:
		marks[0].mesh = Arena.floor.mesh()
	else:
		(marks[0].mesh as PlaneMesh).size = Arena.half * 2.0
	_beaten = 0
	_dropped = 0
	_crashed = false
	_burnt.clear()
	_way = 1.0 if game.fight_rng.randf() < 0.5 else -1.0
	_turn = game.fight_rng.randf() * TAU
	_middle = Shapes.clamp_room(foe.position + Shapes.flat_dir(foe.position, game.hero.position, Vector3.BACK) * float(spec["away"]), float(spec["tight"]) * 0.5)
	_middle.y = 0.0
	HazardCry.shout(game, "삼각 포위망", TONE, "좁아지는 삼각형 안에서 포탄을 피하다가, 셋이 달려들면 가운데를 비우세요")
	if foe.has_method("shed"):
		foe.call("shed", true)
	if Look.can_draw():
		for i in 3:
			var ship := Sortie.Flyer.make(Sortie.SHEETS[i])
			var post := MapParts.extra("starfall", "prop_beam_anchor")
			if post != null:
				post.name = "post"
				ship.add_child(post)
			game.add_child(ship)
			_ships.append(ship)


func _hold() -> float:
	return float(spec["hold"]) * foe.pace


func _beat() -> float:
	return float(spec["beat"]) * foe.pace


func active() -> float:
	return _hold() + CRASH_LEAD * foe.rush() + 0.1


## 예고부터 센 시각
func _clock() -> float:
	return foe.attack_time if foe.attack == Enemy.Attack.WINDUP else windup() + foe.attack_time


func _size() -> float:
	return lerpf(spec["wide"], spec["tight"], clampf(foe.attack_time / _hold(), 0.0, 1.0)) if foe.attack == Enemy.Attack.ACTIVE else float(spec["wide"])


func _angle() -> float:
	return _turn + _way * deg_to_rad(spec["spin"]) * _clock() / foe.pace


func _corner(i: int) -> Vector3:
	var at := _angle() + TAU * i / 3.0
	return _middle + Vector3(sin(at), 0, cos(at)) * _size()


func _closing() -> bool:
	return foe.attack == Enemy.Attack.ACTIVE and foe.attack_time >= _hold()


## 삼각형의 변에서 바깥으로 나간 거리. 안이면 음수
func beyond(p: Vector3) -> float:
	var out := -INF
	for i in 3:
		var at := _angle() + PI + TAU * i / 3.0
		out = maxf(out, (p.x - _middle.x) * sin(at) + (p.z - _middle.z) * cos(at) - _size() * 0.5)
	return out


func cue(on: bool) -> void:
	super(on)
	for mark in marks:
		mark.material_overlay = null
	_skin.set_shader_parameter("hot", 1.0 if on else 0.0)


func place_marks(progress: float) -> void:
	var back := -Vector3(foe.position.x, foe.position.y, foe.position.z)
	marks[0].position = back + Vector3(0, 0.045, 0)
	_skin.set_shader_parameter("middle", Vector2(_middle.x, _middle.z))
	_skin.set_shader_parameter("turn", 0.0)
	_skin.set_shader_parameter("progress", progress)
	_skin.set_shader_parameter("kind", 0 if _closing() else 8)
	_skin.set_shader_parameter("args", Vector4(0, spec["crash"], 0, 0) if _closing() else Vector4(_size(), _angle(), 0, 0))
	for i in 3:
		var from := _corner(i)
		var to := _corner((i + 1) % 3)
		marks[1 + i].visible = not _closing()
		place_strip(marks[1 + i], Shapes.flat_dir(from, to, Vector3.BACK), Shapes.flat_distance(from, to))
		marks[1 + i].position += back + from + Vector3(0, 0.55 if foe.attack == Enemy.Attack.ACTIVE else 0.02, 0)
	for i in _ships.size():
		if is_instance_valid(_ships[i]):
			var out := _corner(i)
			if _closing():
				# 한 걸음 물러났다가 한꺼번에 달려든다
				var t := clampf((foe.attack_time - _hold()) / (CRASH_LEAD * foe.rush()), 0.0, 1.0)
				out = _middle + (out - _middle) * (1.0 + 0.5 * smoothstep(0.0, 0.6, t)) * (1.0 - smoothstep(0.86, 1.0, t))
				# 말뚝을 거두고 몸을 던진다
				if t > 0.6:
					(_ships[i] as Sortie.Flyer).action = "strike"
			_ships[i].position = Vector3(out.x, 0.5 * clampf(_clock() * 2.0, 0.0, 1.0), out.z)
			_ships[i].rotation.y = Shapes.yaw(Shapes.flat_dir(out, _middle, Vector3.BACK))
			var post := _ships[i].get_node_or_null("post") as Node3D
			if post != null:
				# 기체는 떠 있어도 말뚝은 바닥에 꽂힌다
				post.position.y = -_ships[i].position.y
				post.visible = not _closing()


func fire() -> void:
	_strike()


func during(_delta: float) -> void:
	marks[0].visible = not _crashed
	if _crashed:
		return
	var game := foe.game
	if _closing():
		var left := _hold() + CRASH_LEAD * foe.rush() - foe.attack_time
		place_marks(1.0 - clampf(left / (CRASH_LEAD * foe.rush()), 0.0, 1.0))
		cue(left <= cue_lead() * foe.rush())
		if left <= Balance.EPS:
			_crash()
		return
	var wait := _beat() * _beaten - foe.attack_time
	place_marks(1.0 - clampf(wait / _beat(), 0.0, 1.0))
	cue(wait <= cue_lead() * foe.pace)
	if wait <= Balance.EPS:
		_strike()
	game.each(func() -> void:
		if absf(beyond(game.hero.position)) <= BEAM + game.hero.radius * 0.5 and _inside_span(game.hero.position) and float(_burnt.get(game.hero.get_instance_id(), -1.0)) <= foe.attack_time:
			if hurt(_middle) != "ignored":
				_burnt[game.hero.get_instance_id()] = foe.attack_time + 0.9)
	if foe.attack_time >= float(spec["shells"]) * foe.pace * (_dropped + 0.5) and foe.attack_time < _hold() - 0.6:
		_dropped += 1
		aimed(func() -> void:
			game.add_zone(Arena.clamp_walls(game.hero.position, 0.0), {"radius": 1.15, "damage": spec["damage"], "delay": FUSE_MIN, "warn": FUSE_MIN, "lisha": true,
				"tags": ["melee", "bomb", "unblockable"], "color": color(1.0), "attacker": foe}))


## 변을 길게 늘인 자리가 아니라 꼭짓점 사이인가
func _inside_span(p: Vector3) -> bool:
	return Shapes.flat_distance(p, _middle) <= _size() + 0.4


func _strike() -> void:
	_beaten += 1
	var game := foe.game
	cue(false)
	game.each(func() -> void:
		if beyond(game.hero.position) > 0.0:
			hurt(_middle))
	game.feedback.shake(0.16, 0.14)
	game.sfx.play("shock")
	StrikeLine.fill(game, func(at: Vector3) -> bool: return beyond(at) > 0.6, StrikeLine.style_of(foe, spec))


func _crash() -> void:
	_crashed = true
	cue(false)
	var game := foe.game
	game.each(func() -> void:
		if touches(_middle, float(spec["crash"])):
			hurt(_middle))
	game.feedback.shake(0.45, 0.35)
	game.sfx.play("shock")
	game.feedback.plainly(game.feedback.shockwave.bind(_middle, float(spec["crash"]), TONE))
	StrikeLine.fill(game, func(at: Vector3) -> bool: return Shapes.flat_distance(at, _middle) <= float(spec["crash"]), StrikeLine.style_of(foe, spec))
	_land()


func _land() -> void:
	for ship in _ships:
		if is_instance_valid(ship):
			ship.queue_free()
	_ships.clear()
	if foe.has_method("shed"):
		foe.call("shed", false)


func stop() -> void:
	super()
	_land()


func _danger(at: Vector3) -> bool:
	return Shapes.flat_distance(at, _middle) <= float(spec["crash"]) + 0.2 if _closing() else beyond(at) > -0.45


func beat_no() -> int:
	return _beaten + int(_closing()) * 100


func lands_in() -> float:
	if _crashed or not _danger(foe.game.hero.position):
		return INF
	if _closing():
		return _hold() + CRASH_LEAD * foe.rush() - foe.attack_time
	return _left() if foe.attack == Enemy.Attack.WINDUP else maxf(_beat() * _beaten - foe.attack_time, 0.0)


func refuge(p: Vector3) -> Vector3:
	return Vector3.INF if _crashed else clear_spot(p, _danger)
