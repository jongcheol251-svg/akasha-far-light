extends RefCounted
## 사람을 흉내 낸 자동 플레이. 위협을 놓치기도 하고, 본 뒤 반응 시간이 지나야 움직인다.
## 재미 데이터의 기준이므로 이 파일의 수치를 바꾸면 기준 데이터도 다시 구해야 한다.

## react: 평균 반응(초), notice: 위협을 알아챌 확률, aim: 조준 오차(m), think: 다시 판단하는 간격(초),
## skill: 기술을 쓸 만할 때 실제로 쓸 확률(판단마다)
const PROFILES := {
	"beginner": {"react": 0.55, "notice": 0.30, "aim": 1.2, "think": 0.45, "skill": 0.08},
	"novice": {"react": 0.42, "notice": 0.50, "aim": 0.9, "think": 0.35, "skill": 0.15},
	"normal": {"react": 0.30, "notice": 0.75, "aim": 0.5, "think": 0.22, "skill": 0.35},
	"expert": {"react": 0.20, "notice": 0.93, "aim": 0.2, "think": 0.12, "skill": 0.70},
}

var game: Game
var profile: Dictionary
var rng := RandomNumberGenerator.new()
var clock: float = 0.0
## 위협 id → 반응할 시각(INF면 놓침)
var seen: Dictionary = {}
var next_think: float = 0.0
var move_dir: Vector3 = Vector3.ZERO
var aim_error: Vector3 = Vector3.ZERO
var guard_until: float = 0.0
var guard_at: Vector3 = Vector3.ZERO
var flee_until: float = 0.0
var actions: Dictionary = {}


func _init(owner_game: Game, profile_name: String, seed_value: int) -> void:
	game = owner_game
	profile = PROFILES[profile_name]
	rng.seed = seed_value * 7919 + 17


func _hold(action: StringName, on: bool) -> void:
	var input := game.input
	if on and not input.held.has(action):
		input.held[action] = true
		input.pressed[action] = true
		actions[action] = actions.get(action, 0) + 1
	elif not on:
		input.held.erase(action)


func _tap(action: StringName) -> void:
	game.input.pressed[action] = true
	actions[action] = actions.get(action, 0) + 1


func _move(dir: Vector3) -> void:
	_hold(&"move_right", dir.x > 0.38)
	_hold(&"move_left", dir.x < -0.38)
	_hold(&"move_down", dir.z > 0.38)
	_hold(&"move_up", dir.z < -0.38)


## 처음 본 위협이면 알아챌지와 반응 시각을 정한다. 반응할 때가 되었으면 true
func _ready_for(id: String) -> bool:
	if not seen.has(id):
		var delay := maxf(rng.randfn(profile["react"], profile["react"] * 0.25), 0.1)
		seen[id] = clock + delay if rng.randf() < profile["notice"] else INF
	return clock >= seen[id]


func _away_from(point: Vector3) -> Vector3:
	var p := game.lisha.position
	var away := Shapes.flat_dir(point, p, Vector3.RIGHT)
	if absf(p.x + away.x * 3.0) > Balance.ROOM_HALF.x - 0.5 or absf(p.z + away.z * 3.0) > Balance.ROOM_HALF.y - 0.5:
		away = Shapes.flat_dir(p, Vector3.ZERO, Vector3.RIGHT)
	return away


func tick(delta: float) -> void:
	clock += delta
	var lisha := game.lisha
	var p := lisha.position
	if _avoid_unblockable(p):
		return
	_watch_attacks(p)
	if clock < guard_until and _guards_now():
		game.input.cursor_override = guard_at
		_hold(&"attack", false)
		_move(Vector3.ZERO)
		_hold(&"guard", true)
		return
	_hold(&"guard", false)
	if clock >= next_think:
		next_think = clock + profile["think"] * rng.randf_range(0.7, 1.3)
		_think(p)


