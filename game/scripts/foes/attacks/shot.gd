extends FoeAttack
## 탄. count(한 번에), spread(도), volley(잇달아 쏘는 횟수, active 동안 나눠 쏨), speed, size, homing(초당 도), range, pierce

var _fired: int = 0


func build() -> void:
	add_strip(0.1, 0.6)


func place_marks(_progress: float) -> void:
	place_strip(marks[0], foe.attack_dir, minf(spec.get("range", 14.0), spec.get("aim", 8.0)))


func fire() -> void:
	stop()
	_fired = 0
	_volley()


func during(_delta: float) -> void:
	var total: int = spec.get("volley", 1)
	while _fired < total and foe.attack_time >= spec["active"] * _fired / total:
		_volley()


func _volley() -> void:
	_fired += 1
	var count: int = spec.get("count", 1)
	var spread := deg_to_rad(spec.get("spread", 0.0))
	for i in count:
		var turn := 0.0
		if count > 1:
			# 한 바퀴면 끝이 겹치지 않게 나눈다
			turn = lerpf(-spread * 0.5, spread * 0.5, float(i) / (count if spread >= TAU else count - 1))
		var shot := FoeShot.new()
		shot.spec = spec
		shot.owner_attack = self
		foe.game.add_child(shot)
		shot.setup(foe.game, foe.position, foe.attack_dir.rotated(Vector3.UP, turn))
		foe.game.projectiles.append(shot)
