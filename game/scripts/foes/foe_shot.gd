class_name FoeShot
extends Projectile
## 새 적의 탄. look: spear(창, 작살), disc(도는 고리칼). 없으면 구슬

var spec: Dictionary = {}
var owner_attack: FoeAttack
## 쏠 때 노리던 사람. 쫓아가는 탄은 이 사람을 쫓는다
var prey: Seat
var _home: Vector3 = Vector3.ZERO
var _turned: bool = false
var _struck: Dictionary = {}
var _shape: Node3D


## 쏘는 몸이 없는 자리에서 뿌린다. gun의 count와 spread를 따르고, turn(라디안)만큼 돌려 쏜다
static func scatter(gun: FoeAttack, from: Vector3, dir: Vector3, turn: float = 0.0) -> void:
	gun.set_meta("used", true)
	var owner_game := gun.foe.game
	var many := int(gun.spec.get("count", 1))
	var wide := deg_to_rad(float(gun.spec.get("spread", 0.0)))
	for i in many:
		var way := turn + (TAU * i / many if wide >= TAU - 0.01 else lerpf(-wide * 0.5, wide * 0.5, i / maxf(many - 1.0, 1.0)))
		var shot := FoeShot.new()
		shot.spec = gun.spec
		shot.owner_attack = gun
		owner_game.add_child(shot)
		shot.setup(owner_game, from, dir.rotated(Vector3.UP, way))
		owner_game.projectiles.append(shot)


func setup(owner_game: Game, from: Vector3, dir: Vector3) -> void:
	game = owner_game
	prey = game.seat
	position = Vector3(from.x, 0.8, from.z)
	direction = dir
	_home = position
	if not spec.has("look") or not Look.can_draw():
		_look(spec.get("size", 0.25), owner_attack.color(1.0))
		return
	Voxel.trail(self, owner_attack.color(1.0), 0.15, 12, 0.25)
	if spec["look"] == "spear":
		_shape = Voxel.solid("arrow", [Color(1.0, 0.35, 0.3)])
		_shape.scale = Vector3.ONE * 1.5
	else:
		var ring := TorusMesh.new()
		ring.inner_radius = float(spec["size"]) * 0.65
		ring.outer_radius = float(spec["size"]) * 1.15
		ring.rings = 10
		ring.ring_segments = 4
		_shape = Shapes.instance(ring, StageSet.light(Color(1.0, 0.45, 0.3), 1.8))
		_shape.rotation.x = 0.35
	add_child(_shape)


func tick(delta: float) -> void:
	var goal := Vector3(prey.hero.position.x, position.y, prey.hero.position.z)
	if spec.has("homing"):
		var turn := direction.signed_angle_to(Shapes.flat_dir(position, goal, direction), Vector3.UP)
		var most := deg_to_rad(spec["homing"]) * delta
		direction = direction.rotated(Vector3.UP, clampf(turn, -most, most))
	# 되돌아오는 탄: 멀리서 느려졌다가 던진 자리로 돌아온다
	if spec.has("back") and not _turned and travelled >= float(spec["back"]):
		_turned = true
		_warned.clear()
		direction = Shapes.flat_dir(position, Vector3(owner_attack.foe.position.x, 0, owner_attack.foe.position.z) if is_instance_valid(owner_attack.foe) else _home, -direction)
		game.sfx.play("effect")
	if _shape != null:
		_shape.rotation.y = Shapes.yaw(direction) if spec["look"] == "spear" else _shape.rotation.y + delta * 20.0
	var before := position
	var step: float = spec.get("speed", 10.0) * delta
	position += direction * step
	travelled += step
	_gone = done
	game.each(_reach.bind(before))
	if travelled >= spec.get("range", 14.0) or Arena.outside(position):
		done = true


func _reach(before: Vector3) -> void:
	if done and not _gone:
		return
	var goal := Vector3(game.hero.position.x, position.y, game.hero.position.z)
	var closest := Geometry3D.get_closest_point_to_segment(goal, before, position)
	if Shapes.flat_distance(closest, goal) <= game.hero.radius + spec.get("size", 0.25):
		done = _strike() or done
	if not done and not spec.get("unblockable", false):
		warn(spec.get("speed", 10.0), spec.get("size", 0.25))


func _strike() -> bool:
	# 되돌아오는 탄은 가는 길과 오는 길에 한 번씩만 맞는다
	if spec.has("back"):
		if _struck.get(game.hero, -1) == int(_turned):
			return false
		_struck[game.hero] = int(_turned)
	var tags: Array[String] = ["projectile"]
	if spec.get("unblockable", false):
		tags.append("unblockable")
	# 쏜 적이 이미 사라졌을 수 있다
	var from: Object = owner_attack.foe if is_instance_valid(owner_attack.foe) else null
	# 탄은 결과가 정해지기 전에 사라질 수 있으므로 쓸 것을 미리 담아 둔다
	var fight := game
	var what := spec
	var way := direction
	var result := game.combat.apply(game.hero, spec.get("damage", 8.0), "hurt", game.hero.position - direction, from, tags, func(ended: String) -> void:
		if ended == "hit" and what.has("status"):
			Status.add(fight, fight.hero, what["status"]["id"], what["status"]["power"])
		# 작살: 막지 못하면 던진 쪽으로 끌려간다
		if ended == "hit" and what.has("reel"):
			fight.hero.push(-way, what["reel"]))
	return result != "ignored" and not spec.has("back")
