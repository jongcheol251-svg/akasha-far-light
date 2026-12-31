extends FoeAttack
## 직선 돌진. speed, width(반폭), wall_stun(벽이나 기둥에 부딪히면 기절하는 시간), trail(지나간 자리에 남는 장판), pillars(지나간 자리에 솟는 빛기둥),
## breaks(기둥을 한 번에 부수고, 그 대신 이만큼 기절한다)

var _crashed: bool = false
var _dust: CPUParticles3D
var _last: Vector3 = Vector3.ZERO
## 마지막으로 지나간 자국을 그린 자리
var _scar: Vector3 = Vector3.ZERO
const SCAR := 1.5


func build() -> void:
	add_filling(spec["width"] * 2.0)


func place_marks(progress: float) -> void:
	var length: float = spec["speed"] * spec["active"]
	place_filling(0, foe.attack_dir, length, progress)


func fire() -> void:
	_met.clear()
	_crashed = false
	_last = foe.position
	stop()


## 달리는 동안 발밑에서 튀는 조각과, 지나간 자리에 남는 자국
func flare() -> void:
	_scar = foe.position
	foe.game.feedback.puff(foe.position, 1.3, color(1.0).lightened(0.35))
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
	if met() and foe.attack == Enemy.Attack.ACTIVE or ahead < 0.0 or aside > reach or ahead > run + reach:
		return INF
	return _left() + maxf(ahead - sqrt(reach * reach - aside * aside), 0.0) / float(spec["speed"])


func during(delta: float) -> void:
	var goal: Vector3 = foe.position + foe.attack_dir * float(spec["speed"]) * delta
	var next := Shapes.clamp_room(goal, foe.radius)
	var blocked := Shapes.flat_distance(goal, next) > 0.05
	foe.position = next
	foe.game.each(_ram)
	if Voxel.ready() and Shapes.flat_distance(_scar, next) >= SCAR:
		StrikeLine.strike(foe.game, _scar, next, float(spec["width"]) * 0.8, "cut", color(1.0).lightened(0.25), 0.9)
		_scar = next
	if spec.has("trail") and Shapes.flat_distance(_last, next) >= float(spec["trail"]["radius"]) * 1.7:
		foe.game.add_zone(_last, {"lisha": true, "delay": 0.45, "warn": 0.45, "tags": ["status", "zone", "fire"], "color": Color(1.0, 0.45, 0.1), "attacker": foe}.merged(spec["trail"]))
		_last = next
	if spec.has("pillars") and Shapes.flat_distance(_last, next) >= float(spec["pillars"]["gap"]):
		_raise(_last)
		_last = next
	if not blocked or _crashed:
		return
	_crashed = true
	if Voxel.ready():
		foe.game.feedback.puff(foe.position + foe.attack_dir * foe.radius, 1.6, Color(0.7, 0.68, 0.8))
	var pillar := Arena.touching(foe.position, foe.radius + 0.1)
	var stun: float = spec.get("wall_stun", 0.0)
	if pillar >= 0 and spec.has("breaks"):
		foe.game.terrain.break_pillar(pillar)
		stun = maxf(stun, spec["breaks"])
	elif pillar >= 0:
		foe.game.terrain.hit_pillar(pillar)
		if not foe.is_boss:
			stun = maxf(stun, Terrain.CRASH_STUN)
	if stun > 0.0:
		foe.cancel_attack(spec.get("interval", 1.5))
		foe.stun = maxf(foe.stun, stun)


## 지나간 자리에 조금 뒤 빛기둥이 솟고, 이어서 더 넓게 한 번 더 터진다. pillars{gap, delay, radius, damage, wide, after}
func _raise(at: Vector3) -> void:
	var how: Dictionary = spec["pillars"]
	var tags: Array[String] = ["melee", "unblockable"]
	var one := {"lisha": true, "tags": tags, "color": Color(0.65, 0.2, 1.0), "light": Color(1.0, 0.9, 0.55), "attacker": foe, "damage": how["damage"]}
	foe.game.add_zone(at, one.merged({"radius": how["radius"], "delay": how["delay"], "warn": how["delay"],
		"then": one.merged({"radius": how["wide"], "delay": how["after"], "warn": how["after"]})}))


func _ram() -> void:
	if not met() and touches(foe.position, maxf(spec["width"], foe.radius)):
		hurt_once(foe.position - foe.attack_dir)
