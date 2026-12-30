class_name Projectile
extends Node3D
## 드론의 직선탄

var game: Game:
	set(value):
		game = value
		cause = Harm.label(value.cause)
## 누구의 어느 공격인가 [이름, 공격]
var cause: Array = []
var direction: Vector3 = Vector3.FORWARD
var travelled: float = 0.0
var done: bool = false
## 저스트 가드의 때를 알린 사람들
var _gone: bool = false
var _warned: Array[Hero] = []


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


## 곧 닿을 탄이면 저스트 가드의 때를 한 번 알린다
func warn(speed: float, size: float) -> void:
	var hero := game.hero
	if _warned.has(hero):
		return
	var lead := hero.parry_lead()
	if lead <= 0.0:
		return
	var to := Vector3(hero.position.x - position.x, 0, hero.position.z - position.z)
	var ahead := to.dot(direction)
	var reach := hero.radius + size
	if ahead <= 0.0 or absf(to.cross(direction).y) > reach:
		return
	var left := maxf(ahead - reach, 0.0) / maxf(speed, 0.1)
	if left <= lead:
		_warned.append(hero)
		hero.parry_cue(left)


func tick(delta: float) -> void:
	var before := position
	var step: float = Balance.DRONE["shot_speed"] * delta
	position += direction * step
	travelled += step
	_gone = done
	game.each(_reach.bind(before))
	if travelled >= Balance.DRONE["range"] or Arena.outside(position):
		done = true


## 지금 차례인 사람에게 닿았는가
func _reach(before: Vector3) -> void:
	# 한 사람이 맞으면 끝이다. 유물이 이번 틱에 먼저 지운 탄은 예전처럼 한 번 더 본다
	if done and not _gone:
		return
	var lisha := game.hero
	var point := Vector3(lisha.position.x, position.y, lisha.position.z)
	var closest := Geometry3D.get_closest_point_to_segment(point, before, position)
	if Shapes.flat_distance(closest, point) <= lisha.radius + Balance.DRONE["shot_radius"]:
		var tags_list: Array[String] = ["projectile"]
		# 방향 판정은 탄이 날아온 쪽 기준
		if game.combat.apply(lisha, Balance.DRONE["damage"], "hurt", lisha.position - direction, null, tags_list) != "ignored":
			done = true
	if not done:
		warn(Balance.DRONE["shot_speed"], Balance.DRONE["shot_radius"])
