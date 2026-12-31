class_name Shelters
extends RefCounted
## 안전지대: 맵 전체 공격이 이어지는 동안 원 안에 선 사람은 그 밖의 어떤 공격에도 다치지 않고, 날아오던 탄은 원의 가장자리에서 사라진다.
## 터진 뒤에도 LINGER초 남아, 뒤따라오던 파도나 물뱀에 바로 맞지 않는다

const LINGER := 0.9

var game: Game
## {owner(연 공격), at, radius, left(INF면 터질 때까지), dome}
var all: Array[Dictionary] = []


func _init(owner_game: Game) -> void:
	game = owner_game


func open(owner: Object, spots: Array[Vector3], radius: float) -> void:
	close(owner)
	for at in spots:
		all.append({"owner": owner.get_instance_id(), "at": at, "radius": radius, "left": INF, "dome": Haven.make(game, at, radius) if Look.can_draw() else null})


## 터졌다. 조금 더 남아 있다가 사라진다
func spend(owner: Object) -> void:
	for item in all:
		if item["owner"] == owner.get_instance_id():
			item["left"] = LINGER


## 끊겼다. 아직 터지지 않은 것만 거둔다
func close(owner: Object) -> void:
	for item: Dictionary in all.duplicate():
		if item["owner"] == owner.get_instance_id() and item["left"] == INF:
			_drop(item)


func clear() -> void:
	for item: Dictionary in all.duplicate():
		_drop(item)


func _drop(item: Dictionary) -> void:
	if is_instance_valid(item["dome"]):
		(item["dome"] as Node).queue_free()
	all.erase(item)


func covers(p: Vector3) -> bool:
	for item in all:
		if Shapes.flat_distance(item["at"], p) <= float(item["radius"]):
			return true
	return false


func tick(delta: float) -> void:
	if all.is_empty():
		return
	for item: Dictionary in all.duplicate():
		item["left"] -= delta
		if item["left"] <= 0.0:
			_drop(item)
	for shot: Projectile in game.projectiles:
		if not shot.done and covers(shot.position):
			shot.done = true
			game.feedback.plainly(game.feedback.spark.bind(shot.position, Haven.tone(game)))
