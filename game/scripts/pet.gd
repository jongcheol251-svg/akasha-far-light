class_name Pet
extends Node3D
## 모험가 곁에 나와 있는 정령. 무엇을 하는지는 모험가가 정하고, 여기서는 움직임과 모습만 맡는다

var game: Game
var facing: Vector3 = Vector3.FORWARD
## 공격하는 모습을 보일 남은 시간
var strike: float = 0.0
var _plain: Node3D
var _dot: DotActor
var _walk: float = 0.0
var _moving: float = 0.0


func setup(owner_game: Game, sheet: String, color: Color, size: float) -> void:
	game = owner_game
	top_level = true
	_plain = Node3D.new()
	add_child(_plain)
	_plain.add_child(Shapes.box(Vector3(size * 0.6, size * 0.5, size), color, Vector3(0, size * 0.45, 0)))
	_plain.add_child(Shapes.box(Vector3.ONE * size * 0.45, color.lightened(0.2), Vector3(0, size * 0.8, size * 0.5)))
	if Look.can_draw() and DotSheets.ALL.has(sheet):
		_dot = DotActor.still(sheet)
		add_child(_dot)


## 목표까지 걸어간다. 멀리 떨어지면 따라붙는다
func go(target: Vector3, speed: float, delta: float) -> void:
	var gap := Shapes.flat_distance(global_position, target)
	if gap > 14.0:
		global_position = target
		return
	if gap < 0.15:
		return
	facing = Shapes.flat_dir(global_position, target, facing)
	var step := minf(gap, speed * delta)
	global_position += facing * step
	_walk += step
	_moving = 0.1


func look(target: Vector3) -> void:
	facing = Shapes.flat_dir(global_position, target, facing)


## 싸움의 시간. 정령의 자리가 규칙에 쓰이므로 화면 갱신이 아니라 모험가가 부른다
func tick(delta: float) -> void:
	strike = maxf(strike - delta, 0.0)
	_moving = maxf(_moving - delta, 0.0)


func _process(_delta: float) -> void:
	_plain.rotation.y = Shapes.yaw(facing)
	var dots := _dot != null and game.stage != null and game.stage.active
	_plain.visible = not dots
	if _dot == null:
		return
	_dot.visible = dots and visible
	if dots:
		var action := "strike" if strike > 0.0 else ("run" if _moving > 0.0 else "idle")
		_dot.place(global_position, Shapes.yaw(facing), action, int(_walk / 1.3 * 4.0) % 4 if action == "run" else 0, game.camera_rig.camera)
