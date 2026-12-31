class_name ShipSet
extends StageSet
## 탐사선 내부의 2.5D 배경: 지붕을 걷어 낸 금속 선체. 함교, 장비실, 휴게실, 기관실.
## 강화한 것이 방 안에 실제로 쌓인다. 저장이 바뀌면 _contents만 새로 만든다. 기획은 studio/design/lobby.md

const WARM := Color(1.0, 0.74, 0.44)
const COOL := Color(0.3, 0.8, 1.0)
const RED := Color(1.0, 0.3, 0.3)
const GOLD := Color(1.0, 0.8, 0.4)
const DARK := Color(0.05, 0.06, 0.11)
## 보스 러시의 기둥: 지역의 순서대로
const RUSH := [Color(1.0, 0.4, 0.55), Color(0.3, 0.75, 1.0), Color(0.45, 0.95, 0.5), Color(1.0, 0.6, 0.25), Color(0.72, 0.5, 1.0)]
## 방마다 바닥 띠의 색: [자리, 색]
const ROOMS := [[Rect2(-7, -15, 14, 7), Color(0.3, 0.8, 1.0)], [Rect2(-14.6, -4.6, 9.8, 9.2), Color(1.0, 0.5, 0.36)], [Rect2(4.9, -4.6, 11.7, 9.2), Color(1.0, 0.74, 0.44)], [Rect2(-10.6, 8.6, 21.2, 4.2), Color(0.5, 0.9, 0.6)]]

## 무기 벽의 가운데와 쓸 수 있는 폭. 판은 이보다 양쪽으로 0.1m씩 넓다
const FORM_WALL := Vector2(-9.8, 8.4)

var _contents: Node3D = null
var _sign: int = 0
var _star: Node3D = null
var _globe: Node3D = null
var _core: Node3D = null
var _clock: float = 0.0
var _count: int = 0


var save: Save:
	get:
		return (game.host as Home).app.save


func build() -> void:
	super()
	_shell()
	_walls()
	_bridge()
	_armory()
	_lounge()
	_engine()
	_flush()
	_fill()
	_sparks(Color(0.7, 0.85, 1.0), 0.9, 18, Vector3(0, 1, 0), Vector3(14.0, 1.6, 13.0), 0.25)


func night() -> Environment:
	var e := dusk(Color(0.01, 0.03, 0.05), Color(0.6, 0.64, 0.82), Color(0.05, 0.12, 0.18))
	e.ambient_light_energy = 0.62
	e.fog_density = 0.0015
	e.fog_height = -30.0
	return e


func moon() -> Array:
	return [Vector3(-58, 30, 0), Color(0.82, 0.88, 1.0), 0.62]


func gate(_open: bool) -> Material:
	return light(COOL, 0.7)


func frame() -> StandardMaterial3D:
	return StarfallSet.tiles("metal")


func _process(delta: float) -> void:
	_clock += delta
	_count += 1
	if _count % 20 == 0 and _signature() != _sign:
		_fill()
		_sparks_once(game.hero.position)
	if _star != null:
		_star.rotation.y = _clock * 0.35
		_star.position.y = 1.95 + sin(_clock * 1.1) * 0.06
	if is_instance_valid(_globe):
		_globe.rotation.y = _clock * 0.6
	if _core != null:
		_core.rotation.y = _clock * 0.8
		_core.scale = Vector3.ONE * (1.0 + sin(_clock * 2.4) * 0.04)


# --- 선체 ---

## 방 바깥의 두꺼운 선체와 그 아래로 보이는 항구의 물
func _shell() -> void:
	_sheet(Array(_floor.outer), 0.0, MetalFloor.material())
	var wide: Array[PackedVector2Array] = Geometry2D.offset_polygon(_floor.outer, 2.6, Geometry2D.JOIN_MITER)
	var body: Array[PackedVector2Array] = Geometry2D.offset_polygon(wide[0], -1.2, Geometry2D.JOIN_MITER)
	_sheet(Array(body[0]), -0.12, hull())
	for i in body[0].size():
		var a := body[0][i]
		var b := body[0][(i + 1) % body[0].size()]
		var m := (a + b) * 0.5
		_box(Vector3(a.distance_to(b), 2.2, 0.2), Vector3(m.x, -1.2, m.y), hull(), -(b - a).angle())
		_box(Vector3(a.distance_to(b) + 0.1, 0.08, 0.14), Vector3(m.x, -0.08, m.y), light(COOL, 0.5), -(b - a).angle())
	for side: float in [-1.0, 1.0]:
		for i in 3:
			_box(Vector3(5.0, 0.5, 8.0 - i * 2.0), Vector3(side * (18.6 + i * 3.6), -1.4 - i * 0.2, 4.6 + i * 1.6), hull(), side * -0.2)
	for x: float in [-6.4, 0.0, 6.4]:
		_box(Vector3(3.6, 1.6, 2.4), Vector3(x, -1.0, 17.8), hull())
		_box(Vector3(2.7, 0.9, 0.3), Vector3(x, -1.0, 19.1), light(COOL, 1.8))
	var sea := MeshInstance3D.new()
	sea.mesh = PlaneMesh.new()
	(sea.mesh as PlaneMesh).size = Vector2(150, 130)
	sea.position = Vector3(0, -4.0, -6)
	var m := _liquid(PackedVector4Array(), false)
	m.set_shader_parameter("deep_tone", Vector3(0.0, 0.05, 0.065))
	m.set_shader_parameter("shore_tone", Vector3(0.0, 0.05, 0.065))
	m.set_shader_parameter("swirl_tone", Vector3(0.01, 0.1, 0.1))
	sea.material_override = m
	sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sea)


## 화면 뒤쪽 벽만 높고, 옆은 낮고, 앞은 문턱만 있다
func _walls() -> void:
	for i in _floor.outer.size():
		var a := _floor.outer[i]
		var b := _floor.outer[(i + 1) % _floor.outer.size()]
		var side := _side(a, b)
		var node: Node3D = side[0]
		var out: float = side[1]
		var way: Vector2 = side[2]
		var length := a.distance_to(b)
		var tall := 0.28
		if way.y < -0.5:
			tall = 1.35 if (a.y + b.y) * 0.5 > 3.0 else 2.6
		elif way.y < 0.5:
			tall = 0.9
		_box(Vector3(length + 0.44, tall, 0.4), Vector3(0, tall * 0.5, out * 0.22), MetalWall.material(), 0.0, node)
		_box(Vector3(length + 0.5, 0.1, 0.5), Vector3(0, tall, out * 0.22), StarfallSet.tiles("metal"), 0.0, node)
		_box(Vector3(length, 0.05, 0.05), Vector3(0, 0.12, out * -0.02), light(COOL, 0.9), 0.0, node)
		if tall > 2.0:
			_box(Vector3(length - 0.4, 0.07, 0.05), Vector3(0, 2.3, out * -0.02), light(WARM, 1.1), 0.0, node)


