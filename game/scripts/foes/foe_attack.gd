class_name FoeAttack
extends RefCounted
## 공격 하나의 공통. 예고(aim, show_mark) → fire → during(active 동안) → stop
## 공통 spec: type, start(시작 거리), min, windup, active, recovery, interval, damage, unblockable, then(이어서 할 공격 번호), status,
## with([[초, 공격 번호], …]): 때리는 동안 그 공격을 예고 없이 함께 낸다. 스스로 예고가 있는 것(유도탄, 폭탄, 고리)만 쓴다

const FOLDER := "res://scripts/foes/attacks/"
## 막을 수 없는(보라색) 공격은 보고 피할 시간을 준다: 자료의 예고에 곱하는 수, 실제 예고의 최소 시간,
## '지금 대쉬' 신호가 켜지는 시점(닿기 전 초), 고리가 퍼지는 속도, 폭탄이 떨어져 터지기까지의 최소 시간
const PURPLE_STRETCH := 1.6
const PURPLE_MIN := 1.4
const PURPLE_CUE := 0.35
const RING_SPEED := 7.5
const FUSE_MIN := 1.3
const FUSE_STRETCH := 1.3
## 막을 수 있는(빨간색) 공격의 예고에 곱하는 수와 실제 예고의 최소 시간. 이어지는 공격은 앞의 것을 보고 있으므로 조금 짧다
const RED_STRETCH := 1.4
const RED_MIN := 0.95
const CHAIN_MIN := 0.7

var foe: Foe
var spec: Dictionary = {}
## 다시 쓸 수 있을 때까지
var ready_in: float = 0.0
var enabled: bool = true
var marks: Array[MeshInstance3D] = []
## 이번 공격에 이미 맞은 사람들
var _met: Array[Hero] = []
var _cued: bool = false
var _locked: bool = false
static var _glow: Material


static func make(owner: Foe, new_spec: Dictionary) -> FoeAttack:
	var out: FoeAttack = (load(FOLDER + new_spec["type"] + ".gd") as GDScript).new()
	out.foe = owner
	out.spec = new_spec
	out.build()
	out.stop()
	return out


# --- 종류마다 바꾸는 것 ---

func build() -> void:
	pass


func begin() -> void:
	pass


## 예고 중, 방향이 굳기 전까지 매 틱
func aim() -> void:
	pass


func fire() -> void:
	pass


## 때리는 순간의 이펙트(2.5D에서만). 예고 표시와 달리 규칙과 이어지지 않는다
func flare() -> void:
	pass


func during(_delta: float) -> void:
	pass


## 다른 공격의 도중에 곁들여 나온다
func burst() -> void:
	fire()


var _joined: int = 0

## with에 적힌 때가 된 공격을 낸다
func join_in() -> void:
	var others: Array = spec.get("with", [])
	while _joined < others.size() and foe.attack_time >= float(others[_joined][0]) - Balance.EPS:
		_joined += 1
		foe.attacks[others[_joined - 1][1]].burst()


## 몇 초 뒤에 모험가에게 닿는가. 지금 자리에서 닿지 않거나 알 수 없으면 INF
func lands_in() -> float:
	return INF


## p에 선 사람이 비켜설 자리. 맞지 않는 자리면 INF. 걸어서 피하는 공격만 알려 준다(자동 플레이가 읽는다)
func refuge(_p: Vector3) -> Vector3:
	return Vector3.INF


## 예고가 끝나기까지
func _left() -> float:
	return windup() - foe.attack_time if foe.attack == Enemy.Attack.WINDUP else 0.0


func place_marks(_progress: float) -> void:
	pass


# --- 공통 ---

func purple() -> bool:
	return spec.get("unblockable", false)


func windup() -> float:
	if purple():
		return maxf(spec.get("windup", 0.6) * PURPLE_STRETCH, PURPLE_MIN * foe.rush())
	# least: 같은 돌진이 되풀이되어 이미 읽은 공격은 예고를 이만큼까지 줄인다
	if spec.has("least"):
		return maxf(spec["windup"], float(spec["least"]) * foe.rush())
	# 행동 속도가 빨라져도 실제 예고는 최소 시간 아래로 줄지 않는다
	return maxf(spec.get("windup", 0.6) * RED_STRETCH, (CHAIN_MIN if spec.get("chained", false) else RED_MIN) * foe.rush())


