extends FoeAttack
## 여우 둔갑: 연기와 함께 똑같은 모습 여럿이 모험가를 둘러싼다. 진짜에게만 그림자가 있다. 잠시 뒤 모두가 가운데를 가로질러 베고 지나간다.
## 그 전에 진짜를 때리면 들켜서 크게 비틀거리고, 가짜를 때리면 꽃잎이 터져 나온다.
## kind(가짜), count(가짜의 수), distance, hold(베기까지), width(반폭), stagger(들켰을 때)

const LONG := 24.0
## 이만큼 닳으면 들킨 것이다(최대 체력에 대한 비율)
const FOUND := 0.008

var _spots: Array[Vector3] = []
var _middle: Vector3 = Vector3.ZERO
var _mine: int = 0
var _fakes: Array[Enemy] = []
var _whole: float = 0.0
var _gone: bool = false


func build() -> void:
	for i in int(spec["count"]) + 1:
		add_filling(float(spec["width"]) * 2.0)
	for i in int(spec["count"]) + 1:
		add_mark(Shapes.sector(foe.radius + 0.4, 360.0, Color(1.0, 1.0, 1.0, 0.6), foe.radius + 0.05))
	# 진짜의 발밑에만 지는 그림자
	add_mark(Shapes.sector(1.05, 360.0, Color(0.03, 0.01, 0.06, 0.72)))


func begin() -> void:
	var game := foe.game
	_drop()
	_gone = false
	_spots.clear()
	_middle = Vector3(game.hero.position.x, 0, game.hero.position.z)
	var many := int(spec["count"]) + 1
	# 구석에 있어도 둘러쌀 자리가 나오게 가운데를 조금 안쪽으로 당긴다
	_middle = _middle.move_toward((foe as Boss).awake_home() if foe is Boss else Vector3.ZERO, 1.5)
	var turn := game.fight_rng.randf() * TAU
	for i in many:
		var way := turn + TAU * i / many
		var dir := Vector3(sin(way), 0, cos(way))
		_spots.append(_middle + dir * minf(float(spec["distance"]), maxf(Arena.wall_length(_middle, dir, LONG) - foe.radius, 1.0)))
	_mine = game.fight_rng.randi_range(0, many - 1)
	HazardCry.shout(game, "여우 둔갑", Color(1.0, 0.72, 0.3), "그림자가 있는 쪽을 때리세요", 2.2)


func place_marks(_progress: float) -> void:
	var on := foe.attack == Enemy.Attack.ACTIVE
	marks[-1].visible = on
	marks[-1].position = Vector3(0, 0.12, 0)
	for i in _spots.size():
		var ring := marks[_spots.size() * 2 + i]
		ring.visible = not on
		ring.position = Vector3(_spots[i].x - foe.position.x, 0.05, _spots[i].z - foe.position.z)
		var alive := on and (i == _mine or _fake(i) != null)
		for k in 2:
			marks[i * 2 + k].visible = alive
		if not alive:
			continue
		var road := _road(i)
		var progress := clampf(foe.attack_time / _hold(), 0.01, 1.0)
		for k in 2:
			place_strip(marks[i * 2 + k], road[1], float(road[2]) * (1.0 if k == 0 else progress))
			marks[i * 2 + k].position += road[0] - Vector3(foe.position.x, 0, foe.position.z) + Vector3(0, 0.02 * k, 0)


## 둔갑하는 동안에는 신호를 켜지 않는다. 베러 달려들기 직전에만 켠다
func cue(on: bool) -> void:
	super(on and foe.attack == Enemy.Attack.ACTIVE)


func _hold() -> float:
	return float(spec["hold"]) * foe.pace


func active() -> float:
	return _hold() + 0.1


## i번째의 길 [시작, 방향, 길이]
func _road(i: int) -> Array:
	var dir := Shapes.flat_dir(_spots[i], _middle, Vector3.BACK)
	return [_spots[i], dir, minf(Arena.wall_length(_spots[i], dir, LONG), float(spec["distance"]) * 2.4)]


func _fake(i: int) -> Enemy:
	var fake := _fakes[i] if i < _fakes.size() else null
	return fake if is_instance_valid(fake) and not fake.dead else null


