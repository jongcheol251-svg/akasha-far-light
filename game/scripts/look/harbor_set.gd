class_name HarborSet
extends StageSet
## 모험가 동맹 본부의 항구: 주황빛 햇살, 에메랄드해, 붉은 숲과 푸른 숲, 산만 한 짐승. 기획은 studio/design/lobby.md

const CREAM := Color(0.83, 0.77, 0.66)
const ROOF := Color(0.13, 0.3, 0.46)
const GOLD := Color(1.0, 0.78, 0.36)
const NEON := Color(0.45, 0.8, 1.0)
const SEA := -0.5
## 배가 서 있는 곳
const DOCK := Vector3(25.4, 0.0, -9.8)
## 여기저기 서 있는 사람들: [그림, 자리]
const CROWD := [["traveller", Vector3(-2.6, 0, 6.6)], ["navigator", Vector3(30.2, 0, -1.7)], ["traveller", Vector3(-17.8, 0, 4.6)], ["cook", Vector3(5.4, 0, 13.2)], ["traveller", Vector3(7.0, 0, -5.4)], ["navigator", Vector3(-1.0, 0, -7.4)]]

var craft: ShipModel
var _people: Array[Array] = []
var _beasts: Array[Dictionary] = []
var _banner: Array[Node3D] = []
var _water_jets: Array[MeshInstance3D] = []
var _clock: float = 0.0


func night() -> Environment:
	var e := dusk(Color(0.98, 0.74, 0.5), Color(0.78, 0.76, 0.86), Color(1.0, 0.8, 0.6))
	e.ambient_light_energy = 0.72
	e.tonemap_exposure = 1.0
	e.fog_density = 0.0022
	e.fog_height = -20.0
	e.glow_intensity = 0.35
	e.ssao_intensity = 1.8
	return e


## K형 주계열성: 주황빛 햇살
func moon() -> Array:
	return [Vector3(-46, -38, 0), Color(1.0, 0.83, 0.62), 1.25]


func build() -> void:
	super()
	_ground()
	_edges()
	_head_office()
	_booths()
	_south()
	_forest()
	_training()
	_pier()
	_fountain()
	_beasts_far()
	_flush()
	for beast in _beasts:
		carry(beast["node"])
	for flag in _banner:
		carry(flag)
	for item: Array in CROWD:
		var dot := DotActor.still(item[0])
		add_child(dot)
		_people.append([dot, item[1]])
	_sparks(Color(1.0, 0.86, 0.62), 0.8, 26, Vector3(0, 2, 0), Vector3(30.0, 3.0, 16.0), 0.5)


func _process(delta: float) -> void:
	_clock += delta
	var camera := game.camera_rig.camera
	for item in _people:
		(item[0] as DotActor).stand(item[1], camera)
	for beast in _beasts:
		var beat: float = _clock * float(beast["pace"]) + float(beast["shift"])
		(beast["neck"] as Node3D).rotation.z = sin(beat) * 0.12
		(beast["node"] as Node3D).position = (beast["at"] as Vector3) + Vector3(sin(beat * 0.31) * float(beast["roam"]), sin(beat * 0.7) * 0.12, 0)
	for i in _banner.size():
		_banner[i].rotation.x = sin(_clock * 1.7 + i * 0.9) * 0.06
	for i in _water_jets.size():
		_water_jets[i].scale.y = 1.0 + sin(_clock * 6.0 + i * 2.1) * 0.12


# --- 땅과 바다 ---

static func plaza() -> StandardMaterial3D:
	if not _mats.has("plaza"):
		_mats["plaza"] = _tiles(Color(0.6, 0.53, 0.45), Color(0.4, 0.34, 0.29), 2, 41, true)
	return _mats["plaza"]


static func sand() -> StandardMaterial3D:
	if not _mats.has("sand"):
		_mats["sand"] = _soil(Color(0.78, 0.66, 0.46), Color(0.83, 0.72, 0.52), Color(0.88, 0.78, 0.6), 51)
	return _mats["sand"]


static func grass() -> StandardMaterial3D:
	if not _mats.has("grass"):
		_mats["grass"] = _soil(Color(0.2, 0.4, 0.22), Color(0.27, 0.48, 0.25), Color(0.36, 0.55, 0.28), 52)
	return _mats["grass"]


## 짚
static func straw() -> StandardMaterial3D:
	return painted(Color(0.82, 0.66, 0.36), 62)


static func moss() -> StandardMaterial3D:
	if not _mats.has("moss"):
		_mats["moss"] = _soil(Color(0.42, 0.17, 0.15), Color(0.52, 0.22, 0.17), Color(0.62, 0.3, 0.2), 53)
	return _mats["moss"]


static func wood() -> StandardMaterial3D:
	if not _mats.has("deck"):
		_mats["deck"] = _tiles(Color(0.55, 0.37, 0.24), Color(0.29, 0.18, 0.12), 4, 54, true)
	return _mats["deck"]