## 던진 것이 바닥에 표시를 띄우고 터지기까지
func fuse() -> float:
	return maxf(spec.get("fuse", 0.8) * FUSE_STRETCH, FUSE_MIN)


## 때리는 시간
func active() -> float:
	return spec.get("active", 0.1)


## 예고가 끝나기 얼마 전에 방향과 자리가 굳는가. 빨라진 적도 실제로 이만큼 남긴다
func aim_lock() -> float:
	return Balance.AIM_LOCK * foe.rush()


func cue_lead() -> float:
	return PURPLE_CUE


## 닿기 직전에 표시가 하얗게 빛나고 소리가 난다. 이때 대쉬하면 피한다
func cue(on: bool) -> void:
	if on == _cued:
		return
	_cued = on
	for mark in marks:
		mark.material_overlay = glow() if on else null
	if on:
		foe.game.sfx.play("cue")


static func glow() -> Material:
	if _glow == null:
		_glow = Look.flat(Color(1.0, 0.95, 1.0, 0.5))
	return _glow


## 다른 적이 보라색 공격을 예고하는 동안에는 겹쳐 시작하지 않는다
func _crowded() -> bool:
	return foe.game.enemies.any(func(other: Enemy) -> bool:
		return other != foe and other is Foe and other.attack == Enemy.Attack.WINDUP and (other as Foe).current != null and (other as Foe).current.purple())


func usable() -> bool:
	if purple() and _crowded():
		return false
	var distance := Shapes.flat_distance(foe.position, foe.game.hero.position)
	return enabled and ready_in <= 0.0 and not spec.get("chained", false) and distance <= spec.get("start", 3.0) and distance >= spec.get("min", 0.0)


func show_mark(progress: float) -> void:
	for mark in marks:
		mark.visible = true
	place_marks(progress)


func stop() -> void:
	cue(false)
	lock(false)
	for mark in marks:
		mark.visible = false


## 막을 수 없으면 보라색, 막을 수 있으면 빨간색
func color(alpha: float) -> Color:
	return Color(0.65, 0.2, 1.0, alpha) if spec.get("unblockable", false) else Color(1.0, 0.1, 0.1, alpha)


## 도중에 끊기거나 쓰러졌다. 따로 세워 둔 것까지 거둔다
func quit() -> void:
	stop()


func add_mark(mesh: MeshInstance3D) -> MeshInstance3D:
	foe.add_child(mesh)
	marks.append(mesh)
	return mesh


## 자리가 굳으면 테두리가 깜박인다
func lock(on: bool) -> void:
	if on == _locked:
		return
	_locked = on
	for mark in marks:
		Warn.lock(mark, on)


## 앞으로 뻗는 띠. 길이 1짜리로 만들어 늘려 쓴다
func add_strip(width: float, alpha: float) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = Vector3(width, 0.03, 1.0)
	return add_mark(Shapes.instance(mesh, Shapes.material(color(alpha), true)))


## 닿는 범위와, 그 안에서 차오르는 부채꼴 한 쌍
func add_area(radius: float, angle: float) -> void:
	add_mark(Warn.area(radius, angle, color(1.0), false))
	add_mark(Warn.area(radius, angle, color(1.0), true))


func place_strip(mark: MeshInstance3D, dir: Vector3, length: float) -> void:
	mark.position = dir * length * 0.5 + Vector3(0, 0.05, 0)
	mark.rotation.y = Shapes.yaw(dir)
	mark.scale = Vector3(1, 1, maxf(length, 0.01))


## 옅은 띠(닿는 범위 그대로)와, 그 안에서 앞으로 차오르는 진한 띠 한 쌍. 끝까지 차면 공격이 나온다
func add_filling(width: float, strength: float = 1.0) -> void:
	add_mark(Warn.strip(width, color(1.0), false, strength))
	add_mark(Warn.strip(width, color(1.0), true, strength))


## i번째 쌍을 놓는다
func place_filling(i: int, dir: Vector3, length: float, progress: float) -> void:
	place_strip(marks[i * 2], dir, length)
	place_strip(marks[i * 2 + 1], dir, length * clampf(progress, 0.0, 1.0))
	marks[i * 2 + 1].position.y = 0.07


