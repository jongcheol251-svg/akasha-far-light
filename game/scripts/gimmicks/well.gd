extends Gimmick
## 중력 우물: 떠 있던 별이 무너지며 둘레의 모든 것을 끌어당기고 터진다. at, first(처음 당기기까지), once(한 번만. 적이 던진 것), damage, tone(색)
## 모험가와 가벼운 적만 끌려간다. 적을 모으는 데 쓸 수 있다

const QUIET := 5.0
const WARN := 1.0
const PULL := 1.8
const PERIOD := QUIET + WARN + PULL
const REACH := 4.6
const POWER := 3.0
const BLAST := 1.7
const DAMAGE := 12.0

var _core: MeshInstance3D
var _halo: MeshInstance3D
var _dust: CPUParticles3D
var _set: bool = false
var gone: bool = false


func build() -> void:
	position = Vector3(spec["at"].x, 0, spec["at"].z)
	clock = QUIET - float(spec.get("first", 4.0))
	var tone: Color = spec.get("tone", Color(0.72, 0.5, 1.0))
	_halo = Shapes.sector(REACH, 360.0, Color(tone.darkened(0.2), 0.16))
	Look.calm(_halo)
	add_child(_halo)
	if not Look.can_draw():
		return
	_core = Shapes.sphere(0.38, Color(0.03, 0.01, 0.08), Vector3(0, 0.95, 0))
	add_child(_core)
	var ring := TorusMesh.new()
	ring.inner_radius = 0.5
	ring.outer_radius = 0.62
	var hoop := Shapes.instance(ring, StageSet.light(tone, 2.4))
	hoop.rotation_degrees.x = 24.0
	_core.add_child(hoop)
	_dust = Plume.cubes(self, 30, 0.7, REACH * 0.8, tone, 0.1, 0.4, 0.13)
	_dust.gravity = Vector3.ZERO
	_dust.radial_accel_min = -14.0
	_dust.radial_accel_max = -9.0
	_dust.emitting = false


func run(delta: float, on: bool) -> void:
	var t := fposmod(clock, PERIOD) - QUIET
	var pulling := on and t >= WARN
	_halo.visible = on and t > 0.0
	_halo.scale = Vector3.ONE * (1.0 if pulling else clampf(t / WARN, 0.05, 1.0))
	if _core != null:
		_core.rotate_y(delta * (9.0 if pulling else 1.4))
		_core.scale = Vector3.ONE * (1.0 + (clampf((t - WARN) / PULL, 0.0, 1.0) * 0.9 if pulling else 0.06 * sin(clock * 3.0)))
		_dust.emitting = pulling
	if not on:
		return
	if t < WARN:
		if _set:
			# 터졌다. 다음 자리로 옮긴다
			_set = false
			gone = spec.get("once", false)
			var at := game.terrain.free_spot(BLAST, position)
			position = Vector3(at.x, 0, at.z)
		return
	if not _set:
		_set = true
		game.add_zone(position, {"radius": BLAST, "damage": spec.get("damage", DAMAGE), "delay": PULL - 0.02, "warn": PULL, "lisha": true, "foes": true, "color": Color(0.65, 0.2, 1.0),
			"tags": ["unblockable", "trap"], "attacker": spec.get("attacker")})
	game.each(func() -> void: carry_hero(_drag(game.hero.position, delta)))
	for enemy in foes():
		if enemy.armor <= 0.0:
			carry_foe(enemy, _drag(enemy.position, delta))


func _drag(from: Vector3, delta: float) -> Vector3:
	var to := Vector3(position.x - from.x, 0, position.z - from.z)
	if to.length() > REACH or to.length() < 0.25:
		return Vector3.ZERO
	return to.normalized() * minf(POWER * delta, to.length())
