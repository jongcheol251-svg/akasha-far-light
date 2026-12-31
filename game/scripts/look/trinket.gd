class_name Trinket
extends Node3D
## 보상과 유물의 모형. 받침 위에 떠서 천천히 돈다. 계열마다 생김새가 달라 이름표를 읽지 않아도 무엇인지 알 수 있다.
## kind: 유물 계열(storm, tide…)이나 보상의 종류(life, credits…)

const STEEL := Color(0.3, 0.32, 0.42)
const BRASS := Color(0.82, 0.64, 0.32)
const SIZE := 1.5
const PALE := Color(0.93, 0.94, 1.0)

var _item: Node3D
var _clock: float = 0.0


static func make(kind: String, color: Color) -> Trinket:
	var out := Trinket.new()
	out._stand(color)
	out._item = Node3D.new()
	out._item.position.y = 1.25
	out._item.scale = Vector3.ONE * SIZE
	out.add_child(out._item)
	if out.has_method("_" + kind):
		out.call("_" + kind, color)
	else:
		out._relic(color)
	var dust := Plume.cubes(out, 12, 1.5, 0.75, color, 0.3, 0.8, 0.07)
	dust.position.y = 0.4
	dust.gravity = Vector3.ZERO
	var lamp := OmniLight3D.new()
	lamp.light_color = color
	lamp.light_energy = 1.8
	lamp.omni_range = 3.6
	lamp.position = Vector3(0, 1.4, 0.8)
	out.add_child(lamp)
	return out


## 보상 하나의 모형 이름
static func kind_of(reward: Dictionary) -> String:
	return reward["line"] if reward.get("line", "") in Relics.LINES else String(reward.get("type", ""))


func _process(delta: float) -> void:
	_clock += delta
	# 도트가 떨리지 않게 조금씩 끊어 돈다
	_item.rotation.y = snappedf(_clock * 1.1, PI / 24.0)
	_item.position.y = 1.35 + snappedf(sin(_clock * 1.8) * 0.09, 0.02)


# --- 조각 ---

static func paint(color: Color, glow: float = 0.0) -> Material:
	return StageSet.light(color, glow) if glow > 0.0 else StageSet.flat(color)


func _put(mesh: Mesh, m: Material, at: Vector3, turn: Vector3 = Vector3.ZERO, parent: Node3D = null) -> MeshInstance3D:
	var node := Shapes.instance(mesh, m, at)
	node.rotation_degrees = turn
	(parent if parent != null else _item).add_child(node)
	return node


static func cube(x: float, y: float, z: float) -> Mesh:
	return Forms.block(Vector3(x, y, z))


static func rod(top: float, bottom: float, tall: float, sides: int = 12) -> Mesh:
	return Forms.drum(bottom, top, tall, sides if sides <= 6 else maxi(sides, 20))


static func hoop(outer: float, inner: float) -> TorusMesh:
	var mesh := TorusMesh.new()
	mesh.outer_radius = outer
	mesh.inner_radius = inner
	mesh.rings = 20
	mesh.ring_segments = 6
	return mesh


static func ball(radius: float) -> SphereMesh:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 12
	mesh.rings = 6
	return mesh


## 받침: 낮은 육각 판과 빛나는 고리
func _stand(color: Color) -> void:
	_put(rod(0.62, 0.72, 0.14, 6), paint(STEEL), Vector3(0, 0.07, 0), Vector3.ZERO, self)
	_put(rod(0.44, 0.5, 0.12, 6), paint(STEEL.lightened(0.15)), Vector3(0, 0.2, 0), Vector3.ZERO, self)
	_put(hoop(0.42, 0.34), paint(color, 1.8), Vector3(0, 0.27, 0), Vector3.ZERO, self)


# --- 유물 계열 ---

func _relic(color: Color) -> void:
	_put(rod(0.0, 0.3, 0.42, 6), paint(color, 0.8), Vector3(0, 0.21, 0))
	_put(rod(0.3, 0.0, 0.42, 6), paint(color.darkened(0.2), 0.8), Vector3(0, -0.21, 0))