func _ground() -> void:
	# 뭍의 모래 → 풀 → 광장의 돌, 갑판, 선착장의 금속 순으로 얹는다
	var coast: Array = [Vector2(-80, -80), Vector2(18.4, -80), Vector2(18.4, -9), Vector2(16.8, -5.6), Vector2(16.8, 6.4), Vector2(14.6, 10), Vector2(13, 14.5), Vector2(9.6, 18.6), Vector2(2, 20.6),
		Vector2(-7, 19.4), Vector2(-14, 20.8), Vector2(-21, 17.4), Vector2(-28, 14.6), Vector2(-38, 16), Vector2(-80, 12)]
	_sheet(coast, -0.06, sand())
	_sheet([Vector2(-80, -80), Vector2(18.2, -80), Vector2(18.2, -9.4), Vector2(12.0, -8.0), Vector2(-15.4, -5.0), Vector2(-15.4, 8.4), Vector2(-22, 9.6), Vector2(-31, 10.4), Vector2(-42, 11), Vector2(-80, 7)], -0.04, grass())
	_sheet([Vector2(-80, -80), Vector2(-25, -80), Vector2(-24, -14), Vector2(-29, -6), Vector2(-31.5, 3), Vector2(-36, 8), Vector2(-80, 5)], -0.03, moss())
	_sheet(Array(_floor.outer), 0.0, plaza())
	_sheet([Vector2(-28, 7), Vector2(-30, 5), Vector2(-30, -3), Vector2(-28, -5.5), Vector2(-16.2, -5.5), Vector2(-16.2, 6.5)], 0.012, grass())
	_sheet([Vector2(-20.5, -5.4), Vector2(-24.5, -5.4), Vector2(-28, 4), Vector2(-26, 6.8), Vector2(-18.4, 6.6), Vector2(-16.2, 2.4), Vector2(-16.2, -1.2)], 0.016, sand())
	_sheet([Vector2(-13, 9.6), Vector2(8, 9.6), Vector2(8, 16), Vector2(-13, 16)], 0.014, wood())
	_sheet([Vector2(16, -3), Vector2(32, -3), Vector2(32, 4), Vector2(16, 4)], 0.014, MetalFloor.material())
	# 광장 가운데의 옅은 별 길
	for i in 4:
		_box(Vector3(9.4, 0.012, 0.16), Vector3(0, 0.012, 0), light(GOLD, 0.16), i * PI * 0.25)
	var shores := PackedVector4Array()
	var loop := RoomFloor._loop(coast, false)
	for i in loop.size():
		shores.append(Vector4(loop[i].x, loop[i].y, loop[(i + 1) % loop.size()].x, loop[(i + 1) % loop.size()].y))
	for part: Array in [[16.0, -3.0, 32.4, -3.0], [32.4, -3.0, 32.4, 4.2], [32.4, 4.2, 16.0, 4.2]]:
		shores.append(Vector4(part[0], part[1], part[2], part[3]))
	var sea := MeshInstance3D.new()
	sea.mesh = PlaneMesh.new()
	(sea.mesh as PlaneMesh).size = Vector2(320, 260)
	sea.position = Vector3(40, SEA, -20)
	var m := _liquid(shores, false)
	m.set_shader_parameter("deep_tone", Vector3(0.0, 0.2, 0.19))
	m.set_shader_parameter("shore_tone", Vector3(0.1, 0.62, 0.5))
	m.set_shader_parameter("swirl_tone", Vector3(0.02, 0.36, 0.3))
	sea.material_override = m
	sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sea)


## 걸을 수 있는 곳의 끝: 낮은 돌턱, 숲에는 나무 울타리, 선착장에는 금속 난간
func _edges() -> void:
	for i in _floor.outer.size():
		var a := _floor.outer[i]
		var b := _floor.outer[(i + 1) % _floor.outer.size()]
		var side := _side(a, b)
		var node: Node3D = side[0]
		var out: float = side[1]
		var length := a.distance_to(b)
		var middle := (a + b) * 0.5
		if middle.x > 16.5:
			_box(Vector3(length + 0.4, 0.2, 0.34), Vector3(0, 0.02, out * 0.17), StarfallSet.tiles("metal"), 0.0, node)
			_box(Vector3(length + 0.3, 1.5, 0.3), Vector3(0, -0.8, out * 0.17), ShipSet.hull(), 0.0, node)
			_box(Vector3(length, 0.06, 0.06), Vector3(0, 0.75, out * 0.17), light(NEON, 0.9), 0.0, node)
			_posts(node, length, out * 0.17, StarfallSet.tiles("metal"), 0.75, 0.12)
		elif middle.x < -15.5:
			for y: float in [0.35, 0.7]:
				_box(Vector3(length, 0.1, 0.1), Vector3(0, y, out * 0.15), wood(), 0.0, node)
			_posts(node, length, out * 0.15, wood(), 0.85, 0.18)
		elif middle.y > 9.5:
			_box(Vector3(length + 0.2, 0.24, 0.24), Vector3(0, 0.05, out * 0.12), wood(), 0.0, node)
			_posts(node, length, out * 0.12, wood(), 0.8, 0.16)
		else:
			_box(Vector3(length + 0.3, 0.34, 0.5), Vector3(0, 0.1, out * 0.25), blocks(), 0.0, node)


