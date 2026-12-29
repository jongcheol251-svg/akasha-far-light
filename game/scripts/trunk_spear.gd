class_name TrunkSpear
extends ShockRing
## 방 밖에서 찔러 들어와 맞은편까지 꿰뚫는 거대한 나무 기둥. 길이 바닥에 먼저 보이고, 옆으로 비켜서거나 대쉬로 넘는다. 막을 수 없다.
## setup 전에 through(지나는 자리), dir, half(반폭), damage를 정한다. 길에 있는 기둥은 부서진다

const FUSE := 1.5
const DRIVE := 0.12
const STAY := 0.8
const BACK := 0.35
const REACH := 24

var through: Vector3 = Vector3.ZERO
var dir: Vector3 = Vector3.FORWARD
var half: float = 1.15
var clock: float = 0.0
var _side: Vector3 = Vector3.RIGHT
var _root: Vector3 = Vector3.ZERO
var _long: float = 1.0
var _struck: bool = false
var _band: MeshInstance3D
var _trunk: Node3D


func setup(owner_game: Game, _center: Vector3) -> void:
	game = owner_game
	position = Vector3.ZERO
	speed = 1.0
	start = 0.0
	reach = 1.0
	_side = Vector3(-dir.z, 0, dir.x)
	var low := INF
	var high := -INF
	for t in range(-REACH, REACH + 1):
		var at := through + dir * t
		if Shapes.flat_distance(Arena.clamp_walls(at, 0.0), at) < 0.05:
			low = minf(low, t)
			high = maxf(high, t)
	if low > high:
		low = -1.0
		high = 1.0
	_root = through + dir * (low - 0.6)
	_long = high - low + 1.2
	_band = Warn.strip(half * 2.0, Gimmick.PURPLE, false)
	_mesh = Warn.strip(half * 2.0, Gimmick.PURPLE, true)
	add_child(_band)
	add_child(_mesh)
	_lay(_band, _long, 0.05)
	if Look.can_draw():
		_grow_trunk()


func _lay(mark: MeshInstance3D, long: float, high: float) -> void:
	mark.position = _root + dir * long * 0.5 + Vector3(0, high, 0)
	mark.rotation.y = Shapes.yaw(dir)
	mark.scale = Vector3(1, 1, maxf(long, 0.01))


## +Z가 끝. 끝이 원점이다
func _grow_trunk() -> void:
	_trunk = Node3D.new()
	_trunk.rotation.y = Shapes.yaw(dir)
	add_child(_trunk)
	var bark := [Color(0.36, 0.25, 0.16), Color(0.43, 0.3, 0.18)]
	var pieces := ceili(_long / 2.4) + 2
	for i in pieces:
		var drum := CylinderMesh.new()
		drum.radial_segments = 9
		drum.rings = 0
		drum.bottom_radius = half * (0.72 + 0.1 * (i % 2))
		drum.top_radius = half * 0.72 if i > 0 else 0.05
		drum.height = 2.5
		var node := Shapes.instance(drum, StageSet.flat(bark[i % 2]), Vector3(0, half * 0.8, -1.25 - i * 2.4))
		node.rotation.x = PI * 0.5
		_trunk.add_child(node)
		if i > 0 and i % 2 == 0:
			var turn := i * 1.9
			# 잎은 크기가 다른 덩어리 셋을 겹친다
			var root := Vector3(cos(turn) * half * 0.8, half * 1.3, -i * 2.4)
			for k in 3:
				var leaf := Shapes.instance(Forms.blob((i + k) % 7, 0.35, 9), StageSet.flat([Color(0.2, 0.42, 0.2), Color(0.27, 0.53, 0.22), Color(0.4, 0.66, 0.27)][k]), root + [Vector3.ZERO, Vector3(0.42, 0.2, 0.3), Vector3(-0.36, 0.34, -0.2)][k])
				leaf.scale = Vector3(0.62, 0.42, 0.62) * (1.0 - 0.18 * k)
				leaf.rotation.y = turn + k * 2.1
				_trunk.add_child(leaf)
	_trunk.visible = false


func tick(delta: float) -> void:
	clock += delta
	var progress := clampf(clock / FUSE, 0.0, 1.0)
	_band.visible = not _struck
	_mesh.visible = not _struck
	_lay(_mesh, _long * progress, 0.07)
	if not _struck and clock >= FUSE - Balance.EPS:
		_struck = true
		game.each(_strike)
		for i in range(Arena.pillars.size() - 1, -1, -1):
			var at := Vector3(Arena.pillars[i].x, 0, Arena.pillars[i].z)
			if absf((at - through).dot(_side)) < half + Arena.pillars[i].y:
				for n in Terrain.PILLAR_HITS:
					game.terrain.hit_pillar(i)
		game.feedback.shake(0.35, 0.3)
		game.sfx.play("shock")
		if Voxel.ready():
			game.feedback.sweep(_root, _root + dir * _long, half, Color(0.85, 0.65, 0.35))
			game.feedback.puff(_root + dir * _long, 2.0, Color(0.75, 0.68, 0.5))
	_warn_near()
	if _trunk != null:
		var gone := clock - FUSE
		var part := 1.0 if gone < STAY else 1.0 - (gone - STAY) / BACK
		if gone < 0.0:
			part = 1.0 + gone / DRIVE
		_trunk.visible = part > 0.0
		_trunk.position = _root + dir * _long * clampf(part, 0.0, 1.0)
	done = clock >= FUSE + STAY + BACK


func _aside(p: Vector3) -> float:
	return (p - through).dot(_side)


func ahead(p: Vector3, radius: float) -> float:
	if _struck:
		return -9.0
	return FUSE - clock if absf(_aside(p)) <= half + radius else 99.0


func refuge(p: Vector3) -> Vector3:
	var off := _aside(p)
	if _struck or absf(off) > half + 0.6:
		return Vector3.INF
	return p + _side * ((1.0 if off >= 0.0 else -1.0) * (half + 1.0) - off)


func _touches(point: Vector3, radius: float) -> bool:
	return absf(_aside(point)) <= half + radius


func _cover(_p: Vector3) -> int:
	return -1


func _from(p: Vector3) -> Vector3:
	return p - dir * 2.0