# --- 방 ---

func _stripes(area: Rect2, tone: Color, power: float) -> void:
	var c := area.get_center()
	for side: float in [-1.0, 1.0]:
		_pile(Vector3(area.size.x, 0.014, 0.08), Vector3(c.x, 0.01, c.y + side * area.size.y * 0.5), light(tone, power))
		_pile(Vector3(0.08, 0.014, area.size.y), Vector3(c.x + side * area.size.x * 0.5, 0.01, c.y), light(tone, power))


func _bridge() -> void:
	# 앞 유리
	for i in 5:
		_pile(Vector3(1.4, 1.2, 0.08), Vector3((i - 2) * 1.56, 1.45, -15.98), light(Color(0.16, 0.5, 0.7), 0.8))
	for side: float in [-1.0, 1.0]:
		for i in 3:
			var at := Vector3(side * (4.9 + i * 1.1), 1.4, -15.02 + i * 1.1)
			_pile(Vector3(1.1, 1.0, 0.08), at, light(Color(0.16, 0.5, 0.7), 0.7), side * -PI * 0.25)
		# 조종석과 계기판
		_pile(Vector3(1.3, 0.8, 0.8), Vector3(side * 2.9, 0.4, -12.2), frame())
		_pile(Vector3(1.1, 0.06, 0.6), Vector3(side * 2.9, 0.85, -12.2), light(COOL, 1.2), 0.0, 0.3)
		_pile(Vector3(0.8, 0.5, 0.8), Vector3(side * 2.9, 0.25, -11.0), flat(Color(0.18, 0.2, 0.34)))
		_pile(Vector3(0.8, 0.9, 0.18), Vector3(side * 2.9, 0.8, -10.6), flat(Color(0.22, 0.25, 0.42)))
	_lamp(Vector3(0, 2.6, -12.4), COOL, 1.6, 8.0)
	_lamp(Vector3(-5.6, 2.2, -9.4), Color(0.5, 0.6, 1.0), 1.1, 5.0)
	_lamp(Vector3(5.8, 2.2, -9.6), RED, 0.9, 5.0)
	_lamp(Vector3(0, 2.4, -3.4), WARM, 1.1, 6.0)
	_lamp(Vector3(0, 2.4, 3.6), WARM, 1.1, 6.0)


func _armory() -> void:
	_pile(Vector3(8.6, 0.24, 0.9), Vector3(-9.8, 0.12, -4.4), frame())
	_pile(Vector3(8.6, 2.2, 0.12), Vector3(-9.8, 1.2, -4.78), flat(DARK))
	# 작업대
	_pile(Vector3(3.2, 0.7, 0.9), Vector3(-7.0, 0.35, 4.3), frame())
	_pile(Vector3(3.3, 0.08, 1.0), Vector3(-7.0, 0.74, 4.3), flat(Color(0.34, 0.24, 0.18)))
	for i in 4:
		_pile(Vector3(0.12, 0.1, 0.5 + (i % 2) * 0.2), Vector3(-8.2 + i * 0.7, 0.82, 4.3), light(WARM, 0.5) if i == 1 else StarfallSet.tiles("metal"), i * 0.7)
	# 수련용 표적
	_pile(Vector3(0.9, 0.16, 0.9), Vector3(-13.9, 0.08, -1.0), frame())
	_pile(Vector3(0.2, 1.8, 0.2), Vector3(-13.9, 0.9, -1.0), frame())
	_pile(Vector3(0.7, 0.8, 0.5), Vector3(-13.9, 1.1, -1.0), flat(Color(0.5, 0.36, 0.28)))
	for x: float in [-13.0, -10.0]:
		_pile(Vector3(2.6, 0.03, 3.0), Vector3(x, 0.015, 1.2), flat(Color(0.2, 0.1, 0.13)))
	_lamp(Vector3(-10.0, 2.6, -2.4), Color(1.0, 0.62, 0.44), 1.5, 7.0)
	_lamp(Vector3(-9.6, 2.4, 2.8), Color(1.0, 0.7, 0.5), 0.9, 6.0)


