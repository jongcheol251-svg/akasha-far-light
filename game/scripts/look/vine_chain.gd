class_name VineChain
extends Node3D
## 브린의 사슬 낫: 가시덩굴을 엮은 고리들과 그 끝의 갈고리 날. 규칙은 건드리지 않는다.
## reach: 두 곳을 잇는 사슬(날은 던진 것이 따로 그린다), swing: 날을 매단 사슬이 부채꼴을 쓸고 지나간다

const STEP := 0.36
const SWING := 0.3

var _links: Array[Node3D] = []
var _blade: Node3D = null
var _spec: Dictionary = {}
var _time: float = 0.0


func _init() -> void:
	top_level = true


func reach(from: Vector3, to: Vector3, slack: float = 0.1) -> void:
	global_position = Vector3.ZERO
	var length := from.distance_to(to)
	var count := maxi(int(length / STEP), 1)
	var way := (to - from).normalized() if length > 0.01 else Vector3.BACK
	var aside := way.cross(Vector3.UP).normalized()
	_have(count)
	for i in count:
		var t := (i + 0.5) / count
		# 팽팽한 사슬도 조금 출렁인다
		var sway := sin(t * PI) * slack
		_links[i].position = from.lerp(to, t) + Vector3(0, -sway, 0) + aside * sin(t * TAU * 1.5 + length) * slack * 0.5
		_links[i].basis = Basis.looking_at(-way, Vector3.UP if i % 2 == 0 else aside) if absf(way.y) < 0.98 else Basis()


func _have(count: int) -> void:
	while _links.size() < count:
		var link := Voxel.solid("vine_link", [_links.size() % 3])
		add_child(link)
		_links.append(link)
	for i in _links.size():
		_links[i].visible = i < count


## step 1과 2는 서로 반대로 쓸고, 3은 크게 돌아 바닥을 찍는다
func swing(at: Vector3, facing: Vector3, reach_far: float, angle: float, step: int) -> void:
	_spec = {"at": at, "yaw": Shapes.yaw(facing), "reach": reach_far, "half": deg_to_rad(angle) * 0.5, "step": step}
	_time = 0.0
	if _blade == null:
		_blade = Voxel.solid("hook", [Color(0.72, 0.12, 0.24)])
		add_child(_blade)
	visible = true
	_place()


func _process(delta: float) -> void:
	if _spec.is_empty():
		return
	_time += delta
	if _time >= SWING:
		_spec = {}
		visible = false
		return
	_place()


func _place() -> void:
	var t := clampf(_time / SWING, 0.0, 1.0)
	var step: int = _spec["step"]
	var side := -1.0 if step == 2 else 1.0
	# 처음에 빠르게 뻗고, 끝에 손으로 감겨 온다
	var go := 1.0 - pow(1.0 - minf(t / 0.62, 1.0), 2.4)
	var turn: float = _spec["yaw"] + side * lerpf(-_spec["half"], _spec["half"], go)
	var far: float = _spec["reach"] * (0.55 + 0.4 * sin(minf(t / 0.62, 1.0) * PI * 0.75)) * (1.0 if t < 0.62 else 1.0 - (t - 0.62) / 0.38 * 0.8)
	var high := 0.85 if step < 3 else lerpf(2.1, 0.35, go)
	var way := Vector3(sin(turn), 0, cos(turn))
	var hand: Vector3 = _spec["at"] + Vector3(0, 0.95, 0) + way * 0.3
	var tip: Vector3 = _spec["at"] + way * far + Vector3(0, high, 0)
	reach(hand, tip, 0.22)
	_blade.position = tip
	_blade.rotation = Vector3(0, turn + side * 0.7, side * 0.35)
	_blade.scale = Vector3.ONE * (1.7 if step < 3 else 2.2)