## 번개를 가둔 병
func _storm(color: Color) -> void:
	for y: float in [-0.42, 0.42]:
		_put(rod(0.3, 0.3, 0.12), paint(BRASS), Vector3(0, y, 0))
	for i in 3:
		var a := i * TAU / 3.0
		_put(cube(0.05, 0.8, 0.05), paint(BRASS.darkened(0.2)), Vector3(sin(a) * 0.27, 0, cos(a) * 0.27))
	for part: Array in [[Vector3(0.05, 0.22, 0), -28.0], [Vector3(0.0, 0.0, 0), 38.0], [Vector3(-0.05, -0.2, 0), -28.0]]:
		_put(cube(0.12, 0.32, 0.1), paint(color, 2.4), part[0], Vector3(0, 0, part[1]))


## 물결을 품은 소라
func _tide(color: Color) -> void:
	for i in 6:
		var size := 0.34 - i * 0.05
		_put(rod(size * 0.8, size, 0.15), paint(PALE.lerp(color, i * 0.14)), Vector3(0.04 * i, -0.28 + i * 0.13, 0), Vector3(0, i * 25, -6 * i))
	_put(ball(0.2), paint(color, 1.6), Vector3(-0.2, -0.24, 0.16))
	_put(hoop(0.52, 0.45), paint(color.lightened(0.3), 1.2), Vector3(0, -0.2, 0), Vector3(16, 0, 10))


## 맞물린 두 고리
func _bond(color: Color) -> void:
	_put(hoop(0.34, 0.22), paint(BRASS), Vector3(-0.17, 0, 0), Vector3(90, 0, 0))
	_put(hoop(0.34, 0.22), paint(color, 0.7), Vector3(0.17, 0, 0), Vector3(0, 0, 0))
	_put(rod(0.0, 0.11, 0.18, 4), paint(color, 2.0), Vector3(-0.17, 0.36, 0))


## 가시 덩굴에 달린 포도송이
func _mirage(color: Color) -> void:
	for item: Array in [[0.22, 3, 0.15], [0.02, 3, 0.13], [-0.18, 2, 0.09], [-0.36, 1, 0.0]]:
		for i in int(item[1]) * 2 if item[1] > 1 else 1:
			var a: float = TAU * i / maxf(item[1] * 2.0, 1.0) + float(item[0]) * 4.0
			_put(ball(0.13), paint(color.lightened(0.25) if i % 3 == 0 else color.darkened(0.1 * (i % 2)), 0.5), Vector3(sin(a) * item[2] * 1.5, item[0], cos(a) * item[2] * 1.5))
	_put(rod(0.03, 0.05, 0.26, 6), paint(Color(0.24, 0.16, 0.2)), Vector3(0, 0.44, 0), Vector3(0, 0, 14))
	for side: float in [-1.0, 1.0]:
		_put(rod(0.0, 0.05, 0.2, 5), paint(Color(0.16, 0.08, 0.2)), Vector3(side * 0.1, 0.5, 0), Vector3(0, 0, -side * 70))
		_put(cube(0.26, 0.05, 0.2), paint(Color(0.35, 0.6, 0.35)), Vector3(side * 0.2, 0.36, 0.06), Vector3(20, side * 30, side * 18))


## 자물쇠를 채운 장부
func _debt(color: Color) -> void:
	_put(cube(0.6, 0.74, 0.06), paint(color.darkened(0.35)), Vector3(0, 0, 0.12))
	_put(cube(0.6, 0.74, 0.06), paint(color.darkened(0.35)), Vector3(0, 0, -0.12))
	_put(cube(0.54, 0.68, 0.18), paint(Color(0.92, 0.88, 0.76)), Vector3(0.02, 0, 0))
	_put(cube(0.08, 0.76, 0.3), paint(color.darkened(0.5)), Vector3(-0.29, 0, 0))
	_put(cube(0.64, 0.1, 0.34), paint(BRASS), Vector3(0, 0, 0))
	_put(cube(0.18, 0.2, 0.1), paint(BRASS, 0.5), Vector3(0.12, 0, 0.2))
	_put(cube(0.05, 0.09, 0.02), paint(color, 2.0), Vector3(0.12, 0, 0.26))


