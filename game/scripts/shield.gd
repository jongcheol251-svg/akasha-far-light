class_name Shield
extends Node3D

enum State { HAND, OUT, HOVER, RETURN, RECALL }

var game: Game
var state: State = State.HAND
var hitstop: float = 0.0
var direction: Vector3 = Vector3.FORWARD
var travelled: float = 0.0
var hover_time: float = 0.0
var age: float = 0.0
var hit_list: Array = []
## 리샤가 돌진해 오는 동안 제자리에 멈춘다
var anchored: bool = false
var _disc: MeshInstance3D
var _marker: MeshInstance3D


func setup(owner_game: Game) -> void:
	game = owner_game
	_disc = Shapes.rainbow_disc(Balance.SHIELD_RADIUS)
	add_child(_disc)
	# 머무는 동안 바닥 표시
	_marker = Shapes.sector(1.0, 360.0, Color(0.9, 0.5, 1.0, 0.8), 0.75)
	add_child(_marker)
	reset()


func reset() -> void:
	state = State.HAND
	hitstop = 0.0
	age = 0.0
	hit_list.clear()
	anchored = false
	_marker.visible = false
	_follow_hand()


func in_hand() -> bool:
	return state == State.HAND


func state_name() -> String:
	match state:
		State.HAND:
			return "들고 있음"
		State.OUT:
			return "날아가는 중"
		State.HOVER:
			return "공중에 머무는 중"
	return "돌아오는 중"


func throw_shield(dir: Vector3) -> void:
	state = State.OUT
	direction = dir
	position = Vector3(game.lisha.position.x, 0.8, game.lisha.position.z)
	_disc.position = Vector3.ZERO
	_disc.scale = Vector3.ONE
	travelled = 0.0
	age = 0.0
	hit_list.clear()
	game.sfx.play("throw")
	game.event("throw", {"pos": position, "dir": dir})


func can_recall() -> bool:
	return state in [State.OUT, State.HOVER, State.RETURN] and not anchored


func recall() -> void:
	if can_recall():
		state = State.RECALL
		hit_list.clear()


func catch_shield() -> void:
	reset()
	game.sfx.play("catch")
	game.event("catch", {"pos": game.lisha.position})


func _follow_hand() -> void:
	var lisha := game.lisha
	var side := lisha.facing.rotated(Vector3.UP, -PI * 0.5)
	var offset := lisha.facing * 0.65 if lisha.is_blocking() else side * 0.6
	position = lisha.position + offset + Vector3(0, 0.9, 0)
	_disc.scale = Vector3.ONE * 0.65


func tick(delta: float) -> void:
	if state == State.HAND:
		_follow_hand()
		return
	_disc.rotate_y(delta * 18.0)
	_marker.visible = state == State.HOVER
	_marker.position.y = 0.04 - position.y
	if anchored:
		return
	if hitstop > Balance.EPS:
		hitstop -= delta
		return
	age += delta
	if age >= game.mods.stat("shield_timeout", Balance.SHIELD_TIMEOUT) - Balance.EPS:
		catch_shield()
		return
	var from := position
	match state:
		State.OUT:
			var reach := game.mods.stat("throw_range", Balance.SHIELD_RANGE)
			var step := minf(game.mods.stat("throw_speed", Balance.SHIELD_OUT_SPEED) * delta, reach - travelled)
			var next := Arena.clamp_air(position + direction * step, Balance.SHIELD_RADIUS)
			var moved := Shapes.flat_distance(position, next)
			travelled += moved
			position = next
			_damage(from, Balance.SHIELD_OUT_DAMAGE, "throw")
			if travelled >= reach - Balance.EPS or moved < step - Balance.EPS:
				state = State.HOVER
				hover_time = 0.0
		State.HOVER:
			hover_time += delta
			if hover_time >= game.mods.stat("hover_time", Balance.SHIELD_HOVER) - Balance.EPS:
				state = State.RETURN
				hit_list.clear()
		State.RETURN, State.RECALL:
			var recalling := state == State.RECALL
			var speed := Balance.SHIELD_RECALL_SPEED if recalling else Balance.SHIELD_RETURN_SPEED
			var goal := Vector3(game.lisha.position.x, position.y, game.lisha.position.z)
			position = position.move_toward(goal, speed * delta)
			_damage(from, Balance.SHIELD_RECALL_DAMAGE if recalling else Balance.SHIELD_RETURN_DAMAGE, "recall" if recalling else "return")
			if Shapes.flat_distance(position, goal) <= Balance.SHIELD_CATCH:
				catch_shield()


## 이번 틱에 지나간 선분에 닿은 적을 한 번씩 맞힌다
func _damage(from: Vector3, amount: float, way: String) -> void:
	var size := game.mods.stat("shield_radius", Balance.SHIELD_RADIUS)
	for enemy: Enemy in game.enemies.duplicate():
		if hit_list.has(enemy) or not enemy.targetable:
			continue
		var point := Vector3(enemy.position.x, position.y, enemy.position.z)
		var closest := Geometry3D.get_closest_point_to_segment(point, from, position)
		if Shapes.flat_distance(closest, point) <= size + enemy.radius:
			hit_list.append(enemy)
			game.combat.apply(enemy, amount, "heavy", closest, self, ["q", way])
