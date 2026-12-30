extends Foe
## 대심문관이 세운 화형대. 불길이 점점 넓어지고, data["life"]초가 지나면 불의 고리가 숲으로 번진다.
## 그 전에 부수면 때린 쪽의 반대편으로 쓰러지며, 깔린 적을 다치게 하고 기절시킨다. 대심문관 쪽으로 쓰러뜨리면 그의 공격이 끊긴다

const START := 1.1
const BEAT := 0.7
const REACH := 5.0
const WIDE := 0.9
const FIRE := Color(1.0, 0.5, 0.14)

var age: float = 0.0
var _burnt: Dictionary = {}
var _ring: MeshInstance3D
var _floor: MeshInstance3D
var _model: Node3D
var _flame: CPUParticles3D


func setup(owner_game: Game, new_data: Dictionary) -> void:
	super.setup(owner_game, new_data)
	# 둘이 함께 서면 불이 번지는 때를 어긋나게 한다
	age = -1.7 * (owner_game.enemies.size() % 2)


func build() -> void:
	super.build()
	_ring = Shapes.sector(1.0, 360.0, Color(FIRE, 0.85), 0.94)
	_ring.position.y = 0.06
	_floor = Shapes.sector(1.0, 360.0, Color(FIRE, 0.22))
	_floor.position.y = 0.05
	add_child(_ring)
	add_child(_floor)
	_model = Node3D.new()
	add_child(_model)
	var wood := Color(0.33, 0.2, 0.12)
	_model.add_child(Shapes.box(Vector3(0.3, 3.4, 0.3), wood, Vector3(0, 1.7, 0)))
	_model.add_child(Shapes.box(Vector3(1.5, 0.22, 0.24), wood.lightened(0.08), Vector3(0, 2.7, 0)))
	_model.add_child(Shapes.box(Vector3(0.36, 0.16, 0.36), Color(0.75, 0.6, 0.3), Vector3(0, 2.0, 0)))
	for i in 7:
		var log := Shapes.box(Vector3(0.2, 0.2, 1.3), wood.lightened(0.05 * (i % 3)), Vector3(sin(i * TAU / 7.0) * 0.45, 0.18 + 0.1 * (i % 2), cos(i * TAU / 7.0) * 0.45))
		log.rotation = Vector3(-0.35, i * TAU / 7.0, 0)
		_model.add_child(log)
	if Look.can_draw():
		_flame = Plume.cubes(self, 34, 0.8, 0.6, FIRE, 1.4, 3.4, 0.2)
		_flame.gravity = Vector3(0, 1.0, 0)


func reach() -> float:
	return lerpf(START, data["spread"], clampf(age / float(data["life"]), 0.0, 1.0))


func tick(delta: float) -> void:
	super.tick(delta)
	if dead:
		return
	age += delta
	var size := reach()
	_ring.scale = Vector3(size, 1, size)
	_floor.scale = Vector3(size, 1, size)
	for who: Hero in _burnt:
		_burnt[who] = float(_burnt[who]) - delta
	game.each(_scorch.bind(size))
	if age >= float(data["life"]) - Balance.EPS:
		_spread()


func _scorch(size: float) -> void:
	var hero := game.hero
	if hero.dead or float(_burnt.get(hero, 0.0)) > 0.0 or Shapes.flat_distance(position, hero.position) > size:
		return
	_burnt[hero] = BEAT
	var tags_list: Array[String] = ["status", "zone", "fire"]
	game.combat.apply(hero, data["burn"], "hurt", position, self, tags_list)


## 다 탔다. 불의 고리가 방으로 퍼진다
func _spread() -> void:
	dead = true
	visible = false
	var ring := ShockRing.new()
	ring.damage = float(data["blaze"]) * power
	ring.speed = FoeAttack.RING_SPEED
	game.add_child(ring)
	ring.setup(game, position)
	game.rings.append(ring)
	game.sfx.play("ring")
	Plume.scatter(game, position + Vector3(0, 0.6, 0), 40, 0.8, FIRE, 6.0, 0.24)


func receive(hit: Combat.Hit) -> void:
	super.receive(hit)
	if dead:
		_topple(Shapes.flat_dir(hit.source, position, Vector3.BACK))


func _topple(way: Vector3) -> void:
	for enemy: Enemy in game.enemies.duplicate():
		if enemy == self or enemy.dead or not enemy.targetable or enemy.kind == kind:
			continue
		var to := enemy.position - position
		to.y = 0.0
		var ahead := to.dot(way)
		if ahead < -enemy.radius or ahead > REACH + enemy.radius or (to - way * ahead).length() > WIDE + enemy.radius:
			continue
		var tags_list: Array[String] = ["effect", "collapse", "fire"]
		game.combat.apply(enemy, float(data["crush"]) * enemy.max_hp if enemy.is_boss else 60.0, "effect", position, null, tags_list)
		if not enemy.dead:
			enemy.cancel_attack(0.6)
			enemy.stun = maxf(enemy.stun, data["daze"])
	game.sfx.play("break")
	game.feedback.shake(0.25, 0.25)
	if not Look.can_draw():
		return
	# 쓰러지는 모습은 규칙과 이어지지 않는다
	var shell := Node3D.new()
	shell.position = position
	shell.rotation.y = Shapes.yaw(way)
	game.add_child(shell)
	_model.reparent(shell, false)
	var spot := game
	var end := position + way * REACH * 0.6
	var move := shell.create_tween()
	move.tween_property(_model, "rotation:x", PI * 0.47, 0.2).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	move.tween_callback(func() -> void: Plume.scatter(spot, end + Vector3(0, 0.3, 0), 36, 1.0, FIRE, 5.0, 0.2))
	move.tween_interval(0.6)
	move.tween_property(shell, "position:y", -0.8, 0.4)
	move.tween_callback(shell.queue_free)
