class_name VineChain
extends Node3D
## 브린의 사슬 낫: 가시덩굴을 엮은 고리들과 그 끝의 갈고리 날. 규칙은 건드리지 않는다.
## reach: 두 곳을 잇는 사슬(날은 던진 것이 따로 그린다), swing: 날을 매단 사슬이 부채꼴을 베고 멈췄다가 돌아온다

const STEP := 0.36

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
		# slack이 0이면 자를 댄 듯 곧다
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


## step 1과 2는 서로 반대로 베고, 3은 높이 들어 크게 돌며 내리찍는다. active는 판정이 이어지는 시간
func swing(who: Node3D, reach_far: float, angle: float, step: int, active: float) -> void:
	_spec = {"who": who, "yaw": Shapes.yaw(who.get("facing")), "reach": reach_far, "half": deg_to_rad(angle) * 0.5, "step": step,
		"cut": active, "hold": active * (0.6 if step < 3 else 0.9), "back": active * 0.8}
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
	if _time >= _spec["cut"] + _spec["hold"] + _spec["back"]:
		_spec = {}
		visible = false
		return
	_place()


## 베기: 처음부터 곧게 뻗은 사슬이 빠르게 돈다. 멈춤: 끝 각도에서 꼼짝하지 않는다. 거두기: 각도는 그대로, 손으로 곧장 당겨 온다
func _place() -> void:
	var step: int = _spec["step"]
	var side := -1.0 if step == 2 else 1.0
	var cut := clampf(_time / _spec["cut"], 0.0, 1.0)
	var pull := clampf((_time - _spec["cut"] - _spec["hold"]) / _spec["back"], 0.0, 1.0)
	var turn: float = _spec["yaw"] + side * lerpf(-_spec["half"], _spec["half"], 1.0 - pow(1.0 - cut, 1.6))
	var far: float = _spec["reach"] * lerpf(lerpf(0.72, 0.95, minf(cut * 3.0, 1.0)), 0.25, pull * pull)
	var high := 0.95 if step < 3 else lerpf(lerpf(2.2, 0.3, cut * cut), 0.8, pull)
	var way := Vector3(sin(turn), 0, cos(turn))
	var at: Vector3 = (_spec["who"] as Node3D).global_position
	var tip := at + way * far + Vector3(0, high, 0)
	reach(at + Vector3(0, 1.12, 0) + way * 0.5, tip, 0.0)
	_blade.position = tip
	# 날은 나아가는 쪽으로 눕고, 거둘 때는 사슬을 따라 끌려온다
	_blade.rotation = Vector3(0, turn + side * lerpf(0.7, 0.15, maxf(pull, 0.0)), side * 0.35)
	_blade.scale = Vector3.ONE * (1.7 if step < 3 else 2.2) * lerpf(1.0, 0.7, pull)
