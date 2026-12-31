extends Gimmick
## 밀물: 바깥의 바다가 한쪽에서 차올라 방의 일부를 잠시 덮는다. side(바다가 들어오는 쪽), reach(들어오는 깊이), first(처음 들어오기까지)
## 잠긴 곳에서는 물에 빠져 점점 느려지다 익사한다(terrain.gd). 물이 들어오고 나갈 때 그쪽으로 떠밀린다

const QUIET := 7.0
const WARN := 1.6
const RISE := 1.4
const STAY := 6.0
const FALL := 1.6
const PERIOD := QUIET + WARN + RISE + STAY + FALL
const PUSH_IN := 2.4
const PUSH_OUT := 1.8

var side: Vector3 = Vector3.RIGHT
var _sheet: MeshInstance3D
var _mat: ShaderMaterial
var _wave: Wave
var _round: int = 0


func build() -> void:
	side = spec["side"]
	clock = QUIET - float(spec.get("first", 3.0))
	if not Look.can_draw():
		return
	_mat = Gimmick.paint("flood")
	if spec.has("tone"):
		_mat.set_shader_parameter("tone", spec["tone"])
	_sheet = MeshInstance3D.new()
	_sheet.mesh = _shape()
	_sheet.material_override = _mat
	_sheet.position.y = 0.045
	_sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_sheet.visible = false
	add_child(_sheet)
	_wave = Wave.make(_across(), 0.75, spec.get("tone", Color(0, 0, 0, 0)))
	_wave.visible = false
	add_child(_wave)


## 물가의 반너비
func _across() -> float:
	return maxf(Arena.half.x, Arena.half.y)


## 방의 바닥 모양 그대로(뚫린 곳은 비운다)
func _shape() -> Mesh:
	if Arena.floor != null:
		return Arena.floor.mesh()
	var flat := PlaneMesh.new()
	flat.size = Arena.half * 2.0
	return flat


func _phase() -> float:
	return fposmod(clock, PERIOD)


## 물이 들어온 정도 0~1
func level() -> float:
	var t := _phase() - QUIET - WARN
	if t <= 0.0:
		return 0.0
	if t < RISE:
		return smoothstep(0.0, 1.0, t / RISE)
	if t < RISE + STAY:
		return 1.0
	return 1.0 - smoothstep(0.0, 1.0, (t - RISE - STAY) / FALL)


func _edge() -> float:
	return absf(side.x) * Arena.half.x + absf(side.z) * Arena.half.y


## 물가의 자리: 방 가운데에서 바다 쪽으로 잰 거리
func front(at_level: float) -> float:
	return _edge() - float(spec["reach"]) * at_level


func wet(p: Vector3) -> bool:
	var now := level()
	return now > 0.0 and p.dot(side) > front(now)


func run(delta: float, on: bool) -> void:
	var turn := int(clock / PERIOD)
	if turn != _round:
		# 다음 밀물은 다른 쪽에서
		_round = turn
		var sides: Array[Vector3] = [Vector3.RIGHT, Vector3.LEFT, Vector3.BACK, Vector3.FORWARD]
		sides.erase(side)
		side = sides[game.terrain.rng.randi_range(0, 2)]
	var t := _phase() - QUIET
	if _sheet != null:
		_sheet.visible = on and t > 0.0
		_mat.set_shader_parameter("side", Vector2(side.x, side.z))
		_mat.set_shader_parameter("front", front(level()))
		_mat.set_shader_parameter("mark", front(1.0))
		_mat.set_shader_parameter("warn", clampf(t / WARN, 0.0, 1.0) if t < WARN + RISE else 0.0)
	if _wave != null:
		_wave.visible = on and t > WARN and t < WARN + RISE + 0.5
		if _wave.visible:
			_wave.put(side * front(level()), -side, 1.0 - smoothstep(WARN + RISE * 0.7, WARN + RISE + 0.5, t), front(level()))
	if not on or t <= WARN:
		return
	var push := Vector3.ZERO
	if t < WARN + RISE:
		push = -side * PUSH_IN
	elif t > WARN + RISE + STAY:
		push = side * PUSH_OUT
	game.each(func() -> void:
		if wet(game.hero.position) and not game.hero.dead:
			carry_hero(push * delta))
	for enemy in foes():
		if wet(enemy.position):
			carry_foe(enemy, push * delta)
