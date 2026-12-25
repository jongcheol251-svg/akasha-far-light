class_name Pod
extends Enemy
## 강습 포드: 낙하 충격(막기 불가) 뒤 고정된 채 로봇을 호출

var called_total: int = 0
var landed_time: float = 0.0
var call_timer: float = 0.0
var calling: float = 0.0
var call_point: Vector3 = Vector3.ZERO
var ring_timer: float = 0.0
var ring_warning: float = 0.0
var _swell: MeshInstance3D
var _zone: MeshInstance3D
var _call_mark: MeshInstance3D
## 떨어질 자리의 그림자와 불꼬리. 화면이 있을 때만 만든다
var _shade: MeshInstance3D
var _trail: CPUParticles3D


func build() -> void:
	kind = "pod"
	immovable = true
	body.add_child(paint(Shapes.cylinder(radius, 1.8, Color(0.08, 0.08, 0.1), Vector3(0, 0.9, 0))))
	body.add_child(paint(Shapes.cylinder(radius * 0.6, 0.25, Color(0.45, 0.2, 0.6), Vector3(0, 1.9, 0))))
	_zone = Shapes.sector(Balance.POD["blast"], 360.0, Color(0.65, 0.2, 1.0, 0.45))
	add_child(_zone)
	_call_mark = Shapes.sector(0.7, 360.0, Color(1.0, 0.3, 0.2, 0.6))
	add_child(_call_mark)
	_swell = Shapes.cylinder(radius * 1.15, 2.0, Color(0.7, 0.2, 1.0, 0.45), Vector3(0, 1.0, 0))
	_swell.visible = false
	add_child(_swell)
	if Look.can_draw():
		_shade = Shapes.cylinder(radius * 1.3, 0.01, Color(0, 0, 0, 0.6), Vector3(0, 0.09, 0))
		add_child(_shade)
		_trail = Plume.cubes(body, 46, 0.45, radius * 0.5, Color(1.0, 0.5, 0.12), 3.0, 7.0, 0.34)
		_trail.position.y = 1.6
	# 낙하 예고 상태로 시작
	targetable = false
	attack = Attack.WINDUP
	attack_time = 0.0
	update_telegraph()


func solid() -> bool:
	return targetable and not dead


func falling() -> bool:
	return not targetable


func is_attacking() -> bool:
	# 낙하는 공격 차례 제한에서 제외
	return false


func bar_height() -> float:
	return 2.6


func behave(delta: float) -> void:
	if not falling():
		landed_time += delta
	match attack:
		Attack.WINDUP:
			attack_time += delta
			if attack_time >= Balance.POD["windup"] - Balance.EPS:
				_impact()
		Attack.ACTIVE:
			attack_time += delta
			if attack_time >= Balance.POD["active"] - Balance.EPS:
				attack = Attack.RECOVER
				attack_time = 0.0
			_tick_call(delta)
			_tick_ring(delta)
		Attack.RECOVER:
			attack_time += delta
			if attack_time >= Balance.POD["recovery"] - Balance.EPS:
				attack = Attack.NONE
			_tick_call(delta)
			_tick_ring(delta)
		Attack.NONE:
			_tick_call(delta)
			_tick_ring(delta)


func _impact() -> void:
	attack = Attack.ACTIVE
	attack_time = 0.0
	targetable = true
	call_timer = Balance.POD["call_first"]
	ring_timer = Balance.POD["ring_first"]
	game.feedback.shake(0.25, 0.25)
	if Voxel.ready():
		game.feedback.shockwave(position, Balance.POD["blast"], Color(1.0, 0.5, 0.16))
		game.feedback.burst(position, 1.0)
	Plume.scatter(game, position + Vector3(0, 0.2, 0), 40, radius, Color(1.0, 0.55, 0.2), 13.0, 0.26)
	Plume.scatter(game, position + Vector3(0, 0.1, 0), 40, radius * 1.4, Color(0.42, 0.42, 0.48), 9.0, 0.34)
	game.each(_crush)


func _crush() -> void:
	if Shapes.flat_distance(position, game.hero.position) <= Balance.POD["blast"] + game.hero.radius:
		var tags_list: Array[String] = ["unblockable"]
		game.combat.apply(game.hero, Balance.POD["damage"], "hurt", position, self, tags_list)


func _tick_call(delta: float) -> void:
	if calling > Balance.EPS:
		calling -= delta
		if calling <= Balance.EPS:
			calling = 0.0
			called_total += 1
			var robot := game.spawn_enemy("robot", call_point)
			robot.caller = self
		return
	call_timer -= delta
	if call_timer > Balance.EPS or called_total >= Balance.POD["call_total_max"]:
		return
	var alive := 0
	for enemy: Enemy in game.enemies:
		if enemy.caller == self and not enemy.dead:
			alive += 1
	if alive >= Balance.POD["call_alive_max"]:
		return
	calling = Balance.POD["call_warn"]
	call_timer = Balance.POD["call_interval"] - Balance.POD["call_warn"]
	var toward := Shapes.flat_dir(position, game.hero.position, Vector3.BACK)
	call_point = Shapes.clamp_room(position + toward * Balance.POD["call_offset"], Balance.ROBOT["radius"])


## 훈련실은 재미 기준을 잰 값 그대로 두고, 한 판에서는 보고 피할 시간을 준다
func _warn() -> float:
	return FoeAttack.PURPLE_MIN if game.host is RunDirector else float(Balance.POD["ring_warn"])


## 예고 뒤 충격 고리. 정지·파괴되면 behave가 불리지 않아 새 고리가 나오지 않는다
func _tick_ring(delta: float) -> void:
	if ring_warning > Balance.EPS:
		ring_warning -= delta
		if ring_warning <= Balance.EPS:
			ring_warning = 0.0
			var ring := game.add_ring(position)
			if game.host is RunDirector:
				ring.speed = FoeAttack.RING_SPEED
		return
	ring_timer -= delta
	if ring_timer > Balance.EPS:
		return
	ring_warning = _warn()
	ring_timer = Balance.POD["ring_interval"] - _warn()
	game.sfx.play("ring")


func update_telegraph() -> void:
	_zone.visible = falling()
	if _shade != null:
		# 가까워질수록 그림자가 모이며 짙어진다
		var near := clampf(attack_time / Balance.POD["windup"], 0.0, 1.0)
		_shade.visible = falling()
		_shade.scale = Vector3(1.9 - near, 1, 1.9 - near)
		(_shade.material_override as StandardMaterial3D).albedo_color.a = 0.2 + 0.55 * near
		_trail.emitting = falling()
	body.position.y = 0.0
	if falling():
		body.position.y = 14.0 * (1.0 - clampf(attack_time / Balance.POD["windup"], 0.0, 1.0))
	_call_mark.visible = calling > 0.0 and not dead
	_call_mark.position = call_point - position + Vector3(0, 0.04, 0)
	var swelling := ring_warning > 0.0 and not dead
	var progress: float = 1.0 - ring_warning / _warn() if swelling else 0.0
	_swell.visible = swelling
	_swell.scale = Vector3.ONE * (1.0 + 0.35 * progress)
	body.scale = Vector3.ONE * (1.0 + 0.25 * progress)