## 비스듬히 선 단검
func _edge(color: Color) -> void:
	var blade := Node3D.new()
	blade.rotation_degrees.z = -24
	_item.add_child(blade)
	_put(cube(0.16, 0.62, 0.06), paint(PALE), Vector3(0, 0.16, 0), Vector3.ZERO, blade)
	_put(rod(0.0, 0.113, 0.2, 4), paint(PALE), Vector3(0, 0.57, 0), Vector3(0, 45, 0), blade)
	_put(cube(0.05, 0.56, 0.08), paint(color, 2.0), Vector3(0, 0.16, 0), Vector3.ZERO, blade)
	_put(cube(0.44, 0.09, 0.12), paint(BRASS), Vector3(0, -0.19, 0), Vector3.ZERO, blade)
	_put(cube(0.09, 0.28, 0.09), paint(color.darkened(0.6)), Vector3(0, -0.37, 0), Vector3.ZERO, blade)
	_put(ball(0.08), paint(BRASS), Vector3(0, -0.54, 0), Vector3.ZERO, blade)


## 김이 오르는 솥
func _venom(color: Color) -> void:
	_put(rod(0.4, 0.3, 0.4), paint(STEEL.lightened(0.1)), Vector3(0, -0.2, 0))
	_put(hoop(0.45, 0.36), paint(BRASS), Vector3(0, 0.02, 0))
	_put(rod(0.36, 0.36, 0.06), paint(color, 1.4), Vector3(0, 0.0, 0))
	for side: float in [-1.0, 1.0]:
		_put(hoop(0.13, 0.08), paint(BRASS), Vector3(side * 0.45, -0.1, 0), Vector3(90, 0, 0))
	for item: Array in [[Vector3(-0.12, 0.22, 0.05), 0.1], [Vector3(0.1, 0.34, -0.03), 0.085], [Vector3(-0.03, 0.5, 0.02), 0.065]]:
		_put(ball(item[1]), paint(Color(1.0, 0.95, 0.88), 0.9), item[0])
	_put(rod(0.0, 0.07, 0.3, 6), paint(Color(0.95, 0.2, 0.12), 0.8), Vector3(0.18, 0.12, 0.16), Vector3(0, 0, 200))
	_put(rod(0.03, 0.03, 0.08, 5), paint(Color(0.35, 0.75, 0.25)), Vector3(0.13, 0.28, 0.16), Vector3(0, 0, 20))


## 고리를 도는 세 정령: 불, 바람, 물
func _frost(color: Color) -> void:
	_put(hoop(0.46, 0.42), paint(color, 1.2), Vector3.ZERO, Vector3(20, 0, 12))
	_put(rod(0.0, 0.12, 0.2, 6), paint(PALE, 1.4), Vector3(0, 0.1, 0))
	_put(rod(0.12, 0.0, 0.2, 6), paint(PALE, 1.4), Vector3(0, -0.1, 0))
	for i in 3:
		var a := TAU * i / 3.0
		var spot := Vector3(sin(a) * 0.42, 0.12 * cos(a), cos(a) * 0.42)
		_put(ball(0.15), paint(StatusLook.SPIRITS[i], 1.5), spot)
		_put(rod(0.0, 0.11, 0.24, 6), paint(StatusLook.SPIRITS[i].lightened(0.3), 1.2), spot + Vector3(0, 0.19, 0))


## 날개 달린 발찌
func _swift(color: Color) -> void:
	_put(hoop(0.3, 0.2), paint(BRASS), Vector3(0, -0.1, 0))
	_put(ball(0.09), paint(color, 2.2), Vector3(0, -0.1, 0.27))
	for side: float in [-1.0, 1.0]:
		for i in 3:
			_put(cube(0.1, 0.44 - i * 0.09, 0.05), paint(PALE if i % 2 == 0 else color, 0.5), Vector3(side * (0.3 + i * 0.11), 0.12 - i * 0.05, -0.05), Vector3(0, 0, -side * (18 + i * 18)))


