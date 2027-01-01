extends FoeAttack
## 심해의 압력: 방이 바닷물에 잠기고, 바닥에서 솟은 공기 방울 안만 안전하다. 박자마다 물이 바깥을 짓누른다.
## 누가 들어간 방울은 줄어들다가 터지고, 쓰다가 나온 방울도 터져서, 다른 자리에 새로 솟는다. 박자와 박자 사이에 다음 방울로 옮겨 간다.
## count(방울 수), radius(크기), hold(이어지는 시간), beat(짓누르는 간격), life(들어간 방울이 버티는 시간)

const TONE := Color(0.62, 0.92, 1.0)
const AGAIN := 0.5
## 쓰다가 비운 방울이 터지기까지
const LEAVE := 0.6

## {at, air(남은 공기 0~1), wait(솟기까지), left(쓰다가 비운 지), node}
var _bubbles: Array[Dictionary] = []
var _beaten: int = 0
var _skin: ShaderMaterial
var _gloomy: bool = false


func build() -> void:
	_skin = ShaderMaterial.new()
	_skin.shader = load("res://scripts/look/beats.gdshader")
	_skin.set_shader_parameter("tint", color(1.0))
	add_mark(Shapes.instance(PlaneMesh.new(), _skin))


func begin() -> void:
	if Arena.floor != null:
		marks[0].mesh = Arena.floor.mesh()
	else:
		(marks[0].mesh as PlaneMesh).size = Arena.half * 2.0
	_beaten = 0
	_pop_all()
	for i in int(spec["count"]):
		_bubbles.append({"at": Vector3.INF, "air": 1.0, "wait": 0.0, "left": 0.0, "node": null})
		_rise(i, foe.game.hero.position, 2.6 if i == 0 else 4.4)
	HazardCry.shout(foe.game, "심해의 압력", TONE, "공기 방울 안에서 버티세요. 들어간 방울은 줄어드니 터지기 전에 옮겨 갑니다")
	if Look.can_draw():
		_gloomy = true
		var size: float = spec["radius"]
		Gloom.fall(foe.game, 0.5, func() -> Array: return _bubbles.filter(func(b: Dictionary) -> bool: return b["at"] != Vector3.INF and b["wait"] <= 0.0).map(func(b: Dictionary) -> Array: return [b["at"], size + 1.6]) + [[foe.game.me.hero.position, 2.4], [foe.position, 3.0]], 0.8, Color(0.01, 0.05, 0.1))


## i번째 방울을 from에서 far쯤 떨어진, 다른 방울과 멀리 있는 자리에 새로 솟게 한다
func _rise(i: int, from: Vector3, far: float) -> void:
	var game := foe.game
	var size: float = spec["radius"]
	var best := Vector3.INF
	var top := -INF
	var turn := game.fight_rng.randf() * TAU
	for n in 16:
		var way := turn + TAU * n / 16.0
		var at := Arena.clamp_walls(from + Vector3(sin(way), 0, cos(way)) * (far + 0.4 * (n % 3)), size * 0.6)
		at.y = 0.0
		if Arena.touching(at, size * 0.5) >= 0 or Arena.floor != null and not Arena.floor.contains(at, size * 0.3) or Shapes.flat_distance(at, foe.position) < foe.radius + 0.9:
			continue
		var score := -absf(Shapes.flat_distance(at, from) - far)
		for k in _bubbles.size():
			if k != i and _bubbles[k]["at"] != Vector3.INF:
				score += minf(Shapes.flat_distance(at, _bubbles[k]["at"]) - 4.0, 0.0) * 2.0
		if score > top:
			top = score
			best = at
	if best == Vector3.INF:
		best = Arena.clamp_point(from, size)
	_bubbles[i]["at"] = best
	_bubbles[i]["air"] = 1.0
	_bubbles[i]["left"] = 0.0
	if Look.can_draw():
		_drop(i)
		_bubbles[i]["node"] = Bubble.make(game, best, size)


func _drop(i: int) -> void:
	if is_instance_valid(_bubbles[i]["node"]):
		(_bubbles[i]["node"] as Node).queue_free()
	_bubbles[i]["node"] = null


func _pop_all() -> void:
	for i in _bubbles.size():
		_drop(i)
	_bubbles.clear()


func _size(bubble: Dictionary) -> float:
	return float(spec["radius"]) * (0.5 + 0.5 * float(bubble["air"])) if bubble["wait"] <= 0.0 else 0.0


func inside(p: Vector3, less: float = 0.0) -> bool:
	return _bubbles.any(func(b: Dictionary) -> bool: return b["wait"] <= 0.0 and Shapes.flat_distance(b["at"], p) <= _size(b) - less)


func active() -> float:
	return float(spec["hold"]) * foe.pace


func _beat() -> float:
	return float(spec["beat"]) * foe.pace


func cue(on: bool) -> void:
	super(on)
	marks[0].material_overlay = null
	_skin.set_shader_parameter("hot", 0.7 if on else 0.0)


func place_marks(progress: float) -> void:
	marks[0].position = Vector3(-foe.position.x, 0.045 - foe.position.y, -foe.position.z)
	_skin.set_shader_parameter("middle", Vector2.ZERO)
	_skin.set_shader_parameter("kind", 7)
	_skin.set_shader_parameter("progress", progress)
	var spots: Array = []
	for b in _bubbles:
		spots.append(Vector3(b["at"].x, b["at"].z, _size(b)))
		if is_instance_valid(b["node"]):
			(b["node"] as Bubble).swell(_size(b) / float(spec["radius"]), b["air"])
	_skin.set_shader_parameter("spot_count", spots.size())
	while spots.size() < 4:
		spots.append(Vector3.ZERO)
	_skin.set_shader_parameter("spots", spots)


