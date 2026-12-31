extends FoeAttack
## 신악 방울춤: 방의 가운데로 가서 방울을 울리며 칠 곳의 차례를 먼저 짚어 주고, 같은 차례로 박자에 맞춰 친다.
## calls(몇 번), show(짚어 주는 간격), beat(치는 간격), radius(가까운 곳의 반지름)

enum Part { NEAR, FAR, LEFT, RIGHT }

const GOLD := Color(1.0, 0.8, 0.35)
## 다 짚어 준 뒤 첫 박까지는 치는 간격보다 이만큼 더 길다
const BREATH := 0.35

var _calls: Array[int] = []
var _home: Vector3 = Vector3.ZERO
var _from: Vector3 = Vector3.ZERO
var _done: int = 0
var _rung: int = 0
var _skin: ShaderMaterial


func build() -> void:
	_skin = ShaderMaterial.new()
	_skin.shader = load("res://scripts/look/bells.gdshader")
	_skin.set_shader_parameter("tint", color(1.0))
	add_mark(Shapes.instance(PlaneMesh.new(), _skin))


func begin() -> void:
	var game := foe.game
	if Arena.floor != null:
		marks[0].mesh = Arena.floor.mesh()
	else:
		(marks[0].mesh as PlaneMesh).size = Arena.half * 2.0
	_done = 0
	_rung = 0
	_from = foe.position
	_home = (foe as Boss).awake_home() if foe is Boss else foe.position
	_calls.clear()
	while _calls.size() < int(spec["calls"]):
		var next := game.fight_rng.randi_range(0, 3)
		# 같은 곳을 잇달아 치지 않는다. 세 번째까지는 가까운 곳과 먼 곳이 한 번씩은 나온다
		if _calls.is_empty() or next != _calls[-1]:
			_calls.append(next)
	if not (Part.NEAR in _calls.slice(0, 3)):
		_calls[1] = Part.NEAR
	if not (Part.FAR in _calls.slice(0, 3)):
		_calls[2 if _calls[1] == Part.NEAR else 1] = Part.FAR


func _show() -> float:
	return float(spec["show"]) * foe.pace


func _beat() -> float:
	return float(spec["beat"]) * foe.pace


func windup() -> float:
	return _show() * int(spec["calls"]) + _beat() + BREATH * foe.pace


func active() -> float:
	return super.active() + _beat() * (int(spec["calls"]) - 1)


func aim() -> void:
	foe.position = _from.lerp(Vector3(_home.x, foe.position.y, _home.z), smoothstep(0.0, 0.5, foe.attack_time))


func cue(on: bool) -> void:
	super(on)
	marks[0].material_overlay = null
	_skin.set_shader_parameter("hot", 1.0 if on else 0.0)


func _lay(kind: int, progress: float) -> void:
	marks[0].position = Vector3(-foe.position.x, 0.045 - foe.position.y, -foe.position.z)
	_skin.set_shader_parameter("middle", Vector2(_home.x, _home.z))
	_skin.set_shader_parameter("radius", float(spec["radius"]))
	_skin.set_shader_parameter("kind", kind)
	_skin.set_shader_parameter("progress", progress)


func place_marks(_progress: float) -> void:
	var now := foe.attack_time
	var at := floori(now / _show())
	var telling := at < _calls.size()
	_skin.set_shader_parameter("shown", _calls[at] if telling else -1)
	_skin.set_shader_parameter("glow", 1.0 - fposmod(now, _show()) / _show() if telling else 0.0)
	var first := windup() - now
	_lay(_calls[0] if first <= _beat() else -1, 1.0 - clampf(first / _beat(), 0.0, 1.0))
	while telling and _rung <= at:
		_rung += 1
		_chime()


func _chime() -> void:
	var game := foe.game
	game.sfx.play("ring")
	if Look.can_draw():
		Plume.scatter(game, foe.position + Vector3(0, 2.4, 0), 14, 0.5, GOLD, 3.5, 0.12)
		game.feedback.hoop(foe.position, 1.6, GOLD)


