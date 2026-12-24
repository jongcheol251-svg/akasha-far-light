class_name Lisha
extends Actor

enum State { FREE, ATTACK, GUARD_WINDUP, GUARD_HOLD, GUARD_RECOVER, THROW_WINDUP, THROW_RECOVER,
	LEAP, LEAP_RECOVER, E_WINDUP, DASH, HURT }

## 같은 프레임의 우선순위 순서
const ACTIONS: Array[StringName] = [&"skill_e", &"dash", &"skill_q", &"guard", &"attack"]
## 바라보는 방향을 시작한 방향으로 고정하는 상태
const LOCKED_STATES: Array[State] = [State.ATTACK, State.THROW_WINDUP, State.THROW_RECOVER,
	State.LEAP, State.LEAP_RECOVER]

var game: Game
var dash := Dash.new()
var state: State = State.FREE
var state_time: float = 0.0
var hp: float = Balance.HP_MAX
var over: float = 0.0
var over_idle: float = 0.0
var dead: bool = false
var invuln: float = 0.0
var facing: Vector3 = Vector3.FORWARD
var buffer: StringName = &""
var buffer_time: float = 0.0
var attack_step: int = 1
var combo_next: int = 1
var combo_time: float = 0.0
## 이번 휘두름이나 방패 돌진에서 이미 맞은 적
var hit_list: Array = []
var guard_cooldown: float = 0.0
var taunt_cooldown: float = 0.0
var q_cooldown: float = 0.0
var e_cooldown: float = 0.0
var e_time: float = 0.0
var q_fail: float = 0.0
var leap_target: Vector3 = Vector3.ZERO
## 던지기 전부터 누르고 있던 우클릭은 방패를 불러들이지 않는다
var _guard_spent: bool = false

var _body: Node3D
var _block_arc: MeshInstance3D
var _e_ring: MeshInstance3D


## 보정이 적용된 수치. 보정이 없으면 base 그대로
func _m(stat: String, base: float) -> float:
	return game.mods.stat(stat, base)


func max_hp() -> float:
	return _m("max_hp", Balance.HP_MAX)


func heal(amount: float) -> void:
	hp = clampf(hp + _m("heal", amount), 0.0, max_hp())


## 새 구역에 들어갈 때. 체력, 과생명, E 대기는 이어진다
func enter(at: Vector3) -> void:
	var kept := [hp, over, e_cooldown]
	reset()
	hp = minf(kept[0], max_hp())
	over = kept[1]
	e_cooldown = kept[2]
	position = at
	statuses.clear()


func setup(owner_game: Game) -> void:
	game = owner_game
	radius = Balance.LISHA_RADIUS
	_body = Node3D.new()
	add_child(_body)
	_body.add_child(paint(Shapes.capsule(radius, 1.6, Color(0.8, 0.1, 0.12), Vector3(0, 0.8, 0))))
	_body.add_child(Shapes.box(Vector3(0.18, 0.18, 0.45), Color(1.0, 0.9, 0.3), Vector3(0, 1.1, 0.5)))
	_block_arc = Shapes.sector(1.3, Balance.GUARD_ANGLE, Color(0.4, 0.85, 1.0, 0.6), 0.9)
	_block_arc.position.y = 0.6
	_body.add_child(_block_arc)
	_e_ring = Shapes.sector(Balance.E_RADIUS, 360.0, Color(1.0, 0.6, 0.9, 0.55), Balance.E_RADIUS - 0.15)
	add_child(_e_ring)
	reset()


func reset() -> void:
	position = Balance.LISHA_START
	state = State.FREE
	state_time = 0.0
	hp = max_hp()
	over = 0.0
	over_idle = 0.0
	dead = false
	invuln = 0.0
	facing = Vector3.FORWARD
	buffer = &""
	buffer_time = 0.0
	attack_step = 1
	combo_next = 1
	combo_time = 0.0
	hit_list.clear()
	guard_cooldown = 0.0
	taunt_cooldown = 0.0
	q_cooldown = 0.0
	e_cooldown = 0.0
	e_time = 0.0
	q_fail = 0.0
	_guard_spent = false
	dash.reset()
	hitstop = 0.0
	knock_time = 0.0
	tick_flash(10.0)
	_update_visual()