func _posts(node: Node3D, length: float, z: float, m: Material, tall: float, wide: float) -> void:
	var count := maxi(int(length / 2.4), 1)
	for i in count + 1:
		_box(Vector3(wide, tall, wide), Vector3((float(i) / count - 0.5) * length, tall * 0.5, z), m, 0.0, node)


static func blocks() -> StandardMaterial3D:
	return painted(CREAM, 44)


# --- 본부 건물 ---

func _head_office() -> void:
	var cream := blocks()
	var roof := painted(ROOF, 45)
	var trim := painted(Color(0.72, 0.52, 0.25), 46)
	var glass := light(Color(0.55, 0.8, 0.9), 0.45)
	var warm := light(Color(1.0, 0.78, 0.46), 1.0)
	# 가운데 본관, 양쪽 날개, 뒤의 탑
	for part: Array in [[Vector3(12, 7.0, 7.0), Vector3(0, 3.5, -14.6), cream], [Vector3(12.8, 0.7, 7.8), Vector3(0, 7.2, -14.6), roof], [Vector3(9.4, 1.4, 5.4), Vector3(0, 8.1, -14.6), roof],
			[Vector3(5.0, 14.0, 5.0), Vector3(0, 7.0, -19.0), cream], [Vector3(5.8, 0.7, 5.8), Vector3(0, 14.2, -19.0), trim], [Vector3(4.2, 2.2, 4.2), Vector3(0, 15.4, -19.0), roof], [Vector3(2.0, 2.4, 2.0), Vector3(0, 17.4, -19.0), roof]]:
		_pile(part[0], part[1], part[2])
	for side: float in [-1.0, 1.0]:
		_pile(Vector3(8.6, 4.8, 5.4), Vector3(side * 9.8, 2.4, -13.0), cream)
		_pile(Vector3(9.2, 0.6, 6.0), Vector3(side * 9.8, 4.95, -13.0), roof)
		for i in 4:
			_pile(Vector3(1.1, 1.5, 0.12), Vector3(side * (6.9 + i * 1.95), 3.3, -10.28), glass)
			_pile(Vector3(1.4, 0.16, 0.3), Vector3(side * (6.9 + i * 1.95), 2.45, -10.24), trim)
		_pile(Vector3(0.7, 6.8, 0.5), Vector3(side * 5.6, 3.4, -10.9), trim)
	for i in 5:
		_pile(Vector3(1.2, 2.0, 0.12), Vector3((i - 2) * 2.1, 5.1, -11.05), glass)
	# 현관: 기둥과 불 켜진 문
	for x: float in [-3.6, -1.9, 1.9, 3.6]:
		_pile(Vector3(0.5, 3.4, 0.5), Vector3(x, 1.7, -9.8), cream)
	_pile(Vector3(8.6, 0.5, 2.2), Vector3(0, 3.6, -10.1), trim)
	_pile(Vector3(2.6, 2.7, 0.14), Vector3(0, 1.35, -11.02), warm)
	_pile(Vector3(0.12, 2.7, 0.2), Vector3(0, 1.35, -10.98), trim)
	for i in 3:
		_pile(Vector3(7.6 - i * 0.5, 0.14, 0.5), Vector3(0, 0.07 + i * 0.13, -9.1 - i * 0.45), cream)
	_lamp(Vector3(0, 2.2, -9.0), Color(1.0, 0.76, 0.46), 1.6, 6.5)
	# 동맹의 별: 본관 이마와 탑
	for item: Array in [[Vector3(0, 6.0, -10.95), 1.25], [Vector3(0, 11.4, -16.4), 1.7]]:
		_star(item[0], item[1])
	for side: float in [-1.0, 1.0]:
		var flag := Node3D.new()
		flag.position = Vector3(side * 4.7, 6.4, -10.85)
		add_child(flag)
		_box(Vector3(1.2, 3.6, 0.06), Vector3(0, -1.8, 0), flat(Color(0.12, 0.2, 0.5)), 0.0, flag)
		_box(Vector3(1.2, 0.22, 0.08), Vector3(0, -3.5, 0), light(GOLD, 0.4), 0.0, flag)
		_box(Vector3(0.42, 0.42, 0.08), Vector3(0, -1.5, 0.01), light(GOLD, 0.6), 0.0, flag).rotation.z = PI * 0.25
		_banner.append(flag)
	# 서쪽 병원과 동쪽 창고
	_pile(Vector3(8.0, 4.0, 5.0), Vector3(-20.0, 2.0, -11.6), painted(Color(0.86, 0.88, 0.88), 47))
	_pile(Vector3(8.6, 0.5, 5.6), Vector3(-20.0, 4.2, -11.6), painted(Color(0.2, 0.5, 0.45), 48))
	for size: Vector3 in [Vector3(1.3, 0.4, 0.1), Vector3(0.4, 1.3, 0.1)]:
		_pile(size, Vector3(-20.0, 2.9, -9.05), light(Color(0.3, 0.9, 0.6), 1.2))
	for x: float in [-22.6, -17.4]:
		_pile(Vector3(1.3, 1.2, 0.1), Vector3(x, 2.3, -9.05), glass)
	_pile(Vector3(1.6, 2.0, 0.1), Vector3(-20.0, 1.0, -9.05), warm)


