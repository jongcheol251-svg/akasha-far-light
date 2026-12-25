class_name ShockRing
extends Node3D
## 바닥을 따라 퍼지는 충격 고리(막기 불가). 만든 적이 사라져도 끝까지 퍼진다.

var game: Game
## 고리의 바깥 반지름
var reach: float = 0.0
## 이미 맞았거나 무적으로 피한 사람들
var _met: Array[Hero] = []
## 지금 차례인 사람이 이 고리를 지났는가
var passed: bool:
	get:
		return _met.has(game.hero)
var done: bool = false
## 새 적은 setup 전에 이 값들을 바꿔 쓴다
var start: float = Balance.POD["ring_start"]
var limit: float = Balance.POD["ring_end"]
var speed: float = Balance.POD["ring_speed"]
var width: float = Balance.POD["ring_width"]
var damage: float = Balance.POD["ring_damage"]
var attacker: Object = null
## 해일이면 밀려가는 방향. 고리 대신 물의 벽으로 보인다
var flood: Vector3 = Vector3.ZERO
var _wall: MultiMeshInstance3D
const WALL := 72
var _mesh: MeshInstance3D
## 2.5D: 바닥의 고리 위에 선 물결
var _surge: Voxel


func setup(owner_game: Game, center: Vector3) -> void:
	game = owner_game
	position = Vector3(center.x, 0, center.z)
	reach = start
	_mesh = Shapes.sector(reach, 360.0, Color(0.7, 0.2, 1.0, 0.85), _inner())
	_mesh.position.y = 0.08
	add_child(_mesh)
	if flood != Vector3.ZERO:
		_raise_wall()
	elif Voxel.ready():
		_surge = Voxel.make("surge", [start, limit], Color(0.62, 0.2, 1.0))
		_surge.set_instance_shader_parameter("even", 1.0)
		# 기둥 뒤를 비우는 값이 고리마다 다르다
		_surge.material_override = _surge.material_override.duplicate()
		add_child(_surge)


func _inner() -> float:
	return maxf(reach - width, 0.0)


## 기둥 뒤로는 고리가 이어지지 않는다
func _shade() -> Array[Vector2]:
	var out: Array[Vector2] = []
	for pillar in Arena.pillars:
		var to := Vector3(pillar.x - position.x, 0, pillar.z - position.z)
		if to.length() > pillar.y and to.length() < reach:
			out.append(Vector2(Shapes.yaw(to), asin(pillar.y / to.length())))
	return out


func tick(delta: float) -> void:
	reach = minf(reach + speed * delta, limit)
	var shade := _shade()
	if _wall == null:
		_mesh.mesh = Shapes.sector_mesh(reach, 360.0, _inner(), shade)
	if _wall != null:
		_roll_wall(shade)
	if _surge != null:
		_surge.at_time((reach - width * 0.5 - start) / maxf(limit - start, 0.1))
		var mat := _surge.material_override as ShaderMaterial
		mat.set_shader_parameter("shades", PackedVector2Array(shade.slice(0, 8)))
		mat.set_shader_parameter("shade_count", mini(shade.size(), 8))
	game.each(_strike)
	var gap := Shapes.flat_distance(position, game.hero.position) - game.hero.radius - reach
	var near := not passed and gap >= 0.0 and gap / speed <= FoeAttack.PURPLE_CUE
	if near and _mesh.material_overlay == null and reach > start + 0.5:
		game.sfx.play("cue")
	_mesh.material_overlay = FoeAttack.glow() if near else null
	if _wall != null:
		_wall.material_overlay = _mesh.material_overlay
	done = reach >= limit - Balance.EPS


func _raise_wall() -> void:
	_mesh.visible = false
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_colors = true
	multi.mesh = BoxMesh.new()
	multi.instance_count = WALL * 2
	var mat := Shapes.material(Color.WHITE)
	mat.vertex_color_use_as_albedo = true
	mat.emission_enabled = true
	mat.emission = Color(0.2, 0.1, 0.45)
	_wall = MultiMeshInstance3D.new()
	_wall.multimesh = multi
	_wall.material_override = mat
	add_child(_wall)
	for i in WALL * 2:
		multi.set_instance_color(i, Color(0.42, 0.3, 0.95) if i < WALL else Color(0.93, 0.95, 1.0))
	_roll_wall([])


## 물마루. 기둥 뒤는 비어 있다
func _roll_wall(shade: Array[Vector2]) -> void:
	var middle := Shapes.yaw(flood)
	var step := deg_to_rad(140.0) / WALL
	for i in WALL:
		var turn := middle + (i - WALL * 0.5 + 0.5) * step
		var at := Vector3(sin(turn), 0, cos(turn)) * (reach - width * 0.5)
		var spot := position + at
		var hidden := absf(spot.x) > Arena.half.x + 1.0 or absf(spot.z) > Arena.half.y + 1.0 or shade.any(func(s: Vector2) -> bool: return absf(angle_difference(s.x, turn)) < s.y)
		var tall := 0.0 if hidden else 1.5 + 0.35 * sin(i * 1.9 + reach * 2.0)
		var turned := Basis(Vector3.UP, turn)
		_wall.multimesh.set_instance_transform(i, Transform3D(turned.scaled_local(Vector3(reach * step * 1.05, maxf(tall, 0.001), width)), at + Vector3(0, tall * 0.5, 0)))
		_wall.multimesh.set_instance_transform(WALL + i, Transform3D(turned.scaled_local(Vector3(reach * step * 0.9, 0.3 if tall > 0.0 else 0.001, width * 0.7)), at + Vector3(0, tall, 0) + turned.z * width * 0.35))


## 몸에 닿는 순간 한 번만 판정한다. 그때 무적이면 피한 것이다.
## 대쉬의 무적 동안 고리가 대쉬를 시작한 자리에 닿아도 피한 것이다(바깥으로 대쉬해도 뒤늦게 맞지 않는다)
func _strike() -> void:
	if passed:
		return
	var lisha := game.hero
	if lisha.dash.invuln > Balance.EPS and _touches(lisha.dash.origin, lisha.radius):
		_met.append(lisha)
		game.event("evade", {"pos": lisha.position})
		return
	if not _touches(lisha.position, lisha.radius):
		return
	_met.append(lisha)
	var pillar := Arena.cover(position, lisha.position)
	if pillar >= 0:
		game.terrain.hit_pillar(pillar)
		game.event("cover", {"pos": lisha.position})
		return
	var tags_list: Array[String] = ["unblockable"]
	game.combat.apply(lisha, damage, "hurt", position, attacker, tags_list)


func _touches(point: Vector3, radius: float) -> bool:
	var distance := Shapes.flat_distance(position, point)
	return distance - radius <= reach and distance + radius >= _inner()