func fire() -> void:
	_strike()


func during(delta: float) -> void:
	var game := foe.game
	for i in _bubbles.size():
		var b := _bubbles[i]
		if b["wait"] > 0.0:
			b["wait"] -= delta
			if b["wait"] <= 0.0:
				b["wait"] = 0.0
				# 이어서 갈 수 있게, 남은 방울 가운데 가장 가까운 것의 곁에 솟는다
				var near: Vector3 = b["at"]
				var gap := INF
				for other in _bubbles:
					if other["wait"] <= 0.0 and not is_same(other, b) and Shapes.flat_distance(other["at"], b["at"]) < gap:
						gap = Shapes.flat_distance(other["at"], b["at"])
						near = other["at"]
				_rise(i, near, 4.0)
			continue
		var used := [false]
		game.each(func() -> void:
			if Shapes.flat_distance(b["at"], game.hero.position) <= _size(b) + game.hero.radius * 0.5:
				used[0] = true)
		if used[0]:
			b["air"] = maxf(float(b["air"]) - delta / (float(spec["life"]) * foe.pace), 0.0)
		b["left"] = 0.0 if used[0] or float(b["air"]) >= 0.7 else float(b["left"]) + delta
		if b["air"] <= 0.0 or b["left"] >= LEAVE:
			b["wait"] = AGAIN
			_drop(i)
			game.feedback.puff(b["at"] + Vector3(0, 0.6, 0), 2.0, TONE)
			game.sfx.play("ring")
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
		if not inside(game.hero.position, -game.hero.radius * 0.5):
			hurt(foe.position))
	game.feedback.shake(0.18, 0.18)
	game.sfx.play("shock")
	StrikeLine.fill(game, func(at: Vector3) -> bool: return not inside(at, -0.9), "water")


func stop() -> void:
	super()
	_pop_all()
	if _gloomy:
		_gloomy = false
		Gloom.lift(foe.game)


func beat_no() -> int:
	return _beaten


func lands_in() -> float:
	if inside(foe.game.hero.position):
		return INF
	return _left() if foe.attack == Enemy.Attack.WINDUP else maxf(_beat() * _beaten - foe.attack_time, 0.0)


## 공기가 넉넉한 방울로. 방금 짓눌렀을 때 옮겨 간다
func refuge(p: Vector3) -> Vector3:
	var fresh := foe.attack == Enemy.Attack.ACTIVE and _beat() * _beaten - foe.attack_time > _beat() * 0.55
	for b in _bubbles:
		if b["wait"] <= 0.0 and Shapes.flat_distance(b["at"], p) <= _size(b) - 0.35 and (float(b["air"]) * float(spec["life"]) > float(spec["beat"]) + 0.25 or not fresh):
			return Vector3.INF
	# 곧 짓누를 때면 옮기지 않고 있던 방울의 가운데로 들어간다
	for b in _bubbles:
		if not fresh and b["wait"] <= 0.0 and Shapes.flat_distance(b["at"], p) <= _size(b) + 0.3 and float(b["air"]) * float(spec["life"]) * foe.pace > _beat() * _beaten - foe.attack_time + 0.1:
			return b["at"]
	var best := Vector3.INF
	var top := -INF
	var full := _bubbles.any(func(b: Dictionary) -> bool: return b["wait"] <= 0.0 and float(b["air"]) >= 0.6)
	for b in _bubbles:
		if b["wait"] > 0.0 or full and float(b["air"]) < 0.6:
			continue
		var score := 3.0 * float(b["air"]) - Shapes.flat_distance(b["at"], p)
		if score > top:
			top = score
			best = b["at"]
	return best


## 공기 방울 하나. 보이기만 한다
class Bubble extends Node3D:
	var _clock: float = 0.0
	var _want: float = 1.0
	var _air: float = 1.0

	static func make(game: Game, at: Vector3, size: float) -> Bubble:
		var out := Bubble.new()
		game.add_child(out)
		out.position = at
		var dome := MapParts.extra("ohsone", "prop_air_bubble")
		if dome != null:
			# 반지름 1m로 만든 것을 크기에 맞춘다
			dome.scale = Vector3.ONE * size
		else:
			dome = Shapes.sphere(size, Color(0.7, 0.95, 1.0, 0.2))
			dome.material_override = Shapes.material(Color(0.7, 0.95, 1.0, 0.2), true)
			dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		out.add_child(dome)
		var vent := MapParts.extra("ohsone", "prop_air_vent")
		if vent != null:
			out.add_child(vent)
		var rim := Shapes.sector(size, 360.0, Color(0.8, 0.98, 1.0, 0.95), size - 0.14)
		rim.position.y = 0.08
		out.add_child(rim)
		var air := Plume.cubes(out, 22, 1.1, size * 0.8, Color(0.85, 1.0, 1.0), 0.6, 1.6, 0.12)
		air.gravity = Vector3(0, 2.6, 0)
		out.scale = Vector3.ONE * 0.05
		return out

	func swell(part: float, air: float) -> void:
		_want = part
		_air = air

	func _process(delta: float) -> void:
		_clock += delta
		# 공기가 얼마 남지 않으면 떨린다
		var shiver := 0.05 * sin(_clock * 34.0) if _air < 0.35 else 0.02 * sin(_clock * 4.0)
		scale = scale.lerp(Vector3.ONE * (_want + shiver), minf(delta * 12.0, 1.0))