func _lounge() -> void:
	for item: Array in [[7.2, 4.2], [13.2, 5.0]]:
		_pile(Vector3(item[1], 2.1, 0.16), Vector3(item[0], 1.05, -4.76), flat(Color(0.2, 0.14, 0.13)))
		for row in 4:
			_pile(Vector3(item[1], 0.08, 0.7), Vector3(item[0], 0.16 + row * 0.56, -4.42), painted(Color(0.42, 0.29, 0.22), 62))
		for side: float in [-1.0, 1.0]:
			_pile(Vector3(0.1, 2.0, 0.7), Vector3(item[0] + side * item[1] * 0.5, 1.0, -4.42), painted(Color(0.42, 0.29, 0.22), 62))
	# 양탄자, 탁자, 둘러앉는 의자
	_pile(Vector3(6.0, 0.02, 4.2), Vector3(10.4, 0.012, 0.5), flat(Color(0.2, 0.13, 0.24)))
	_pile(Vector3(5.6, 0.02, 3.8), Vector3(10.4, 0.018, 0.5), flat(Color(0.27, 0.17, 0.3)))
	_pile(Vector3(2.8, 0.1, 1.4), Vector3(10.4, 0.55, 0.4), painted(Color(0.5, 0.34, 0.25), 63))
	_pile(Vector3(2.2, 0.5, 0.9), Vector3(10.4, 0.25, 0.4), frame())
	for i in 4:
		_heap(Forms.lathe("cup", PackedVector2Array([Vector2(0, 0), Vector2(0.6, 0), Vector2(0.9, 0.3), Vector2(1.0, 1.0), Vector2(0.85, 1.0), Vector2(0.75, 0.6), Vector2(0, 0.6)]), 14), _put(Vector3(9.5 + i * 0.6, 0.6, 0.2 + (i % 2) * 0.4), Vector3(0.1, 0.19, 0.1)), flat(Color(0.86, 0.84, 0.8)))
	# 화분, 주방, 방송 자리
	_pile(Vector3(2.2, 0.5, 0.7), Vector3(6.2, 0.25, 4.45), painted(Color(0.42, 0.29, 0.22), 62))
	for i in 7:
		_heap(Forms.leaves(i % 3, 46, 0.42), _put(Vector3(5.35 + i * 0.28, 0.7 + (i % 2) * 0.16, 4.42), Vector3.ONE * (0.27 + (i % 3) * 0.05), i), Forms.foliage([Color(0.2, 0.46, 0.24), Color(0.3, 0.56, 0.28)][i % 2]))
	for i in 3:
		_grapes(Vector3(5.6 + i * 0.6, 0.72, 4.76), 1.0)
	_pile(Vector3(3.6, 0.8, 0.8), Vector3(9.7, 0.4, 4.4), frame())
	_pile(Vector3(3.7, 0.08, 0.9), Vector3(9.7, 0.84, 4.4), flat(Color(0.8, 0.78, 0.74)))
	for i in 2:
		_pile(Vector3(0.5, 0.34, 0.5), Vector3(8.9 + i * 0.8, 1.04, 4.4), flat(Color(0.7, 0.36, 0.24)))
		_pile(Vector3(0.36, 0.06, 0.36), Vector3(8.9 + i * 0.8, 0.9, 4.1), light(Color(1.0, 0.5, 0.2), 1.8))
	_pile(Vector3(3.4, 0.7, 0.8), Vector3(14.4, 0.35, 4.4), painted(Color(0.42, 0.29, 0.22), 62))
	_pile(Vector3(0.24, 0.24, 0.3), Vector3(13.4, 0.85, 4.3), light(RED, 2.0))
	_pile(Vector3(1.0, 0.6, 0.08), Vector3(14.5, 1.05, 4.5), light(Color(0.4, 0.7, 0.9), 1.0))
	_pile(Vector3(0.1, 0.5, 0.1), Vector3(15.6, 0.9, 4.3), StarfallSet.tiles("metal"))
	# 주크박스: 둥근 어깨의 나무 몸통, 색이 다른 빛의 관, 음반이 보이는 창
	_pile(Vector3(1.1, 1.3, 0.6), Vector3(10.0, 0.65, -4.4), painted(Color(0.42, 0.18, 0.16), 62))
	_pile(Vector3(0.86, 0.3, 0.6), Vector3(10.0, 1.42, -4.4), painted(Color(0.42, 0.18, 0.16), 62))
	_pile(Vector3(0.5, 0.18, 0.56), Vector3(10.0, 1.64, -4.4), painted(Color(0.42, 0.18, 0.16), 62))
	for side: float in [-1.0, 1.0]:
		_pile(Vector3(0.09, 1.2, 0.08), Vector3(10.0 + side * 0.46, 0.66, -4.08), light(Color(1.0, 0.36, 0.6), 2.0))
		_pile(Vector3(0.07, 1.1, 0.07), Vector3(10.0 + side * 0.34, 0.62, -4.07), light(Color(1.0, 0.78, 0.35), 1.8))
		_pile(Vector3(0.09, 0.26, 0.08), Vector3(10.0 + side * 0.36, 1.4, -4.08), light(Color(0.45, 0.85, 1.0), 2.0))
	_pile(Vector3(0.6, 0.09, 0.08), Vector3(10.0, 1.58, -4.08), light(Color(0.45, 0.85, 1.0), 2.0))
	_pile(Vector3(0.52, 0.42, 0.05), Vector3(10.0, 1.12, -4.08), light(Color(0.95, 0.85, 0.6), 0.9))
	_pile(Vector3(0.3, 0.3, 0.05), Vector3(10.0, 1.12, -4.04), flat(Color(0.06, 0.06, 0.09)), 0.0)
	_pile(Vector3(0.1, 0.1, 0.05), Vector3(10.0, 1.12, -4.01), light(Color(1.0, 0.36, 0.5), 1.4))
	for i in 3:
		_pile(Vector3(0.5, 0.05, 0.05), Vector3(10.0, 0.34 + i * 0.14, -4.08), flat(Color(0.75, 0.6, 0.35)))
	_lamp(Vector3(10.0, 1.3, -3.4), Color(1.0, 0.45, 0.6), 0.9, 3.4)
	# 트로피 선반
	for row in 2:
		_pile(Vector3(0.36, 0.5 + row * 0.5, 5.0), Vector3(16.22 + row * 0.36, 0.25 + row * 0.25, 0.0), painted(Color(0.42, 0.29, 0.22), 62))
	_lamp(Vector3(7.4, 2.4, -2.6), WARM, 1.4, 6.0)
	_lamp(Vector3(13.2, 2.4, -2.6), WARM, 1.4, 6.0)
	_lamp(Vector3(10.4, 2.2, 2.6), Color(1.0, 0.8, 0.6), 1.2, 7.0)


func _engine() -> void:
	# 가운데의 동력로
	for i in 8:
		_pile(Vector3(1.05, 0.5, 0.3), Vector3(0, 0.25, 9.6) + Vector3(0, 0, 1.15).rotated(Vector3.UP, i * PI * 0.25), frame(), i * PI * 0.25)
	_pile(Vector3(1.7, 0.2, 1.7), Vector3(0, 0.3, 9.6), light(COOL, 0.8))
	_core = Node3D.new()
	_core.position = Vector3(0, 1.35, 9.6)
	add_child(_core)
	_box(Vector3(0.7, 0.7, 0.7), Vector3.ZERO, light(Color(0.6, 0.95, 1.0), 2.2), 0.6, _core).rotation.x = 0.7
	for i in 4:
		_box(Vector3(0.18, 0.5, 0.18), Vector3(0, 0, 0.85).rotated(Vector3.UP, i * PI * 0.5), light(COOL, 1.6), 0.0, _core)
	_lamp(Vector3(0, 2.0, 9.6), COOL, 2.0, 7.5)
	for side: float in [-1.0, 1.0]:
		_lamp(Vector3(side * 7.0, 2.4, 10.4), Color(0.7, 0.95, 0.8), 1.2, 7.0)
		# 굵은 관
		for i in 3:
			_pile(Vector3(0.22, 0.22, 4.4), Vector3(side * (2.0 + i * 0.36), 0.05, 11.2), frame())
	_lamp(Vector3(0, 1.8, 13.4), WARM, 1.2, 4.5)


# --- 강화한 것: 저장이 바뀔 때마다 새로 채운다 ---

