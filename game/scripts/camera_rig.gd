class_name CameraRig
extends Node3D
## 회전 없이 리샤를 따라가는 카메라와 흔들림

var camera: Camera3D
var focus: Vector3 = Vector3.ZERO
var shake_strength: float = 0.0
var shake_time: float = 0.0
var shake_total: float = 1.0
var pitch: float = Balance.CAMERA_PITCH
## 큰 적을 함께 보일 때: 물러난 배율과 그쪽으로 기운 거리. 요청(ask)이 끊기면 천천히 돌아온다
var wide: float = 1.0
var pull: Vector3 = Vector3.ZERO
var _ask_wide: float = 1.0
var _ask_pull: Vector3 = Vector3.ZERO


func ask(new_wide: float, new_pull: Vector3) -> void:
	_ask_wide = new_wide
	_ask_pull = new_pull


## 연출이 카메라를 붙잡는다. let_go까지 요청이 이어진 것으로 친다(그리는 속도가 느려도 흔들리지 않는다)
var held: bool = false


func hold(new_wide: float, new_pull: Vector3) -> void:
	held = true
	ask(new_wide, new_pull)


func let_go() -> void:
	held = false
	ask(1.0, Vector3.ZERO)


func setup() -> void:
	camera = Camera3D.new()
	camera.fov = Balance.CAMERA_FOV
	camera.rotation_degrees = Vector3(-Balance.CAMERA_PITCH, 0, 0)
	add_child(camera)
	camera.current = true


func set_pitch(value: float) -> void:
	pitch = value
	camera.rotation_degrees = Vector3(-pitch, 0, 0)
	camera.position = focus + offset()


func offset() -> Vector3:
	var lean := deg_to_rad(pitch)
	return Vector3(0, sin(lean), cos(lean)) * Balance.CAMERA_DISTANCE * wide


func reset(target: Vector3) -> void:
	focus = target
	wide = 1.0
	pull = Vector3.ZERO
	let_go()
	shake_time = 0.0
	shake_strength = 0.0
	camera.position = focus + offset()


func shake(strength: float, time: float) -> void:
	if time <= 0.0:
		return
	if shake_time > 0.0 and strength < shake_strength * shake_time / shake_total:
		return
	shake_strength = strength
	shake_time = time
	shake_total = time


func tick(delta: float, target: Vector3) -> void:
	wide = lerpf(wide, _ask_wide, 1.0 - exp(-delta * 2.5))
	pull = pull.lerp(_ask_pull, 1.0 - exp(-delta * (4.0 if held else 2.5)))
	if not held:
		ask(1.0, Vector3.ZERO)
	focus = focus.lerp(target + pull, 1.0 - exp(-delta / Balance.CAMERA_LAG))
	var jitter := Vector3.ZERO
	if shake_time > 0.0:
		shake_time -= delta
		var power := shake_strength * clampf(shake_time / shake_total, 0.0, 1.0)
		jitter = Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * power
	camera.position = focus + offset() + camera.basis * jitter


## 화면 크기와 무관하게 시야각으로 계산. center는 화면이 보는 자리(없으면 지금 카메라)
func is_on_screen(point: Vector3, center: Vector3 = focus) -> bool:
	var local := Transform3D(camera.basis, center + offset()).affine_inverse() * point
	if local.z >= 0.0:
		return false
	var size := get_viewport().get_visible_rect().size
	var aspect := size.x / size.y if size.y > 200.0 else 16.0 / 9.0
	var half := tan(deg_to_rad(Balance.CAMERA_FOV) * 0.5) * -local.z
	return absf(local.y) <= half and absf(local.x) <= half * aspect


## 함께할 때의 화면 안: 정해 둔 각도와 16:9로 본다. 사람마다 답이 다르면 두 컴퓨터의 싸움이 갈라진다
static func covers(point: Vector3, center: Vector3) -> bool:
	var lean := deg_to_rad(45.0)
	var basis := Basis(Vector3.RIGHT, -lean)
	var local := Transform3D(basis, center + Vector3(0, sin(lean), cos(lean)) * Balance.CAMERA_DISTANCE).affine_inverse() * point
	if local.z >= 0.0:
		return false
	var half := tan(deg_to_rad(Balance.CAMERA_FOV) * 0.5) * -local.z
	return absf(local.y) <= half and absf(local.x) <= half * 16.0 / 9.0


## 화면 좌표가 가리키는 자리. high는 바닥에서 잰 높이
func floor_point(screen: Vector2, high: float = 0.0) -> Vector3:
	var from := camera.project_ray_origin(screen)
	var dir := camera.project_ray_normal(screen)
	if absf(dir.y) < 0.001:
		return focus
	var point := from + dir * ((high - from.y) / dir.y)
	point.y = 0.0
	return point
