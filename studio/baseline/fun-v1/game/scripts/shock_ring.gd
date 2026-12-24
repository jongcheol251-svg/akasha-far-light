class_name ShockRing
extends Node3D
## 바닥을 따라 퍼지는 충격 고리(막기 불가). 만든 적이 사라져도 끝까지 퍼진다.

var game: Game
## 고리의 바깥 반지름
var reach: float = 0.0
## 이미 맞았거나 무적으로 피했다
var passed: bool = false
var done: bool = false
var _mesh: MeshInstance3D


func setup(owner_game: Game, center: Vector3) -> void:
	game = owner_game
	position = Vector3(center.x, 0, center.z)
	reach = Balance.POD["ring_start"]
	_mesh = Shapes.sector(reach, 360.0, Color(0.7, 0.2, 1.0, 0.85), _inner())
	_mesh.position.y = 0.08
	add_child(_mesh)


func _inner() -> float:
	return maxf(reach - Balance.POD["ring_width"], 0.0)


func tick(delta: float) -> void:
	reach = minf(reach + Balance.POD["ring_speed"] * delta, Balance.POD["ring_end"])
	_mesh.mesh = Shapes.sector_mesh(reach, 360.0, _inner())
	_strike()
	done = reach >= Balance.POD["ring_end"] - Balance.EPS


## 몸에 닿는 순간 한 번만 판정한다. 그때 무적이면 피한 것이다.
## 대쉬의 무적 동안 고리가 대쉬를 시작한 자리에 닿아도 피한 것이다(바깥으로 대쉬해도 뒤늦게 맞지 않는다)
func _strike() -> void:
	if passed:
		return
	var lisha := game.lisha
	if lisha.dash.invuln > Balance.EPS and _touches(lisha.dash.origin, lisha.radius):
		passed = true
		return
	if not _touches(lisha.position, lisha.radius):
		return
	var tags_list: Array[String] = ["unblockable"]
	passed = true
	game.combat.apply(lisha, Balance.POD["ring_damage"], "hurt", position, null, tags_list)


func _touches(point: Vector3, radius: float) -> bool:
	var distance := Shapes.flat_distance(position, point)
	return distance - radius <= reach and distance + radius >= _inner()
