extends Gimmick
## 큰 나무의 뿌리: 땅에 금이 가고, 그 줄을 따라 뿌리가 차례로 솟았다가 들어간다. at, first(처음 솟기까지)
## 적도 다친다. 솟을 때마다 방 안의 다른 줄로 옮긴다

const QUIET := 4.6
const WARN := 1.5
const STEP := 0.09
const STAND := 1.1
const COUNT := 7
const GAP := 1.35
const RADIUS := 0.95
const DAMAGE := 11.0
const PERIOD := QUIET + WARN + STAND + STEP * COUNT

var _spots: Array[Vector3] = []
var _roots: Array[Node3D] = []
var _cracks: Array[MeshInstance3D] = []
var _set: bool = false


func build() -> void:
	clock = QUIET - float(spec.get("first", 3.0))
	for i in COUNT:
		var crack := Shapes.box(Vector3(0.34, 0.03, GAP * 1.05), Color(0.09, 0.06, 0.04), Vector3.ZERO)
		crack.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(crack)
		_cracks.append(crack)
		var root := thorn(i, tone(Color(0.4, 0.28, 0.17)))
		add_child(root)
		_roots.append(root)
	_lay()


## 굽은 뿌리 하나
static func thorn(number: int, tint: Color) -> Node3D:
	var out := Node3D.new()
	var bark := tint.darkened(0.1) if number % 2 == 0 else tint.lightened(0.04)
	var lean := 0.5 if number % 2 == 0 else -0.5
	for i in 5:
		var t := i / 4.0
		var piece := Shapes.box(Vector3(0.62, 0.55, 0.62) * (1.0 - t * 0.72), bark.lightened(t * 0.12), Vector3(sin(t * 1.9) * lean, 0.25 + i * 0.36, 0))
		piece.rotation = Vector3(0, i * 0.5, -lean * t * 1.2)
		out.add_child(piece)
	out.add_child(Shapes.box(Vector3(0.5, 0.14, 0.5), tint.lerp(Color(0.3, 0.5, 0.2), 0.7), Vector3(0, 0.66, 0.08)))
	return out


## 다음에 솟을 줄을 정한다. 가운데는 방 안의 빈자리이고, 벽 너머의 자리는 뺀다
func _lay() -> void:
	var rng := game.terrain.rng
	var from: Vector3 = spec["at"] if _spots.is_empty() else game.terrain.free_spot(RADIUS, _spots[mini(COUNT / 2, _spots.size() - 1)])
	var turn := rng.randf() * TAU
	var bend := rng.randf_range(-0.16, 0.16)
	_spots.clear()
	for i in COUNT:
		var k := i - COUNT / 2
		var way := Vector3(sin(turn + bend * k), 0, cos(turn + bend * k))
		var at := Vector3(from.x, 0, from.z) + way * GAP * k
		if Shapes.flat_distance(Arena.clamp_walls(at, 0.3), at) < 0.05 and Arena.touching(at, RADIUS * 0.6) < 0:
			_spots.append(at)
	for i in COUNT:
		_cracks[i].visible = false
		_roots[i].visible = false
		if i < _spots.size():
			_cracks[i].position = _spots[i] + Vector3(0, 0.02, 0)
			_cracks[i].rotation.y = turn + (0.35 if i % 2 == 0 else -0.35)
			_roots[i].position = _spots[i]
			_roots[i].rotation.y = turn


func run(_delta: float, on: bool) -> void:
	var t := fposmod(clock, PERIOD) - QUIET
	if on and t < 0.0 and _set:
		_set = false
		_lay()
	if on and t >= 0.0 and not _set:
		_set = true
		for i in _spots.size():
			game.add_zone(_spots[i], {"radius": RADIUS, "damage": DAMAGE, "delay": WARN + i * STEP, "warn": WARN, "lisha": true, "foes": true, "color": Color(0.65, 0.2, 1.0), "tags": ["unblockable", "trap"]})
		game.sfx.play("warn")
	for i in _spots.size():
		var up := t - WARN - i * STEP
		_cracks[i].visible = on and t >= 0.0
		_roots[i].visible = on and up > 0.0 and up < STAND
		if _roots[i].visible:
			_roots[i].scale = Vector3.ONE * Vector3(1, clampf(minf(up / 0.09, (STAND - up) / 0.3), 0.03, 1.0), 1)
