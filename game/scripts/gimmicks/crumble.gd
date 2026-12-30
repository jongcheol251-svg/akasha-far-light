extends Gimmick
## 무너지는 제단: 방의 모양에 적힌 모서리(crumbles)가 오른쪽 위부터 시계 방향으로 하나씩 무너진다. 차례는 언제나 같다.
## first(첫 예고까지), every(다음 예고까지), 예고는 WARN초. 무너진 자리는 틈이 되어 밟으면 떨어진다

const WARN := 3.0

var _next: int = 0
var _left: float = 0.0
var _marks: Array[MeshInstance3D] = []
var _pieces: Array[PackedVector2Array] = []


func build() -> void:
	_left = float(spec.get("first", 1.5)) + WARN
	if Arena.floor != null:
		_pieces = Arena.floor.crumbles.duplicate()


## 이 자리가 곧 무너지는가
func doomed(p: Vector3) -> bool:
	return _next < _pieces.size() and _left <= WARN and RoomFloor.holds(Vector2(p.x, p.z), _pieces[_next])


func run(delta: float, on: bool) -> void:
	if not on or _next >= _pieces.size():
		_clear()
		return
	var before := _left
	_left -= delta
	if before > WARN and _left <= WARN:
		_warn()
	for mark in _marks:
		# 무너질 때가 다가올수록 빠르게 깜박인다
		mark.visible = fposmod(_left * lerpf(7.0, 2.0, clampf(_left / WARN, 0.0, 1.0)), 1.0) < 0.7
	if _left > 0.0:
		return
	_fall()


func _warn() -> void:
	if _next == 0:
		HazardCry.shout(game, "제단이 무너진다!", Color(0.78, 0.5, 1.0), "보랏빛으로 물든 모서리에서 벗어나세요", 2.8)
	game.sfx.play("warn")
	for loop in Geometry2D.intersect_polygons(_pieces[_next], Arena.floor.outer):
		var mark := Shapes.instance(Terrain._sheet(loop), Shapes.material(Color(PURPLE, 0.42), true), Vector3(0, 0.05, 0))
		add_child(mark)
		_marks.append(mark)


func _fall() -> void:
	var piece := _pieces[_next]
	game.terrain.crumble(piece)
	_clear()
	_next += 1
	_left = float(spec.get("every", 8.0)) + WARN
	game.feedback.shake(0.5, 0.6)
	game.sfx.play("shock")
	if game.stage != null and game.stage.active:
		game.stage.drop(piece)


func _clear() -> void:
	for mark in _marks:
		mark.queue_free()
	_marks.clear()