## 부채로 펼친 카드 네 장
func _cards(color: Color) -> void:
	for i in 4:
		var card := Node3D.new()
		card.position = Vector3((i - 1.5) * 0.17, -0.02 - absf(i - 1.5) * 0.05, (i - 1.5) * 0.05)
		card.rotation_degrees.z = (1.5 - i) * 17.0
		_item.add_child(card)
		_put(cube(0.36, 0.56, 0.03), paint(Color(0.95, 0.95, 0.98)), Vector3.ZERO, Vector3.ZERO, card)
		_put(cube(0.12, 0.12, 0.04), paint(color if i % 2 == 0 else Color(0.95, 0.3, 0.36), 1.4), Vector3.ZERO, Vector3(0, 0, 45), card)
	_put(rod(0.16, 0.2, 0.05), paint(BRASS), Vector3(0, -0.4, 0))


## 영혼이 든 램프
func _soul(color: Color) -> void:
	for y: float in [-0.36, 0.26]:
		_put(rod(0.2, 0.26, 0.1, 6), paint(BRASS), Vector3(0, y, 0))
	for i in 4:
		var a := i * TAU / 4.0 + PI / 4.0
		_put(cube(0.04, 0.56, 0.04), paint(BRASS.darkened(0.25)), Vector3(sin(a) * 0.22, -0.05, cos(a) * 0.22))
	_put(ball(0.15), paint(color, 2.4), Vector3(0, -0.12, 0))
	_put(rod(0.0, 0.1, 0.24, 6), paint(color.lightened(0.3), 2.0), Vector3(0, 0.08, 0))
	_put(hoop(0.15, 0.1), paint(BRASS), Vector3(0, 0.44, 0), Vector3(90, 0, 0))


## 먼 곳의 별
func _far(color: Color) -> void:
	for axis in 3:
		for up: float in [1.0, -1.0]:
			var arm := Node3D.new()
			arm.rotation_degrees = [Vector3(0 if up > 0 else 180, 0, 0), Vector3(0, 0, 90 * up), Vector3(90 * up, 0, 0)][axis]
			_item.add_child(arm)
			_put(rod(0.0, 0.13, 0.52 if axis == 0 else 0.36, 4), paint(PALE if axis == 0 else color, 1.8), Vector3(0, 0.24, 0), Vector3.ZERO, arm)
	_put(hoop(0.56, 0.51), paint(color, 1.3), Vector3.ZERO, Vector3(18, 0, 24))


# --- 그 밖의 보상 ---

## 울리는 보석과 소리굽쇠
func _resonance(_color: Color) -> void:
	for side: float in [-1.0, 1.0]:
		_put(cube(0.08, 0.62, 0.08), paint(BRASS), Vector3(side * 0.3, 0.1, 0))
	_put(cube(0.68, 0.08, 0.08), paint(BRASS), Vector3(0, -0.24, 0))
	_put(cube(0.08, 0.3, 0.08), paint(BRASS), Vector3(0, -0.42, 0))
	_relic(Color(0.6, 0.85, 1.0))
	_item.get_child(-1).scale = Vector3.ONE * 0.62
	_item.get_child(-2).scale = Vector3.ONE * 0.62


## 심장이 든 유리관
func _life(_color: Color) -> void:
	for y: float in [-0.42, 0.42]:
		_put(rod(0.3, 0.33, 0.14), paint(STEEL.lightened(0.3)), Vector3(0, y, 0))
	for side: float in [-1.0, 1.0]:
		_put(cube(0.06, 0.8, 0.06), paint(STEEL), Vector3(side * 0.28, 0, 0))
		_put(ball(0.14), paint(Color(1.0, 0.25, 0.35), 1.5), Vector3(side * 0.09, 0.08, 0))
	_put(rod(0.21, 0.0, 0.32, 8), paint(Color(1.0, 0.25, 0.35), 1.5), Vector3(0, -0.12, 0))


## 지원 게이지: 불빛 네 칸이 켜진 무전기
func _call(color: Color) -> void:
	_put(cube(0.5, 0.8, 0.22), paint(STEEL.lightened(0.15)), Vector3(0, -0.08, 0))
	_put(rod(0.035, 0.035, 0.42, 6), paint(STEEL.lightened(0.4)), Vector3(0.17, 0.5, 0))
	_put(ball(0.07), paint(Color(1.0, 0.8, 0.4), 1.8), Vector3(0.17, 0.74, 0))
	for i in 4:
		_put(cube(0.36, 0.1, 0.06), paint(Color(0.45, 0.9, 1.0), 1.6), Vector3(0, -0.36 + i * 0.16, 0.12))