## 전투 전에 연습으로 쓴 기술은 전투에 영향을 주지 않는다
func ready_for_fight() -> void:
	guard_cooldown = 0.0
	taunt_cooldown = 0.0
	q_cooldown = 0.0
	e_cooldown = 0.0
	e_time = 0.0
	over = 0.0
	dash.cooldown = 0.0
	if state == State.E_WINDUP:
		_enter(State.FREE)


func is_blocking() -> bool:
	return state == State.GUARD_HOLD


func tick(delta: float) -> void:
	var input := game.input
	_read_input(input)
	tick_flash(delta)
	q_fail = maxf(q_fail - delta, 0.0)
	if dead or consume_hitstop(delta):
		_update_visual()
		return
	_tick_timers(delta)
	tick_knock(delta)
	_tick_state(delta, input)
	_try_buffer(delta)
	_try_held(input)
	if not state in LOCKED_STATES:
		_face_cursor()
	match state:
		State.ATTACK:
			_swing(delta)
		State.LEAP:
			_leap(delta)
		State.DASH:
			position = dash.advance(position, radius, game.enemies, delta)
	_move(delta)
	_tick_e(delta)
	_update_visual()


func _read_input(input: PlayerInput) -> void:
	if input.was_pressed(&"guard") or not input.is_held(&"guard"):
		_guard_spent = false
	for action in ACTIONS:
		if not input.was_pressed(action):
			continue
		if action == &"skill_q" and (state == State.THROW_WINDUP or (not game.shield.in_hand() and game.shield.age < Balance.LEAP_LOCK - Balance.EPS)):
			continue
		if action == &"skill_q" and game.shield.in_hand() and q_cooldown > Balance.EPS:
			q_fail = 0.3
			game.sfx.play("fail")
			continue
		buffer = action
		buffer_time = Balance.BUFFER
		break


func _tick_timers(delta: float) -> void:
	invuln = maxf(invuln - delta, 0.0)
	dash.tick(delta)
	guard_cooldown = maxf(guard_cooldown - delta, 0.0)
	taunt_cooldown = maxf(taunt_cooldown - delta, 0.0)
	q_cooldown = maxf(q_cooldown - delta, 0.0)
	if e_time <= 0.0:
		e_cooldown = maxf(e_cooldown - delta, 0.0)
	over_idle += delta
	if over_idle >= Balance.OVER_DECAY_DELAY and not state in [State.GUARD_WINDUP, State.GUARD_HOLD, State.E_WINDUP] and e_time <= 0.0:
		over = maxf(over - Balance.OVER_DECAY * delta, 0.0)
	if state != State.ATTACK and combo_time > 0.0:
		combo_time -= delta
		if combo_time <= Balance.EPS:
			combo_time = 0.0
			combo_next = 1


func _swing_pace() -> float:
	return _m("attack_speed", 1.0) if state == State.ATTACK else 1.0


func _enter(next: State) -> void:
	state = next
	state_time = 0.0


func _done(duration: float) -> bool:
	return state_time >= duration - Balance.EPS