## 네 갈래 별. 상자를 비스듬히 겹쳐 만든다
func _star(at: Vector3, r: float) -> void:
	var points := PackedVector2Array()
	for i in 8:
		points.append(Vector2.from_angle(i * PI * 0.25) * (r if i % 2 == 0 else r * 0.34))
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	for i in 8:
		var a := points[i]
		var b := points[(i + 1) % 8]
		for p: Vector2 in [Vector2.ZERO, b, a]:
			verts.append(Vector3(p.x, p.y, 0))
			normals.append(Vector3.BACK)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	add_child(Shapes.instance(mesh, light(GOLD, 0.9), at))


# --- 본부 앞의 부서들 ---

func _booths() -> void:
	var trim := painted(Color(0.72, 0.52, 0.25), 46)
	# 정보 분석 부서: 책과 두루마리가 가득한 자료실
	_booth(Vector3(-10.6, 0, -7.8), Color(0.42, 0.2, 0.36))
	for row in 3:
		_pile(Vector3(3.0, 0.08, 0.5), Vector3(-10.6, 0.5 + row * 0.55, -7.95), wood())
		for i in 13:
			var tall := _rng.randf_range(0.26, 0.42)
			_pile(Vector3(0.16, tall, 0.34), Vector3(-11.95 + i * 0.225, 0.54 + row * 0.55 + tall * 0.5, -7.9), flat([Color(0.6, 0.24, 0.24), Color(0.24, 0.36, 0.56), Color(0.66, 0.52, 0.26), Color(0.28, 0.46, 0.34)][_rng.randi_range(0, 3)]))
	# 현상금 관리 부서 옆의 시리우스 론: 수배지와 금화 간판
	_booth(Vector3(-4.4, 0, -7.8), Color(0.16, 0.18, 0.24))
	for i in 6:
		_pile(Vector3(0.62, 0.78, 0.04), Vector3(-5.6 + (i % 3) * 0.8, 1.0 + (i / 3) * 0.86, -7.92), flat(Color(0.88, 0.8, 0.62)))
		_pile(Vector3(0.36, 0.34, 0.05), Vector3(-5.6 + (i % 3) * 0.8, 1.08 + (i / 3) * 0.86, -7.9), flat(Color(0.35, 0.28, 0.25)))
	_box(Vector3(0.7, 0.7, 0.12), Vector3(-3.2, 1.7, -7.86), light(GOLD, 0.8)).rotation.z = PI * 0.25
	_pile(Vector3(0.9, 0.7, 0.6), Vector3(-3.2, 0.35, -7.7), StarfallSet.tiles("metal"))
	# 파티 모집소: 네 사람의 자리가 뜨는 빛의 게시판
	_booth(Vector3(4.2, 0, -7.8), Color(0.14, 0.3, 0.62))
	_pile(Vector3(3.3, 1.7, 0.08), Vector3(4.2, 1.35, -7.95), flat(Color(0.05, 0.08, 0.2)))
	for i in 4:
		var on := i == 0
		var tone := light(GOLD, 1.2) if on else light(Color(0.2, 0.4, 0.66), 0.7)
		_pile(Vector3(0.36, 0.36, 0.06), Vector3(3.0 + i * 0.8, 1.72, -7.88), tone)
		_pile(Vector3(0.56, 0.5, 0.06), Vector3(3.0 + i * 0.8, 1.22, -7.88), tone)
	_lamp(Vector3(4.2, 1.6, -6.9), NEON, 1.0, 3.6)
	# 홍보 부서: 촬영기와 둥근 조명, 붉은 방송 중 불
	_booth(Vector3(10.6, 0, -7.8), Color(0.62, 0.24, 0.18))
	_pile(Vector3(2.6, 1.5, 0.08), Vector3(10.6, 1.35, -7.95), light(Color(0.24, 0.42, 0.3), 0.5))
	_pile(Vector3(0.9, 0.28, 0.1), Vector3(11.5, 2.2, -7.86), light(Color(1.0, 0.2, 0.2), 2.4))
	for x: float in [8.9, 12.4]:
		_pile(Vector3(0.1, 1.7, 0.1), Vector3(x, 0.85, -7.2), StarfallSet.tiles("metal"))
		_pile(Vector3(0.6, 0.6, 0.14), Vector3(x, 1.8, -7.15), light(Color(1.0, 0.95, 0.85), 1.6))
	# 연구 개발 부서의 공방: 작업대, 톱니, 만들다 만 드론
	_pile(Vector3(2.4, 0.8, 0.9), Vector3(12.6, 0.4, 7.1), StarfallSet.tiles("metal"))
	_pile(Vector3(2.5, 0.1, 1.0), Vector3(12.6, 0.84, 7.1), wood())
	for i in 3:
		_box(Vector3(0.42, 0.12, 0.42), Vector3(11.8 + i * 0.5, 0.95, 7.2), trim, i * 0.5)
	_pile(Vector3(0.7, 0.34, 0.5), Vector3(13.4, 1.1, 7.0), light(Color(0.35, 0.7, 0.95), 0.7))