## 쌓인 동전
func _credits(_color: Color) -> void:
	for i in 5:
		_put(rod(0.26, 0.26, 0.08, 14), paint(BRASS.lightened(0.12 * (i % 2)), 0.25), Vector3(0.03 * (i % 3 - 1) - 0.1, -0.36 + i * 0.09, 0))
	for i in 3:
		_put(rod(0.22, 0.22, 0.08, 14), paint(BRASS.lightened(0.12 * (i % 2)), 0.25), Vector3(0.28, -0.36 + i * 0.09, 0.2))
	_put(rod(0.3, 0.3, 0.07, 14), paint(Color(1.0, 0.85, 0.4), 0.7), Vector3(0, 0.42, 0), Vector3(90, 0, 0))


## 톱니와 기판
func _upgrade(color: Color) -> void:
	_put(rod(0.32, 0.32, 0.14, 16), paint(STEEL.lightened(0.35)), Vector3.ZERO, Vector3(90, 0, 0))
	for i in 8:
		var a := i * TAU / 8.0
		_put(cube(0.14, 0.14, 0.13), paint(STEEL.lightened(0.2)), Vector3(sin(a) * 0.38, cos(a) * 0.38, 0), Vector3(0, 0, -rad_to_deg(a)))
	_put(rod(0.17, 0.17, 0.18, 6), paint(color, 1.8), Vector3.ZERO, Vector3(90, 0, 0))


## 보스 러시의 선물: 유물과 톱니를 묶은 꾸러미
func _rush_gift(color: Color) -> void:
	for i in 3:
		var at := Vector3((i - 1) * 0.3, 0.16 - 0.1 * absi(i - 1), 0.0)
		_put(rod(0.0, 0.17, 0.26, 6), paint(color.lightened(0.15 * i), 1.0), at + Vector3(0, 0.13, 0))
		_put(rod(0.17, 0.0, 0.26, 6), paint(color.darkened(0.2), 1.0), at - Vector3(0, 0.13, 0))
	_put(rod(0.3, 0.3, 0.1, 16), paint(STEEL.lightened(0.35)), Vector3(0, -0.36, 0))
	for i in 8:
		var a := i * TAU / 8.0
		_put(cube(0.13, 0.1, 0.13), paint(STEEL.lightened(0.2)), Vector3(sin(a) * 0.34, -0.36, cos(a) * 0.34), Vector3(0, rad_to_deg(a), 0))
	_put(rod(0.34, 0.34, 0.05, 16), paint(BRASS, 0.6), Vector3(0, -0.28, 0))


func _part(color: Color) -> void:
	_upgrade(color)


## 글이 새겨진 조각
func _shard(color: Color) -> void:
	_put(cube(0.5, 0.7, 0.1), paint(Color(0.3, 0.36, 0.5)), Vector3(0, 0, 0), Vector3(0, 0, 9))
	for i in 4:
		_put(cube(0.34 - 0.07 * (i % 2), 0.045, 0.12), paint(color, 1.9), Vector3(0.02 * i, 0.22 - i * 0.14, 0), Vector3(0, 0, 9))


func _card(color: Color) -> void:
	_put(cube(0.72, 0.46, 0.05), paint(Color(0.85, 0.88, 0.96)), Vector3.ZERO, Vector3(0, 0, -10))
	_put(cube(0.74, 0.1, 0.06), paint(color, 1.2), Vector3(0.02, 0.11, 0), Vector3(0, 0, -10))
	_put(cube(0.14, 0.12, 0.07), paint(BRASS), Vector3(-0.22, -0.05, 0), Vector3(0, 0, -10))


