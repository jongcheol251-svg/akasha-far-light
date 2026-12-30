class_name Feedback
extends Node3D
## 흔들림과 짧게 사라지는 이펙트. 2.5D에서는 정육면체 도트로 쌓은 입체(Voxel), 도형 화면과 시험에서는 납작한 도형이다

## 설정: 화면 흔들림 배율
static var shake_scale: float = 1.0
## 한꺼번에 보이는 이펙트의 수. 넘으면 오래된 것부터 지운다
const MOST := 48
const LAMPS := 4

var camera_rig: CameraRig
## 지금이 이 화면 사람의 차례인가. 남의 타격에는 화면이 흔들리지 않는다
var mine: bool = true
var game: Game
## 지금 그리는 이펙트의 주인. 없으면 적과 방의 것이라 흐리지 않는다
var by: Seat = null
var _effects: Array[Dictionary] = []
var _count: int = 0
var _lamps: int = 0
var _clock: float = 0.0
var _calm: Dictionary = {}

const HEAL := Color(0.35, 1.0, 0.55)
static var _plus: Mesh = null


func shake(strength: float, time: float) -> void:
	if mine:
		camera_rig.shake(strength * shake_scale, time)


## 모험가의 차례 도중에 생기는 적과 방의 이펙트(적이 터짐, 보스의 변화, 무너지는 기둥)
func plainly(work: Callable) -> void:
	var was := by
	by = null
	work.call()
	by = was


## who의 이펙트로 그린다
func owned(who: Seat, work: Callable) -> void:
	var was := by
	by = who
	work.call()
	by = was


func _add(node: Node3D, at: Vector3, time: float, grow_from: float) -> void:
	var clear := Veil.of(by, game)
	if clear <= 0.0:
		node.free()
		return
	if not node is OmniLight3D:
		Veil.put(node, clear)
	node.position += at
	add_child(node)
	_effects.append({"node": node, "time": time, "total": time, "from": grow_from})
	if _effects.size() > MOST:
		_drop(_effects[0])


func voxel(kind: String, args: Array, color: Color, at: Vector3, turn: float, time: float) -> void:
	if not Voxel.ready() or Veil.of(by, game) <= 0.0:
		return
	var node := Voxel.make(kind, args, color)
	node.rotation.y = turn
	_add(node, at, time, 1.0)


## name의 이펙트를 gap초 안에 또 그리려 하면 거짓
func calm(name: String, gap: float) -> bool:
	if _clock < float(_calm.get(name, -1.0)):
		return false
	_calm[name] = _clock + gap
	return true


## 같은 모양을 되풀이할 때 돌려 놓는 각도
func spin() -> float:
	_count += 1
	return _count * 2.39996


## 탄을 튕겨 내는 넓이. 자주 나오므로 얇다
func hoop(at: Vector3, radius: float, color: Color) -> void:
	if Voxel.ready():
		voxel("hoop", [snappedf(radius, 0.2)], color, at, 0.0, 0.34)
	else:
		area(at, radius, color)


## 큰 기술은 둘레의 바닥과 인물을 잠깐 비춘다
func flare(at: Vector3, color: Color, reach: float, energy: float) -> void:
	var clear := Veil.of(by, game)
	if _lamps >= LAMPS or clear <= 0.0:
		return
	_lamps += 1
	var lamp := OmniLight3D.new()
	lamp.light_color = color
	lamp.omni_range = reach + 2.0
	lamp.light_energy = energy
	lamp.position.y = 1.2
	lamp.light_energy *= clear
	lamp.set_meta("energy", energy * clear)
	_add(lamp, at, 0.3, 1.0)


func slash(at: Vector3, facing: Vector3, step: int, reach: float, angle: float, tone: Color = Color(1.0, 0.85, 0.4), time: float = 0.0) -> void:
	if Voxel.ready():
		voxel("slash", [snappedf(reach, 0.1), snappedf(angle, 5.0), step], tone, at, Shapes.yaw(facing), time if time > 0.0 else 0.3 if step < 3 else 0.36)
		return
	var color := Color(1, 1, 1, 0.6) if step == 1 else Color(1.0, 0.85, 0.4, 0.65)
	var node := Shapes.sector(reach, angle, color, 0.8)
	node.material_override = Look.flat(color, -1.0 if step == 2 else 1.0)
	node.position.y = 0.5
	node.rotation.y = Shapes.yaw(facing)
	_add(node, at, 0.12, 0.85)