## 부서 하나의 틀: 뒷벽, 양쪽 기둥, 색으로 구별되는 차양
func _booth(at: Vector3, tone: Color) -> void:
	_pile(Vector3(3.6, 2.5, 0.12), at + Vector3(0, 1.25, -0.3), wood())
	for side: float in [-1.0, 1.0]:
		_pile(Vector3(0.16, 2.6, 0.16), at + Vector3(side * 1.8, 1.3, 0.4), wood())
	for i in 6:
		_pile(Vector3(0.64, 0.1, 1.3), at + Vector3(-1.6 + i * 0.64, 2.66, 0.2), flat(tone if i % 2 == 0 else Color(0.88, 0.84, 0.76)), 0.0, 0.22)


# --- 해변: 온실과 노천 식당 ---

func _south() -> void:
	# 온실: 유리 뼈대 안에 덩굴
	var frame_paint := painted(Color(0.8, 0.85, 0.84), 49)
	for x: float in [-12.3, -10.4, -8.5]:
		for z: float in [14.0, 15.4]:
			_pile(Vector3(0.12, 1.5, 0.12), Vector3(x, 0.75, z), frame_paint)
	for z: float in [14.0, 15.4]:
		_pile(Vector3(4.0, 0.1, 0.1), Vector3(-10.4, 1.5, z), frame_paint)
	for i in 26:
		var at := Vector3(_rng.randf_range(-12.2, -8.6), _rng.randf_range(0.2, 1.3), _rng.randf_range(14.1, 15.3))
		_heap(Forms.leaves(i % 3, 46, 0.42), _put(at, Vector3.ONE * _rng.randf_range(0.24, 0.42), i), Forms.foliage([Color(0.2, 0.44, 0.22), Color(0.3, 0.54, 0.26), Color(0.4, 0.28, 0.5)][i % 3]))
	for i in 9:
		_grapes(Vector3(_rng.randf_range(-12.0, -8.8), _rng.randf_range(0.7, 1.5), 13.9), 0.9)
	# 식당: 조리대, 냄비, 불, 식탁과 양산
	_pile(Vector3(5.4, 0.85, 1.2), Vector3(3.4, 0.42, 14.8), blocks())
	_pile(Vector3(5.6, 0.1, 1.4), Vector3(3.4, 0.9, 14.8), wood())
	for i in 3:
		_heap(Forms.lathe("cook_pot", PackedVector2Array([Vector2(0, 0), Vector2(0.85, 0), Vector2(1.0, 0.12), Vector2(1.0, 0.8), Vector2(1.1, 0.86), Vector2(1.0, 0.92), Vector2(0.5, 1.12), Vector2(0.12, 1.18), Vector2(0.14, 1.3), Vector2(0, 1.32)]), 18), _put(Vector3(1.7 + i * 1.1, 0.94, 14.8), Vector3(0.28, 0.36, 0.28)), StarfallSet.tiles("metal"))
		_pile(Vector3(0.3, 0.08, 0.3), Vector3(1.7 + i * 1.1, 0.97, 14.45), light(Color(1.0, 0.5, 0.2), 2.0))
	for i in 5:
		_heap(Forms.blob(0, 0.06, 12), _put(Vector3(4.9 + (i % 3) * 0.3, 1.05, 14.6 + (i / 3) * 0.3), Vector3.ONE * 0.12), flat([Color(0.86, 0.3, 0.2), Color(0.9, 0.62, 0.2), Color(0.4, 0.6, 0.25)][i % 3]))
	_lamp(Vector3(3.0, 1.6, 13.8), Color(1.0, 0.62, 0.32), 1.2, 4.5)
	_mist(Vector3(2.8, 1.5, 14.8), 2.0, Color(1, 1, 1, 0.1))
	for item: Array in [[Vector3(11.0, 0, 12.4), Color(0.86, 0.36, 0.26)], [Vector3(-17.4, 0, 12.8), Color(0.22, 0.44, 0.68)], [Vector3(-20.8, 0, 13.6), Color(0.9, 0.7, 0.3)]]:
		var at: Vector3 = item[0]
		_pile(Vector3(0.1, 2.0, 0.1), at + Vector3(0, 1.0, 0), wood())
		# 여덟 폭을 번갈아 물들인 양산
		var cloth := Forms.lathe("parasol", PackedVector2Array([Vector2(1.36, -0.14), Vector2(1.38, 0.0), Vector2(0.95, 0.26), Vector2(0.45, 0.44), Vector2(0, 0.52)]), 24)
		_heap(cloth, _put(at + Vector3(0, 1.8, 0), Vector3.ONE), flat(item[1]))
		for i in 3:
			var ring := 1.12 - i * 0.4
			_heap(Forms.lathe("parasol_ring%d" % i, PackedVector2Array([Vector2(ring + 0.1, 0.19 + i * 0.15 - 0.06), Vector2(ring, 0.26 + i * 0.15 - 0.04), Vector2(ring - 0.12, 0.31 + i * 0.12)]), 24), _put(at + Vector3(0, 1.8, 0), Vector3.ONE), flat(Color(0.92, 0.88, 0.8)))
		_pile(Vector3(0.7, 0.16, 1.7), at + Vector3(1.0, 0.1, 0.4), flat(Color(0.92, 0.88, 0.8)), 0.3)
	# 바닷가의 바위와 야자
	for i in 12:
		var x := _rng.randf_range(-30, 12)
		_heap(Forms.blob(i % 7, 0.28, 14), _put(Vector3(x, -0.1, 17.6 + _rng.randf_range(-0.6, 1.6)), Vector3(_rng.randf_range(0.35, 0.8), _rng.randf_range(0.24, 0.5), _rng.randf_range(0.3, 0.65)), _rng.randf() * 3.0), painted(Color(0.5, 0.45, 0.42), 50))