func _signature() -> int:
	var data := save.data
	return hash([data["recorder"], data["forms"], data["form"], data["keepsakes"].keys(), data["keepsake"], data["works"], data["goals"], data["contracts"], data["totals"].get("heat", 0), data["cafe"], data["bench"], data["rush"]["best"], data["rush"]["won"].size(), data["stats"]["wins"], data["album"]["foes"].size(), data["album"]["relics"].size()])


## 꾸밈의 단계(0~4): 공사와 기록기를 많이 할수록 배 전체가 화려해진다
static func grade(save: Save) -> int:
	var points := 0
	for id: String in Works.ALL:
		points += 2 if Works.owned(save, id) else 0
	for id: String in save.data["recorder"]:
		points += int(save.data["recorder"][id])
	@warning_ignore("integer_division")
	return clampi(points / 12, 0, 4)


func _fill() -> void:
	if _contents != null:
		_contents.queue_free()
	_contents = Node3D.new()
	add_child(_contents)
	_sign = _signature()
	var level := grade(save)
	for i in ROOMS.size():
		_stripes(ROOMS[i][0], ROOMS[i][1], 0.25 + level * 0.3)
	_corridor(level)
	_fill_star()
	_fill_contracts()
	_fill_rush()
	_fill_honors()
	_fill_forms()
	_fill_shelves()
	_fill_goals()
	_fill_works()
	_flush(_contents)
	for node: Node3D in [_star, _globe]:
		if is_instance_valid(node):
			carry(node)


## 복도: 처음에는 어두운 유도등만, 단계가 오르면 깃발과 별 바닥, 천장 빛줄
func _corridor(level: int) -> void:
	for side: float in [-1.0, 1.0]:
		_pile(Vector3(0.08, 0.016, 20.0), Vector3(side * 1.5, 0.012, -2.4), light(COOL, 0.3 + level * 0.35))
	if level >= 1:
		for i in 7:
			_pile(Vector3(0.5, 0.016, 0.08), Vector3(0, 0.012, -6.4 + i * 2.0), light(COOL, 1.0))
	if level >= 2:
		for x: float in [-6.6, 6.6]:
			_pile(Vector3(1.0, 1.7, 0.05), Vector3(x, 1.25, -11.9 - 0.1), flat(Color(0.13, 0.2, 0.5)), signf(x) * -PI * 0.25)
			_pile(Vector3(0.34, 0.34, 0.07), Vector3(x, 1.4, -11.95), light(GOLD, 1.0), signf(x) * -PI * 0.25)
	if level >= 3:
		for i in 4:
			_pile(Vector3(4.6, 0.02, 0.14), Vector3(0, 0.022, -9.2), light(GOLD, 0.9), i * PI * 0.25)
		for i in 10:
			_pile(Vector3.ONE * 0.13, Vector3(5.4 + i * 1.2, 2.45 + (i % 2) * 0.1, -4.5), light([WARM, Color(1.0, 0.5, 0.5), Color(0.5, 0.8, 1.0)][i % 3], 2.2))
	if level >= 4:
		for side: float in [-1.0, 1.0]:
			for i in 5:
				_pile(Vector3(0.12, 0.5, 0.12), Vector3(side * 2.8, 0.6, -6.2 + i * 0.9), light(GOLD, 1.5))
		_pile(Vector3(6.2, 0.022, 0.1), Vector3(10.4, 0.03, -1.6), light(GOLD, 1.0))
		_pile(Vector3(6.2, 0.022, 0.1), Vector3(10.4, 0.03, 2.6), light(GOLD, 1.0))


## 항해 기록기: 기록의 단계만큼 별이 늘어나는 입체 성도
func _fill_star() -> void:
	var total := 0
	for id: String in save.data["recorder"]:
		total += int(save.data["recorder"][id])
	_star = Node3D.new()
	_star.position = Vector3(-5.6, 1.95, -10.9)
	_contents.add_child(_star)
	var core := 0.16 + minf(total, 40.0) * 0.007
	_box(Vector3.ONE * core, Vector3.ZERO, light(GOLD, 1.6), 0.7, _star).rotation.x = 0.6
	var last := Vector3.ZERO
	for i in mini(total, 60):
		# 공의 겉면에 고르게 퍼지는 별
		var y := 1.0 - (i + 0.5) / 60.0 * 2.0
		var at := Vector3(sqrt(1.0 - y * y), y * 0.75, 0).rotated(Vector3.UP, i * 2.39996) * (0.62 + (i % 5) * 0.09)
		_box(Vector3.ONE * (0.07 if i % 6 != 0 else 0.12), at, light(Color(0.6, 0.75, 1.0) if i % 6 != 0 else GOLD, 1.8), 0.0, _star)
		if i % 6 != 0 and i > 0:
			var link := _box(Vector3(0.02, 0.02, last.distance_to(at)), (last + at) * 0.5, light(Color(0.35, 0.5, 0.95), 0.7), 0.0, _star)
			if absf((at - last).normalized().y) < 0.99:
				link.basis = Basis.looking_at(at - last)
		last = at
	@warning_ignore("integer_division")
	for i in mini(total / 12, 3):
		var ring := TorusMesh.new()
		ring.outer_radius = 1.12 + i * 0.16
		ring.inner_radius = ring.outer_radius - 0.03
		var node := Shapes.instance(ring, light(COOL, 1.2))
		node.rotation = Vector3(0.4 + i * 0.5, 0, 0.3 - i * 0.4)
		_star.add_child(node)


## 위험 항로 계약: 위험도만큼 붉은 불이 켜지는 계기판
func _fill_contracts() -> void:
	var heat := MetaRules.heat(save)
	var open := MetaRules.contracts_open(save)
	_pile(Vector3(2.2, 1.7, 0.14), Vector3(5.8, 1.25, -11.5), flat(DARK))
	_pile(Vector3(2.3, 0.08, 0.2), Vector3(5.8, 2.12, -11.5), light(RED, 1.6 if open else 0.2))
	for i in 20:
		_pile(Vector3(0.26, 0.2, 0.05), Vector3(4.96 + (i % 5) * 0.42, 0.68 + (i / 5) * 0.36, -11.4), light(RED, 2.4) if i < heat else flat(Color(0.2, 0.09, 0.11) if open else Color(0.1, 0.1, 0.13)))