func shockwave(at: Vector3, radius: float = Balance.E_RADIUS, tone: Color = Color(1.0, 0.55, 0.9)) -> void:
	if Voxel.ready():
		voxel("wave", [snappedf(radius, 0.2)], tone, at, 0.0, 0.42)
		flare(at, tone, radius, 3.0)
		return
	_add(Shapes.sector(radius, 360.0, Color(1.0, 0.55, 0.9, 0.7), radius * 0.7), at, 0.35, 0.1)


## 유물 효과용: 부채꼴(360이면 원)
func area(at: Vector3, radius: float, color: Color, facing: Vector3 = Vector3.BACK, angle: float = 360.0) -> void:
	if Voxel.ready():
		voxel("blast", [snappedf(radius, 0.2), snappedf(angle, 10.0)], color, at, Shapes.yaw(facing), 0.36)
		if radius >= 2.4:
			flare(at, color, radius, 1.6)
		return
	var node := Shapes.sector(radius, angle, color)
	node.rotation.y = Shapes.yaw(facing)
	_add(node, at, 0.2, 0.6)


## 유물 효과용: 두 점을 잇는 선. style은 bolt(번개) 또는 cord(줄, 덩굴, 사슬)
func line(from: Vector3, to: Vector3, color: Color, style: String = "bolt") -> void:
	var length := Shapes.flat_distance(from, to)
	if Voxel.ready():
		if length < 0.2:
			return
		_count += 1
		var node := Voxel.make(style, [snappedf(length, 0.4) + 0.2, _count % 4] if style == "bolt" else [snappedf(length, 0.4) + 0.2], color)
		node.rotation.y = Shapes.yaw(Shapes.flat_dir(from, to, Vector3.BACK))
		_add(node, Vector3(from.x, 0.85, from.z), 0.38 if style == "bolt" else 0.36, 1.0)
		return
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.12, 0.05, length)
	var node := Shapes.instance(mesh, Shapes.material(color, true), Vector3(0, 0.8, 0))
	node.rotation.y = Shapes.yaw(Shapes.flat_dir(from, to, Vector3.BACK))
	_add(node, Vector3((from.x + to.x) * 0.5, 0, (from.z + to.z) * 0.5), 0.15, 1.0)


## 몸을 던져 지나간 길. 폭이 곧 때린 넓이다
func sweep(from: Vector3, to: Vector3, width: float, color: Color) -> void:
	var length := Shapes.flat_distance(from, to)
	if length < 0.3:
		return
	var node := Node3D.new()
	var floor_mesh := BoxMesh.new()
	floor_mesh.size = Vector3(width * 2.0, 0.02, length)
	node.add_child(Shapes.instance(floor_mesh, Shapes.material(Color(color, 0.24), true)))
	for side: float in [-1.0, 1.0]:
		var edge := BoxMesh.new()
		edge.size = Vector3(0.1, 0.06, length)
		node.add_child(Shapes.instance(edge, Shapes.material(Color(color.lightened(0.3), 0.85), true), Vector3(width * side, 0.02, 0)))
	node.position.y = 0.05
	node.rotation.y = Shapes.yaw(Shapes.flat_dir(from, to, Vector3.BACK))
	_add(node, (from + to) * 0.5 * Vector3(1, 0, 1), 0.38, 1.0)


# --- 기술마다의 모습. 그릴 수 없으면 예전 도형으로 대신한다 ---