# --- 숲 ---

func _forest() -> void:
	var green := [Color(0.14, 0.34, 0.2), Color(0.2, 0.44, 0.24), Color(0.3, 0.54, 0.28)]
	var red := [Color(0.5, 0.14, 0.12), Color(0.64, 0.2, 0.14), Color(0.78, 0.32, 0.18)]
	for i in 90:
		var at := Vector3(_rng.randf_range(-52, -27), 0, _rng.randf_range(-34, 9))
		if i > 46:
			at = Vector3(_rng.randf_range(-32, -14.5), 0, _rng.randf_range(-36, -15.4))
		if i > 72:
			at = Vector3(_rng.randf_range(12, 17.4), 0, _rng.randf_range(-36, -17.0))
		if at.x > -31.6 and at.z > -7.2:
			continue
		_tree(at, red if at.x < -24.0 else green, _rng.randf_range(0.85, 1.35))
	for item: Array in [[Vector3(-14.6, 0, -7.6), 0.8], [Vector3(14.4, 0, -7.9), 0.7], [Vector3(-15.0, 0, 9.4), 0.75], [Vector3(-31.4, 0, 7.4), 0.95]]:
		_tree(item[0], red if (item[0] as Vector3).x < -24.0 else green, item[1])
	# 사람만 한 버섯과 풀
	for i in 46:
		var at := Vector3(_rng.randf_range(-38, -15), 0, _rng.randf_range(-10, 12))
		if _floor.contains(at):
			continue
		if i % 4 == 0:
			_heap(MutulusSet._stem(), _put(at, Vector3(0.1, 0.74, 0.1)), flat(Color(0.86, 0.8, 0.7)))
			_heap(MutulusSet._cap(), _put(at + Vector3(0, 0.68, 0), Vector3(0.42, 0.5, 0.42), i), flat(Color(0.8, 0.3, 0.24)))
		else:
			_heap(Forms.fronds(i % 4, 9, 0.2, 0.9), _put(at, Vector3(0.55, 0.6, 0.55), i), Forms.foliage((green if at.x > -26.0 else red)[i % 3].lightened(0.08), false, 0.05))


func _tree(at: Vector3, tones: Array, size: float) -> void:
	_heap(Forms.trunk(_rng.randi() % 4), _put(at, Vector3(0.3, 3.2, 0.3) * size, at.x), MutulusSet.bark())
	_heap(Forms.blob(0, 0.2, 10), _put(at + Vector3(0, 3.3, 0) * size, Vector3(1.15, 1.1, 1.15) * size), flat((tones[0] as Color).darkened(0.5)))
	for layer: Array in [[2.7, 0.95, 4, 0], [3.6, 0.7, 3, 1], [4.4, 0.0, 1, 2]]:
		for i in int(layer[2]):
			var way := at.x + float(layer[0]) * 2.0 + i * TAU / float(layer[2])
			var part := size * _rng.randf_range(0.9, 1.15)
			_heap(Forms.leaves(i % 3, 84, 0.34), _put(at + Vector3(sin(way) * float(layer[1]), layer[0], cos(way) * float(layer[1])) * size, Vector3(part, part * 0.82, part), way), Forms.foliage((tones[layer[3]] as Color).lightened(0.05)))


## 훈련생의 뜰: 짚 표적 세 개와 무기 걸이
func _training() -> void:
	for i in 3:
		var at := Vector3(-24.6 + i * 2.2, 0, 5.6)
		_pile(Vector3(0.14, 1.7, 0.14), at + Vector3(0, 0.85, 0), wood())
		_pile(Vector3(0.7, 0.8, 0.42), at + Vector3(0, 1.0, 0), flat(Color(0.82, 0.66, 0.36)))
		_pile(Vector3(0.42, 0.4, 0.4), at + Vector3(0, 1.62, 0), flat(Color(0.88, 0.74, 0.46)))
		_pile(Vector3(1.5, 0.12, 0.12), at + Vector3(0, 1.25, 0), wood())
		_pile(Vector3(0.3, 0.3, 0.05), at + Vector3(0, 1.0, -0.23), flat(Color(0.8, 0.25, 0.2)), 0.0)
	_pile(Vector3(2.6, 0.1, 0.3), Vector3(-22.4, 1.2, -5.9), wood())
	for i in 5:
		_pile(Vector3(0.1, 1.3, 0.1), Vector3(-23.4 + i * 0.5, 0.65, -5.85), StarfallSet.tiles("metal"), 0.0, 0.16)