## 방의 크기: dir을 따라 잰 반과 그 옆으로 잰 반
static func along_half(dir: Vector3) -> float:
	return Arena.half.x if absf(dir.x) > 0.5 else Arena.half.y


static func cross_half(dir: Vector3) -> float:
	return Arena.half.y if absf(dir.x) > 0.5 else Arena.half.x


## 이 자리에 가까운 벽에서 맞은편을 보는 방향. 언제나 벽과 나란하다
static func wall_dir(from: Vector3) -> Vector3:
	if absf(from.x) / Arena.half.x > absf(from.z) / Arena.half.y:
		return Vector3(-signf(from.x), 0, 0)
	return Vector3(0, 0, -signf(from.z) if from.z != 0.0 else 1.0)


## 띠의 너비를 바꾼다. 방마다 너비가 다른 예고에 쓴다
static func resize(mark: MeshInstance3D, width: float) -> void:
	(mark.mesh as BoxMesh).size.x = width
	if mark.material_override is ShaderMaterial:
		(mark.material_override as ShaderMaterial).set_shader_parameter("strip", width * 0.5)


## i번째 쌍을 방의 좌표 from에서 dir로 놓는다
func place_band(i: int, from: Vector3, dir: Vector3, length: float, progress: float) -> void:
	place_filling(i, dir, length, progress)
	for k in 2:
		marks[i * 2 + k].position += Vector3(from.x - foe.position.x, 0, from.z - foe.position.z)


func hurt(from: Vector3, kind: String = "melee") -> String:
	var tags: Array[String] = [kind]
	if spec.get("unblockable", false):
		tags.append("unblockable")
	var game := foe.game
	var status: Dictionary = spec.get("status", {})
	return game.combat.apply(game.hero, spec.get("damage", 10.0), "hurt", from, foe, tags, func(result: String) -> void:
		if result == "hit" and not status.is_empty():
			Status.add(game, game.hero, status["id"], status["power"]))


## 지금 차례인 사람이 이번 공격에 이미 맞았는가
func met() -> bool:
	return _met.has(foe.game.hero)


## 때린다. 무적이 아니었으면 같은 공격에 다시 맞지 않는다
func hurt_once(from: Vector3) -> void:
	if hurt(from) != "ignored":
		_met.append(foe.game.hero)


## 여러 번 이어지는 공격의 몇 번째 차례인가. 자동 플레이는 차례마다 새로 알아챈다
func beat_no() -> int:
	return 0


## p가 위험하면 걸어서 갈 수 있는 가장 가까운 안전한 자리, 이미 안전하면 INF. 안전한 자리는 몸의 둘레까지 비어 있어야 한다
func clear_spot(p: Vector3, danger: Callable) -> Vector3:
	var room := foe.game.hero.radius + 0.1
	var bad := func(at: Vector3) -> bool:
		return danger.call(at) or danger.call(at + Vector3(room, 0, 0)) or danger.call(at - Vector3(room, 0, 0)) or danger.call(at + Vector3(0, 0, room)) or danger.call(at - Vector3(0, 0, room))
	if not bad.call(p):
		return Vector3.INF
	# 적의 몸을 뚫고 가지는 못한다
	var wide := foe.radius + foe.game.hero.radius - 0.08 if not foe.hollow else 0.0
	var body_at := Vector3(foe.position.x, p.y, foe.position.z)
	for far: float in [0.6, 1.1, 1.7, 2.4, 3.2, 4.2, 5.4, 6.8, 8.4, 10.2]:
		for i in 16:
			var at := p + Vector3(sin(TAU * i / 16.0), 0, cos(TAU * i / 16.0)) * far
			if Shapes.flat_distance(Arena.clamp_point(at, 0.5), at) < 0.1 and not bad.call(at) and Geometry3D.get_closest_point_to_segment(body_at, p, at).distance_to(body_at) >= wide:
				return at
	return Vector3.INF


## 겨누는 공격은 서 있는 사람마다 하나씩 나간다. 혼자면 한 번이다
func aimed(work: Callable) -> void:
	foe.game.each(work)


func touches(center: Vector3, radius: float) -> bool:
	var lisha := foe.game.hero
	return Shapes.flat_distance(center, lisha.position) <= radius + lisha.radius
