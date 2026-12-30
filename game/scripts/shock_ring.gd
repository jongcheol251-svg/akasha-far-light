class_name ShockRing
extends Node3D
## 바닥을 따라 퍼지는 충격 고리(막기 불가). 만든 적이 사라져도 끝까지 퍼진다.

var game: Game:
	set(value):
		game = value
		cause = Harm.label(value.cause)
## 누구의 어느 공격인가 [이름, 공격]
var cause: Array = []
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
	if Voxel.ready():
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
	_mesh.mesh = Shapes.sector_mesh(reach, 360.0, _inner(), shade)
	if _surge != null:
		_surge.at_time((reach - width * 0.5 - start) / maxf(limit - start, 0.1))
		var mat := _surge.material_override as ShaderMaterial
		mat.set_shader_parameter("shades", PackedVector2Array(shade.slice(0, 8)))
		mat.set_shader_parameter("shade_count", mini(shade.size(), 8))
	game.each(_strike)
	_warn_near()
	done = reach >= limit - Balance.EPS


## 물결의 앞머리가 이 자리에 닿기까지 남은 거리. 지났으면 0보다 작다
func ahead(p: Vector3, radius: float) -> float:
	return Shapes.flat_distance(position, p) - radius - reach


## 걸어서 피할 자리(자동 플레이가 읽는다). 없으면 INF
func refuge(_p: Vector3) -> Vector3:
	return Vector3.INF


## 닿기 직전에 하얗게 빛난다. 이때 대쉬하면 피한다
func _warn_near() -> void:
	var gap := ahead(game.hero.position, game.hero.radius)
	var near := not passed and gap >= 0.0 and gap / speed <= FoeAttack.PURPLE_CUE
	if near and _mesh.material_overlay == null and reach > start + 0.5:
		game.sfx.play("cue")
	_mesh.material_overlay = FoeAttack.glow() if near else null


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
	var pillar := _cover(lisha.position)
	if pillar >= 0:
		game.terrain.hit_pillar(pillar)
		game.event("cover", {"pos": lisha.position})
		return
	var tags_list: Array[String] = ["unblockable"]
	game.combat.apply(lisha, damage, "hurt", _from(lisha.position), attacker, tags_list)


## 이 자리를 가려 주는 기둥. 없으면 -1
func _cover(p: Vector3) -> int:
	return Arena.cover(position, p)


## 어느 쪽에서 오는가
func _from(_p: Vector3) -> Vector3:
	return position


func _touches(point: Vector3, radius: float) -> bool:
	var distance := Shapes.flat_distance(position, point)
	return distance - radius <= reach and distance + radius >= _inner()
