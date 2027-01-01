extends "res://scripts/foes/attacks/verse.gd"
## 귀(鬼): 귀신 술래가 사람마다 하나씩 달라붙어 쫓아온다. 점점 빨라지고, 지나온 길에 불을 남긴다. 때가 되면 선 자리에서 터진다.
## span(쫓는 시간), speed([처음, 끝] 빠르기), more(혼자일 때 더 나오는 술래), radius(잡히는 거리), blast(터지는 반지름)

const TONE := Color(0.5, 0.65, 1.0)
const FAR := 7.5

## {at, prey, tired, trail, look}
var _ghosts: Array[Dictionary] = []
var _seen: float = 0.0
var _ended: bool = false


func length() -> float:
	return float(spec["span"]) + 1.05


func compose() -> void:
	_clear()
	_seen = 0.0
	_ended = false
	var game := foe.game
	var seats: Array[Seat] = []
	game.each(func() -> void:
		if not game.hero.dead:
			seats.append(game.seat))
	if seats.is_empty():
		seats.append(game.seat)
	var many := seats.size() + int(spec.get("more", 0))
	var turn := spin()
	for i in many:
		var who: Seat = seats[i % seats.size()]
		var best := who.hero.position
		for k in 8:
			var at := Arena.clamp_point(who.hero.position + way(turn + 0.7 * i + TAU * k / 8.0) * FAR, 0.8)
			if Shapes.flat_distance(at, who.hero.position) > Shapes.flat_distance(best, who.hero.position) + 0.3:
				best = at
			if Shapes.flat_distance(best, who.hero.position) > FAR - 0.6:
				break
		var ghost := {"at": Vector3(best.x, 0, best.z), "prey": who, "tired": 0.0, "trail": 0.0}
		if Look.can_draw():
			ghost["look"] = Wraith.sheet(game, "oni_boss_2", 0.62, TONE, 0.3, 0.6)
			ghost["look"].position = ghost["at"]
			ghost["look"].action = "run"
			game.feedback.puff(ghost["at"] + Vector3(0, 1, 0), 2.0, TONE)
		_ghosts.append(ghost)


func _speed(t: float) -> float:
	return lerpf(spec["speed"][0], spec["speed"][1], clampf((t - float(spec["lead"])) / float(spec["span"]), 0.0, 1.0))


func write(t: float) -> void:
	var delta := maxf(t - _seen, 0.0)
	_seen = t
	var game := foe.game
	var running := t >= float(spec["lead"]) and t < float(spec["lead"]) + float(spec["span"])
	for ghost in _ghosts:
		var who: Seat = ghost["prey"]
		var goal := Vector3(who.hero.position.x, 0, who.hero.position.z) if is_instance_valid(who.hero) else Vector3.ZERO
		if running and ghost["tired"] <= 0.0:
			ghost["at"] = ghost["at"].move_toward(goal, _speed(t) * delta)
			ghost["trail"] += delta
			if ghost["trail"] >= 0.5:
				ghost["trail"] = 0.0
				game.add_zone(ghost["at"], {"radius": 0.65, "damage": float(spec["damage"]) * 0.3, "delay": 0.45, "time": 1.7, "interval": 0.5, "lisha": true, "tags": ["melee"], "color": TONE, "attacker": foe})
		ghost["tired"] = maxf(float(ghost["tired"]) - delta, 0.0)
		if is_instance_valid(ghost.get("look")):
			ghost["look"].position = ghost["at"]
			ghost["look"].rotation.y = Shapes.yaw(Shapes.flat_dir(ghost["at"], goal, Vector3.BACK))
	if not _ended and t >= float(spec["lead"]) + float(spec["span"]):
		_ended = true
		for ghost in _ghosts:
			disc(ghost["at"], spec["blast"], t, t + 0.9)


func burns(p: Vector3, room: float, when: float) -> bool:
	if when < float(spec["lead"]) or when > float(spec["lead"]) + float(spec["span"]):
		return false
	return _ghosts.any(func(ghost: Dictionary) -> bool:
		return float(ghost["tired"]) <= 0.0 and Shapes.flat_distance(ghost["at"], p) < float(spec["radius"]) + room)


func touched() -> void:
	super()
	for ghost in _ghosts:
		if Shapes.flat_distance(ghost["at"], foe.game.hero.position) < float(spec["radius"]) + 0.6:
			ghost["tired"] = 1.1


func landed(note: Dictionary) -> void:
	var game := foe.game
	game.feedback.shake(0.4, 0.3)
	game.sfx.play("shock")
	game.feedback.burst(note["at"] + Vector3(0, 0.6, 0), float(note["wide"]) * 0.8, TONE)
	game.feedback.plainly(game.feedback.shockwave.bind(note["at"], note["wide"], TONE))
	_clear()


func _clear() -> void:
	for ghost in _ghosts:
		if is_instance_valid(ghost.get("look")):
			ghost["look"].leave()
	_ghosts.clear()


func tells() -> bool:
	return not _ghosts.is_empty()


func _wipe() -> void:
	super()
	_clear()


## 쫓아오는 것에게서 가장 멀어지는 길로 달아난다
func refuge(p: Vector3) -> Vector3:
	var t := now()
	if _ended or _ghosts.is_empty():
		return super(p)
	if not _ghosts.any(func(ghost: Dictionary) -> bool: return Shapes.flat_distance(ghost["at"], p) < 5.5):
		return Vector3.INF
	var best := Vector3.INF
	var top := -INF
	for i in 24:
		var go := way(TAU * i / 24.0)
		var far := 0.0
		var spot := p
		var gap := INF
		var chase: Array[Vector3] = []
		for ghost in _ghosts:
			chase.append(ghost["at"])
		for k in 9:
			var next := spot + go * Balance.MOVE_SPEED * 0.15
			if Shapes.flat_distance(Arena.clamp_point(next, 0.5), next) > 0.05 or foe.game.zones.any(func(zone: Zone) -> bool: return zone.spec.get("lisha", false) and not zone.done and zone.delay < 0.15 * k and Shapes.flat_distance(zone.position, next) < zone.radius + 0.3):
				break
			spot = next
			far += 1.0
			for n in chase.size():
				if t + 0.15 * k >= float(spec["lead"]):
					chase[n] = chase[n].move_toward(spot, _speed(t + 0.15 * k) * 0.15)
				gap = minf(gap, Shapes.flat_distance(chase[n], spot) + 0.25 * k)
		if far < 1.0:
			continue
		# 막다른 구석으로 몰리지 않게 방 가운데에 가까운 길을 조금 더 좋아한다
		var score := minf(gap, 6.0) + far * 0.35 - Shapes.flat_distance(spot, home()) * 0.12
		if score > top:
			top = score
			best = p + go * 0.9
	return best