## 보스 러시: 행성마다 하나씩 선 다섯 기둥. 그 행성의 보스를 모두 이긴 적이 있으면 꼭대기의 불이 켜지고, 챌린지 보스까지 이겼으면 금빛 테를 두른다
func _fill_rush() -> void:
	var book: Dictionary = save.data["rush"]
	var best := 0
	for hero: String in book["best"]:
		best = maxi(best, int(book["best"][hero]))
	_pile(Vector3(0.9, 0.2, 2.2), Vector3(-7.5, 0.1, -8.3), frame())
	_pile(Vector3(0.06, 0.05, 2.0), Vector3(-7.02, 0.22, -8.3), light(RED, 1.8))
	var need := 0
	for i in Regions.ALL.size():
		need += Regions.ALL[i]["bosses"].size()
		var at := Vector3(-7.5, 0, -9.14 + i * 0.42)
		var tall := 2.1 - i * 0.28
		_pile(Vector3(0.34, tall, 0.28), at + Vector3(0, tall * 0.5, 0), flat(DARK))
		_pile(Vector3(0.05, tall - 0.5, 0.12), at + Vector3(0.18, tall * 0.5 + 0.05, 0), light(RUSH[i], 1.6 if best >= need else 0.35))
		_pile(Vector3(0.42, 0.08, 0.34), at + Vector3(0, tall, 0), light(GOLD, 1.6) if book["won"].has(Challengers.OF[i]) else frame())
		_pile(Vector3.ONE * 0.24, at + Vector3(0, tall + 0.22, 0), light(RUSH[i], 2.4) if best >= need else flat(Color(0.2, 0.18, 0.24)), 0.7)
	_lamp(Vector3(-6.5, 1.8, -8.0), RED, 0.9, 3.2)


## 현황판의 화면(호감도만큼 막대가 자란다)과 훈장으로 얻은 전시물, 준비해 둔 커피
func _fill_honors() -> void:
	_pile(Vector3(1.2, 0.7, 0.5), Vector3(3.8, 0.35, -14.5), frame())
	_pile(Vector3(1.5, 1.0, 0.1), Vector3(3.8, 1.35, -14.7), flat(DARK))
	_pile(Vector3(1.4, 0.05, 0.12), Vector3(3.8, 1.86, -14.7), light(COOL, 1.6))
	var column := 0
	for who: String in Companions.AIDS:
		var tall := 0.08 + Companions.level(save, who) * 0.068
		var place := slot(column, Companions.AIDS.size(), 3.8, 1.38)
		_pile(Vector3(place[1] * 0.75, tall, 0.05), Vector3(place[0], 0.96 + tall * 0.5, -14.62), light(Portraits.color(who), 1.6))
		column += 1
	if Honors.has(save, "lantern"):
		for i in 4:
			_pile(Vector3(0.8 - i * 0.14, 0.5, 0.8 - i * 0.14), Vector3(-3.9, 0.25 + i * 0.5, -14.4), flat(Color(0.86, 0.87, 0.95) if i % 2 == 0 else Color(0.2, 0.32, 0.62)), i * 0.0)
		_pile(Vector3(0.4, 0.4, 0.4), Vector3(-3.9, 2.25, -14.4), light(Color(0.6, 0.85, 1.0), 3.0), PI * 0.25)
		_pile(Vector3(0.62, 0.1, 0.62), Vector3(-3.9, 2.5, -14.4), flat(Color(0.2, 0.32, 0.62)))
	if Honors.has(save, "sphere"):
		_pile(Vector3(0.7, 0.5, 0.7), Vector3(-7.2, 0.25, -8.2), frame())
		_globe = Node3D.new()
		_globe.position = Vector3(-7.2, 1.15, -8.2)
		_contents.add_child(_globe)
		for i in 3:
			var ring := TorusMesh.new()
			ring.outer_radius = 0.52 - i * 0.07
			ring.inner_radius = ring.outer_radius - 0.035
			var node := Shapes.instance(ring, light(Color(0.82, 0.88, 1.0), 0.9))
			node.rotation = Vector3(i * 1.05, 0, 0.5 + i * 0.7)
			_globe.add_child(node)
		_box(Vector3.ONE * 0.2, Vector3.ZERO, light(GOLD, 2.0), 0.7, _globe)
	if Honors.has(save, "ring_origin"):
		for i in 4:
			_pile(Vector3(1.5 if i % 2 == 0 else 0.9, 0.1, 0.1), Vector3(0, 3.0, -15.6), light(GOLD, 2.6), 0.0, 0.0)
		for i in 5:
			_pile(Vector3(0.12, 1.5 - absf(i - 2.0) * 0.55, 0.1), Vector3((i - 2) * 0.16, 3.0, -15.6), light(GOLD, 2.4))
	if Works.owned(save, "cafe"):
		_fill_cafe()
	_fill_bench(Works.owned(save, "bench"))
	if save.data["cafe"].get("brew", "") != "":
		_pile(Vector3(0.2, 0.24, 0.2), Vector3(10.6, 1.0, 4.2), flat(Color(0.9, 0.88, 0.84)))
		_pile(Vector3(0.15, 0.03, 0.15), Vector3(10.6, 1.13, 4.2), flat(Color(0.3, 0.17, 0.1)))
	if save.data["cafe"].get("kit", "") != "":
		_pile(Vector3(0.5, 0.36, 0.4), Vector3(11.1, 1.06, 4.4), painted(Color(0.5, 0.34, 0.25), 63))
		_pile(Vector3(0.52, 0.06, 0.1), Vector3(11.1, 1.1, 4.4), light(GOLD, 0.9))


## 카페를 지으면 주방 위에 줄무늬 차양과 간판, 커피 기계가 놓인다
func _fill_cafe() -> void:
	for i in 9:
		_pile(Vector3(0.42, 0.08, 0.9), Vector3(8.02 + i * 0.42, 2.05, 4.55), flat(Color(0.93, 0.88, 0.8) if i % 2 == 0 else Color(0.62, 0.27, 0.2)))
	for x: float in [7.9, 11.5]:
		_pile(Vector3(0.09, 2.0, 0.09), Vector3(x, 1.0, 4.9), painted(Color(0.42, 0.29, 0.22), 62))
	_pile(Vector3(1.0, 0.44, 0.08), Vector3(9.7, 2.36, 4.5), painted(Color(0.3, 0.19, 0.13), 62))
	_pile(Vector3(0.22, 0.2, 0.06), Vector3(9.66, 2.38, 4.56), light(Color(1.0, 0.82, 0.5), 2.0))
	_pile(Vector3(0.08, 0.1, 0.06), Vector3(9.82, 2.4, 4.56), light(Color(1.0, 0.82, 0.5), 2.0))
	_pile(Vector3(0.46, 0.56, 0.4), Vector3(8.25, 1.16, 4.5), StarfallSet.tiles("metal"))
	_pile(Vector3(0.3, 0.07, 0.06), Vector3(8.25, 1.3, 4.28), light(Color(1.0, 0.45, 0.3), 1.8))


