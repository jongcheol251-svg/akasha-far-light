class_name Foresight
extends RefCounted
## 손님의 조작을 먼저 보여 주기. 손님의 입력은 방장에게 갔다가 묶음이 되어 돌아와야 계산에 들어가므로, 그동안 내 모험가가 굼떠 보인다.
## 그래서 계산이 끝난 뒤 화면을 그리기 전에만, 아직 돌아오지 않은 내 입력을 이어서 해 본 모습(자리, 방향, 동작)을 내 모험가에게 입힌다(show).
## 다음 계산에 들어가기 바로 전에 진짜 값으로 되돌린다(rest). 판정과 피해, 난수는 건드리지 않으므로 판은 갈라지지 않는다.
## 짐작이 빗나가면 어긋난 만큼을 몇 틱에 걸쳐 부드럽게 줄인다

const DELTA := 1.0 / 60.0
## 많아야 이만큼(틱) 앞서 보여 준다. 연결이 끊긴 동안 혼자 멀리 걸어가지 않게 한다
const MOST := 20
## 어긋난 거리가 한 틱에 줄어드는 비율, 이보다 멀면 미끄러지지 않고 바로 옮긴다
const EASE := 0.82
const JUMP := 4.0
## 미리 그린 베기를 진짜 베기와 짝짓는 시간(틱)
const PAIR := 30

const HERO_KEEPS: Array[StringName] = [&"position", &"facing", &"state", &"state_time", &"attack_step", &"combo_next", &"combo_time", &"buffer", &"buffer_time",
	&"hitstop", &"knock_time", &"guard_cooldown", &"_guard_spent", &"q_cooldown", &"e_cooldown"]
const DASH_KEEPS: Array[StringName] = [&"cooldown", &"used", &"refill", &"invuln", &"velocity", &"left", &"origin"]

## 시험용: 끄면 예전처럼 돌아온 것만 보여 준다
static var on: bool = true

var game: Game:
	get:
		return _run.game
## 지금 몇 틱을 앞서 보여 주는가(시험과 화면이 읽는다)
var lead: int = 0

var _run: RunDirector
## 아직 계산에 들어가지 않은 내 입력 [[번호, 입력]…]
var _ahead: Array = []
var _kept: Dictionary = {}
var _kept_dash: Dictionary = {}
var _who: Seat = null
var _hand := PlayerInput.new()
var _slip: Vector3 = Vector3.ZERO
var _last: Vector3 = Vector3.INF
var _last_seq: int = -1
var _clock: int = 0
var _ringing: bool = false
## 몇 번째 타격 → 미리 그린 때
var _drawn: Dictionary = {}


func _init(owner_run: RunDirector) -> void:
	_run = owner_run


## 내가 이번 틱에 누른 것
func push(seq: int, input: PackedByteArray) -> void:
	_ahead.append([seq, input])
	while _ahead.size() > 240:
		_ahead.pop_front()


## 번호의 아래 여덟 자리가 mark인 입력까지 계산에 들어갔다
func taken(mark: int) -> void:
	if _ahead.is_empty():
		return
	var left := (int(_ahead[-1][0]) - mark) & 255
	while _ahead.size() > left:
		_ahead.pop_front()


## 누른 것이 계산되어 돌아올 때까지 지금 몇 틱을 기다리는가
func waits() -> int:
	return _ahead.size()


## 진짜 값으로 되돌린다. 계산하기 전에 반드시 부른다
func rest() -> void:
	if _who == null:
		return
	if is_instance_valid(_who.hero):
		for key: StringName in _kept:
			_who.hero.set(key, _kept[key])
		for key: StringName in _kept_dash:
			_who.hero.dash.set(key, _kept_dash[key])
	_who = null