func _tick_state(delta: float, input: PlayerInput) -> void:
	state_time += delta * _swing_pace()
	match state:
		State.ATTACK:
			_end_attack(input)
		State.GUARD_WINDUP:
			if _done(Balance.GUARD_WINDUP):
				_enter(State.GUARD_HOLD)
		State.GUARD_HOLD:
			if not input.is_held(&"guard") or _done(_m("guard_max", Balance.GUARD_MAX)):
				var broken := input.is_held(&"guard")
				_leave()
				if broken:
					guard_cooldown = Balance.GUARD_BREAK_COOLDOWN
				_enter(State.GUARD_RECOVER)
		State.GUARD_RECOVER:
			if _done(Balance.GUARD_RECOVERY):
				_enter(State.FREE)
		State.THROW_WINDUP:
			if _done(Balance.THROW_WINDUP):
				game.shield.throw_shield(facing)
				q_cooldown = _m("throw_cooldown", Balance.THROW_COOLDOWN)
				_enter(State.THROW_RECOVER)
		State.THROW_RECOVER:
			if _done(Balance.THROW_RECOVERY):
				_enter(State.FREE)
		State.LEAP_RECOVER:
			if _done(Balance.LEAP_RECOVERY):
				_enter(State.FREE)
		State.E_WINDUP:
			if _done(Balance.E_WINDUP):
				e_time = _m("e_duration", Balance.E_DURATION)
				_enter(State.FREE)
				game.event("e_start", {"pos": position})
		State.DASH:
			if _done(Balance.DASH_TIME + Balance.DASH_RECOVERY):
				_enter(State.FREE)
				game.event("dash_end", {"pos": position, "from": dash.origin})
		State.HURT:
			if _done(Balance.HURT_STAGGER):
				_enter(State.FREE)


## 공격이 끝나는 틱. 계속 누르고 있으면 넘친 시간을 다음 타로 넘겨 빈틈 없이 잇는다
func _end_attack(input: PlayerInput) -> void:
	var data: Dictionary = Balance.ATTACKS[attack_step - 1]
	var total: float = data["windup"] + data["active"] + data["recovery"]
	if not _done(total):
		return
	var carry := maxf(state_time - total, 0.0)
	combo_time = Balance.COMBO_WINDOW
	if input.is_held(&"attack") or buffer == &"attack":
		_start(&"attack")
		state_time = carry
	else:
		_enter(State.FREE)


## 지금 동작을 벗어날 때의 뒤처리
func _leave() -> void:
	if state == State.GUARD_WINDUP or state == State.GUARD_HOLD:
		guard_cooldown = _m("guard_cooldown", Balance.GUARD_COOLDOWN)
	elif state == State.ATTACK:
		combo_time = Balance.COMBO_WINDOW


func _can_start(action: StringName) -> bool:
	if dead or state in [State.LEAP, State.LEAP_RECOVER, State.E_WINDUP]:
		return false
	# 대쉬 중에는 E만
	if state == State.DASH and action != &"skill_e":
		return false
	# 피격 경직과 던지기 준비는 E와 대쉬만 끊는다
	if state in [State.HURT, State.THROW_WINDUP] and action != &"skill_e" and action != &"dash":
		return false
	var open := state == State.FREE or state == State.THROW_RECOVER
	match action:
		&"skill_e":
			return e_cooldown <= Balance.EPS and e_time <= 0.0
		&"dash":
			return dash.cooldown <= Balance.EPS
		&"skill_q":
			return not game.shield.in_hand() or q_cooldown <= Balance.EPS
		&"guard":
			if not game.shield.in_hand():
				return game.shield.can_recall()
			return guard_cooldown <= Balance.EPS and (open or state == State.ATTACK)
		&"attack":
			return open or (state == State.GUARD_RECOVER and not game.input.is_held(&"guard"))
	return false


func _try_buffer(delta: float) -> void:
	if buffer == &"":
		return
	if _can_start(buffer):
		_start(buffer)
		return
	buffer_time -= delta
	if buffer_time < -Balance.EPS:
		buffer = &""


## 좌·우클릭은 누르고 있으면 가능해지는 즉시 실행한다. 우클릭이 우선
func _try_held(input: PlayerInput) -> void:
	if input.is_held(&"guard") and (game.shield.in_hand() or not _guard_spent) and _can_start(&"guard"):
		_start(&"guard")
	elif input.is_held(&"attack") and state != State.ATTACK and _can_start(&"attack"):
		_start(&"attack")


