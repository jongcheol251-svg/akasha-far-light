extends RefCounted
## 함께하는 탐사(net/shared_run.gd)의 자동 플레이. 사람처럼 입력과 선택만 내놓는다: 싸움은 run_bot/hero_bot, 그 밖에는 걸어가서 F를 누른다

const BOT := preload("res://tests/run_bot.gd")
const HERO_BOT := preload("res://tests/hero_bot.gd")

var shared: SharedRun
var index: int
var brain: Object
## 이 사람의 손. 자리의 입력은 묶음에서 풀린 것이라 따로 쥔다
var hand := PlayerInput.new()
## 고른 것을 알리는 곳(값: 일과 값들)
var send: Callable
var used: Dictionary = {}
var room: int = -1
var goal: Prop = null
var wait: int = 0
var answered: int = 0
var idle: int = 0
## 고르고 걷기까지 뜸 들이는 틱
var pause: int = 8


func _init(owner: SharedRun, who: int, profile: String, seed_value: int, sender: Callable) -> void:
	shared = owner
	index = who
	send = sender
	var seat := shared.seat_at(who)
	brain = (BOT if seat.hero.id == "lisha" else HERO_BOT).new(shared.game, profile, seed_value + who * 1000)
	brain.run = shared.run


## 자리의 입력을 채워 이번 틱의 입력으로 돌려준다
func tick() -> PackedByteArray:
	var game := shared.game
	var who := shared.seat_at(index)
	if who == null or who.away:
		return PlayerInput.new().pack()
	game.take(who)
	var real := who.input
	who.input = hand
	hand.stick = Vector2.ZERO
	var input := hand
	var asked: Dictionary = shared.asks.get(index, {})
	if shared.held() or not asked.is_empty() or shared.waiting.has(index):
		input.release_all()
		_choose(asked)
	elif game.phase == Game.Phase.FIGHT:
		goal = null
		brain.tick(SharedRun.DELTA)
	else:
		_walk(who)
	if input.cursor_override != null:
		input.cursor = input.cursor_override
	var out := input.pack()
	input.end_tick()
	who.input = real
	game.take(game.me)
	return out


func _choose(asked: Dictionary) -> void:
	if asked.is_empty() or answered == asked["id"]:
		return
	wait += 1
	if wait < pause:
		return
	wait = 0
	answered = asked["id"]
	var request: Dictionary = (asked["request"] as Dictionary).duplicate()
	var id: int = asked["id"]
	request["on_pick"] = func(i: int) -> void: send.call(["answer", id, "pick", i])
	request["on_cancel"] = func() -> void: send.call(["answer", id, "cancel", 0])
	brain.answer(request)


func _walk(who: Seat) -> void:
	var game := shared.game
	var input := game.input
	input.held.clear()
	input.pressed.clear()
	if shared.votes.has(index):
		return
	if room != shared.run.state.visited or not is_instance_valid(goal) or not goal in game.props or not goal.enabled or goal.done_by.has(index):
		if room != shared.run.state.visited:
			used.clear()
		room = shared.run.state.visited
		goal = _pick(who)
		idle = 0
	if goal == null:
		return
	idle += 1
	if Shapes.flat_distance(goal.position, who.hero.position) < goal.reach * 0.8 or game.focus_prop == goal:
		if game.focus_prop == goal and idle % 6 == 0:
			input.pressed[&"interact"] = true
			if goal.data.get("role", "") != "door":
				used[goal.get_instance_id()] = true
				goal = null
		elif game.focus_prop != goal:
			_step(who, goal.position)
		return
	_step(who, goal.position)


func _step(who: Seat, to: Vector3) -> void:
	var dir := Shapes.flat_dir(who.hero.position, to, Vector3.ZERO)
	if Arena.floor != null:
		dir = Shapes.flat_dir(who.hero.position, Arena.floor.route(who.hero.position, to, who.hero.radius)["goal"], dir)
	# 걸린 것 같으면 잠깐 옆으로 돈다
	if idle % 240 > 200:
		dir = dir.rotated(Vector3.UP, 1.3)
	for item: Array in [[&"move_right", dir.x > 0.38], [&"move_left", dir.x < -0.38], [&"move_down", dir.z > 0.38], [&"move_up", dir.z < -0.38]]:
		if item[1]:
			shared.game.input.held[item[0]] = true


func _pick(who: Seat) -> Prop:
	var doors: Array[Prop] = []
	for prop: Prop in shared.game.props:
		if not prop.enabled or prop.done_by.has(index):
			continue
		var role: String = prop.data.get("role", "")
		if role == "door":
			doors.append(prop)
		elif role in ["chest", "trial"] and (shared.busy() or not shared.run.owing().is_empty()):
			continue
		elif role in ["link", "sealed", "keepsakes", "purge"] or (index > 0 and role in ["chest", "trial"]):
			continue
		elif not used.has(prop.get_instance_id()):
			if brain._wants(role):
				return prop
			used[prop.get_instance_id()] = true
	if doors.is_empty() or shared.busy():
		return null
	# 먼저 고른 사람이 있으면 대개 따라간다
	if not shared.votes.is_empty() and brain.rng.randf() < 0.8:
		return shared.votes.values()[0]
	var best := doors[0]
	var top := -INF
	for door in doors:
		var score: float = brain._door_score(door.data["room"]) + brain._ahead(door.data["room"]) + brain.rng.randfn(0.0, 1.0)
		if score > top:
			top = score
			best = door
	return best