## 내 모험가에게 앞선 모습을 입힌다. 한 틱의 계산을 모두 마친 뒤에 한 번 부른다
func show() -> void:
	rest()
	_clock += 1
	var who := game.me
	var hero := who.hero
	lead = 0
	_ringing = false
	if not on or who.input.mute or hero.dead or not game.phase in [Game.Phase.READY, Game.Phase.FIGHT] or (game.net != null and game.net.held()):
		_last = Vector3.INF
		_slip = Vector3.ZERO
		game.lead = Vector3.ZERO
		return
	_who = who
	_kept.clear()
	for key in HERO_KEEPS:
		_kept[key] = hero.get(key)
	for key in hero.foreseen():
		_kept[key] = hero.get(key)
	for key in DASH_KEEPS:
		_kept_dash[key] = hero.dash.get(key)
	var real := hero.position
	var before := real
	var hand := who.input
	who.input = _hand
	game.take(who)
	lead = mini(_ahead.size(), MOST)
	for i in lead:
		_hand.unpack(_ahead[i][1])
		_tick(hero, i == _ahead.size() - 1)
		if _ahead[i][0] == _last_seq:
			before = hero.position
	who.input = hand
	# 지난번에 보여 준 자리와 지금 다시 셈한 같은 때의 자리가 다르면, 그 차이를 조금씩 줄인다
	_slip = _slip * EASE + (_last - before if _last != Vector3.INF else Vector3.ZERO)
	if _slip.length() > JUMP:
		_slip = Vector3.ZERO
	_last = hero.position
	_last_seq = _ahead[lead - 1][0] if lead > 0 else -1
	hero.position += _slip
	_ringing = true
	var clock := hero.clock()
	if not clock.is_empty():
		hero.ring(clock[0], clock[1])
	game.lead = hero.position - real
	hero._update_visual()


## 알맞은 때의 소리를 여기서 울리고 있는가
func rings(hero: Hero) -> bool:
	return _ringing and hero == game.me.hero


## 진짜 계산이 베기를 그리려 할 때: 이미 먼저 그렸으면 다시 그리지 않는다
func foretold(hero: Hero) -> bool:
	if hero != game.me.hero or not _drawn.has(hero.attack_step):
		return false
	var at: int = _drawn[hero.attack_step]
	_drawn.erase(hero.attack_step)
	return _clock - at < PAIR


# --- 한 틱을 흉내 내기: Hero.tick에서 몸의 움직임만. 유물, 소리, 피해, 쏘는 것은 진짜 계산이 한다 ---

func _tick(hero: Hero, newest: bool) -> void:
	_read(hero)
	if hero.consume_hitstop(DELTA):
		return
	hero.dash.tick(DELTA)
	hero.guard_cooldown = maxf(hero.guard_cooldown - DELTA, 0.0)
	hero.q_cooldown = maxf(hero.q_cooldown - DELTA, 0.0)
	if hero.e_time <= 0.0:
		hero.e_cooldown = maxf(hero.e_cooldown - DELTA, 0.0)
	if hero.state != Hero.State.ATTACK and hero.combo_time > 0.0:
		hero.combo_time -= DELTA
		if hero.combo_time <= Balance.EPS:
			hero.combo_time = 0.0
			hero.combo_next = 1
	hero.tick_knock(DELTA)
	_tick_state(hero)
	if hero.buffer != &"":
		if hero._can_start(hero.buffer):
			_start(hero, hero.buffer)
		else:
			hero.buffer_time -= DELTA
			if hero.buffer_time < -Balance.EPS:
				hero.buffer = &""
	if _hand.is_held(&"guard") and hero._holds_guard() and hero._can_start(&"guard"):
		_start(hero, &"guard")
	elif _hand.is_held(&"attack") and hero.state != Hero.State.ATTACK and hero._can_start(&"attack"):
		_start(hero, &"attack")
	if not hero._is_locked():
		hero._face_cursor()
	match hero.state:
		Hero.State.ATTACK:
			_swing(hero, newest)
		Hero.State.LEAP:
			hero.position = Arena.clamp_air(hero.position.move_toward(hero.leap_target, hero.leap_speed * DELTA), hero.radius, true)
		Hero.State.DASH:
			hero.position = hero.dash.advance(hero.position, hero.radius, game.enemies, DELTA)
	hero._move(DELTA)
	hero.foresee(DELTA)


func _read(hero: Hero) -> void:
	if _hand.was_pressed(&"guard") or not _hand.is_held(&"guard"):
		hero._guard_spent = false
	for action in Hero.ACTIONS:
		if not _hand.was_pressed(action) or hero._ignores(action) or (action == &"skill_q" and not hero.away() and not hero.q_ready()):
			continue
		hero.buffer = action
		hero.buffer_time = Balance.BUFFER
		break


