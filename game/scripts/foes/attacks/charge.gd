extends FoeAttack
## 직선 돌진. speed, width(반폭), wall_stun(벽에 부딪히면 기절하는 시간)

var _struck: bool = false
var _crashed: bool = false
var _dust: CPUParticles3D


func build() -> void:
	add_strip(spec["width"] * 2.0, 0.2)
	add_strip(spec["width"] * 2.0, 0.5)


func place_marks(progress: float) -> void:
	var length: float = spec["speed"] * spec["active"]
	place_strip(marks[0], foe.attack_dir, length)
	place_strip(marks[1], foe.attack_dir, length * progress)


func fire() -> void:
	_struck = false
	_crashed = false
	stop()


## 달리는 동안 발밑에서 튀는 조각
func flare() -> void:
	if _dust == null:
		_dust = Plume.cubes(foe, 26, 0.4, foe.radius * 0.8, color(1.0), 0.8, 2.6, 0.17)
	_dust.emitting = true


func stop() -> void:
	super.stop()
	if _dust != null:
		_dust.emitting = false


func lands_in() -> float:
	var to := foe.game.hero.position - foe.position
	var ahead := Vector3(to.x, 0, to.z).dot(foe.attack_dir)
	var reach := maxf(spec["width"], foe.radius) + foe.game.hero.radius
	var aside := absf(Vector3(to.x, 0, to.z).cross(foe.attack_dir).y)
	var run: float = spec["speed"] * (float(spec["active"]) - (foe.attack_time if foe.attack == Enemy.Attack.ACTIVE else 0.0))
	if _struck and foe.attack == Enemy.Attack.ACTIVE or ahead < 0.0 or aside > reach or ahead > run + reach:
		return INF
	return _left() + maxf(ahead - sqrt(reach * reach - aside * aside), 0.0) / float(spec["speed"])


func during(delta: float) -> void:
	var goal: Vector3 = foe.position + foe.attack_dir * float(spec["speed"]) * delta
	var next := Shapes.clamp_room(goal, foe.radius)
	var blocked := Shapes.flat_distance(goal, next) > 0.05
	foe.position = next
	if not _struck and touches(foe.position, maxf(spec["width"], foe.radius)):
		_struck = hurt(foe.position - foe.attack_dir) != "ignored"
	if not blocked or _crashed:
		return
	_crashed = true
	if Voxel.ready():
		foe.game.feedback.puff(foe.position + foe.attack_dir * foe.radius, 1.6, Color(0.7, 0.68, 0.8))
	var pillar := Arena.touching(foe.position, foe.radius + 0.1)
	var stun: float = spec.get("wall_stun", 0.0)
	if pillar >= 0:
		foe.game.terrain.hit_pillar(pillar)
		if not foe.is_boss:
			stun = maxf(stun, Terrain.CRASH_STUN)
	if stun > 0.0:
		foe.cancel_attack(spec.get("interval", 1.5))
		foe.stun = maxf(foe.stun, stun)