## 장비 정비대: 들이기 전에는 천을 덮은 작업대, 들인 뒤에는 모루와 화로, 연장걸이. 맡겨 둔 것이 있으면 모루 위에서 빛난다
func _fill_bench(ready: bool) -> void:
	var at := Vector3(-7.8, 0, 0.2)
	_pile(Vector3(2.6, 0.6, 1.0), at + Vector3(0, 0.3, 0), frame())
	if not ready:
		_pile(Vector3(2.7, 0.1, 1.1), at + Vector3(0, 0.65, 0), flat(Color(0.5, 0.47, 0.42)))
		_pile(Vector3(1.0, 0.3, 0.6), at + Vector3(-0.3, 0.8, 0), flat(Color(0.56, 0.53, 0.47)))
		for side: float in [-1.0, 1.0]:
			_pile(Vector3(0.08, 0.4, 1.12), at + Vector3(side * 1.36, 0.45, 0), flat(Color(0.44, 0.41, 0.37)))
		return
	_pile(Vector3(2.7, 0.08, 1.1), at + Vector3(0, 0.64, 0), flat(Color(0.36, 0.25, 0.18)))
	# 모루
	_pile(Vector3(0.5, 0.2, 0.36), at + Vector3(0.1, 0.78, 0.05), flat(Color(0.2, 0.22, 0.3)))
	_pile(Vector3(1.1, 0.18, 0.46), at + Vector3(0.1, 0.96, 0.05), flat(Color(0.34, 0.38, 0.5)))
	_pile(Vector3(0.36, 0.12, 0.26), at + Vector3(-0.6, 0.97, 0.05), flat(Color(0.34, 0.38, 0.5)))
	# 화로
	_pile(Vector3(0.7, 0.7, 0.8), at + Vector3(-0.95, 1.0, -0.05), StarfallSet.tiles("metal"))
	_pile(Vector3(0.44, 0.3, 0.1), at + Vector3(-0.95, 0.96, 0.36), light(Color(1.0, 0.48, 0.16), 2.4))
	_pile(Vector3(0.24, 0.7, 0.24), at + Vector3(-0.95, 1.6, -0.2), frame())
	# 연장걸이
	_pile(Vector3(0.08, 1.5, 0.08), at + Vector3(0.9, 1.2, -0.42), frame())
	_pile(Vector3(0.08, 1.5, 0.08), at + Vector3(1.24, 1.2, -0.42), frame())
	_pile(Vector3(0.9, 0.08, 0.1), at + Vector3(0.95, 1.9, -0.42), frame())
	for i in 3:
		_pile(Vector3(0.07, 0.4, 0.07), at + Vector3(0.66 + i * 0.28, 1.64, -0.36), painted(Color(0.5, 0.34, 0.25), 63))
		_pile(Vector3(0.18, 0.12, 0.12), at + Vector3(0.66 + i * 0.28, 1.42, -0.36), StarfallSet.tiles("metal"))
	_pile(Vector3(0.7, 0.05, 0.05), at + Vector3(0.95, 0.72, 0.4), light(Color(0.4, 0.9, 1.0), 1.6))
	if not save.data["bench"].is_empty():
		_pile(Vector3(0.9, 0.06, 0.1), at + Vector3(0.1, 1.1, 0.05), light(GOLD, 2.0), 0.2)


## 폭이 정해진 벽이나 판을 사람 수만큼 나눈 칸: [가운데 x, 칸의 폭]. 모험가가 늘면 칸이 좁아질 뿐 밖으로 나가지 않는다
static func slot(index: int, count: int, middle: float, width: float) -> Array:
	var gap := width / count
	return [middle - width * 0.5 + (index + 0.5) * gap, gap]


## 무기 벽: 모험가마다 한 줄, 장비 형태 네 칸. 연 것만 걸리고, 강화할수록 길고 밝아진다
func _fill_forms() -> void:
	var column := 0
	for id: String in Heroes.ALL:
		var tone := Portraits.color(id)
		var place := slot(column, Heroes.ALL.size(), FORM_WALL.x, FORM_WALL.y)
		var x: float = place[0]
		var wide: float = place[1] / 0.95
		var any := false
		for row in 4:
			var form: String = Heroes.ALL[id]["forms"][row]
			var y := 2.02 - row * 0.5
			var level := MetaRules.form_level(save, form)
			if level <= 0:
				_pile(Vector3(0.6 * wide, 0.06, 0.04), Vector3(x, y, -4.7), flat(Color(0.13, 0.15, 0.22)))
				continue
			any = true
			var rank := MetaRules.form_rank(save, form)
			_pile(Vector3((0.5 + rank * 0.05) * wide, 0.1, 0.1), Vector3(x + 0.04 * wide, y, -4.62), light(tone, 0.6 + rank * 0.3), 0.0, 0.0)
			_pile(Vector3(0.1, 0.3, 0.14), Vector3(x - 0.24 * wide, y, -4.62), StarfallSet.tiles("metal"))
			if rank >= 3:
				_pile(Vector3(0.14, 0.14, 0.14), Vector3(x + (0.34 + rank * 0.02) * wide, y, -4.6), light(GOLD, 1.6), 0.8)
			if save.data["form"] == form:
				_pile(Vector3(0.88 * wide, 0.04, 0.06), Vector3(x, y - 0.2, -4.62), light(GOLD, 1.8))
				_pile(Vector3(0.88 * wide, 0.04, 0.06), Vector3(x, y + 0.2, -4.62), light(GOLD, 1.8))
		_pile(Vector3(0.7 * wide, 0.05, 0.3), Vector3(x, 0.27, -4.2), light(tone, 1.0) if any else flat(Color(0.13, 0.15, 0.22)))
		column += 1