func _tick_state(hero: Hero) -> void:
	hero.state_time += DELTA * hero._swing_pace()
	match hero.state:
		Hero.State.ATTACK:
			var data: Dictionary = hero.attacks()[hero.attack_step - 1]
			var total: float = data["windup"] + data["active"] + data["recovery"]
			if not hero._done(total):
				return
			var carry := maxf(hero.state_time - total, 0.0)
			hero.combo_time = Balance.COMBO_WINDOW
			if (_hand.is_held(&"attack") or hero.buffer == &"attack") and hero._may_attack():
				_start(hero, &"attack")
				hero.state_time = carry
			else:
				hero._enter(Hero.State.FREE)
		Hero.State.GUARD_WINDUP when hero._done(Balance.GUARD_WINDUP):
			hero._enter(Hero.State.GUARD_HOLD)
		Hero.State.GUARD_HOLD:
			if hero._done(hero.counter_window()) if hero.counters() else (not _hand.is_held(&"guard") and hero._done(hero._guard_least())):
				_leave(hero)
				hero._enter(Hero.State.GUARD_RECOVER)
		Hero.State.GUARD_RECOVER when hero._done(Hero.COUNTER_MISS if hero.counters() else Balance.GUARD_RECOVERY):
			hero._enter(Hero.State.FREE)
		Hero.State.THROW_RECOVER when hero._done(hero.q_recovery()):
			hero._enter(Hero.State.FREE)
		Hero.State.LEAP_RECOVER when hero._done(hero.leap_recovery()):
			hero._enter(Hero.State.FREE)
		Hero.State.DASH when hero._done(Balance.DASH_TIME + Balance.DASH_RECOVERY):
			hero._enter(Hero.State.FREE)
		Hero.State.HURT when hero._done(Balance.HURT_STAGGER):
			hero._enter(Hero.State.FREE)
	# Q와 E가 터지는 순간부터는 모험가마다 다르다. 준비 동작까지만 앞서고 진짜 계산을 기다린다


func _leave(hero: Hero) -> void:
	if hero.state in [Hero.State.GUARD_WINDUP, Hero.State.GUARD_HOLD]:
		hero.guard_cooldown = hero._guard_wait()
	elif hero.state == Hero.State.ATTACK:
		hero.combo_time = Balance.COMBO_WINDOW


func _start(hero: Hero, action: StringName) -> void:
	if hero.buffer == action:
		hero.buffer = &""
	# 던져 둔 방패를 부르는 우클릭, 되풀이하는 Q, 거두는 E는 몸이 움직이지 않는다
	if hero.away() and action in [&"guard", &"skill_q"] or action == &"skill_e" and hero.e_time > 0.0:
		return
	_leave(hero)
	match action:
		&"attack":
			hero._face_cursor()
			hero.attack_step = hero.first_step()
			hero._enter(Hero.State.ATTACK)
		&"guard":
			hero._enter(Hero.State.GUARD_HOLD if hero.counters() else Hero.State.GUARD_WINDUP)
		&"skill_q":
			hero._face_cursor()
			hero._guard_spent = _hand.is_held(&"guard")
			hero._enter(Hero.State.THROW_WINDUP)
		&"dash":
			hero._face_cursor()
			var dir := _hand.move_dir()
			hero.dash.start(hero.position, hero.facing if dir == Vector3.ZERO else dir, hero.game.mods)
			hero.knock_time = 0.0
			hero._enter(Hero.State.DASH)
		&"skill_e":
			hero._enter(Hero.State.E_WINDUP)


func _swing(hero: Hero, newest: bool) -> void:
	var data: Dictionary = hero.attacks()[hero.attack_step - 1]
	var active: float = data["active"]
	var since: float = hero.state_time - data["windup"]
	var previous := since - DELTA * hero._swing_pace()
	if since < -Balance.EPS or previous >= active - Balance.EPS:
		return
	if data["step"] > 0.0:
		var gained := clampf(since / active, 0.0, 1.0) - clampf(previous / active, 0.0, 1.0)
		hero.position = Shapes.clamp_room(hero.position + hero.facing * (hero._m("attack_step", data["step"]) * gained), hero.radius)
	if previous < -Balance.EPS:
		hero.combo_next = hero.attack_step % hero.attacks().size() + 1
		# 같은 타격은 한 번만 미리 그린다
		if newest and _clock - int(_drawn.get(hero.attack_step, -PAIR)) >= PAIR:
			_drawn[hero.attack_step] = _clock
			game.feedback.owned(game.me, hero._show_swing.bind(data))