## 원두 자루
func _beans(_color: Color) -> void:
	_put(ball(0.36), paint(Color(0.62, 0.48, 0.32)), Vector3(0, -0.12, 0))
	_put(rod(0.2, 0.13, 0.2, 8), paint(Color(0.7, 0.56, 0.38)), Vector3(0, 0.3, 0))
	_put(hoop(0.17, 0.11), paint(Color(0.7, 0.2, 0.2)), Vector3(0, 0.2, 0))
	for p: Vector3 in [Vector3(0.08, 0.42, 0.04), Vector3(-0.07, 0.42, -0.03), Vector3(0.0, 0.44, 0.09)]:
		_put(ball(0.07), paint(Color(0.28, 0.15, 0.08)), p)


func _fine_beans(color: Color) -> void:
	_beans(color)
	_put(rod(0.12, 0.12, 0.04, 5), paint(Color(1.0, 0.85, 0.4), 1.4), Vector3(0, -0.1, 0.36), Vector3(90, 0, 0))


func _antimatter(color: Color) -> void:
	_put(ball(0.26), paint(Color(0.04, 0.02, 0.08)), Vector3.ZERO)
	_put(hoop(0.42, 0.36), paint(color, 2.0), Vector3.ZERO, Vector3(24, 0, 0))
	_put(hoop(0.5, 0.46), paint(Color(1.0, 0.5, 0.9), 1.6), Vector3.ZERO, Vector3(-40, 0, 50))


func _floatstone(color: Color) -> void:
	for item: Array in [[Vector3(0, 0, 0), 0.42, 20], [Vector3(0.26, 0.2, 0.1), 0.2, 50], [Vector3(-0.28, -0.14, 0.08), 0.18, 10]]:
		_put(cube(item[1], item[1] * 0.8, item[1]), paint(Color(0.5, 0.52, 0.66)), item[0], Vector3(12, item[2], 14))
	_put(hoop(0.52, 0.47), paint(color, 1.6), Vector3(0, -0.05, 0), Vector3(10, 0, 0))


## 구급 상자
func _heal(_color: Color) -> void:
	_put(cube(0.68, 0.46, 0.3), paint(PALE), Vector3(0, -0.05, 0))
	_put(cube(0.3, 0.06, 0.08), paint(STEEL), Vector3(0, 0.25, 0))
	for size: Vector2 in [Vector2(0.28, 0.1), Vector2(0.1, 0.28)]:
		_put(cube(size.x, size.y, 0.34), paint(Color(0.3, 0.95, 0.5), 1.6), Vector3(0, -0.05, 0))


# --- 장치 ---

