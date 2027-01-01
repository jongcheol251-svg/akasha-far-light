extends Gimmick
## 무툴루스의 폭격: 잠잠하다가 외침과 함께 하늘에서 미사일이 잇달아 떨어진다. 절반은 사람의 곁을, 절반은 아무 데나 노린다. first(처음까지)
## 적도 다친다. quiet, count, damage, radius를 적으면 그 값을 쓴다. 떨어지는 것의 모습과 외침은 이어받아 바꾼다(planetfall.gd)

const QUIET := 13.0
const COUNT := 8
const GAP := 0.42
const FUSE := 1.35
const RADIUS := 1.5
const DAMAGE := 6.0
const FROM := Vector3(-5.0, 17.0, -6.0)

var quiet: float = QUIET
var count: int = COUNT
var radius: float = RADIUS
var damage: float = DAMAGE
var _dropped: int = 0
## 떨어지는 미사일: {node, at, left}
var _shells: Array[Dictionary] = []


func build() -> void:
	quiet = spec.get("quiet", QUIET)
	count = spec.get("count", COUNT)
	radius = spec.get("radius", RADIUS)
	damage = spec.get("damage", DAMAGE)
	clock = quiet - float(spec.get("first", 4.0))


func run(delta: float, on: bool) -> void:
	for shell in _shells.duplicate():
		shell["left"] -= delta
		var node: Node3D = shell["node"]
		node.position = (shell["at"] as Vector3) + FROM * (float(shell["left"]) / FUSE)
		if shell["left"] <= 0.0 or not on:
			node.queue_free()
			_shells.erase(shell)
			if on:
				_boom(shell["at"])
	if not on:
		return
	# 첫 대기가 쉬는 시간보다 길면 시계가 0 아래에서 시작한다
	var t := (fposmod(clock, quiet + count * GAP + FUSE) if clock >= 0.0 else clock) - quiet
	if t < 0.0:
		_dropped = 0
		return
	if _dropped == 0:
		shout()
	while _dropped < count and t >= _dropped * GAP:
		_dropped += 1
		_drop(_dropped % 3 == 0)


func shout() -> void:
	cry("파난군의 폭격!", "폭격의 기억!", Color(1.0, 0.42, 0.25))


## 떨어진 자리가 터진다: 불덩이, 퍼지는 고리, 튀는 파편, 뒤따라 오르는 연기. 보이고 들리는 것뿐이다
func _boom(at: Vector3) -> void:
	var fire := tone(Color(1.0, 0.5, 0.16))
	var smoke := tone(Color(0.24, 0.22, 0.24))
	game.feedback.plainly(func() -> void:
		game.feedback.burst(at + Vector3(0, 0.3, 0), radius * 0.6, fire)
		game.feedback.bloom("storm", at, radius, fire, [], 0.4)
		for i in 3:
			var way := TAU * i / 3.0 + at.x
			game.feedback.puff(at + Vector3(sin(way) * 0.8, 0.5 + i * 0.35, cos(way) * 0.8), 1.4, smoke))
	Plume.scatter(game, at + Vector3(0, 0.3, 0), 18, radius * 0.3, fire, 5.5, 0.2)
	Plume.scatter(game, at + Vector3(0, 0.2, 0), 10, radius * 0.3, smoke, 4.0, 0.18)
	var gap := Shapes.flat_distance(at, game.eye().hero.position)
	game.feedback.shake(0.26 * clampf(1.0 - gap / 12.0, 0.0, 1.0), 0.22)
	if game.sfx != null:
		game.sfx.play("shock")


func _drop(near: bool) -> void:
	var rng := game.terrain.rng
	var at: Vector3
	if near:
		var way := rng.randf() * TAU
		at = target().position + Vector3(sin(way), 0, cos(way)) * rng.randf_range(0.0, 1.8)
	else:
		at = game.terrain.free_spot(radius, target().position, [], false)
	at = Arena.clamp_walls(Vector3(at.x, 0, at.z), 0.4)
	game.add_zone(at, {"radius": radius, "damage": damage, "delay": FUSE, "warn": FUSE, "lisha": true, "foes": true, "color": PURPLE, "plume": Color(tone(Color(1.0, 0.5, 0.16)), 0.8), "bare": true, "tags": ["unblockable", "trap", "fire"]})
	if not Look.can_draw():
		return
	var node := shell()
	add_child(node)
	# 머리가 가는 쪽을 향하게 눕힌다
	node.basis = Basis(Quaternion(Vector3.UP, -FROM.normalized()))
	node.position = at + FROM
	_shells.append({"node": node, "at": at, "left": FUSE})
	if game.sfx != null:
		game.sfx.play("cue")


## 떨어지는 것의 모습
func shell() -> Node3D:
	var node := Node3D.new()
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
	return node