## 소지품 선반(가진 것마다 준 사람의 색)과 탐사 기록 책장(만난 적과 찾은 유물만큼 책이 꽂힌다)
func _fill_shelves() -> void:
	var i := 0
	@warning_ignore("integer_division")
	var each := (Keepsakes.ALL.size() + 2) / 3
	for id: String in Keepsakes.ALL:
		@warning_ignore("integer_division")
		var at := Vector3(5.4 + (i % each) * 3.63 / (each - 1), 0.34 + (2 - i / each) * 0.56, -4.3)
		i += 1
		if not save.data["keepsakes"].has(id):
			continue
		var tone := Portraits.color(Keepsakes.ALL[id]["giver"])
		var level := int(save.data["keepsakes"][id].get("level", 1))
		_pile(Vector3.ONE * (0.18 + level * 0.03), at, light(tone, 0.4 + level * 0.4), i)
		if level > 1:
			_pile(Vector3(0.3, 0.05, 0.3), at - Vector3(0, 0.12, 0), light(GOLD, 0.6))
		if save.data["keepsake"] == id:
			_pile(Vector3(0.06, 0.4, 0.06), at + Vector3(0.17, 0.06, 0.1), light(GOLD, 2.0))
	var foes: int = save.data["album"]["foes"].size()
	var relics: int = save.data["album"]["relics"].size()
	@warning_ignore("integer_division")
	var books := mini(foes * 2 + relics / 2, 81)
	var maker := RandomNumberGenerator.new()
	maker.seed = 8
	for n in books:
		var tall := maker.randf_range(0.28, 0.42)
		_pile(Vector3(0.13, tall, 0.4), Vector3(10.9 + (n % 27) * 0.172, 0.2 + (2 - n / 27) * 0.56 + tall * 0.5, -4.4),
			flat([Color(0.55, 0.24, 0.24), Color(0.24, 0.36, 0.6), Color(0.66, 0.52, 0.26), Color(0.26, 0.46, 0.36), Color(0.44, 0.3, 0.56)][maker.randi_range(0, 4)]))


## 이룬 목표마다 트로피 하나
func _fill_goals() -> void:
	var i := 0
	for id: String in Goals.ALL:
		var at := Vector3(16.22 + (i / 11) * 0.36, 0.5 + (i / 11) * 0.5, -2.2 + (i % 11) * 0.44)
		i += 1
		if not save.data["goals"].has(id):
			_pile(Vector3(0.22, 0.04, 0.22), at + Vector3(0, 0.02, 0), flat(Color(0.15, 0.12, 0.13)))
			continue
		_pile(Vector3(0.22, 0.1, 0.22), at + Vector3(0, 0.05, 0), flat(Color(0.2, 0.15, 0.14)))
		_pile(Vector3(0.08, 0.16, 0.08), at + Vector3(0, 0.17, 0), light(GOLD, 0.7))
		_pile(Vector3(0.24, 0.2, 0.24), at + Vector3(0, 0.33, 0), light(GOLD, 0.9), i)


## 기관실: 공사를 마칠 때마다 기계 하나가 제자리에 놓인다. 빈자리는 바닥의 표시만
func _fill_works() -> void:
	var i := 0
	for id: String in Works.ALL:
		if id in Works.AWAY:
			continue
		var at := Ship.work_spot(i)
		i += 1
		if not Works.owned(save, id):
			for side: float in [-1.0, 1.0]:
				_pile(Vector3(0.9, 0.03, 0.05), at + Vector3(0, 0.02, side * 0.36), light(Color(0.35, 0.42, 0.55), 0.3))
				_pile(Vector3(0.05, 0.03, 0.72), at + Vector3(side * 0.45, 0.02, 0), light(Color(0.35, 0.42, 0.55), 0.3))
			continue
		_pile(Vector3(1.0, 0.14, 0.8), at + Vector3(0, 0.07, 0), frame())
		for part: Array in _machine(id):
			_pile(part[0], at + part[1], part[2], part[3] if part.size() > 3 else 0.0)


## [크기, 자리, 재질, 돌린 각도]
func _machine(id: String) -> Array:
	var metal := StarfallSet.tiles("metal")
	match id.get_slice("_", 0):
		"fountain":
			var n := int(id.get_slice("_", 1))
			return [[Vector3(0.6, 0.7 + n * 0.12, 0.5), Vector3(0, 0.5 + n * 0.06, 0), light(Color(0.35, 0.95, 0.85), 1.2)], [Vector3(0.74, 0.14, 0.62), Vector3(0, 0.98 + n * 0.12, 0), metal], [Vector3(0.1, 0.9, 0.1), Vector3(0.38, 0.5, 0.2), metal]]
		"purified", "holy":
			var tone := light(Color(0.4, 0.8, 1.0) if id == "purified" else GOLD, 1.3)
			return [[Vector3(0.3, 0.9, 0.3), Vector3(-0.2, 0.55, 0), metal, 0.4], [Vector3(0.3, 0.9, 0.3), Vector3(0.2, 0.55, 0), metal, 0.4], [Vector3(0.6, 0.12, 0.34), Vector3(0, 0.72, 0.02), tone]]
		"chest":
			var n := int(id.get_slice("_", 1))
			var out: Array = []
			for k in n:
				out.append([Vector3(0.7 - k * 0.1, 0.38, 0.5), Vector3(0, 0.34 + k * 0.4, 0), painted(Color(0.7, 0.42, 0.2), 64), k * 0.2])
				out.append([Vector3(0.72 - k * 0.1, 0.06, 0.52), Vector3(0, 0.38 + k * 0.4, 0), light(GOLD, 1.0), k * 0.2])
			return out
		"urns":
			var out: Array = []
			for k in int(id.get_slice("_", 1)) * 3:
				out.append([Vector3(0.24, 0.09, 0.24), Vector3((k % 3 - 1) * 0.28, 0.2 + (k / 3) * 0.12, (k % 2) * 0.16 - 0.08), light(GOLD, 0.8), k])
			return out
		"keepsake":
			return [[Vector3(0.7, 0.9, 0.3), Vector3(0, 0.55, -0.1), painted(Color(0.42, 0.29, 0.22), 62)], [Vector3(0.18, 0.18, 0.18), Vector3(-0.18, 0.65, 0.1), light(Color(0.7, 0.5, 0.95), 1.4)], [Vector3(0.18, 0.18, 0.18), Vector3(0.18, 0.65, 0.1), light(Color(0.95, 0.5, 0.6), 1.4)]]
		"desk":
			return [[Vector3(0.9, 0.5, 0.6), Vector3(0, 0.35, 0), metal], [Vector3(0.8, 0.5, 0.04), Vector3(0, 0.95, 0), light(Color(0.35, 0.6, 1.0), 1.2)]]
		"dark":
			return [[Vector3(0.7, 0.3, 0.6), Vector3(0, 0.28, 0), metal], [Vector3(0.4, 0.6, 0.4), Vector3(0, 0.75, 0), light(Color(0.95, 0.35, 0.45), 1.8), 0.7]]
		"card":
			return [[Vector3(0.7, 0.7, 0.5), Vector3(0, 0.45, 0), metal], [Vector3(0.44, 0.28, 0.05), Vector3(0, 0.6, 0.27), light(Color(0.6, 1.0, 0.7), 1.6)], [Vector3(0.24, 0.24, 0.24), Vector3(0, 0.98, 0), light(Color(0.95, 0.95, 1.0), 0.9), 0.6]]
		"part":
			return [[Vector3(0.7, 0.8, 0.5), Vector3(0, 0.5, 0), painted(Color(0.3, 0.42, 0.36), 65)], [Vector3(0.34, 0.34, 0.08), Vector3(0, 0.62, 0.27), light(GOLD, 1.3)]]
		"bean":
			return [[Vector3(0.6, 0.6, 0.5), Vector3(0, 0.44, 0), painted(Color(0.45, 0.28, 0.2), 66)], [Vector3(0.36, 0.3, 0.36), Vector3(0, 0.86, 0), metal, 0.7], [Vector3(0.3, 0.14, 0.05), Vector3(0, 0.4, 0.27), light(Color(1.0, 0.5, 0.2), 2.0)]]
		"boss":
			return [[Vector3(0.6, 0.4, 0.5), Vector3(0, 0.32, 0), metal], [Vector3(0.12, 0.7, 0.12), Vector3(-0.2, 0.8, 0), flat(Color(0.85, 0.8, 0.7)), 0.3], [Vector3(0.12, 0.7, 0.12), Vector3(0.2, 0.8, 0), flat(Color(0.85, 0.8, 0.7)), 0.3], [Vector3(0.4, 0.1, 0.05), Vector3(0, 0.34, 0.27), light(RED, 1.8)]]
		"sealed":
			return [[Vector3(0.14, 1.1, 0.3), Vector3(-0.36, 0.65, 0), metal], [Vector3(0.14, 1.1, 0.3), Vector3(0.36, 0.65, 0), metal], [Vector3(0.6, 0.95, 0.06), Vector3(0, 0.6, 0), light(Color(0.65, 0.35, 1.0), 1.5)]]
		"extreme":
			return [[Vector3(0.5, 0.5, 0.5), Vector3(0, 0.38, 0), metal], [Vector3(0.8, 0.5, 0.05), Vector3(0, 0.95, 0), light(RED, 1.2)], [Vector3(0.1, 0.4, 0.1), Vector3(0, 0.7, -0.05), metal]]
	return [[Vector3(0.6, 0.7, 0.5), Vector3(0, 0.45, 0), metal]]