# --- 선착장 ---

func _pier() -> void:
	var metal := StarfallSet.tiles("metal")
	# 배가 선 뜬 발판과 불빛
	_pile(Vector3(17.5, 0.5, 11.6), DOCK + Vector3(-0.6, -0.42, 0), ShipSet.hull())
	_pile(Vector3(16.6, 0.12, 10.8), DOCK + Vector3(-0.6, -0.14, 0), metal)
	for side: float in [-1.0, 1.0]:
		for i in 9:
			_pile(Vector3(0.9, 0.05, 0.16), DOCK + Vector3(-8.0 + i * 1.85, -0.06, side * 5.0), light(GOLD if i % 2 == 0 else NEON, 1.4))
	# 오르는 계단
	for i in 7:
		_pile(Vector3(2.0, 0.12, 0.62), Vector3(27, 0.1 + i * 0.2, -3.4 - i * 0.6), metal)
	for side: float in [-1.0, 1.0]:
		_box(Vector3(0.07, 0.07, 4.6), Vector3(27 + side * 1.05, 1.35, -5.4), light(NEON, 1.4)).rotation.x = 0.32
	craft = ShipModel.new()
	add_child(craft)
	craft.setup(ShipModel.tier_of((game.host as Home).app.save))
	craft.position = DOCK + Vector3(0, ShipModel.STAND, 0)
	# 쌓인 화물과 기중기
	for item: Array in [[Vector3(19.4, 0, 3.4), 1.0, Color(0.5, 0.36, 0.22)], [Vector3(20.6, 0, 3.4), 0.9, Color(0.24, 0.36, 0.5)], [Vector3(21.8, 0, 3.4), 1.0, Color(0.5, 0.36, 0.22)], [Vector3(22.8, 0, 3.3), 0.8, Color(0.5, 0.24, 0.2)], [Vector3(20.1, 1.0, 3.4), 0.8, Color(0.5, 0.24, 0.2)]]:
		_pile(Vector3(1.1, 1, 0.95) * float(item[1]), (item[0] as Vector3) + Vector3(0, 0.5 * float(item[1]), 0), painted(item[2], 57), _rng.randf_range(-0.1, 0.1))
	for x: float in [17.4, 23.6, 30.6]:
		_pile(Vector3(0.14, 2.6, 0.14), Vector3(x, 1.3, 3.7), metal)
		_pile(Vector3(0.5, 0.2, 0.5), Vector3(x, 2.7, 3.6), light(Color(1.0, 0.85, 0.6), 1.6))
	# 작은 배와 부표
	for item: Array in [[Vector3(36.5, SEA, 9.0), 0.4], [Vector3(20.0, SEA, 12.6), -0.3]]:
		_pile(Vector3(3.4, 0.6, 1.3), (item[0] as Vector3) + Vector3(0, 0.25, 0), wood(), item[1])
		_pile(Vector3(0.12, 2.4, 0.12), (item[0] as Vector3) + Vector3(0, 1.6, 0), wood())
		_pile(Vector3(1.4, 1.6, 0.06), (item[0] as Vector3) + Vector3(0.7, 1.8, 0), flat(Color(0.9, 0.86, 0.76)), item[1])


func _fountain() -> void:
	var rim := RoomFloor._loop(Harbor.fountain(), false)
	for i in rim.size():
		var a := rim[i]
		var b := rim[(i + 1) % rim.size()]
		var m := (a + b) * 0.5 * 0.93
		_box(Vector3(a.distance_to(b) + 0.1, 0.5, 0.34), Vector3(m.x, 0.22, m.y), blocks(), -(b - a).angle())
	var pool := _liquid(PackedVector4Array(), true)
	var node := MeshInstance3D.new()
	node.mesh = Terrain._sheet(rim)
	node.position.y = 0.26
	node.material_override = pool
	add_child(node)
	_pile(Vector3(0.7, 1.5, 0.7), Vector3(0, 0.75, 0), blocks())
	_pile(Vector3(1.7, 0.2, 1.7), Vector3(0, 1.45, 0), blocks())
	# 별을 이고 있는 물줄기
	for i in 4:
		var jet := _box(Vector3(0.14, 0.9, 0.14), Vector3(0, 0.95, 0) + Vector3(1, 0, 0).rotated(Vector3.UP, i * PI * 0.5 + 0.4) * 0.95, light(Color(0.6, 0.95, 0.95), 0.6))
		_water_jets.append(jet)
	_star(Vector3(0, 2.5, 0.0), 0.8)


# --- 산만 한 짐승 ---