func _start(action: StringName) -> void:
	if buffer == action:
		buffer = &""
	# 방패 불러들이기는 지금 동작을 끊지 않는 명령이다
	if action == &"guard" and not game.shield.in_hand():
		game.shield.recall()
		return
	_leave()
	match action:
		&"attack":
			_face_cursor()
			attack_step = combo_next
			hit_list.clear()
			_enter(State.ATTACK)
		&"guard":
			_enter(State.GUARD_WINDUP)
			if taunt_cooldown <= Balance.EPS:
				taunt_cooldown = Balance.TAUNT_COOLDOWN
				game.taunt(_m("taunt_radius", Balance.TAUNT_RADIUS), Balance.TAUNT_TIME)
		&"skill_q":
			if game.shield.in_hand():
				_face_cursor()
				_guard_spent = game.input.is_held(&"guard")
				_enter(State.THROW_WINDUP)
			else:
				_start_leap()
		&"dash":
			_face_cursor()
			var dir := game.input.move_dir()
			dash.start(position, facing if dir == Vector3.ZERO else dir, game.mods)
			knock_time = 0.0
			_enter(State.DASH)
			game.event("dash_start", {"pos": position, "dir": dash.velocity.normalized()})
		&"skill_e":
			_gain_over(Balance.E_OVER_GAIN)
			game.stats["e_used"] += 1
			_enter(State.E_WINDUP)


func _start_leap() -> void:
	var shield := game.shield
	shield.anchored = true
	leap_target = Shapes.clamp_room(Vector3(shield.position.x, 0, shield.position.z), radius)
	facing = Shapes.flat_dir(position, leap_target, facing)
	hit_list.clear()
	knock_time = 0.0
	_enter(State.LEAP)


func _face_cursor() -> void:
	if Shapes.flat_distance(position, game.input.cursor) > Balance.AIM_DEADZONE:
		facing = Shapes.flat_dir(position, game.input.cursor, facing)


func _gain_over(amount: float) -> void:
	over = minf(over + amount, _m("max_over", Balance.OVER_MAX))
	over_idle = 0.0


## 공격의 판정 구간: 전진하며 부채꼴 안의 적을 한 번씩 때린다
func _swing(delta: float) -> void:
	var data: Dictionary = Balance.ATTACKS[attack_step - 1]
	var active: float = data["active"]
	var since: float = state_time - data["windup"]
	if since < -Balance.EPS:
		return
	var previous := since - delta * _swing_pace()
	var reach := _m("attack_range", data["range"])
	var angle := _m("attack_angle", data["angle"])
	# 판정 구간이 끝난 뒤
	if previous >= active - Balance.EPS:
		return
	var gained := clampf(since / active, 0.0, 1.0) - clampf(previous / active, 0.0, 1.0)
	position = Shapes.clamp_room(position + facing * (_m("attack_step", data["step"]) * gained), radius)
	if previous < -Balance.EPS:
		combo_next = attack_step % Balance.ATTACKS.size() + 1
		game.feedback.slash(position, facing, attack_step, reach, angle)
		game.event("swing", {"pos": position, "dir": facing, "step": attack_step})
	for enemy: Enemy in game.enemies.duplicate():
		if hit_list.has(enemy) or not enemy.targetable:
			continue
		var distance := Shapes.flat_distance(position, enemy.position)
		if distance > reach + enemy.radius:
			continue
		var to := Shapes.flat_dir(position, enemy.position, facing)
		if distance > enemy.radius + radius and facing.angle_to(to) > deg_to_rad(angle * 0.5):
			continue
		hit_list.append(enemy)
		game.combat.apply(enemy, data["damage"], data["kind"], position, self, ["attack", "step%d" % attack_step])


