class_name ShipSet
extends StageSet
## 탐사선의 2.5D 배경: 우주를 가로지르는 배의 갑판. 바닥의 불빛, 낮은 난간, 양옆의 날개와 뒤쪽의 엔진.

const WARM := Color(1.0, 0.72, 0.4)
const COOL := Color(0.3, 0.8, 1.0)
const DEEP := 1.6


func build() -> void:
	super()
	var deck := MeshInstance3D.new()
	deck.mesh = _floor.mesh()
	deck.material_override = MetalFloor.material()
	add_child(deck)
	var h := _floor.half
	# 가운데 길: 출발 장치까지 이어지는 불빛
	for side: float in [-1.0, 1.0]:
		_box(Vector3(0.07, 0.02, h.y * 2.0 - 1.0), Vector3(side * 1.25, 0, 0), light(COOL, 0.8))
	_box(Vector3(h.x * 2.0 - 1.0, 0.018, 0.07), Vector3(0, 0, 1.6), light(Color(0.12, 0.3, 0.38), 0.5))
	for i in _floor.outer.size():
		_rail(_floor.outer[i], _floor.outer[(i + 1) % _floor.outer.size()])
	_hull(h)
	_sky()
	_sparks(Color(0.7, 0.8, 1.0), 1.2, 26, Vector3(0, 0, 0), Vector3(h.x + 10.0, 5.0, h.y + 4.0), 0.4)


func _rail(a: Vector2, b: Vector2) -> void:
	var side := _side(a, b)
	var node: Node3D = side[0]
	var out: float = side[1]
	var length := a.distance_to(b)
	_box(Vector3(length + 0.6, 0.3, 0.4), Vector3(0, 0.05, out * 0.2), StarfallSet.tiles("metal"), 0.0, node)
	_box(Vector3(length + 0.4, DEEP, 0.3), Vector3(0, -DEEP * 0.5, out * 0.2), hull(), 0.0, node)
	_box(Vector3(length, 0.05, 0.05), Vector3(0, 0.62, out * 0.2), light(WARM, 1.3), 0.0, node)
	var posts := maxi(int(length / 3.0), 1)
	for i in posts + 1:
		_box(Vector3(0.14, 0.62, 0.14), Vector3((float(i) / posts - 0.5) * length, 0.31, out * 0.2), StarfallSet.tiles("metal"), 0.0, node)
	for i in maxi(int(length / 9.0), 1):
		var x := (i + 0.5) / maxi(int(length / 9.0), 1) - 0.5
		var at := node.transform * Vector3(x * length, 1.6, -out * 0.8)
		_lamp(at, Color(1.0, 0.78, 0.52), 1.5, 7.5)


## 갑판 밖으로 보이는 배의 몸: 양옆의 날개, 뱃머리, 뒤쪽의 엔진
func _hull(h: Vector2) -> void:
	for side: float in [-1.0, 1.0]:
		for i in 4:
			_box(Vector3(4.5, 0.5, 7.0 - i * 1.5), Vector3(side * (h.x + 2.6 + i * 4.2), -1.5 - i * 0.35, 1.5 + i * 1.4), hull(), side * -0.16)
		_box(Vector3(0.35, 0.18, 4.0), Vector3(side * (h.x + 17.0), -2.2, 5.4), light(Color(1.0, 0.3, 0.3) if side < 0.0 else Color(0.35, 1.0, 0.6), 2.6))
	# 뱃머리: 화면 위쪽으로 좁아진다
	for i in 4:
		_box(Vector3((h.x * 2.0 - 3.0) * (1.0 - i * 0.24), 0.8, 2.6), Vector3(0, -0.75 - i * 0.12, -h.y - 1.8 - i * 2.5), hull())
	_box(Vector3(h.x * 1.1, 0.06, 0.12), Vector3(0, -0.3, -h.y - 1.6), light(COOL, 1.6))
	for x: float in [-6.0, 0.0, 6.0]:
		_box(Vector3(3.2, 1.4, 2.4), Vector3(x, -1.4, h.y + 1.6), hull())
		_box(Vector3(2.4, 0.8, 0.3), Vector3(x, -1.4, h.y + 2.9), light(COOL, 3.2))


func _sky() -> void:
	var m := ShaderMaterial.new()
	m.shader = preload("res://scripts/look/void.gdshader")
	m.set_shader_parameter("noise", noise())
	m.set_shader_parameter("heart", Vector2(34.0, -40.0))
	var plane := PlaneMesh.new()
	plane.size = Vector2(360, 300)
	var node := Shapes.instance(plane, m, Vector3(0, -26.0, -30))
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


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


static func _cube(size: Vector3) -> BoxMesh:
	var mesh := BoxMesh.new()
	mesh.size = size
	return mesh


static func hull() -> StandardMaterial3D:
	if not _mats.has("hull"):
		_mats["hull"] = _tiles(Color(0.24, 0.27, 0.38), Color(0.09, 0.1, 0.18), 2, 14, false)
	return _mats["hull"]


func night() -> Environment:
	var e := dusk(Color(0.006, 0.008, 0.028), Color(0.62, 0.62, 0.8), Color(0.05, 0.05, 0.16))
	e.fog_density = 0.002
	e.fog_height = -30.0
	return e


func moon() -> Array:
	return [Vector3(-55, 28, 0), Color(0.85, 0.88, 1.0), 0.8]


func gate(_open: bool) -> Material:
	return light(COOL, 0.7)


func frame() -> StandardMaterial3D:
	return StarfallSet.tiles("metal")