## 두 점 사이에 놓이는 것(cuts, streak, vines)
func along(kind: String, from: Vector3, to: Vector3, width: float, tone: Color, more: Array = [], time: float = 0.42) -> void:
	var length := Shapes.flat_distance(from, to)
	if length < 0.3:
		return
	if not Voxel.ready():
		sweep(from, to, width, tone)
		return
	var args: Array = [snappedf(length, 0.5) + 0.25, snappedf(width, 0.1)]
	args.append_array(more)
	voxel(kind, args, tone, Vector3(from.x, 0, from.z), Shapes.yaw(Shapes.flat_dir(from, to, Vector3.BACK)), time)


## 지나간 길에 어지럽게 그어지는 검격
func cuts(from: Vector3, to: Vector3, width: float, tone: Color) -> void:
	along("cuts", from, to, width, tone, [], 0.5)
	flare(to, tone, 3.0, 2.4)


## 일곱 빛깔의 띠
func ribbons(from: Vector3, to: Vector3, width: float, count: int = 6) -> void:
	if not Voxel.ready():
		sweep(from, to, width, Color(1.0, 0.75, 0.95))
		return
	for i in count:
		along("ribbon", from, to, width, Color.from_hsv(float(i) / count, 0.7, 1.0), [snappedf(TAU * i / count, 0.1)], 0.55)
	flare(to, Color(1.0, 0.8, 0.95), 3.5, 2.8)


## 한 자리에서 퍼지는 것(storm, briar, splash, swirl, petals)
func bloom(kind: String, at: Vector3, radius: float, tone: Color, more: Array = [], time: float = 0.5, facing: Vector3 = Vector3.BACK) -> void:
	if not Voxel.ready():
		area(at, radius, Color(tone, 0.7), facing)
		return
	var args: Array = [snappedf(radius, 0.2)]
	args.append_array(more)
	voxel(kind, args, tone, at, Shapes.yaw(facing), time)
	flare(at, tone, radius, 2.0)


## 가운데에서 사방으로 뻗는 번개
func bolts(at: Vector3, radius: float, tone: Color, count: int = 7) -> void:
	if not Voxel.ready():
		area(at, radius, Color(tone, 0.8))
		return
	for i in count:
		var turn := TAU * (i + 0.5 * (_count % 2)) / count
		line(at, at + Vector3(sin(turn), 0, cos(turn)) * radius, tone)
	voxel("burst_ring", [snappedf(radius * 0.7, 0.2)], tone, at + Vector3(0, 0.7, 0), 0.0, 0.32)
	flare(at, tone, radius, 3.0)


## 앞으로 꽂히는 주먹
func thrust(at: Vector3, facing: Vector3, reach: float, wide: float, tone: Color) -> void:
	if Voxel.ready():
		voxel("thrust", [snappedf(reach, 0.2), snappedf(wide, 0.1)], tone, at, Shapes.yaw(facing), 0.34)


## 곧게 내지르는 강철 주먹. reach는 주먹이 멈추는 거리, wide는 꽂힌 자리가 터지는 넓이. hand는 1 오른손, -1 왼손
func fist(at: Vector3, facing: Vector3, reach: float, wide: float, hand: float, heavy: bool, tone: Color) -> void:
	if not Voxel.ready():
		return
	voxel("fist", [snappedf(reach, 0.2), 0.15 if heavy else 0.115, hand], tone, at, Shapes.yaw(facing), 0.42 if heavy else 0.3)
	# 상대의 몸에 가리지 않게 카메라 쪽으로 조금 당겨 놓는다
	voxel("impact", [snappedf(wide, 0.1), 0.13 if heavy else 0.095], tone, at + facing * reach + Vector3(0, 1.1, 0.35), 0.0, 0.42 if heavy else 0.3)
	if heavy:
		flare(at + facing * reach, tone, 2.6, 2.2)


## 하늘에서 떨어지는 번개나 빛줄기
func fall(at: Vector3, color: Color) -> void:
	if not Voxel.ready():
		return
	_count += 1
	var node := Voxel.make("bolt", [5.0, _count % 4], color)
	node.rotation.x = -PI * 0.5
	_add(node, Vector3(at.x, 0.1, at.z), 0.38, 1.0)