func fire() -> void:
	var game := foe.game
	game.feedback.puff(foe.position, 1.6, Color(1.0, 0.9, 0.75))
	foe.position = Vector3(_spots[_mine].x, foe.position.y, _spots[_mine].z)
	foe.attack_dir = _road(_mine)[1]
	_whole = foe.hp
	for i in _spots.size():
		game.feedback.puff(_spots[i], 1.6, Color(1.0, 0.9, 0.75))
		_fakes.append(null)
		if i == _mine:
			continue
		var fake := game.spawn_enemy(spec["kind"], _spots[i])
		fake.caller = foe
		fake.attack_dir = _road(i)[1]
		_fakes[i] = fake
	game.sfx.play("ring")


func during(_delta: float) -> void:
	if _gone:
		return
	if foe.hp < _whole - foe.max_hp * FOUND:
		_found()
		return
	place_marks(0.0)
	cue(foe.attack_time >= _hold() - cue_lead() * foe.pace)
	if foe.attack_time >= _hold() - Balance.EPS:
		_rush()


func _found() -> void:
	_gone = true
	var game := foe.game
	game.feedback.plainly(game.feedback.shockwave.bind(foe.position, 5.0, Color(1.0, 0.72, 0.3)))
	game.sfx.play("break")
	foe.cancel_attack(1.2)
	foe.stun = maxf(foe.stun, float(spec["stagger"]))
	_drop()


func _rush() -> void:
	_gone = true
	super.stop()
	var game := foe.game
	var roads: Array[Array] = []
	for i in _spots.size():
		if i == _mine or _fake(i) != null:
			roads.append(_road(i))
	game.each(func() -> void:
		if roads.any(func(r: Array) -> bool: return _under(r, game.hero.position, game.hero.radius)):
			hurt(_middle))
	for road in roads:
		if Voxel.ready():
			StrikeLine.strike(game, road[0], road[0] + road[1] * road[2], spec["width"], "fox", Color(1.0, 0.6, 0.25))
			game.feedback.cuts(road[0], road[0] + road[1] * road[2], 0.7, Color(1.0, 0.9, 0.7))
	var mine := _road(_mine)
	foe.position = Shapes.clamp_room(mine[0] + mine[1] * mine[2], foe.radius)
	game.feedback.shake(0.35, 0.3)
	game.sfx.play("slash")
	_drop()


func _drop() -> void:
	for fake in _fakes:
		if is_instance_valid(fake) and not fake.dead:
			fake.call("leave")
	_fakes.clear()


func stop() -> void:
	super()
	_drop()


static func _under(road: Array, p: Vector3, radius: float) -> bool:
	var dir: Vector3 = road[1]
	var to := Vector3(p.x - road[0].x, 0, p.z - road[0].z)
	var ahead := to.dot(dir)
	return ahead > -radius and ahead < float(road[2]) + radius and absf(to.dot(Vector3(-dir.z, 0, dir.x))) <= 0.8 + radius


func lands_in() -> float:
	if foe.attack != Enemy.Attack.ACTIVE or _gone or refuge(foe.game.hero.position) == Vector3.INF:
		return INF
	return _hold() - foe.attack_time


## 들키게 할 시간이 남았으면 싸우게 두고, 다가오면 가장 가까운 틈으로 비킨다
func refuge(p: Vector3) -> Vector3:
	if foe.attack != Enemy.Attack.ACTIVE or _gone or _hold() - foe.attack_time > 1.3 * foe.pace:
		return Vector3.INF
	var roads: Array[Array] = []
	for i in _spots.size():
		if i == _mine or _fake(i) != null:
			roads.append(_road(i))
	var safe := func(at: Vector3) -> bool: return not roads.any(func(r: Array) -> bool: return _under(r, at, foe.game.hero.radius + 0.15))
	if safe.call(p):
		return Vector3.INF
	for far: float in [1.0, 2.0, 3.0, 4.5]:
		for i in 12:
			var at := p + Vector3(sin(TAU * i / 12.0), 0, cos(TAU * i / 12.0)) * far
			if safe.call(at) and Shapes.flat_distance(Arena.clamp_point(at, 0.5), at) < 0.1:
				return at
	return Vector3.INF
