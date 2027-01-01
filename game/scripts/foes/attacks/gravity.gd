extends "res://scripts/foes/attacks/verse.gd"
## 가운데로 돌아가 떠오른 채 쓰는 기술의 바탕. 혼자서는 쓰지 않는다. pull(끌어당기는 빠르기)이 있으면 그동안 가운데로 끌려간다

const Beats := preload("res://scripts/foes/attacks/beats.gd")

var _middle: Vector3 = Vector3.ZERO
var _from: Vector3 = Vector3.ZERO
var _core: Node3D = null
var _last: float = 0.0


## 지금 끌어당기는 중인가
func pulls(t: float) -> bool:
	return t >= float(spec["lead"]) * 0.6


func begin() -> void:
	_middle = home()
	_from = foe.position
	_last = 0.0
	foe.hollow = true
	super()
	if Look.can_draw():
		_core = Beats.Hole.make(foe.game, _middle)


func write(t: float) -> void:
	var delta := clampf(t - _last, 0.0, 0.1)
	_last = t
	if t < 0.75:
		foe.position = foe.game.terrain.push_out(Shapes.clamp_room(_from.lerp(Vector3(_middle.x, foe.position.y, _middle.z), smoothstep(0.0, 0.6, t)), foe.radius), foe.radius)
	if foe.body != null:
		foe.body.position.y = lerpf(foe.body.position.y, 1.1, 0.1)
	if spec.has("pull") and pulls(t):
		var game := foe.game
		game.each(func() -> void:
			var hero := game.hero
			if hero.dead or hero.state in [Hero.State.DASH, Hero.State.LEAP] or hero.dash.invuln > Balance.EPS or Shapes.flat_distance(hero.position, _middle) < 0.4:
				return
			hero.position = Shapes.clamp_room(hero.position + Shapes.flat_dir(hero.position, _middle, Vector3.ZERO) * float(spec["pull"]) * delta, hero.radius))


func drift(p: Vector3, delta: float, when: float) -> Vector3:
	return p + Shapes.flat_dir(p, _middle, Vector3.ZERO) * float(spec["pull"]) * delta if spec.has("pull") and pulls(when) and Shapes.flat_distance(p, _middle) > 0.4 else p


func _wipe() -> void:
	super()
	foe.hollow = false
	if is_instance_valid(_core):
		_core.queue_free()
	_core = null


static func orb(wide: float, tone: Color) -> Node3D:
	var out := Node3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = wide
	mesh.height = wide * 2.0
	mesh.radial_segments = 10
	mesh.rings = 5
	out.add_child(Shapes.instance(mesh, Wraith.lit(tone, 2.0)))
	var ring := TorusMesh.new()
	ring.inner_radius = wide * 1.25
	ring.outer_radius = wide * 1.45
	ring.rings = 14
	ring.ring_segments = 4
	var hoop := Shapes.instance(ring, Wraith.lit(tone.lightened(0.5), 2.6))
	hoop.rotation = Vector3(0.5, 0, 0.3)
	out.add_child(hoop)
	return out


## 바닥에 드리우는 위험한 자리. 움직이는 것의 발밑에 붙인다
func shade(wide: float) -> MeshInstance3D:
	var note := {"shape": "disc", "wide": wide, "dir": Vector3.BACK}
	return _mark(note, false)