func burst(at: Vector3, size: float, tone: Color = Color(1.0, 0.5, 0.14)) -> void:
	if Voxel.ready():
		voxel("boom", [clampf(snappedf(size * 2.0, 0.2), 0.8, 4.0)], tone, at, 0.0, 0.5)
		flare(at, tone, size * 2.0, 2.2)
		return
	_add(Shapes.sector(size * 2.0, 360.0, Color(1.0, 0.7, 0.2, 0.8), size), at, 0.2, 0.3)


# --- 2.5D에서만 보이는 것 ---

## 맞은 자리의 빛살
func spark(at: Vector3, tone: Color) -> void:
	if Voxel.ready():
		_count += 1
		voxel("spark", [_count % 5], tone, at, _count * 1.7, 0.2)


## 쏘는 순간의 섬광
func muzzle(at: Vector3, dir: Vector3, tone: Color) -> void:
	if Voxel.ready():
		_count += 1
		voxel("muzzle", [_count % 3], tone, at, Shapes.yaw(dir), 0.16)


## 박자를 맞춘 순간: 앞에서 사방으로 튀는 흰빛과 그 인물의 색
func flash(at: Vector3, tone: Color) -> void:
	if not Voxel.ready():
		return
	for i in 3:
		voxel("spark", [i], Color.WHITE if i == 0 else tone, at + Vector3(0, 0.9, 0), TAU * i / 3.0, 0.26)
	voxel("burst_ring", [1.5], tone, at + Vector3(0, 0.9, 0), 0.0, 0.3)
	flare(at, tone.lerp(Color.WHITE, 0.5), 3.0, 4.0)


func puff(at: Vector3, size: float, tone: Color) -> void:
	if Voxel.ready():
		voxel("puff", [snappedf(size, 0.2)], tone, at, 0.0, 0.42)


## 회복: 발밑의 고리와 몸을 감싸며 떠오르는 십자. 많이 찰수록 크고 많다
func heal(who: Actor, amount: float) -> void:
	if not Look.can_draw() or Veil.of(by, game) <= 0.0:
		return
	var big := clampf(amount / 30.0, 0.0, 1.0)
	var out := Plume.cubes(who, int(lerpf(4.0, 26.0, big)), lerpf(0.8, 1.3, big), 0.75, HEAL, 1.2, lerpf(2.2, 3.4, big), 0.2)
	out.mesh = _cross()
	out.position.y = 0.4
	out.gravity = Vector3(0, -0.6, 0)
	out.spread = 14.0
	out.explosiveness = 0.55
	out.one_shot = true
	out.finished.connect(out.queue_free)
	out.restart()
	if amount >= 5.0:
		area(who.position, 1.0 + big * 0.6, Color(HEAL, 0.55))
		flare(who.position, HEAL, 2.0 + 2.0 * big, 1.5 + big)


static func _cross() -> Mesh:
	if _plus == null:
		var tool := SurfaceTool.new()
		for size: Vector3 in [Vector3(0.36, 0.12, 0.12), Vector3(0.12, 0.36, 0.12)]:
			var bar := BoxMesh.new()
			bar.size = size
			tool.append_from(bar, 0, Transform3D.IDENTITY)
		tool.set_material(Plume._glow())
		_plus = tool.commit()
	return _plus


func _drop(effect: Dictionary) -> void:
	var node: Node3D = effect["node"]
	if node is OmniLight3D:
		_lamps -= 1
	node.queue_free()
	_effects.erase(effect)


func tick(delta: float) -> void:
	_clock += delta
	for effect in _effects.duplicate():
		effect["time"] -= delta
		var node: Node3D = effect["node"]
		if effect["time"] <= 0.0:
			_drop(effect)
			continue
		var progress: float = 1.0 - effect["time"] / effect["total"]
		if node is Voxel:
			(node as Voxel).at_time(progress)
			continue
		if node is OmniLight3D:
			(node as OmniLight3D).light_energy = float(node.get_meta("energy")) * (1.0 - progress)
			continue
		var size: float = lerpf(effect["from"], 1.0, progress)
		node.scale = Vector3(size, 1, size)


func reset() -> void:
	for effect in _effects:
		effect["node"].queue_free()
	_effects.clear()
	_lamps = 0
	by = null