func _in(part: int, p: Vector3) -> bool:
	match part:
		Part.NEAR:
			return Shapes.flat_distance(p, _home) <= float(spec["radius"])
		Part.FAR:
			return Shapes.flat_distance(p, _home) > float(spec["radius"])
		Part.LEFT:
			return p.x < _home.x
	return p.x >= _home.x


func fire() -> void:
	_strike()


func during(_delta: float) -> void:
	if _done >= _calls.size():
		return
	var left := _beat() * _done - foe.attack_time
	marks[0].visible = true
	_skin.set_shader_parameter("shown", -1)
	_lay(_calls[_done], 1.0 - clampf(left / _beat(), 0.0, 1.0))
	cue(left <= cue_lead() * foe.pace)
	if left <= Balance.EPS:
		_strike()


func _strike() -> void:
	stop()
	var game := foe.game
	var part := _calls[_done]
	_done += 1
	game.each(func() -> void:
		if _in(part, game.hero.position):
			hurt(foe.position))
	game.feedback.shake(0.24, 0.2)
	game.sfx.play("shock")
	_chime()
	if Voxel.ready():
		_flames(part)


## 친 곳 전체에서 여우불이 솟는다
func _flames(part: int) -> void:
	var game := foe.game
	var near: float = spec["radius"]
	if part <= Part.FAR:
		var rays := 9 if part == Part.NEAR else 14
		for i in rays:
			var dir := Vector3(sin(TAU * i / rays), 0, cos(TAU * i / rays))
			var wall := Arena.wall_length(_home, dir, 30.0)
			if part == Part.NEAR:
				StrikeLine.strike(game, _home + dir * 0.6, _home + dir * minf(near, wall), 0.7, "fox")
			elif wall > near + 0.5:
				StrikeLine.strike(game, _home + dir * near, _home + dir * wall, 1.0, "fox")
		return
	var way := -1.0 if part == Part.LEFT else 1.0
	for i in 8:
		var x := _home.x + way * (1.0 + 2.2 * i)
		if absf(x) > Arena.half.x:
			break
		var from := INF
		var to := -INF
		for t in range(-ceili(Arena.half.y), ceili(Arena.half.y) + 1):
			var at := Vector3(x, 0, t)
			if Shapes.flat_distance(Arena.clamp_walls(at, 0.0), at) < 0.05:
				from = minf(from, t)
				to = maxf(to, t)
		if to > from:
			StrikeLine.strike(game, Vector3(x, 0, from), Vector3(x, 0, to), 1.0, "fox")


func _wait(n: int) -> float:
	return windup() - foe.attack_time + _beat() * n if foe.attack == Enemy.Attack.WINDUP else _beat() * n - foe.attack_time


func lands_in() -> float:
	return _wait(_done) if _done < _calls.size() and _in(_calls[_done], foe.game.hero.position) else INF


func refuge(p: Vector3) -> Vector3:
	if _done >= _calls.size() or not _in(_calls[_done], p) or _wait(_done) > 1.6 * foe.pace:
		return Vector3.INF
	var out := Shapes.flat_dir(_home, p, Vector3.BACK)
	var near: float = spec["radius"]
	match _calls[_done]:
		Part.NEAR:
			# 벽에 막히지 않는 쪽으로 나간다
			for i in 8:
				var way := out.rotated(Vector3.UP, PI * 0.25 * ceili(i * 0.5) * (1.0 if i % 2 == 0 else -1.0))
				if Arena.wall_length(_home, way, 30.0) > near + 1.2:
					return _home + way * (near + 0.9)
			return Vector3.INF
		Part.FAR:
			return _home + out * (near - 0.9)
		Part.LEFT:
			return Vector3(_home.x + 0.8, 0, p.z)
	return Vector3(_home.x - 0.8, 0, p.z)
