extends FoeAttack
## 앞으로 길게 몸을 내리찍는다. length, width(반폭), daze(기둥을 들이받으면 더 엎드려 있는 시간). 길에 있는 기둥은 무너지고, 끝난 뒤에는 그 자리에 엎드려 빈틈을 보인다

var _from: Vector3 = Vector3.ZERO
var _to: Vector3 = Vector3.ZERO


func build() -> void:
	add_filling(spec["width"] * 2.0)


func _length() -> float:
	var end := Arena.clamp_walls(foe.position + foe.attack_dir * float(spec["length"]), foe.radius)
	return Shapes.flat_distance(foe.position, end)


func place_marks(progress: float) -> void:
	place_filling(0, foe.attack_dir, float(spec["length"]), progress)


func lands_in() -> float:
	var hero := foe.game.hero.position
	var end := foe.position + foe.attack_dir * float(spec["length"])
	return _left() if touches(Geometry3D.get_closest_point_to_segment(hero, foe.position, end), spec["width"]) else INF


func fire() -> void:
	stop()
	_met.clear()
	_from = foe.position
	_to = foe.position + foe.attack_dir * _length()
	foe.game.each(_strike)
	# 번호가 밀리므로 뒤에서부터
	for i in range(Arena.pillars.size() - 1, -1, -1):
		var at := Vector3(Arena.pillars[i].x, 0, Arena.pillars[i].z)
		if Geometry3D.get_closest_point_to_segment(at, _from, _to).distance_to(at) < float(spec["width"]) + Arena.pillars[i].y:
			if foe.dazed <= 0.0 and spec.has("daze"):
				foe.dazed = spec["daze"]
				foe.game.feedback.burst(at, 1.6, Color(0.75, 0.85, 1.0))
			for n in Terrain.PILLAR_HITS:
				foe.game.terrain.hit_pillar(i)
	foe.game.feedback.shake(0.3, 0.3)
	foe.game.sfx.play("shock")


func flare() -> void:
	var style := StrikeLine.style_of(foe, spec)
	StrikeLine.strike(foe.game, _from, _from + foe.attack_dir * float(spec["length"]), spec["width"], style)
	for i in 4:
		foe.game.feedback.puff(_from.lerp(_to, (i + 1) / 4.0), 1.6, (StrikeLine.KINDS[style]["tone"] as Color).lightened(0.4))


func during(_delta: float) -> void:
	foe.position = Arena.clamp_point(_from.lerp(_to, clampf(foe.attack_time / active(), 0.0, 1.0)), foe.radius)


func _strike() -> void:
	if touches(Geometry3D.get_closest_point_to_segment(foe.game.hero.position, _from, _from + foe.attack_dir * float(spec["length"])), spec["width"]):
		hurt_once(_from)