## 치료 장치: 약물이 차오르는 유리관을 두른 침상
class Clinic extends Node3D:
	const GREEN := Color(0.25, 0.9, 0.5)
	var _clock: float = 0.0
	var _cross: Node3D
	var _tubes: Array[Node3D] = []

	func _init() -> void:
		var body := Trinket.paint(Color(0.62, 0.66, 0.74))
		var dark := Trinket.paint(Trinket.STEEL)
		for item: Array in [[Trinket.rod(1.05, 1.2, 0.16, 8), dark, Vector3(0, 0.08, 0)], [Trinket.rod(0.86, 0.95, 0.12, 8), body, Vector3(0, 0.2, 0)], [Trinket.hoop(0.82, 0.72), Trinket.paint(GREEN, 1.1), Vector3(0, 0.27, 0)],
				[Trinket.cube(1.5, 1.7, 0.34), body, Vector3(0, 1.1, -0.72)], [Trinket.cube(1.62, 0.18, 0.44), dark, Vector3(0, 2.0, -0.72)], [Trinket.cube(0.9, 0.7, 0.05), Trinket.paint(Color(0.03, 0.16, 0.14)), Vector3(0, 1.3, -0.54)],
				[Trinket.cube(1.2, 0.08, 0.4), Trinket.paint(GREEN, 0.7), Vector3(0, 0.42, -0.6)]]:
			add_child(Shapes.instance(item[0], item[1], item[2]))
		# 심장 박동 선
		var last := Vector2(-0.38, 0)
		for p: Vector2 in [Vector2(-0.16, 0), Vector2(-0.08, 0.2), Vector2(0.03, -0.2), Vector2(0.11, 0), Vector2(0.38, 0)]:
			var bar := Shapes.instance(Trinket.cube(last.distance_to(p) + 0.03, 0.045, 0.03), Trinket.paint(GREEN, 1.6), Vector3((last.x + p.x) * 0.5, 1.3 + (last.y + p.y) * 0.5, -0.5))
			bar.rotation.z = (p - last).angle()
			add_child(bar)
			last = p
		for side: float in [-1.0, 1.0]:
			add_child(Shapes.instance(Trinket.rod(0.2, 0.24, 0.2), dark, Vector3(side * 0.95, 0.3, -0.35)))
			add_child(Shapes.instance(Trinket.rod(0.2, 0.2, 0.14), dark, Vector3(side * 0.95, 1.5, -0.35)))
			var tube := Node3D.new()
			tube.position = Vector3(side * 0.95, 0.4, -0.35)
			tube.add_child(Shapes.instance(Trinket.rod(0.15, 0.15, 1.0), Trinket.paint(GREEN, 0.8), Vector3(0, 0.5, 0)))
			add_child(tube)
			_tubes.append(tube)
		_cross = Node3D.new()
		_cross.position.y = 2.6
		for size: Vector2 in [Vector2(0.56, 0.18), Vector2(0.18, 0.56)]:
			_cross.add_child(Shapes.instance(Trinket.cube(size.x, size.y, 0.16), Trinket.paint(GREEN, 1.3)))
		add_child(_cross)
		var rise := Plume.cubes(self, 14, 1.4, 0.6, GREEN, 0.6, 1.2, 0.08)
		rise.position.y = 0.3
		rise.gravity = Vector3.ZERO
		var lamp := OmniLight3D.new()
		lamp.light_color = GREEN
		lamp.light_energy = 1.0
		lamp.omni_range = 4.5
		lamp.position = Vector3(0, 1.2, 1.4)
		add_child(lamp)

	func _process(delta: float) -> void:
		_clock += delta
		_cross.rotation.y = snappedf(_clock * 1.2, PI / 24.0)
		for i in _tubes.size():
			_tubes[i].scale.y = 0.82 + 0.18 * sin(_clock * 1.6 + i * 2.0)


## 자동 판매기: 불 켜진 진열창과 단추
static func vending() -> Node3D:
	var out := Node3D.new()
	var blue := Color(0.2, 0.45, 0.8)
	for item: Array in [[cube(1.5, 2.2, 0.8), paint(blue.darkened(0.2)), Vector3(0, 1.15, -0.1)], [cube(1.6, 0.14, 0.9), paint(STEEL), Vector3(0, 0.07, -0.1)], [cube(1.56, 0.3, 0.86), paint(Color(0.5, 0.85, 1.0), 1.7), Vector3(0, 2.3, -0.1)],
			[cube(0.95, 1.2, 0.04), paint(Color(0.05, 0.1, 0.2)), Vector3(-0.2, 1.45, 0.31)], [cube(0.95, 0.24, 0.05), paint(Color(0.04, 0.05, 0.08)), Vector3(-0.2, 0.5, 0.31)], [cube(0.26, 0.36, 0.05), paint(Color(0.4, 1.0, 0.7), 1.3), Vector3(0.52, 1.75, 0.31)]]:
		out.add_child(Shapes.instance(item[0], item[1], item[2]))
	var tones := [Color(1.0, 0.5, 0.4), Color(1.0, 0.85, 0.4), Color(0.5, 1.0, 0.6), Color(0.6, 0.7, 1.0)]
	for row in 3:
		out.add_child(Shapes.instance(cube(0.92, 0.03, 0.08), paint(STEEL), Vector3(-0.2, 0.96 + row * 0.38, 0.36)))
		for i in 4:
			out.add_child(Shapes.instance(rod(0.075, 0.075, 0.22, 8), paint(tones[(i + row) % 4], 0.9), Vector3(-0.53 + i * 0.22, 1.09 + row * 0.38, 0.38)))
	for i in 3:
		out.add_child(Shapes.instance(cube(0.18, 0.09, 0.06), paint(BRASS, 0.5), Vector3(0.52, 1.4 - i * 0.16, 0.32)))
	var lamp := OmniLight3D.new()
	lamp.light_color = Color(0.6, 0.85, 1.0)
	lamp.light_energy = 2.0
	lamp.omni_range = 4.5
	lamp.position = Vector3(0, 1.6, 1.3)
	out.add_child(lamp)
	return out


