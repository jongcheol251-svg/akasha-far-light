extends Gimmick
## 떠도는 바닥(외우주): 방의 모양에 적힌 조각(drifts)이 통째로 떨어져 나갔다가 다시 와서 붙는다. 위에 선 사람과 적은 함께 실려 간다.
## 벌어진 틈은 대쉬로 건너고, 밟으면 떨어진다. 조각마다 차례가 엇갈린다. first(첫 조각이 움직이기까지)

const REST := 6.5
const WARN := 1.4
const MOVE := 1.3
const AWAY := 4.6
const PERIOD := REST + WARN + MOVE + AWAY + MOVE
const TONE := Color(0.62, 0.72, 1.0)

var _floor: RoomFloor
## 조각마다 벌어진 정도(0~1)
var _out: Array[float] = []
var _off: Array[Vector2] = []
var _patches: Array[Dictionary] = []
var _marks: Array[Node3D] = []
var _glow: Array[StandardMaterial3D] = []


func build() -> void:
	_floor = Arena.floor
	if _floor == null:
		return
	clock = REST - float(spec.get("first", 2.5))
	for i in _floor.drifts.size():
		_out.append(0.0)
		_off.append(Vector2.ZERO)
		_marks.append(_sign(i))


## 갈라질 금의 빛과, 어느 쪽으로 떠나는지를 가리키는 화살표
func _sign(i: int) -> Node3D:
	var node := Node3D.new()
	add_child(node)
	node.visible = false
	var paint := Shapes.material(TONE, true).duplicate() as StandardMaterial3D
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_glow.append(paint)
	var drift: Dictionary = _floor.drifts[i]
	for line: PackedVector2Array in _floor.seams(i):
		for k in line.size() - 1:
			var a := line[k]
			var b := line[k + 1]
			var bar := Shapes.instance(BoxMesh.new(), paint, Vector3((a.x + b.x) * 0.5, 0.05, (a.y + b.y) * 0.5))
			(bar.mesh as BoxMesh).size = Vector3(a.distance_to(b), 0.06, 0.2)
			bar.rotation.y = -(b - a).angle()
			node.add_child(bar)
	var middle := Vector2.ZERO
	for p: Vector2 in drift["piece"]:
		middle += p / drift["piece"].size()
	var way: Vector2 = (drift["go"] as Vector2).normalized()
	var side := way.orthogonal()
	for k in 3:
		var tip := middle + way * (k * 1.3 - 0.4)
		for turn: float in [-1.0, 1.0]:
			var arm := PackedVector2Array([tip, tip - way * 0.8 + side * turn * 1.1, tip - way * 1.2 + side * turn * 1.1, tip - way * 0.4])
			if Geometry2D.is_polygon_clockwise(arm):
				arm.reverse()
			node.add_child(Shapes.instance(Terrain._sheet(arm), paint, Vector3(0, 0.05, 0)))
	return node


func run(delta: float, on: bool) -> void:
	if _floor == null or _floor.drifts.is_empty():
		return
	var to := _off.duplicate()
	var turn := PERIOD / _floor.drifts.size()
	for i in _floor.drifts.size():
		var t := clock - i * turn
		var part := fposmod(t, PERIOD) if t > 0.0 else 0.0
		var leaving := on and part >= REST + WARN and part < REST + WARN + MOVE + AWAY
		var before := _out[i]
		_out[i] = move_toward(before, 1.0 if leaving else 0.0, delta / MOVE)
		to[i] = (_floor.drifts[i]["go"] as Vector2) * smoothstep(0.0, 1.0, _out[i])
		_show(i, on and part >= REST and part < REST + WARN, part - REST)
		if before == 0.0 and _out[i] > 0.0:
			_jolt(i, true)
		elif before > 0.0 and _out[i] == 0.0:
			_jolt(i, false)
	if to == _off:
		return
	_carry(to)
	_off.assign(to)
	_open(_floor.shift(_off))
	if game.stage != null:
		game.stage.set_adrift(_off)


func _show(i: int, warning: bool, since: float) -> void:
	if warning and not _marks[i].visible:
		if clock < PERIOD:
			HazardCry.shout(game, "바닥이 떨어져 나간다!", TONE)
		game.sfx.play("warn")
	_marks[i].visible = warning
	if warning:
		_glow[i].albedo_color = Color(TONE, 0.35 + 0.5 * absf(sin(since * lerpf(4.0, 12.0, clampf(since / WARN, 0.0, 1.0)))))


## 떨어져 나갈 때와 다시 붙을 때의 흔들림과 돌가루
func _jolt(i: int, leaving: bool) -> void:
	game.feedback.shake(0.16 if leaving else 0.26, 0.3)
	game.sfx.play("break")
	for line: PackedVector2Array in _floor.seams(i):
		for k in line.size() - 1:
			for part: float in [0.2, 0.5, 0.8]:
				var at := line[k].lerp(line[k + 1], part)
				Plume.scatter(game, Vector3(at.x, 0.1, at.y), 7, 0.6, Color(0.5, 0.5, 0.68), 3.4, 0.2)


## 위에 선 모두를 싣고 간다
func _carry(to: Array) -> void:
	game.each(func() -> void:
		var hero := game.hero
		var i := _floor.rider(hero.position)
		if i >= 0 and not hero.dead and not hero.state in [Hero.State.DASH, Hero.State.LEAP]:
			hero.position += RoomFloor._up(to[i] - _off[i]))
	for enemy in game.enemies:
		var i := _floor.rider(enemy.position)
		if i >= 0:
			enemy.position += RoomFloor._up(to[i] - _off[i])


## 벌어진 자리를 떨어지는 곳으로 바꾼다
func _open(gaps: Array[PackedVector2Array]) -> void:
	for patch in _patches:
		game.terrain.patches.erase(patch)
		(patch["node"] as Node).queue_free()
	_patches.clear()
	for loop in gaps:
		var node := MeshInstance3D.new()
		if game.stage == null or not game.stage.active:
			node = Shapes.instance(Terrain._sheet(loop), Shapes.material(Terrain.COLORS["gap"], true), Vector3(0, 0.02, 0))
		add_child(node)
		var patch := {"type": "gap", "at": Vector3.ZERO, "home": Vector3.ZERO, "poly": loop, "node": node}
		_patches.append(patch)
		game.terrain.patches.append(patch)
