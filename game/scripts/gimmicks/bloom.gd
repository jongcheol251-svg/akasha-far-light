extends Gimmick
## 비명꽃: 누구든(적도) 가까이 오면 움츠렸다가 비명을 지른다. 둘레의 적은 기절하고 모두 다친다. at, first(깨어 있기까지)
## 적을 꽃 곁으로 끌어들이고 물러나는 데 쓴다. 비명을 지른 꽃은 한동안 오므리고 있다

const NEAR := 1.35
const REACH := 2.9
const FUSE := 1.15
const REST := 8.0
const DAMAGE := 11.0
const STUN := 1.7
const PETAL := Color(0.95, 0.42, 0.62)

## 다시 깨어날 때까지, 비명을 지를 때까지(0보다 작으면 조용함)
var rest: float = 0.0
var fuse: float = -1.0
var _petals: Array[Node3D] = []
var _ring: MeshInstance3D
var _head: Node3D


func build() -> void:
	position = Vector3(spec["at"].x, 0, spec["at"].z)
	rest = spec.get("first", 1.5)
	_ring = Shapes.sector(NEAR, 360.0, Color(tone(PETAL), 0.4), NEAR - 0.09)
	Look.calm(_ring)
	_ring.position.y = 0.03
	add_child(_ring)
	_head = Node3D.new()
	_head.position.y = 0.42
	add_child(_head)
	add_child(Shapes.cylinder(0.1, 0.42, Color(0.3, 0.5, 0.24), Vector3(0, 0.21, 0)))
	for i in 5:
		var way := TAU * i / 5.0
		# 잎과 꽃잎
		var leaf := Shapes.box(Vector3(0.24, 0.05, 0.6), Color(0.26, 0.48, 0.22), Vector3(sin(way + 0.6) * 0.36, 0.06, cos(way + 0.6) * 0.36))
		leaf.rotation.y = way + 0.6
		add_child(leaf)
		var pivot := Node3D.new()
		pivot.rotation.y = way
		_head.add_child(pivot)
		var petal := Shapes.box(Vector3(0.34, 0.07, 0.5), tone(PETAL) if i % 2 == 0 else tone(PETAL).lightened(0.18), Vector3(0, 0, 0.26))
		pivot.add_child(petal)
		_petals.append(pivot)
	_head.add_child(Shapes.sphere(0.16, Color(1.0, 0.86, 0.4)))


func run(delta: float, on: bool) -> void:
	_pose(on)
	if not on:
		return
	if fuse >= 0.0:
		fuse -= delta
		if fuse <= Balance.EPS:
			fuse = -1.0
			rest = REST
			_scream()
		return
	if rest > 0.0:
		rest -= delta
		return
	if _someone():
		fuse = FUSE
		game.sfx.play("warn")
		game.add_zone(position, {"radius": REACH, "damage": DAMAGE, "delay": FUSE, "warn": FUSE, "lisha": true, "foes": true, "stun": STUN, "color": Color(0.65, 0.2, 1.0), "tags": ["unblockable", "trap"]})


func _someone() -> bool:
	for who in game.seats:
		var hero := who.hero
		if not hero.dead and not hero.state in [Hero.State.DASH, Hero.State.LEAP] and Shapes.flat_distance(hero.position, position) <= NEAR + hero.radius:
			return true
	return game.enemies.any(func(e: Enemy) -> bool: return not e.dead and not e.immovable and Shapes.flat_distance(e.position, position) <= NEAR + e.radius)


func _scream() -> void:
	game.feedback.plainly(game.feedback.shockwave.bind(position, REACH))
	game.feedback.bloom("petals", position, REACH, tone(PETAL), [], 0.7)
	game.feedback.shake(0.2, 0.2)
	game.sfx.play("shock")


## 오므림과 벌림, 비명을 지르기 전의 떨림
func _pose(on: bool) -> void:
	var open := 1.0 if rest <= 0.0 or not on else clampf(1.0 - rest / 1.5, 0.0, 1.0)
	if fuse >= 0.0:
		open = 0.25 + 0.2 * sin(fuse * 60.0)
		_head.scale = Vector3.ONE * (1.0 + 0.5 * (1.0 - fuse / FUSE))
	else:
		_head.scale = Vector3.ONE * (0.75 + 0.25 * open)
	for pivot in _petals:
		pivot.rotation.x = lerpf(-1.25, -0.2, open)
	_ring.visible = on and rest <= 0.0 and fuse < 0.0
