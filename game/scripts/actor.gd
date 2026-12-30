class_name Actor
extends Node3D
## 리샤와 적의 공통: 히트스톱, 밀림, 번쩍임

var radius: float = 0.5
var hitstop: float = 0.0
var flash: float = 0.0
var flash_color: Color = Color.WHITE
var knock_velocity: Vector3 = Vector3.ZERO
var knock_time: float = 0.0
## 상태 이상: 이름 → {stacks, time, beat, power}. 다루는 곳은 mods/status.gd
var statuses: Dictionary = {}
## 설정: 번쩍임을 끄면 색을 바꾸지 않는다
static var flash_enabled: bool = true
var _painted: Array[Array] = []


func paint(node: MeshInstance3D) -> MeshInstance3D:
	if not node.material_override is StandardMaterial3D:
		return node
	var mat: StandardMaterial3D = node.material_override
	# 번쩍일 때마다 빛을 켜고 끄면 엔진이 셰이더를 새로 만드느라 멈춘다. 늘 켜 두고 색만 바꾼다(검정이면 빛나지 않는다)
	if not mat.emission_enabled:
		mat.emission = Color.BLACK
		mat.emission_enabled = true
		Shapes.keep(mat)
	_painted.append([mat, mat.albedo_color, mat.emission])
	return node


func start_flash(color: Color, time: float) -> void:
	flash_color = color
	flash = time
	_apply_flash(flash_enabled)


func _apply_flash(on: bool) -> void:
	for pair in _painted:
		var mat: StandardMaterial3D = pair[0]
		mat.albedo_color = flash_color if on else pair[1]
		mat.emission = flash_color if on else pair[2]


func tick_flash(delta: float) -> void:
	if flash > 0.0:
		flash -= delta
		if flash <= Balance.EPS:
			flash = 0.0
			_apply_flash(false)


func push(dir: Vector3, distance: float) -> void:
	knock_velocity = dir * (distance / Balance.KNOCK_TIME)
	knock_time = Balance.KNOCK_TIME


## 아직 남은 밀림(m)
func pushed() -> float:
	return knock_velocity.length() * maxf(knock_time, 0.0)


func tick_knock(delta: float) -> void:
	if knock_time > Balance.EPS:
		var step := minf(delta, knock_time)
		position = Shapes.clamp_room(position + knock_velocity * step, radius)
		knock_time -= step


## 히트스톱 중이면 시간을 소모하고 true
func consume_hitstop(delta: float) -> bool:
	if hitstop > Balance.EPS:
		hitstop -= delta
		return true
	return false
