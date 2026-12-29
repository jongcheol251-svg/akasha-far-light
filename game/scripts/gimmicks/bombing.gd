extends Gimmick
## 무툴루스의 폭격: 잠잠하다가 외침과 함께 하늘에서 미사일이 잇달아 떨어진다. 절반은 사람의 곁을, 절반은 아무 데나 노린다. first(처음까지)
## 적도 다친다

const QUIET := 11.0
const COUNT := 9
const GAP := 0.42
const FUSE := 1.35
const RADIUS := 1.5
const DAMAGE := 12.0
const PERIOD := QUIET + COUNT * GAP + FUSE
const FROM := Vector3(-5.0, 17.0, -6.0)

var _dropped: int = 0
## 떨어지는 미사일: {node, at, left}
var _shells: Array[Dictionary] = []


func build() -> void:
	clock = QUIET - float(spec.get("first", 4.0))


func run(delta: float, on: bool) -> void:
	for shell in _shells.duplicate():
		shell["left"] -= delta
		var node: Node3D = shell["node"]
		node.position = (shell["at"] as Vector3) + FROM * (float(shell["left"]) / FUSE)
		if shell["left"] <= 0.0 or not on:
			node.queue_free()
			_shells.erase(shell)
	if not on:
		return
	var t := fposmod(clock, PERIOD) - QUIET
	if t < 0.0:
		_dropped = 0
		return
	if _dropped == 0:
		cry("파난군의 폭격!", "폭격의 기억!", Color(1.0, 0.42, 0.25))
	while _dropped < COUNT and t >= _dropped * GAP:
		_dropped += 1
		_drop(_dropped % 2 == 0)


func _drop(near: bool) -> void:
	var rng := game.terrain.rng
	var at: Vector3
	if near:
		var way := rng.randf() * TAU
		at = target().position + Vector3(sin(way), 0, cos(way)) * rng.randf_range(0.0, 1.8)
	else:
		at = game.terrain.free_spot(RADIUS, target().position, [], false)
	at = Arena.clamp_walls(Vector3(at.x, 0, at.z), 0.4)
	game.add_zone(at, {"radius": RADIUS, "damage": DAMAGE, "delay": FUSE, "warn": FUSE, "lisha": true, "foes": true, "color": PURPLE, "plume": Color(tone(Color(1.0, 0.5, 0.16)), 0.8), "bare": true, "tags": ["unblockable", "trap", "fire"]})
	if not Look.can_draw():
		return
	var node := Node3D.new()
	add_child(node)
	var body := Shapes.cylinder(0.26, 1.3, tone(Color(0.35, 0.4, 0.34)), Vector3.ZERO)
	node.add_child(body)
	var cap := CylinderMesh.new()
	cap.top_radius = 0.0
	cap.bottom_radius = 0.26
	cap.height = 0.5
	node.add_child(Shapes.instance(cap, StageSet.flat(tone(Color(0.85, 0.25, 0.16))), Vector3(0, 0.9, 0)))
	for i in 4:
		var fin := Shapes.box(Vector3(0.7, 0.4, 0.07), tone(Color(0.85, 0.25, 0.16)), Vector3(0, -0.55, 0))
		fin.rotation.y = i * PI * 0.5
		node.add_child(fin)
	var flame := Plume.cubes(node, 14, 0.4, 0.25, tone(Color(1.0, 0.6, 0.2)), 0.5, 1.5, 0.2)
	flame.position.y = -0.9
	# 머리가 가는 쪽을 향하게 눕힌다
	node.basis = Basis(Quaternion(Vector3.UP, -FROM.normalized()))
	node.position = at + FROM
	_shells.append({"node": node, "at": at, "left": FUSE})
	if game.sfx != null:
		game.sfx.play("cue")