func _beasts_far() -> void:
	_beast(Vector3(-37, 0, -15), Color(0.32, 0.36, 0.42), 1.15, 0.35, 2.0)
	_beast(Vector3(-19, 0, -27), Color(0.46, 0.34, 0.3), 1.0, 0.28, 1.4)
	# 등에 숲을 얹은 바다거북
	var turtle := Node3D.new()
	add_child(turtle)
	var skin := painted(Color(0.24, 0.42, 0.38), 58)
	var shell := painted(Color(0.36, 0.33, 0.26), 59)
	_form(Forms.blob(1, 0.08, 20), Vector3(0, 0.5, 0), Vector3(3.7, 1.7, 2.7), shell, 0.0, turtle)
	for i in 7:
		var way := i * TAU / 6.0
		_form(Forms.blob(i, 0.1, 10), Vector3(0, 1.95, 0) if i == 6 else Vector3(cos(way) * 2.0, 1.55, sin(way) * 1.45), Vector3(0.95, 0.36, 0.8), painted(Color(0.46, 0.42, 0.32), 59), way, turtle)
	for x: float in [-2.4, 2.4]:
		for z: float in [-2.9, 2.9]:
			_form(Forms.blob(2, 0.06, 14), Vector3(x, 0.1, z), Vector3(1.4, 0.26, 0.75), skin, x * z * 0.09, turtle)
	for i in 5:
		var spot := Vector3(-1.6 + i * 0.8, 2.2, (i % 2) * 1.2 - 0.6)
		_form(Forms.trunk(i % 3), spot, Vector3(0.14, 0.7, 0.14), wood(), i, turtle)
		_form(Forms.leaves(i % 3, 84, 0.34), spot + Vector3(0, 0.95, 0), Vector3(0.7, 0.62, 0.7), Forms.foliage(Color(0.24, 0.5, 0.26) if i % 2 == 0 else Color(0.7, 0.26, 0.18)), i, turtle)
	var head := Node3D.new()
	head.position = Vector3(3.4, 0.7, 0)
	turtle.add_child(head)
	_form(Forms.limb(0), Vector3(0.1, 0.1, 0), Vector3(1.9, 0.5, 0.5), skin, 0.0, head)
	_form(Forms.blob(0, 0.05, 16), Vector3(1.3, 0.42, 0), Vector3(1.0, 0.62, 0.66), skin, 0.0, head)
	for z: float in [-0.68, 0.68]:
		_form(Forms.blob(0, 0.0, 10), Vector3(1.75, 0.62, z * 0.7), Vector3(0.12, 0.14, 0.1), flat(Color(0.05, 0.06, 0.08)), 0.0, head)
	_beasts.append({"node": turtle, "neck": head, "at": Vector3(23, SEA, 17.5), "pace": 0.5, "shift": 0.0, "roam": 5.0})


func _beast(at: Vector3, tone: Color, size: float, pace: float, roam: float) -> void:
	var root := Node3D.new()
	root.scale = Vector3.ONE * size
	add_child(root)
	var skin := painted(tone, 60)
	_form(Forms.blob(1, 0.08, 22), Vector3(0, 7.2, 0), Vector3(5.4, 2.7, 2.6), skin, 0.0, root)
	_form(Forms.blob(2, 0.1, 18), Vector3(-0.4, 8.5, 0), Vector3(4.0, 1.7, 1.9), painted(tone.lightened(0.15), 61), 0.0, root)
	for x: float in [-3.2, 3.2]:
		for z: float in [-1.3, 1.3]:
			_form(Forms.trunk(1), Vector3(x, 0.0, z), Vector3(0.78, 7.0, 0.78), skin, x + z, root)
	for i in 4:
		_form(Forms.blob(i, 0.05, 14), Vector3(-5.0 - i * 1.5, 7.2 - i * 0.6, 0), Vector3(1.6, 0.95 - i * 0.2, 0.95 - i * 0.2), skin, 0.0, root)
	var neck := Node3D.new()
	neck.position = Vector3(4.2, 8.4, 0)
	root.add_child(neck)
	for i in 5:
		_form(Forms.blob(i, 0.05, 16), Vector3(0.4 + i * 0.7, 0.4 + i * 1.6, 0), Vector3(1.25 - i * 0.1, 1.5, 1.2 - i * 0.12), skin, 0.0, neck)
	_form(Forms.blob(0, 0.05, 18), Vector3(4.4, 8.3, 0), Vector3(1.75, 0.85, 0.9), skin, 0.0, neck)
	_box(Vector3(0.24, 0.24, 1.5), Vector3(5.0, 8.6, 0), light(Color(1.0, 0.85, 0.4), 0.8), 0.0, neck)
	_beasts.append({"node": root, "neck": neck, "at": at, "pace": pace, "shift": at.x, "roam": roam})


## 배에 오르는 곳은 계단 앞의 빛나는 발판, 게시판과 훈련장은 이미 지은 것이 있으므로 바닥의 표시만
func dress(prop: Prop) -> Node3D:
	var root := Node3D.new()
	var wide := 1.0 if prop.data.get("id", "") == "board" else 0.7
	root.add_child(Shapes.instance(ShipSet._cube(Vector3(wide * 2.0, 0.05, 0.12)), light(prop.color, 1.4), Vector3(0, 0.04, wide * 0.6)))
	for side: float in [-1.0, 1.0]:
		root.add_child(Shapes.instance(ShipSet._cube(Vector3(0.12, 0.05, wide * 1.2)), light(prop.color, 1.4), Vector3(side * wide, 0.04, 0)))
	return root
