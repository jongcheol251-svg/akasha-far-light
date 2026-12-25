class_name FoeShot
extends Projectile
## 새 적의 탄

var spec: Dictionary = {}
var owner_attack: FoeAttack
## 쏠 때 노리던 사람. 쫓아가는 탄은 이 사람을 쫓는다
var prey: Seat


func setup(owner_game: Game, from: Vector3, dir: Vector3) -> void:
	game = owner_game
	prey = game.seat
	position = Vector3(from.x, 0.8, from.z)
	direction = dir
	_look(spec.get("size", 0.25), owner_attack.color(1.0))


func tick(delta: float) -> void:
	var goal := Vector3(prey.hero.position.x, position.y, prey.hero.position.z)
	if spec.has("homing"):
		var turn := direction.signed_angle_to(Shapes.flat_dir(position, goal, direction), Vector3.UP)
		var most := deg_to_rad(spec["homing"]) * delta
		direction = direction.rotated(Vector3.UP, clampf(turn, -most, most))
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
	var tags: Array[String] = ["projectile"]
	if spec.get("unblockable", false):
		tags.append("unblockable")
	# 쏜 적이 이미 사라졌을 수 있다
	var from: Object = owner_attack.foe if is_instance_valid(owner_attack.foe) else null
	var result := game.combat.apply(game.hero, spec.get("damage", 8.0), "hurt", game.hero.position - direction, from, tags)
	if result == "hit" and spec.has("status"):
		Status.add(game, game.hero, spec["status"]["id"], spec["status"]["power"])
	return result != "ignored"