## 새것이 놓일 때의 반짝임
func _sparks_once(at: Vector3) -> void:
	for i in 8:
		game.feedback.spark(at + Vector3(sin(i * 0.8) * 0.8, 0.6 + (i % 3) * 0.5, cos(i * 0.8) * 0.8), GOLD)
	game.sfx.play("reward")


# --- 장치 ---

func dress(prop: Prop) -> Node3D:
	var root := Node3D.new()
	match prop.data.get("id", ""):
		"depart":
			root.add_child(console(prop.color, true))
			root.position.z = -0.7
		"works":
			root.add_child(console(prop.color, false))
		"recorder":
			root.position.z = -0.7
			root.add_child(Shapes.instance(_cube(Vector3(1.8, 0.3, 1.4)), StarfallSet.tiles("metal"), Vector3(0, 0.15, 0)))
			root.add_child(Shapes.instance(_cube(Vector3(1.2, 0.5, 0.9)), StarfallSet.tiles("metal"), Vector3(0, 0.5, 0)))
			root.add_child(Shapes.instance(_cube(Vector3(0.9, 0.05, 0.7)), light(prop.color, 1.8), Vector3(0, 0.78, 0)))
		"leave":
			root.add_child(Shapes.instance(_cube(Vector3(2.4, 0.04, 1.3)), light(prop.color, 0.7), Vector3(0, 0.02, 0.2)))
			for i in 4:
				root.add_child(Shapes.instance(_cube(Vector3(2.2, 0.05, 0.14)), StarfallSet.tiles("metal"), Vector3(0, 0.03, -0.3 + i * 0.34)))
		_:
			root.add_child(Shapes.instance(_cube(Vector3(1.6, 0.04, 0.1)), light(prop.color, 1.6), Vector3(0, 0.03, 0)))
	return root


## 장치 하나: 금속 받침과 비스듬한 화면. 화면의 색으로 무엇인지 구별한다
static func console(color: Color, big: bool) -> Node3D:
	var root := Node3D.new()
	var wide := 2.0 if big else 1.3
	root.add_child(Shapes.instance(_cube(Vector3(wide + 0.3, 0.16, 1.2)), StarfallSet.tiles("metal"), Vector3(0, 0.08, 0)))
	root.add_child(Shapes.instance(_cube(Vector3(wide, 0.75, 0.7)), StarfallSet.tiles("metal"), Vector3(0, 0.45, -0.05)))
	var screen := Shapes.instance(_cube(Vector3(wide - 0.16, 0.08, 0.72)), light(color, 1.7), Vector3(0, 0.95, 0.05))
	screen.rotation_degrees.x = 38.0
	root.add_child(screen)
	for i in 3:
		root.add_child(Shapes.instance(_cube(Vector3(0.16, 0.1, 0.06)), light(color.lightened(0.4), 1.6), Vector3((i - 1) * 0.3, 0.4, 0.32)))
	if big:
		# 출발 장치: 양쪽 기둥 사이에 빛의 고리
		for side: float in [-1.0, 1.0]:
			root.add_child(Shapes.instance(_cube(Vector3(0.3, 2.3, 0.4)), StarfallSet.tiles("metal"), Vector3(side * 1.5, 1.15, -0.4)))
			root.add_child(Shapes.instance(_cube(Vector3(0.1, 1.7, 0.06)), light(color, 2.4), Vector3(side * 1.5, 1.2, -0.17)))
		root.add_child(Shapes.instance(_cube(Vector3(3.3, 0.26, 0.5)), StarfallSet.tiles("metal"), Vector3(0, 2.4, -0.4)))
	var lamp := OmniLight3D.new()
	lamp.light_color = color
	lamp.light_energy = 1.3
	lamp.omni_range = 3.2
	lamp.position = Vector3(0, 1.4, 0.8)
	root.add_child(lamp)
	return root


static func _cube(size: Vector3) -> Mesh:
	return Forms.block(size)


static func hull() -> StandardMaterial3D:
	if not _mats.has("hull"):
		_mats["hull"] = _tiles(Color(0.24, 0.27, 0.38), Color(0.09, 0.1, 0.18), 2, 14, false)
	return _mats["hull"]