## 유물 분해기: 맞물린 두 굴림대
static func shredder() -> Node3D:
	var out := Node3D.new()
	var red := Color(1.0, 0.35, 0.3)
	for item: Array in [[cube(1.5, 0.7, 1.0), paint(STEEL), Vector3(0, 0.35, 0)], [cube(1.6, 0.12, 1.1), paint(STEEL.lightened(0.2)), Vector3(0, 0.72, 0)], [cube(1.0, 0.08, 0.05), paint(red, 1.8), Vector3(0, 0.42, 0.52)]]:
		out.add_child(Shapes.instance(item[0], item[1], item[2]))
	for side: float in [-1.0, 1.0]:
		out.add_child(Shapes.instance(cube(0.16, 0.6, 1.1), paint(STEEL.darkened(0.25)), Vector3(side * 0.74, 1.05, 0)))
		var roll := Shapes.instance(rod(0.22, 0.22, 1.3, 8), paint(Color(0.6, 0.62, 0.7)), Vector3(0, 1.0, side * 0.24))
		roll.rotation_degrees.z = 90
		out.add_child(roll)
		for i in 5:
			out.add_child(Shapes.instance(cube(0.1, 0.54, 0.16), paint(red, 0.35), Vector3(-0.5 + i * 0.25, 1.0, side * 0.24)))
	return out


## 보급 상자
static func crate(color: Color) -> Node3D:
	var out := Node3D.new()
	for item: Array in [[cube(1.4, 0.7, 0.95), paint(Color(0.32, 0.3, 0.28)), Vector3(0, 0.38, 0)], [cube(1.46, 0.24, 1.0), paint(color.darkened(0.25)), Vector3(0, 0.84, 0)], [cube(0.3, 0.34, 0.06), paint(color, 1.3), Vector3(0, 0.66, 0.51)]]:
		out.add_child(Shapes.instance(item[0], item[1], item[2]))
	for side: float in [-1.0, 1.0]:
		out.add_child(Shapes.instance(cube(0.12, 1.0, 1.04), paint(BRASS), Vector3(side * 0.55, 0.5, 0)))
	return out


## 봉쇄 구역의 비상문
static func hatch(color: Color) -> Node3D:
	var out := Node3D.new()
	out.add_child(Shapes.instance(rod(1.0, 1.1, 0.14, 8), paint(STEEL), Vector3(0, 0.07, 0)))
	out.add_child(Shapes.instance(rod(0.76, 0.76, 0.08, 8), paint(STEEL.darkened(0.4)), Vector3(0, 0.17, 0)))
	for i in 4:
		var bar := Shapes.instance(cube(1.5, 0.06, 0.16), paint(color, 1.4), Vector3(0, 0.23, 0))
		bar.rotation_degrees.y = i * 45
		out.add_child(bar)
	for i in 4:
		var a := (i + 0.5) * TAU / 4.0
		out.add_child(Shapes.instance(cube(0.12, 0.8, 0.12), paint(STEEL.lightened(0.2)), Vector3(sin(a) * 1.0, 0.4, cos(a) * 1.0)))
		out.add_child(Shapes.instance(cube(0.16, 0.12, 0.16), paint(color, 2.0), Vector3(sin(a) * 1.0, 0.85, cos(a) * 1.0)))
	return out


## 장치의 역할에 맞는 모형. 없으면 null
static func device(prop: Prop) -> Node3D:
	if prop.data.has("model"):
		return make(prop.data["model"], prop.color)
	match prop.data.get("role", ""):
		"fountain":
			return Clinic.new()
		"shop":
			return Stall.make(true)
		"garden":
			return GrapeVine.make()
		"vending":
			return vending()
		"purge":
			return shredder()
		"chest", "keepsakes":
			return crate(prop.color)
		"sealed":
			return hatch(prop.color)
	return null
