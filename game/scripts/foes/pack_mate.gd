class_name PackMate
extends Boss
## 용병 두 사람. 함께 있는 동안 둘이 짜고 하는 공격(duet.gd)을 섞어 쓴다.
## 단계가 바뀌면 support 중 하나가 열리고, 짝이 쓰러지면 성나서 빨라지고 alone의 공격이 열린다

const RAGE_PACE := 1.12
const RUN := 19.0
## 중간 보스일 때, 협공이 나오기 전에는 체력이 이 비율 아래로 줄지 않는다
const LEAST := 0.25
## 방패로 막아 주는 각도의 반, 새어 드는 피해, 방패가 도는 빠르기(초당 도)
const SHIELD_HALF := 62.0
const SHIELD_LEAK := 0.1
const SHIELD_TURN := 32.0
const SHIELD_GAP := 1.7

var support: int = -1
var raging: bool = false
## 협공 중에 달려갈 자리
var post: Vector3 = Vector3.INF
var post_left: float = 0.0
## 짝의 앞을 막고 선 시간과 방향
var shield_left: float = 0.0
var shield_dir: Vector3 = Vector3.BACK
var duet: Duet = null
var _paired: bool = false
var _shell: Node3D


func build() -> void:
	super.build()
	# 중간 보스로 나오면 보스의 음악과 쓰러지는 장면을 쓰지 않는다
	is_boss = not data.get("mid_boss", false)
	if data.get("lead", false):
		duet = Duet.new()
		duet.lead = self


func _shift(spec: Dictionary) -> void:
	super._shift(spec)
	if data.has("support") and support < 0:
		var choices: Array = data["support"]
		support = choices[game.fight_rng.randi_range(0, choices.size() - 1)]
		attacks[support].enabled = true


## 함께 싸우는 짝. 쓰러졌으면 null
func partner() -> PackMate:
	for enemy in game.enemies:
		if enemy.kind == data["mate"] and not enemy.dead and enemy is PackMate:
			return enemy as PackMate
	return null


## 이름표(id)로 공격을 찾는다
func skill(id: String) -> FoeAttack:
	for item in attacks:
		if item.spec.get("id", "") == id:
			return item
	return null


## 협공을 시작할 수 있게 비어 있는가
func idle() -> bool:
	return not dead and attack == Attack.NONE and stun <= 0.0 and stagger <= 0.0 and shifting <= 0.0 and post_left <= 0.0 and shield_left <= 0.0


## 그 자리로 달려가 time 동안 기다린다
func go(at: Vector3, time: float) -> void:
	post = Shapes.clamp_room(Vector3(at.x, 0, at.z), radius)
	post_left = time


func guard_mate(time: float) -> void:
	shield_left = time
	shield_dir = Shapes.flat_dir(partner().position, game.hero.position, Vector3.BACK)


func tick(delta: float) -> void:
	super.tick(delta)
	if stun > 0.0 or dead:
		post_left = 0.0
		shield_left = 0.0
	if _shell != null:
		_shell.visible = shield_left > 0.0 and not dead


func behave(delta: float) -> void:
	if not raging and attack == Attack.NONE and shifting <= 0.0 and _bereft():
		_rage()
	if duet != null and partner() != null:
		duet.tick(delta)
	elif duet == null and partner() != null and partner().duet != null and partner().duet.waiting():
		cooldown = maxf(cooldown, 0.15)
	if post_left > 0.0:
		post_left -= delta
		var to := Shapes.flat_dir(position, post, attack_dir)
		var far := Shapes.flat_distance(position, post)
		if far > 0.1:
			position = game.terrain.keep(position, Shapes.clamp_room(position + to * minf(RUN * delta, far), radius))
			body.rotation.y = Shapes.yaw(to)
		else:
			body.rotation.y = Shapes.yaw(Shapes.flat_dir(position, game.hero.position, attack_dir))
		if attack == Attack.NONE:
			return
	if shield_left > 0.0:
		_hold_shield(delta)
		return
	super.behave(delta)


func _hold_shield(delta: float) -> void:
	shield_left -= delta
	var mate := partner()
	if mate == null:
		shield_left = 0.0
		return
	var most := deg_to_rad(SHIELD_TURN) * delta
	var want := Shapes.flat_dir(mate.position, game.hero.position, shield_dir)
	shield_dir = shield_dir.rotated(Vector3.UP, clampf(shield_dir.signed_angle_to(want, Vector3.UP), -most, most))
	var at := Shapes.clamp_room(mate.position + shield_dir * SHIELD_GAP, radius)
	position = game.terrain.keep(position, Shapes.clamp_room(position.move_toward(at, RUN * delta), radius))
	body.rotation.y = Shapes.yaw(shield_dir)
	if _shell == null and Look.can_draw():
		_shell = Node3D.new()
		add_child(_shell)
		var floor_mark := Shapes.sector(2.6, SHIELD_HALF * 2.0, Color(1.0, 0.8, 0.35, 0.5), 2.3)
		floor_mark.position.y = 0.06
		_shell.add_child(floor_mark)
		for i in 9:
			var turn := deg_to_rad(lerpf(-SHIELD_HALF, SHIELD_HALF, i / 8.0))
			var plate := Shapes.box(Vector3(0.62, 1.7, 0.08), Color(1.0, 0.78, 0.35, 0.5), Vector3(sin(turn) * 1.5, 0.95, cos(turn) * 1.5))
			plate.rotation.y = turn
			plate.material_override = Shapes.material(Color(1.0, 0.78, 0.35, 0.42), true)
			_shell.add_child(plate)
	if _shell != null:
		_shell.rotation.y = Shapes.yaw(shield_dir)


## 방패를 든 쪽과 그 뒤의 짝은 앞에서 오는 공격에 거의 다치지 않는다
func receive(hit: Combat.Hit) -> void:
	var holder: PackMate = self if shield_left > 0.0 else partner()
	if holder != null and holder.shield_left > 0.0 and not hit.tags.has("effect") and hit.kind != "shock":
		if holder.shield_dir.angle_to(Shapes.flat_dir(position, hit.source, holder.shield_dir)) <= deg_to_rad(SHIELD_HALF):
			hit.amount *= SHIELD_LEAK
			game.feedback.spark(holder.position + holder.shield_dir * 1.5 + Vector3(0, 1, 0), Color(1.0, 0.85, 0.5))
			game.sfx.play("block")
	# 협공을 한 번도 못 보여 주고 쓰러지지 않는다
	if not is_boss and partner() != null and _shown() == 0:
		hit.amount = minf(hit.amount, maxf(hp - max_hp * LEAST, 0.0))
	super.receive(hit)


func _shown() -> int:
	var plan := duet if duet != null else partner().duet
	return plan.shown.size() if plan != null else 1


## 함께 들어온 짝이 쓰러졌는가
func _bereft() -> bool:
	var mate := game.enemies.filter(func(e: Enemy) -> bool: return e.kind == data["mate"])
	if not mate.is_empty():
		_paired = true
	return _paired and mate.all(func(e: Enemy) -> bool: return e.dead)


func _rage() -> void:
	raging = true
	pace *= RAGE_PACE
	for i: int in data.get("alone", []):
		attacks[i].enabled = true
	shifting = SHIFT_TIME
	targetable = false
	post_left = 0.0
	shield_left = 0.0
	excite(1.0e6)
	hype = 0.0
	_spur.visible = true
	game.feedback.plainly(game.feedback.shockwave.bind(position, 4.0))
	game.sfx.play("shock")
	game.event_world("boss_phase", {"target": self, "phase": next_phase, "bar": bar, "pos": position})