## 고리와 낙하: 대쉬하거나 걸어 나간다. 이번 틱의 행동을 정했으면 true
func _avoid_unblockable(p: Vector3) -> bool:
	var dash_ready: bool = game.lisha.dash.cooldown <= 0.0
	for ring: ShockRing in game.rings:
		if ring.passed:
			continue
		var gap := Shapes.flat_distance(ring.position, p) - game.lisha.radius - ring.reach
		# 고리는 멀리서부터 보이므로 닿을 때를 맞춰 누른다. 반응이 느릴수록 시점이 어긋난다
		var id := "ring%d" % ring.get_instance_id()
		if not seen.has(id):
			var slip := rng.randfn(0.0, profile["react"] * 0.35)
			seen[id] = 0.12 + slip if rng.randf() < profile["notice"] else -INF
		if gap >= -0.2 and gap / Balance.POD["ring_speed"] <= seen[id] and dash_ready:
			seen[id] = -INF
			_hold(&"guard", false)
			_tap(&"dash")
			return true
	for enemy: Enemy in game.enemies:
		if enemy is Pod and (enemy as Pod).falling() and Shapes.flat_distance(enemy.position, p) < Balance.POD["blast"] + 0.6:
			if _ready_for("fall%d" % enemy.get_instance_id()):
				_hold(&"guard", false)
				_hold(&"attack", false)
				_move(_away_from(enemy.position))
				if Balance.POD["windup"] - enemy.attack_time < 0.3 and dash_ready:
					_tap(&"dash")
				return true
	return false


## 근접과 투사체: 막거나 대쉬한다
func _watch_attacks(p: Vector3) -> void:
	var lisha := game.lisha
	for enemy: Enemy in game.enemies:
		var id := "melee%d" % enemy.get_instance_id()
		if not enemy is Robot:
			continue
		if enemy.attack != Enemy.Attack.WINDUP:
			seen.erase(id)
		elif Shapes.flat_distance(enemy.position, p) < Balance.ROBOT["range"] + 0.8 and _ready_for(id):
			_respond(enemy.position, Balance.ROBOT["windup"] - enemy.attack_time + 0.12)
			seen[id] = INF
	for shot: Projectile in game.projectiles:
		var gap := Shapes.flat_distance(shot.position, p)
		if gap < 5.0 and shot.direction.dot(p - shot.position) > 0.0 and _ready_for("shot%d" % shot.get_instance_id()):
			_respond(shot.position, gap / Balance.DRONE["shot_speed"] + 0.08)
			seen["shot%d" % shot.get_instance_id()] = INF
	if lisha.dead:
		seen.clear()


## 막기를 미루는 자동 플레이(run_bot.gd)용
func _guards_now() -> bool:
	return true


func _respond(from: Vector3, time: float) -> void:
	var lisha := game.lisha
	if not game.shield.in_hand() or lisha.guard_cooldown <= 0.0:
		guard_at = from
		guard_until = maxf(guard_until, clock + time)
	elif lisha.dash.cooldown <= 0.0:
		_move(_away_from(from).rotated(Vector3.UP, PI * 0.35))
		_tap(&"dash")


func _think(p: Vector3) -> void:
	var lisha := game.lisha
	var target: Enemy = null
	var close := 0
	for enemy: Enemy in game.enemies:
		if not enemy.targetable:
			continue
		var distance := Shapes.flat_distance(enemy.position, p)
		if distance < Balance.E_RADIUS - 0.5:
			close += 1
		if target == null or distance < Shapes.flat_distance(target.position, p):
			target = enemy
	if target == null:
		_hold(&"attack", false)
		_move(Vector3.ZERO)
		return
	var distance := Shapes.flat_distance(target.position, p)
	aim_error = Vector3(rng.randfn(0.0, profile["aim"]), 0, rng.randfn(0.0, profile["aim"]))
	game.input.cursor_override = target.position + aim_error
	var use: bool = rng.randf() < profile["skill"]
	if use and lisha.e_cooldown <= 0.0 and lisha.e_time <= 0.0 and (close >= 3 or (lisha.hp < 45.0 and close > 0)):
		_tap(&"skill_e")
		return
	if use and game.shield.in_hand() and lisha.q_cooldown <= 0.0 and distance > 2.5 and distance < 8.5:
		_tap(&"skill_q")
	elif use and game.shield.state == Shield.State.HOVER and Shapes.flat_distance(game.shield.position, target.position) < 3.0:
		_tap(&"skill_q")
	_move(Shapes.flat_dir(p, target.position, Vector3.ZERO) if distance > target.radius + 1.8 else Vector3.ZERO)
	_hold(&"attack", distance < target.radius + 3.0)