## 방패 돌진: 지나는 적을 치고, 도착하거나 포드에 막히면 방패를 잡는다
func _leap(delta: float) -> void:
	var step := minf(Balance.LEAP_SPEED * delta, Shapes.flat_distance(position, leap_target))
	var dir := Shapes.flat_dir(position, leap_target, facing)
	var blocker: Enemy = null
	for enemy: Enemy in game.enemies:
		if not enemy.solid():
			continue
		var limit := enemy.radius + radius
		var closest := Geometry3D.get_closest_point_to_segment(enemy.position, position, position + dir * step)
		if Shapes.flat_distance(closest, enemy.position) < minf(limit, Shapes.flat_distance(position, enemy.position)) - 0.01:
			var to := Vector3(enemy.position.x - position.x, 0, enemy.position.z - position.z)
			var along := to.dot(dir)
			var side := to.length_squared() - along * along
			step = minf(step, maxf(along - sqrt(maxf(limit * limit - side, 0.0)), 0.0))
			blocker = enemy
	var from := position
	# 기둥과 허공은 뛰어넘는다
	position = Arena.clamp_air(position + dir * step, radius, true)
	var width := _m("leap_width", Balance.LEAP_WIDTH)
	for enemy: Enemy in game.enemies.duplicate():
		if hit_list.has(enemy) or not enemy.targetable:
			continue
		var closest := Geometry3D.get_closest_point_to_segment(enemy.position, from, position)
		if enemy == blocker or Shapes.flat_distance(closest, enemy.position) <= width + enemy.radius:
			hit_list.append(enemy)
			game.combat.apply(enemy, Balance.LEAP_DAMAGE, "heavy", from, self, ["q", "leap"])
	if blocker != null or Shapes.flat_distance(position, leap_target) <= Balance.EPS:
		game.shield.catch_shield()
		position = Shapes.clamp_room(position, radius)
		_enter(State.LEAP_RECOVER)
		game.event("leap_end", {"pos": position, "dir": facing})


func _move(delta: float) -> void:
	var speed := 0.0
	match state:
		State.FREE:
			speed = _m("move_speed", Balance.MOVE_SPEED)
			# 싸움이 끝나면 보상과 문까지 빨리 걷는다
			if game.host is RunDirector and game.phase == Game.Phase.READY:
				speed *= RunRules.STROLL
		State.ATTACK, State.THROW_WINDUP, State.THROW_RECOVER:
			speed = _m("move_speed", Balance.ATTACK_MOVE_SPEED)
		State.GUARD_WINDUP, State.GUARD_HOLD, State.GUARD_RECOVER:
			speed = _m("guard_move_speed", Balance.BLOCK_MOVE_SPEED)
	if speed > 0.0:
		if not statuses.is_empty():
			speed *= Status.factor(self, "speed")
		position = Shapes.clamp_room(position + game.input.move_dir() * speed * delta, radius)
	_separate()


## 돌진·대쉬 중이 아니면 적과 겹치지 않는다(포드는 언제나)
func _separate() -> void:
	var passing := state == State.LEAP or dash.invuln > Balance.EPS
	for enemy: Enemy in game.enemies:
		if not enemy.targetable or (passing and not enemy.solid()):
			continue
		var limit := enemy.radius + radius
		if Shapes.flat_distance(position, enemy.position) < limit:
			var away := Shapes.flat_dir(enemy.position, position, -facing)
			position = Shapes.clamp_room(Vector3(enemy.position.x, 0, enemy.position.z) + away * limit, radius)


func _tick_e(delta: float) -> void:
	if e_time <= 0.0:
		return
	e_time -= delta
	if e_time > Balance.EPS:
		return
	e_time = 0.0
	e_cooldown = _m("e_cooldown", Balance.E_COOLDOWN)
	var reach := _m("e_radius", Balance.E_RADIUS)
	var damage := minf(Balance.E_BASE_DAMAGE + over * Balance.E_OVER_SCALE, Balance.E_MAX_DAMAGE)
	over = 0.0
	game.sfx.play("shock")
	game.feedback.shake(Balance.FEEDBACK["shock"]["shake"], Balance.FEEDBACK["shock"]["shake_time"])
	game.feedback.shockwave(position, reach)
	hitstop = Balance.FEEDBACK["shock"]["hitstop"]
	for enemy: Enemy in game.enemies.duplicate():
		if Shapes.flat_distance(position, enemy.position) <= reach + enemy.radius:
			if game.combat.apply(enemy, damage, "shock", position, self, ["e"]) == "hit" and enemy.tags.has("machine"):
				enemy.stun = Balance.E_STUN
	game.event("e_end", {"pos": position, "radius": reach})


