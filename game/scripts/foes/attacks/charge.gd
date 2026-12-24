extends FoeAttack
## 직선 돌진. speed, width(반폭), wall_stun(벽에 부딪히면 기절하는 시간)

var _struck: bool = false
var _crashed: bool = false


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
	var pillar := Arena.touching(foe.position, foe.radius + 0.1)
	var stun: float = spec.get("wall_stun", 0.0)
	if pillar >= 0:
		foe.game.terrain.hit_pillar(pillar)
		if not foe.is_boss:
			stun = maxf(stun, Terrain.CRASH_STUN)
	if stun > 0.0:
		foe.cancel_attack(spec.get("interval", 1.5))
		foe.stun = maxf(foe.stun, stun)
