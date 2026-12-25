class_name Projectile
extends Node3D
## 드론의 직선탄

var game: Game
var direction: Vector3 = Vector3.FORWARD
var travelled: float = 0.0
var done: bool = false


func setup(owner_game: Game, from: Vector3, dir: Vector3) -> void:
	game = owner_game
	position = Vector3(from.x, 0.8, from.z)
	direction = dir
	_look(Balance.DRONE["shot_radius"], Color(1.0, 0.3, 0.1))


func _look(size: float, color: Color) -> void:
	if not Look.can_draw():
		add_child(Shapes.sphere(size, color))
		return
	add_child(Voxel.solid("orb", [size, color]))
	Voxel.trail(self, color, clampf(size * 0.5, 0.08, 0.18), 10, 0.25)


func tick(delta: float) -> void:
	var before := position
	var step: float = Balance.DRONE["shot_speed"] * delta
	position += direction * step
	travelled += step
	var lisha := game.hero
	var point := Vector3(lisha.position.x, position.y, lisha.position.z)
	var closest := Geometry3D.get_closest_point_to_segment(point, before, position)
	if Shapes.flat_distance(closest, point) <= lisha.radius + Balance.DRONE["shot_radius"]:
		var tags_list: Array[String] = ["projectile"]
		# 방향 판정은 탄이 날아온 쪽 기준
		if game.combat.apply(lisha, Balance.DRONE["damage"], "hurt", lisha.position - direction, null, tags_list) != "ignored":
			done = true
	if travelled >= Balance.DRONE["range"] or Arena.outside(position):
		done = true