## 상태 이상과 바닥 장판: 경직과 무적이 없다
func _drain(hit: Combat.Hit) -> Dictionary:
	if hit.tags.has("zone") and dash.invuln > Balance.EPS:
		return {"result": "ignored", "dealt": 0.0}
	var before := hp
	hp = maxf(hp - hit.amount, 1.0 if e_time > 0.0 else 0.0)
	_check_death()
	return {"result": "hit", "dealt": maxf(before - hp, 0.0) if not dead else before}


## 떨어졌다가 안전한 자리로 돌아온다
func land(at: Vector3) -> void:
	_leave()
	_enter(State.FREE)
	position = at
	knock_time = 0.0
	invuln = maxf(invuln, 1.0)


func _check_death() -> void:
	if hp > 0.0:
		return
	var back := game.host.try_revive() if game.host != null else 0.0
	if back > 0.0:
		hp = minf(back, max_hp())
		invuln = 2.0
	else:
		dead = true


func receive(hit: Combat.Hit) -> Dictionary:
	if hit.tags.has("status") and not dead:
		return _drain(hit)
	if dash.invuln > Balance.EPS and not dead:
		game.event("evade", {"attacker": hit.attacker, "pos": position})
	if dead or invuln > Balance.EPS or dash.invuln > Balance.EPS or state == State.E_WINDUP or state == State.LEAP:
		return {"result": "ignored", "dealt": 0.0}
	if is_blocking() and not hit.tags.has("unblockable"):
		var to := Shapes.flat_dir(position, hit.source, facing)
		if facing.angle_to(to) <= deg_to_rad(_m("guard_angle", Balance.GUARD_ANGLE) * 0.5) + Balance.EPS:
			_gain_over(hit.amount * _m("guard_convert", Balance.GUARD_CONVERT))
			return {"result": "blocked", "dealt": 0.0}
	var dodge := _m("dodge", 0.0)
	if dodge > 0.0 and game.mods.rng.randf() < dodge:
		game.event("dodge", {"attacker": hit.attacker, "pos": position})
		return {"result": "dodged", "dealt": 0.0}
	if game.is_watched():
		var ctx := {"hit": hit, "attacker": hit.attacker, "pos": position, "cancel": false}
		game.event("before_hurt", ctx)
		if ctx["cancel"]:
			invuln = Balance.HURT_INVULN
			return {"result": "dodged", "dealt": 0.0}
	var absorbed := minf(over, hit.amount)
	over -= absorbed
	var before := hp
	hp = maxf(hp - (hit.amount - absorbed), 1.0 if e_time > 0.0 else 0.0)
	var dealt := absorbed + before - hp
	invuln = _m("hurt_invuln", Balance.HURT_INVULN)
	_leave()
	_enter(State.HURT)
	_check_death()
	return {"result": "hit", "dealt": dealt}


func _update_visual() -> void:
	_body.rotation.y = Shapes.yaw(facing)
	_body.visible = invuln <= 0.0 or flash > 0.0 or int(invuln / Balance.BLINK) % 2 == 0
	_block_arc.visible = is_blocking()
	_e_ring.visible = e_time > 0.0 or state == State.E_WINDUP
	if _e_ring.visible:
		var size := _m("e_radius", Balance.E_RADIUS) / Balance.E_RADIUS
		_e_ring.scale = Vector3(size, 1, size)
