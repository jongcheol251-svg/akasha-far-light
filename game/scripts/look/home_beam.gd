class_name HomeBeam
extends Node3D
## 탐사선으로 귀환하는 빛기둥. 모험가마다 하나씩 내려와 몸을 감싸고 끌어 올린다. 보이기만 하고 규칙에는 손대지 않는다

const TIME := 1.6
const TONE := Color(0.62, 0.88, 1.0)

var who: Hero
var clock: float = 0.0
var _core: MeshInstance3D
var _veil: MeshInstance3D
var _hoops: Array[MeshInstance3D] = []


static func wanted() -> bool:
	return Look.can_draw()


static func play(game: Game) -> void:
	for seat in game.seats:
		var beam := HomeBeam.new()
		beam.who = seat.hero
		game.add_child(beam)
		beam.global_position = Vector3(seat.hero.position.x, 0, seat.hero.position.z)


func _ready() -> void:
	_core = _tube(0.5, Color(1.0, 1.0, 1.0, 0.26))
	_veil = _tube(1.15, Color(TONE, 0.2))
	for i in 4:
		var ring := MeshInstance3D.new()
		var mesh := TorusMesh.new()
		mesh.inner_radius = 1.02
		mesh.outer_radius = 1.14
		ring.mesh = mesh
		ring.material_override = _glow(Color(TONE, 0.8))
		add_child(ring)
		_hoops.append(ring)
	_process(0.0)


func _tube(radius: float, tone: Color) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = 18.0
	mesh.cap_top = false
	mesh.cap_bottom = false
	node.mesh = mesh
	node.position.y = 9.0
	node.material_override = _glow(tone)
	add_child(node)
	return node


static func _glow(tone: Color) -> StandardMaterial3D:
	var out := Shapes.material(tone, true)
	out.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	out.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	out.cull_mode = BaseMaterial3D.CULL_DISABLED
	return out


func _process(delta: float) -> void:
	clock += delta
	var t := clampf(clock / TIME, 0.0, 1.0)
	# 내려와 감싸고(0.25까지), 끌어 올린 뒤(0.45~0.85), 가늘어지며 사라진다
	var wide := smoothstep(0.0, 0.2, t) * (1.0 - smoothstep(0.8, 1.0, t))
	for tube: MeshInstance3D in [_core, _veil]:
		tube.scale = Vector3(maxf(wide, 0.01), 1.0, maxf(wide, 0.01))
	for i in _hoops.size():
		var lift := fposmod(t * 2.2 + i * 0.25, 1.0)
		_hoops[i].position.y = lift * 4.5
		_hoops[i].scale = Vector3.ONE * maxf(wide * (1.0 - lift * 0.55), 0.01)
	if is_instance_valid(who):
		var lift := smoothstep(0.4, 0.85, t)
		who._body.position.y = lift * lift * 9.0
		who._body.scale = Vector3(maxf(1.0 - lift * 0.7, 0.05), 1.0 + lift * 0.6, maxf(1.0 - lift * 0.7, 0.05))
		who.visible = t < 0.85
