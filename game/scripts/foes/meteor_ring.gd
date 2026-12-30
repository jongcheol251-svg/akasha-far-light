class_name MeteorRing
extends ShockRing
## 빛의 유성우의 한 줄: 제단의 바깥에 둥글게 내려앉은 불덩이들이 가운데로 조여든다. 막을 수 없고, 빈틈으로 지나가거나 대쉬로 통과한다.
## setup 전에 gaps(빈틈의 방향), damage, speed를 정한다

const HOLD := 1.2
const HIGH := 13.0
const OPEN := 1.75
## 가운데에서는 빈틈이 이 각도보다 넓어지지 않는다. 한가운데에 서 있기만 해서는 피할 수 없다
const WIDEST := 0.62
const END := 0.5
const COUNT := 44
## 불덩이 하나가 끄는 불티의 수
const TAIL := 3

var gaps: Array[float] = []
var hold: float = HOLD
var _balls: Posts
var _tails: Posts


func setup(owner_game: Game, center: Vector3) -> void:
	game = owner_game
	position = Vector3(center.x, 0, center.z)
	width = 1.0
	start = 0.0
	if Arena.floor != null:
		for p in Arena.floor.outer:
			start = maxf(start, p.length())
	else:
		start = Arena.half.length()
	limit = start
	reach = start
	_mesh = Shapes.sector(reach, 360.0, Color(0.7, 0.2, 1.0, 0.6), _inner())
	_mesh.position.y = 0.08
	add_child(_mesh)
	_balls = Posts.make(BoxMesh.new(), COUNT, 1.0)
	_tails = Posts.make(BoxMesh.new(), COUNT * TAIL, 1.0)
	for i in COUNT:
		_balls.paint(i, Color(1.0, 0.95, 0.72) if i % 2 else Color(1.0, 0.86, 0.5))
		for k in TAIL:
			_tails.paint(i * TAIL + k, [Color(1.0, 0.72, 0.25), Color(1.0, 0.48, 0.14), Color(0.86, 0.26, 0.12)][k])
	add_child(_balls)
	add_child(_tails)
	_draw_balls()


func tick(delta: float) -> void:
	if hold > 0.0:
		hold -= delta
		_draw_balls()
		if hold <= 0.0:
			game.sfx.play("ring")
			game.feedback.shake(0.15, 0.2)
		return
	reach = maxf(reach - speed * delta, END)
	_draw_balls()
	game.each(_strike)
	var gap := ahead(game.hero.position, game.hero.radius)
	var near := not passed and gap >= 0.0 and gap / speed <= FoeAttack.PURPLE_CUE and not _open(game.hero.position, game.hero.radius)
	if near and _mesh.material_overlay == null:
		game.sfx.play("cue")
	_mesh.material_overlay = FoeAttack.glow() if near else null
	done = reach <= END + Balance.EPS


## 그 거리에서 빈틈의 각도의 반
func _span(far: float) -> float:
	return minf(OPEN / maxf(far, 0.1), WIDEST)


func _open(p: Vector3, radius: float) -> bool:
	var to := p - position
	var far := maxf(Vector2(to.x, to.z).length(), 0.1)
	return gaps.any(func(way: float) -> bool: return absf(angle_difference(Shapes.yaw(to), way)) <= _span(far) - minf(radius * 0.5 / far, 0.3))


func _draw_balls() -> void:
	var shade: Array[Vector2] = []
	for way in gaps:
		shade.append(Vector2(angle_difference(0.0, way), _span(reach)))
	_mesh.mesh = Shapes.sector_mesh(reach, 360.0, _inner(), shade)
	var fall := clampf(hold / HOLD, 0.0, 1.0)
	var middle := maxf(reach - width * 0.5, 0.2)
	var used := clampi(ceili(TAU * middle / 1.5), 6, COUNT)
	for i in COUNT:
		var way := TAU * i / used
		if i >= used or gaps.any(func(gap: float) -> bool: return absf(angle_difference(way, gap)) < _span(middle)):
			_balls.hide_one(i)
			for k in TAIL:
				_tails.hide_one(i * TAIL + k)
			continue
		var out := Vector3(sin(way), 0, cos(way))
		var at := position + out * middle
		# 떨어지는 때가 조금씩 다르다
		var high := HIGH * clampf(fall * 1.5 - 0.5 * fposmod(i * 0.37, 1.0), 0.0, 1.0)
		var beat := 0.9 + 0.12 * sin(i * 2.1 + reach * 5.0)
		var spin := Basis(Vector3(0.6, 0.7, 0.4).normalized(), reach * 1.9 + hold * 9.0 + i * 1.3)
		_balls.put_basis(i, spin.scaled_local(Vector3.ONE * 0.72 * beat), at + Vector3(0, 0.55 + high, 0))
		# 떨어질 때는 위로, 조여들 때는 뒤로 불티를 끈다
		var back := Vector3.UP * 0.75 if high > 0.05 else out * 0.52 + Vector3(0, 0.1, 0)
		for k in TAIL:
			var sway := sin(reach * 9.0 + i * 1.7 + k * 2.2) * 0.09 * (k + 1)
			var side := Vector3(out.z, 0, -out.x) * sway
			_tails.put_basis(i * TAIL + k, spin.rotated(Vector3.UP, k * 0.9).scaled_local(Vector3.ONE * (0.56 - 0.14 * k) * beat), at + Vector3(0, 0.55 + high, 0) + back * (k + 1.0) * 0.8 + side)


func ahead(p: Vector3, radius: float) -> float:
	return reach - Shapes.flat_distance(position, p) - radius


func refuge(p: Vector3) -> Vector3:
	if passed or hold > HOLD * 0.6 or ahead(p, 0.0) < -0.5 or _open(p, 0.7):
		return Vector3.INF
	var to := p - position
	var way := Shapes.yaw(to)
	var best := gaps[0]
	for gap in gaps:
		if absf(angle_difference(way, gap)) < absf(angle_difference(way, best)):
			best = gap
	var far := maxf(Vector2(to.x, to.z).length(), 1.2)
	var turn := way + clampf(angle_difference(way, best), -1.0, 1.0)
	return position + Vector3(sin(turn), 0, cos(turn)) * far


func _touches(point: Vector3, radius: float) -> bool:
	if hold > 0.0 or _open(point, radius):
		return false
	var distance := Shapes.flat_distance(position, point)
	return distance - radius <= reach and distance + radius >= _inner()


func _cover(p: Vector3) -> int:
	return Arena.cover(position + Shapes.flat_dir(position, p, Vector3.BACK) * limit, p)


func _from(p: Vector3) -> Vector3:
	return p + Shapes.flat_dir(position, p, Vector3.BACK) * 2.0
