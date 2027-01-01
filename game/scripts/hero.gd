class_name Hero
extends Actor
## 조작하는 모험가의 공통: 체력, 보호막, 이동, 대쉬, 피격, 입력 예약, 몸을 던지는 이동.
## 좌클릭·우클릭·Q·E의 내용은 모험가마다 이 클래스를 이어받아 채운다(scripts/lisha.gd, scripts/heroes/).
## 유물이 모두에게 통하도록, 누구든 같은 사건(swing, hit, guard, throw, leap_end, catch, dash_end, e_start, e_end)과
## 같은 분류(attack+step번호, q+throw/leap, e)를 쓴다. 기획: studio/design/hero-frame.md

## THROW_*는 Q의 준비와 마무리, LEAP은 몸을 던져 날아가는 동안이다
enum State { FREE, ATTACK, GUARD_WINDUP, GUARD_HOLD, GUARD_RECOVER, THROW_WINDUP, THROW_RECOVER,
	LEAP, LEAP_RECOVER, E_WINDUP, DASH, HURT }

## 같은 프레임의 우선순위 순서
const ACTIONS: Array[StringName] = [&"skill_e", &"dash", &"skill_q", &"guard", &"attack"]
## 바라보는 방향을 시작한 방향으로 고정하는 상태
const LOCKED_STATES: Array[State] = [State.ATTACK, State.THROW_WINDUP, State.THROW_RECOVER,
	State.LEAP, State.LEAP_RECOVER]

## 반격: 우클릭을 한 번 누르면 잠깐 받아칠 자세를 하고, 그동안 들어온 공격을 흘리며 되받는다.
## 리샤의 저스트 가드(0.35초)보다 널널하지만, 허공에 쓰면 잠시 빈틈이 생긴다
const COUNTER_TIME := 0.5
## 금빛 고리가 조여 오기 시작하는 때(맞기 몇 초 전)
const COUNTER_LEAD := 0.46
const COUNTER_MISS := 0.2
const COUNTER_WAIT := 1.2
## 성공하면 거의 바로 다시 쓸 수 있고, 그동안 다치지 않는다
const COUNTER_AGAIN := 0.25
const COUNTER_SAFE := 0.5

## 설정 '넉넉하게': 박자를 맞추는 시간의 배율
static var timing_scale: float = 1.0

var id: String = ""
var game: Game
var dash := Dash.new()
var state: State = State.FREE
var state_time: float = 0.0
var hp: float = Balance.HP_MAX
var over: float = 0.0
var over_idle: float = 0.0
var dead: bool = false
var invuln: float = 0.0
## 떨어졌다가 돌아온 뒤의 보호(terrain.gd)
var fall_safe: float = 0.0
var facing: Vector3 = Vector3.FORWARD
## 스스로 공격하거나 Q, E를 쓴 횟수. 공격을 금하는 명(foes/decree.gd)이 센다
var deeds: int = 0
var _self_cast: bool = false
var buffer: StringName = &""
var buffer_time: float = 0.0
var attack_step: int = 1
var combo_next: int = 1
var combo_time: float = 0.0
## 이번 휘두름이나 돌진에서 이미 맞은 적
var hit_list: Array = []
var guard_cooldown: float = 0.0
## 막기 유물이 기본 공격에도 나갈 수 있을 때까지, 대쉬로 흘린 공격을 다시 맞은 셈 칠 때까지
const REPLY_WAIT := 6.0
const NEAR_WAIT := 2.5
const NEAR_AMOUNT := 10.0
var reply_wait: float = 0.0
var near_wait: float = 0.0
## 방패를 드는 사람의 게이지, 다시 차기까지 쉬는 시간, 바닥나서 들 수 없는가
var guard_gauge: float = Balance.GUARD_FULL
var guard_rest: float = 0.0
var guard_broken: bool = false
var q_cooldown: float = 0.0
var e_cooldown: float = 0.0
## E가 이어지는 남은 시간. 바로 끝나는 E는 0
var e_time: float = 0.0
var q_fail: float = 0.0
## 몸을 던져 가는 곳과 그 성질
var leap_target: Vector3 = Vector3.ZERO
var leap_speed: float = Balance.LEAP_SPEED
## 이 시간을 넘기면 어디서든 내린다
var leap_limit: float = 0.0
var leap_damage: float = 0.0
## 단단한 적에 막히면 멈추는가
var leap_stops: bool = true
var leap_from: Vector3 = Vector3.ZERO
## 던지기 전부터 누르고 있던 우클릭은 다시 쓰이지 않는다
var _guard_spent: bool = false
## 맞기 직전 신호가 끝나기까지 남은 시간과 전체 시간
var parry_left: float = 0.0
var parry_full: float = 1.0
var _parry_ring: MeshInstance3D
## 반격에 성공한 뒤 다치지 않는 시간(깜빡이지 않는다)과 자세를 보여 주는 바닥의 고리
var counter_safe: float = 0.0
var _stance: MeshInstance3D
## 머리 위로 떠오르는 말: {text, color, left}
var said: Array[Dictionary] = []
const SAID_MOST := 7
## 주워 먹은 것의 설명이 떠 있는 시간
const TELL_TIME := 2.4

## 쏘거나 던진 것
var shots: Array[HeroShot] = []

var _body: Node3D
## 막기의 모습. 그릴 수 없는 시험에서는 _block_arc의 납작한 부채꼴만 쓴다
var _guard: GuardLook
var _block_arc: MeshInstance3D
var _e_ring: MeshInstance3D
var _cue_last: float = -1.0
## 튕겨 내는 장면을 보여 주는 시간(밀리초)과 시작한 때. 그림에만 쓴다
const SHINE := 220
var _shone: int = -SHINE
## 대쉬하고 뛰어들 때 뒤에 남는 조각
var _streak: CPUParticles3D


# --- 모험가마다 채우는 것 ---

func color() -> Color:
	return Color(0.8, 0.1, 0.12)


func e_color() -> Color:
	return Color(color().lightened(0.35), 0.55)


## 좌클릭의 타격들. 모양은 Balance.ATTACKS와 같다
func attacks() -> Array:
	return Balance.ATTACKS


## Q의 시작. windup이 끝나면 _fire_q를 부른다
func q_windup() -> float:
	return Balance.THROW_WINDUP


func q_recovery() -> float:
	return Balance.THROW_RECOVERY


func e_windup() -> float:
	return Balance.E_WINDUP


func guard_speed() -> float:
	return Balance.BLOCK_MOVE_SPEED


func attack_speed() -> float:
	return Balance.ATTACK_MOVE_SPEED


func leap_recovery() -> float:
	return Balance.LEAP_RECOVERY


## Q가 나가 있어 다시 눌러 다른 일을 할 수 있는 상태인가(방패, 볼트, 꽂힌 검)
func away() -> bool:
	return false


## 유물이 말하는 "나가 있는 동안"인가. 다시 누를 것이 없는 모험가는 이것만 바꾼다
func is_out() -> bool:
	return away()


## Q가 나가 있는 자리. 유물의 '방패가 있는 자리'
func away_point() -> Vector3:
	return position


## 나가 있는 자리가 여럿이면 모두(꽂힌 검, 분신)
func away_points() -> Array[Vector3]:
	return [away_point()]


func q_ready() -> bool:
	return q_cooldown <= Balance.EPS


## 다시 누른 Q를 할 수 있는가. away()일 때만 묻는다
func can_again() -> bool:
	return true


## 다시 누른 Q
func _again() -> void:
	pass


func _fire_q() -> void:
	pass


## 다 겨눴으면 발동한다. 이어지는 E면 e_time을 정한다
func _fire_e() -> void:
	pass


## 지금 바닥의 자리를 고르는 중이면 닿는 거리, 아니면 0. 게임패드의 겨눈 자리가 적에게 붙지 않는다
func placing() -> float:
	return 0.0


## 이어지는 E가 끝났다
func _end_e() -> void:
	pass


## 몸을 던져 도착했다. blocker는 막은 단단한 적
func _landed(_blocker: Enemy) -> void:
	pass


## 돌진이 적을 스쳤다. 피해를 준 뒤 부른다
func _grazed(_enemy: Enemy) -> void:
	pass


## 막기를 시작할 때와 막아 낸 뒤
func _guard_began() -> void:
	pass


func _blocked(_hit: Combat.Hit) -> void:
	pass


## 막기를 짧게 눌러도 이만큼은 자세를 지킨다
func _guard_least() -> float:
	return 0.0


## 맞기 직전에 누르는 기술이 있으면, 맞기 몇 초 전에 알릴지. 지금 쓸 수 없으면 0
func parry_lead() -> float:
	return timing(_m("counter_window", COUNTER_LEAD)) if counters() and guard_cooldown <= 0.1 and state in [State.FREE, State.ATTACK, State.THROW_RECOVER] else 0.0


# --- 반격 ---

## 우클릭이 막기가 아니라 반격인 사람인가
func counters() -> bool:
	return Heroes.ALL[id].get("counter", false)


func counter_window() -> float:
	return timing(_m("counter_window", COUNTER_TIME))


## 반격 자세가 끝나도 우클릭을 누르고 있으면 다른 일을 이어 하는 사람인가(루이의 영창). 그동안의 상태는 GUARD_WINDUP이다
func _may_channel() -> bool:
	return false


func _channel(_input: PlayerInput) -> void:
	_leave()
	_enter(State.GUARD_RECOVER)


## 반격에 성공했다: 되받아치는 내용은 저마다의 _blocked가 하고, 여기서는 모두에게 같은 것만 한다
func _countered() -> void:
	counter_safe = COUNTER_SAFE
	invuln = maxf(invuln, COUNTER_SAFE)
	_enter(State.FREE)
	guard_cooldown = COUNTER_AGAIN
	game.stats["counters"] = int(game.stats.get("counters", 0)) + 1
	game.sfx.play("perfect_" + id)
	game.feedback.flash(position + facing * 0.6, tone())
	say("반격!", tone().lightened(0.35))


## 머리 위로 짧은 말을 띄운다
func say(text: String, color: Color = Color.WHITE, size: int = 24, seconds: float = 1.0) -> void:
	said.append({"text": text, "color": color, "left": seconds, "size": size})
	if said.size() > SAID_MOST:
		said.pop_front()


## 주워 먹은 것의 이름과 얻은 효과를 머리 위에 잠깐 띄운다. 같은 것을 잇달아 먹으면 쌓지 않고 바꿔 쓰며, 찬 체력은 더해서 보인다
func tell(title: String, color: Color, notes_of: Array, healed: float = -1.0) -> void:
	var before := 0.0
	for item: Dictionary in said.duplicate():
		if item.get("from", "") == title:
			before = maxf(before, item.get("healed", 0.0))
			said.erase(item)
	var rows: Array = notes_of.duplicate()
	if healed >= 0.0:
		healed += before
		rows.push_front("체력 %d 회복" % maxi(roundi(healed), 1) if healed > 0.05 else "체력이 이미 가득합니다")
	# 글은 아래에서 위로 쌓이므로 이름을 마지막에 올린다
	rows.reverse()
	for row: String in rows:
		say(row, Color.WHITE, 17, TELL_TIME)
		said[-1].merge({"from": title, "healed": maxf(healed, 0.0)})
	say(title, color, 21, TELL_TIME)
	said[-1].merge({"from": title, "healed": maxf(healed, 0.0)})


## 적의 공격이 left초 뒤에 닿는다: 금빛 고리가 몸으로 조여 오고 작은 소리가 난다
func parry_cue(left: float) -> void:
	if parry_left > 0.0:
		return
	parry_left = left
	parry_full = left
	game.sfx.play("tick_" + id)
	game.stats["parry_cues"] = int(game.stats.get("parry_cues", 0)) + 1


func _tick_parry(delta: float) -> void:
	parry_left = maxf(parry_left - delta, 0.0)
	if parry_left > 0.0 and _parry_ring == null:
		_parry_ring = Shapes.sector(1.0, 360.0, Color(1.0, 0.84, 0.3, 0.95), 0.86)
		_parry_ring.position.y = 0.06
		add_child(_parry_ring)
	if _parry_ring != null:
		_parry_ring.visible = parry_left > 0.0 and not is_blocking()
		_parry_ring.scale = Vector3.ONE * lerpf(0.75, 2.5, parry_left / maxf(parry_full, 0.01))


## 대쉬를 시작한 순간
func _dashed() -> void:
	pass


## 이야기에서 그 사람만 받는 것(Stories.OWN의 "own")
func own_gift(_amount: int) -> void:
	pass


## 적이 쓰러졌다. 누가 쓰러뜨렸든 살아 있는 모두에게 온다
func foe_fell(_enemy: Enemy) -> void:
	pass


## 적이 이 모험가 대신 보는 자리. 숨지 않았으면 INF
func veiled() -> Vector3:
	return veil_at if veil_time > 0.0 else Vector3.INF


## 숨은 시간과, 그동안 적이 노리는 자리
var veil_time: float = 0.0
var veil_at: Vector3 = Vector3.ZERO
## 다음에 생기는 Q의 재사용 대기를 없앤다. 이 시간 안에 생기지 않으면 그만둔다
var q_again: float = 0.0


## 적의 눈에 띄지 않게 숨는다. 공격하면 드러난다
func hide_for(seconds: float, at: Vector3 = position) -> void:
	if veil_time <= 0.0 or at != position:
		veil_at = at
	veil_time = maxf(veil_time, seconds)


## 적의 차례인 동안만 참이다. 숨은 사람은 적이 휘두르는 공격에 맞지 않는다
var out_of_sight: bool = false


## 매 틱(멈칫하는 동안은 빼고)
func _tick_own(_delta: float) -> void:
	pass


## 날아가는 것과 놓아둔 것. 모험가가 멈칫해도 움직인다
func tick_things(delta: float) -> void:
	for shot: HeroShot in shots.duplicate():
		shot.tick(delta)
		if shot.done:
			shots.erase(shot)
			shot.queue_free()
	_tick_props(delta)


## 바닥에 놓아 둔 먹을 것(플로레인의 요리, 보든이 후원받은 회복 구슬): {at, left, node, eat}. 누구든 밟으면 먹는다
var treats: Array[Dictionary] = []
const TREAT_REACH := 1.25


## eat: 먹은 사람의 차례에서 부른다. 인자는 먹은 모험가
func drop_treat(at: Vector3, tint: Color, seconds: float, eat: Callable, bowl: bool = true) -> void:
	at = Shapes.clamp_room(Vector3(at.x, 0, at.z), 0.6)
	var node := Node3D.new()
	node.top_level = true
	node.add_child(Shapes.sector(0.75, 360.0, Color(tint, 0.5), 0.6))
	if bowl:
		node.add_child(Shapes.cylinder(0.34, 0.2, Color(0.95, 0.9, 0.82), Vector3(0, 0.45, 0)))
	var food := Shapes.sphere(0.24 if bowl else 0.3, tint, Vector3(0, 0.6, 0))
	food.material_override = Shapes.material(tint, true)
	node.add_child(food)
	add_child(node)
	node.global_position = at
	treats.append({"at": at, "left": seconds, "node": node, "eat": eat})


func _tick_treats(delta: float) -> void:
	for treat: Dictionary in treats.duplicate():
		treat["left"] -= delta
		(treat["node"] as Node3D).visible = treat["left"] > 2.0 or int(treat["left"] * 8.0) % 2 == 0
		var eater: Seat = null
		for who in game.standing():
			if Shapes.flat_distance(who.hero.position, treat["at"]) <= TREAT_REACH and (eater == null or who.hero.hp / who.hero.max_hp() < eater.hero.hp / eater.hero.max_hp()):
				eater = who
		if eater != null:
			var was := game.seat
			game.take(eater)
			treat["eat"].call(eater.hero)
			game.take(was)
			game.sfx.play("catch")
			game.feedback.bloom("petals", treat["at"], 1.2, Color(1.0, 0.92, 0.7))
		if eater != null or treat["left"] <= 0.0:
			treat["node"].queue_free()
			treats.erase(treat)


func _clear_treats() -> void:
	for treat in treats:
		treat["node"].queue_free()
	treats.clear()


## 전투를 마친 뒤. feat: perfect(완벽한 전투), close(아슬아슬한 전투), 없으면 빈 글
func fight_over(_feat: String, _boss: bool) -> void:
	pass


func _tick_props(_delta: float) -> void:
	pass


## 구역이 바뀌거나 처음부터 시작할 때
func _reset_own() -> void:
	pass


## 내 타격이 적에게 들어간 뒤(유물과 상태 이상의 피해 포함)
func landed_hit(_hit: Combat.Hit, _enemy: Enemy, _dealt: float) -> void:
	pass


## 걸리지 않는 상태 이상
func immune() -> Array[String]:
	return []


## 맞은 뒤
func _was_hurt(_hit: Combat.Hit, _dealt: float) -> void:
	pass


## 적의 머리 위에 띄울 이 모험가의 표시
func mark_of(_enemy: Enemy) -> String:
	return ""


## 적의 머리 위에 띄울 표식들 [글, 색]
func mark_list(enemy: Enemy) -> Array:
	var mark := mark_of(enemy)
	return [] if mark == "" else [[mark, Portraits.color(id).lightened(0.25)]]


## 싸우면서 눈을 떼지 않고 볼 것: 발밑에 그린다.
## 칸 {pips, value, tints} 또는 막대 {bar(0~1), color, text, window}
func near() -> Array[Dictionary]:
	return []


## 지금 단추로 고를 수 있는 것 {action, name, note, color, on}. 몸 둘레에 그린다
func choices() -> Array[Dictionary]:
	return []


## 2.5D 도트 그림의 이름과 [동작, 장면]
func sheet() -> String:
	return "hero_" + id


## 이 사람이 쓰는 그림 모두. 싸우는 도중에 바뀌어도 멈추지 않게 처음에 읽어 둔다
func sheets() -> Array[String]:
	return [sheet()]


func pose() -> Array:
	match state:
		State.ATTACK:
			var data: Dictionary = attacks()[attack_step - 1]
			var action: String = ["slash_a", "slash_b", "smash"][(attack_step - 1) % 3]
			var count := DotActor.frames(sheet(), action)
			# 준비, 휘두름, 돌아옴에 나눠 주는 장수. 휘두르는 장면은 언제나 판정 구간과 같다
			var ready := maxi(count - 3, 1)
			if state_time < data["windup"]:
				return [action, _beat(state_time, data["windup"], ready)]
			if state_time < data["windup"] + data["active"]:
				return [action, ready]
			return [action, ready + 1 + _beat(state_time - data["windup"] - data["active"], data["recovery"], count - ready - 1)]
		State.GUARD_WINDUP, State.GUARD_HOLD:
			# 박자를 맞춘 순간(perfect의 흰 섬광)부터 잠깐은 튕겨 내는 장면이다
			if flash > 0.0 and flash_color == Color.WHITE:
				_shone = Time.get_ticks_msec()
			if DotActor.frames(sheet(), "guard") < 3:
				return ["guard", 0]
			return ["guard", 2 if Time.get_ticks_msec() - _shone < SHINE else (0 if state == State.GUARD_WINDUP else 1)]
		State.THROW_WINDUP:
			return ["throw", 0]
		State.THROW_RECOVER:
			return ["throw", 1 + _beat(state_time, Balance.THROW_RECOVERY, DotActor.frames(sheet(), "throw") - 1)]
		State.LEAP:
			return ["leap", _beat(state_time, 0.24, DotActor.frames(sheet(), "leap"))]
		State.DASH:
			return ["dash", _beat(state_time, Balance.DASH_TIME, DotActor.frames(sheet(), "dash"))]
		State.HURT:
			return ["hurt", 0]
		State.E_WINDUP:
			return ["burst", _beat(state_time, Balance.E_WINDUP, DotActor.frames(sheet(), "burst"))]
	return []


## 시간을 장수로 나눈 몇 번째 장면
static func _beat(time: float, full: float, count: int) -> int:
	return clampi(int(time / maxf(full, 0.01) * count), 0, maxi(count - 1, 0))


## 하단 칸 다섯 개: {key, name, icon, left(남은 대기), full(전체 대기), bright, active, sub}
func slots() -> Array[Dictionary]:
	return [
		{"key": "좌클릭", "name": "공격", "icon": "attack", "left": 0.0, "full": 1.0},
		{"key": "우클릭", "name": "막기", "icon": "guard", "left": guard_cooldown if counters() else _guard_left(), "full": _guard_wait() if counters() else Balance.GUARD_BACK / Balance.GUARD_REGEN + Balance.GUARD_REST, "active": is_blocking(), "charge": -1.0 if counters() else guard_gauge / guard_most()},
		{"key": "Q", "name": "", "icon": "q", "left": q_cooldown, "full": _m("throw_cooldown", Balance.THROW_COOLDOWN)},
		{"key": "E", "name": "", "icon": "e", "left": e_cooldown, "full": _m("e_cooldown", Balance.E_COOLDOWN), "active": e_time > 0.0, "sub": "지속 %.1f" % e_time if e_time > 0.0 else ""},
		{"key": "SPACE", "name": "대쉬", "icon": "dash", "left": dash.cooldown, "full": _m("dash_cooldown", Balance.DASH_COOLDOWN)},
	]


## 바닥난 방패를 다시 들 수 있기까지
func _guard_left() -> float:
	return guard_rest + maxf(Balance.GUARD_BACK - guard_gauge, 0.0) * guard_wait_scale() / Balance.GUARD_REGEN if guard_broken else 0.0


## 하단 가운데의 고유 자원: {name, value, max, color, text, pips}. 없으면 빈 값
func gauge() -> Dictionary:
	return {}


## 훈련실의 조작 안내
func guide() -> Array[String]:
	return []


## 하단 칸 말고 더 그릴 것
func draw_extra(_hud: Hud, _size: Vector2) -> void:
	pass


# --- 공통 ---

func shoot(from: Vector3, dir: Vector3, spec: Dictionary) -> HeroShot:
	var shot := HeroShot.new()
	game.add_child(shot)
	shot.setup(game, from, dir, spec)
	shots.append(shot)
	game.feedback.muzzle(shot.position + dir * 0.5, dir, spec.get("color", Color(1.0, 0.9, 0.5)))
	return shot


## 원 안의 적. 쓰러졌거나 아직 맞지 않는 적은 뺀다
func foes_in(at: Vector3, reach: float) -> Array[Enemy]:
	var out: Array[Enemy] = []
	for enemy: Enemy in game.enemies:
		if enemy.targetable and not enemy.dead and Shapes.flat_distance(at, enemy.position) <= reach + enemy.radius:
			out.append(enemy)
	return out


func nearest_foe(at: Vector3, reach: float = 100.0, skip: Array = []) -> Enemy:
	var best: Enemy = null
	for enemy in foes_in(at, reach):
		if not skip.has(enemy) and (best == null or Shapes.flat_distance(at, enemy.position) < Shapes.flat_distance(at, best.position)):
			best = enemy
	return best


## 원 안의 적을 한 번씩 때린다. 맞힌 적을 돌려준다
func blast(at: Vector3, reach: float, damage: float, kind: String, tags: Array[String]) -> Array[Enemy]:
	var out: Array[Enemy] = []
	for enemy in foes_in(at, reach):
		if game.combat.apply(enemy, damage, kind, at, self, tags.duplicate()) == "hit":
			out.append(enemy)
	return out


func has(flag: String) -> bool:
	return game.mods.has_flag(flag)


## 구역이 바뀌어도 이어지는 고유 자원의 변수 이름
func _carry() -> Array[StringName]:
	return []


## 스스로 붙이는 보정. 비면 떼어 낸다
func set_boon(title: String, stats: Array, seconds: float = 0.0) -> void:
	game.mods.detach("temp", title)
	if not stats.is_empty():
		var data := {"name": "", "stats": stats}
		if seconds > 0.0:
			data["time"] = seconds
		game.mods.attach_data("temp", title, data)


# --- 동료 ---

## 서 있는 동료들, 가까운 차례로. 나는 넣지 않는다. who가 있으면 그 한 사람만(near, far, weak), all이면 모두
func mates(reach: float = INF, who: String = "all") -> Array[Hero]:
	var out: Array[Hero] = []
	if game.seats.size() == 1:
		return out
	for item in game.standing():
		if item.hero != self and not item.away and Shapes.flat_distance(item.hero.position, position) <= reach:
			out.append(item.hero)
	var far := func(a: Hero) -> float: return Shapes.flat_distance(a.position, position)
	var left := func(a: Hero) -> float: return a.hp / a.max_hp()
	var by: Callable = left if who == "weak" else far
	# 값이 같아도 차례가 정해져 있어야 모두의 화면이 같다
	out.sort_custom(func(a: Hero, b: Hero) -> bool: return by.call(a) < by.call(b) if by.call(a) != by.call(b) else game.seat_of(a).index < game.seat_of(b).index)
	if who == "all" or out.size() <= 1:
		return out
	return [out[-1] if who == "far" else out[0]]


## 동료의 차례에서 일한다. 그 사람의 유물과 보정이 듣게 하기 위해서다
func for_mate(mate: Hero, work: Callable) -> void:
	var was := game.seat
	game.take(game.seat_of(mate))
	work.call()
	game.take(was)


## Q와 E의 재사용 대기를 줄인다
func hasten(seconds: float) -> void:
	q_cooldown = maxf(q_cooldown - seconds, 0.0)
	e_cooldown = maxf(e_cooldown - seconds, 0.0)


## 힘을 나눈 것이 보이게 두 사람을 잇고, 받은 사람의 머리 위에 이름을 띄운다
func hand_over(mate: Hero, title: String) -> void:
	game.feedback.line(position, mate.position, tone(), "cord")
	if game.feedback.calm("mate_%s_%d" % [title, game.seat_of(mate).index], 1.5):
		game.feedback.hoop(mate.position, 1.1, tone())
		mate.say(title, tone().lightened(0.35), 17)


## 동료의 타격이 적에게 들어갔을 때(상태 이상과 유물의 추가 피해는 빼고)
func mate_landed(_hit: Combat.Hit, _enemy: Enemy, _dealt: float) -> void:
	pass


## 막기 게이지의 한도
func guard_most() -> float:
	return _m("guard_full", Balance.GUARD_FULL)


## 박자를 맞추는 시간. 설정 '넉넉하게'면 길어진다
func timing(seconds: float) -> float:
	if game.seats.size() == 1 and game.net == null:
		return seconds * timing_scale
	return seconds * game.seat_of(self).ease


## 알맞은 때가 열리는 순간 한 번 작은 소리를 낸다. now는 매 틱 커지는 값, start는 열리는 때
func _cue(now: float, start: float) -> void:
	# 손님의 화면에서는 먼저 보여 주는 쪽이 제때 울린다
	if game.net == null or not game.net.sight.rings(self):
		ring(now, start)


func ring(now: float, start: float) -> void:
	if now >= start and _cue_last < start and now - _cue_last < 0.2:
		game.sfx.play("tick_" + id)
	_cue_last = now


## 알맞은 때를 재는 시계 [지금, 열리는 때]. 없으면 빈 배열
func clock() -> Array:
	return []


## 저마다의 시계를 한 틱 앞당겨 본다(net/foresight.gd). 시계만 움직이고 아무 일도 일으키지 않는다. 움직이는 변수는 foreseen에 적는다
func foresee(_delta: float) -> void:
	pass


## 몸을 던져 가는 한 틱. 자리만 옮긴다(net/foresight.gd)
func foresee_leap(delta: float) -> void:
	position = Arena.clamp_air(position.move_toward(leap_target, leap_speed * delta), radius, true)


## E의 준비가 끝나는 순간 앞서 볼 것. 대개는 진짜 계산을 기다린다(net/foresight.gd)
func foresee_e() -> void:
	pass


func foreseen() -> Array[StringName]:
	return []


## 보정이 적용된 수치. 보정이 없으면 base 그대로
func _m(stat: String, base: float) -> float:
	return game.mods.stat(stat, base)


var _healed: float = 0.0


func max_hp() -> float:
	return _m("max_hp", Balance.HP_MAX)


func heal(amount: float) -> void:
	var before := hp
	hp = clampf(hp + _m("heal", amount), 0.0, max_hp())
	if game.credit != "" and game.host != null:
		game.host.tally("mend", game.credit, hp - before)
	_glow_heal(hp - before)


## 찬 만큼 초록빛이 피어오른다. 조금씩 차는 회복은 모아서 보인다
func _glow_heal(gained: float) -> void:
	_healed += gained
	if _healed >= 1.0 and is_inside_tree():
		game.feedback.heal(self, _healed)
		_healed = 0.0


## 박자를 맞췄다: 흰 섬광과 맑은 끝소리는 누구나 같고, 앞의 때리는 소리는 모험가마다 다르다
func perfect() -> void:
	game.sfx.play("perfect_" + id)
	game.feedback.area(position, 1.6, Color(1, 1, 1, 0.8))
	game.feedback.flash(position + facing * 0.8, tone())
	game.feedback.shake(0.12, 0.12)
	start_flash(Color.WHITE, 0.1)
	game.event("perfect", {"pos": position})
	game.stats["perfect"] = int(game.stats.get("perfect", 0)) + 1


## 새 구역에 들어갈 때. 체력, 보호막, E 대기는 이어진다
func enter(at: Vector3) -> void:
	var kept := [hp, over, e_cooldown]
	var own := {}
	for title in _carry():
		var value: Variant = get(title)
		own[title] = value.duplicate(true) if value is Array else value
	reset()
	for title: StringName in own:
		set(title, own[title])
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
	_body.add_child(paint(Shapes.capsule(radius, 1.6, color(), Vector3(0, 0.8, 0))))
	_body.add_child(Shapes.box(Vector3(0.18, 0.18, 0.45), Color(1.0, 0.9, 0.3), Vector3(0, 1.1, 0.5)))
	_block_arc = Shapes.sector(1.3, guard_angle(), Color(0.4, 0.85, 1.0, 0.6), 0.9)
	_block_arc.position.y = 0.6
	if Look.can_draw():
		_block_arc.mesh = null
		_guard = GuardLook.new()
		_body.add_child(_guard)
		_streak = Voxel.trail(self, tone(), 0.16, 26, 0.3)
		_streak.position.y = 0.7
		_streak.emission_sphere_radius = 0.4
		_streak.emitting = false
	_body.add_child(_block_arc)
	_e_ring = Shapes.sector(Balance.E_RADIUS, 360.0, e_color(), Balance.E_RADIUS - 0.15)
	add_child(_e_ring)
	if Look.can_draw():
		_e_ring.add_child(Voxel.steady("ring", [Balance.E_RADIUS], Color(e_color(), 1.0)))
	_build()
	reset()


## 베기와 자취의 색. 빨강(적의 공격)과 보라(막을 수 없는 공격)로 보일 인물은 다른 색을 쓴다
const HUES := {"lisha": Color(1.0, 0.72, 0.36), "bryn": Color(0.13, 0.1, 0.15), "rubelia": Color(1.0, 0.55, 0.72)}

func tone() -> Color:
	return HUES.get(id, Portraits.color(id))


## 이 모험가만의 도형
func _build() -> void:
	pass


func reset() -> void:
	position = Balance.LISHA_START
	state = State.FREE
	state_time = 0.0
	hp = max_hp()
	over = 0.0
	over_idle = 0.0
	dead = false
	invuln = 0.0
	fall_safe = 0.0
	veil_time = 0.0
	q_again = 0.0
	facing = Vector3.FORWARD
	buffer = &""
	buffer_time = 0.0
	attack_step = 1
	combo_next = 1
	combo_time = 0.0
	hit_list.clear()
	guard_cooldown = 0.0
	guard_gauge = guard_most()
	guard_rest = 0.0
	guard_broken = false
	q_cooldown = 0.0
	e_cooldown = 0.0
	e_time = 0.0
	q_fail = 0.0
	_guard_spent = false
	dash.reset()
	hitstop = 0.0
	knock_time = 0.0
	counter_safe = 0.0
	said.clear()
	for shot in shots:
		shot.queue_free()
	shots.clear()
	_clear_treats()
	_reset_own()
	tick_flash(10.0)
	_update_visual()


## 전투 전에 연습으로 쓴 기술은 전투에 영향을 주지 않는다
func ready_for_fight() -> void:
	guard_cooldown = 0.0
	guard_gauge = guard_most()
	guard_rest = 0.0
	guard_broken = false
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
	_tick_parry(delta)
	q_fail = maxf(q_fail - delta, 0.0)
	if dead or consume_hitstop(delta):
		_update_visual()
		return
	_tick_timers(delta)
	tick_knock(delta)
	_tick_state(delta, input)
	_try_buffer(delta)
	_try_held(input)
	if not _is_locked():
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
	_tick_own(delta)
	_update_visual()


func _is_locked() -> bool:
	return state in LOCKED_STATES


## 이 누름을 버리는가(Q를 막 던진 직후의 연타 등)
func _ignores(action: StringName) -> bool:
	return action == &"skill_q" and state == State.THROW_WINDUP


func _read_input(input: PlayerInput) -> void:
	if input.was_pressed(&"guard") or not input.is_held(&"guard"):
		_guard_spent = false
	for action in ACTIONS:
		if not input.was_pressed(action) or _ignores(action):
			continue
		if action == &"skill_q" and not away() and not q_ready():
			q_fail = 0.3
			game.sfx.play("fail")
			continue
		buffer = action
		buffer_time = Balance.BUFFER
		_self_cast = false
		return
	# 멈추지 않는 쇼: 쓸 수 있을 때마다 저절로 나간다
	if game.phase == Game.Phase.FIGHT and game.mods.has_flag("auto_q") and state in [State.FREE, State.ATTACK] and not away() and q_ready() and nearest_foe(position, 12.0) != null:
		buffer = &"skill_q"
		buffer_time = Balance.BUFFER
		_self_cast = true
	# 태엽 인형극: E도 쓸 수 있을 때마다 저절로 나간다
	if game.phase == Game.Phase.FIGHT and game.mods.has_flag("auto_e") and buffer == &"" and state in [State.FREE, State.ATTACK] \
			and e_cooldown <= Balance.EPS and e_time <= 0.0 and nearest_foe(position, 9.0) != null and _can_start(&"skill_e"):
		buffer = &"skill_e"
		buffer_time = Balance.BUFFER
		_self_cast = true


func _tick_timers(delta: float) -> void:
	invuln = maxf(invuln - delta, 0.0)
	fall_safe = maxf(fall_safe - delta, 0.0)
	counter_safe = maxf(counter_safe - delta, 0.0)
	dash.tick(delta)
	guard_cooldown = maxf(guard_cooldown - delta, 0.0)
	reply_wait = maxf(reply_wait - delta, 0.0)
	near_wait = maxf(near_wait - delta, 0.0)
	_tick_shield(delta)
	q_cooldown = maxf(q_cooldown - delta, 0.0)
	veil_time = maxf(veil_time - delta, 0.0)
	if q_again > 0.0:
		q_again -= delta
		if q_cooldown > 0.0:
			q_cooldown = 0.0
			q_again = 0.0
	if e_time <= 0.0:
		e_cooldown = maxf(e_cooldown - delta, 0.0)
	over_idle += delta
	if over_idle >= Balance.OVER_DECAY_DELAY and not state in [State.GUARD_WINDUP, State.GUARD_HOLD, State.E_WINDUP] and e_time <= 0.0:
		if not game.mods.has_flag("keep_over"):
			over = maxf(over - Balance.OVER_DECAY * delta, 0.0)
	if state != State.ATTACK and combo_time > 0.0:
		combo_time -= delta
		if combo_time <= Balance.EPS:
			combo_time = 0.0
			combo_next = 1


## 방패 게이지. 반격하는 사람은 쓰지 않는다
func _tick_shield(delta: float) -> void:
	if counters():
		return
	if state == State.GUARD_WINDUP or state == State.GUARD_HOLD:
		_wear(Balance.GUARD_DRAIN * delta)
		return
	guard_rest = maxf(guard_rest - delta, 0.0)
	if guard_rest > 0.0:
		return
	guard_gauge = minf(guard_gauge + Balance.GUARD_REGEN / guard_wait_scale() * delta, guard_most())
	if guard_broken and guard_gauge >= Balance.GUARD_BACK:
		guard_broken = false


## 막기의 스킬 가속은 게이지가 그만큼 빨리 차게 한다
func guard_wait_scale() -> float:
	return maxf(_m("guard_cooldown", 1.0), 0.25)


## 게이지가 닳는다. 바닥나면 방패가 밀려나고 한동안 들 수 없다
func _wear(amount: float) -> void:
	guard_rest = Balance.GUARD_REST
	guard_gauge = maxf(guard_gauge - _m("guard_wear", amount), 0.0)
	if guard_gauge > 0.0 or guard_broken:
		return
	guard_broken = true
	if state == State.GUARD_WINDUP or state == State.GUARD_HOLD:
		_leave()
		_enter(State.GUARD_RECOVER)
	game.sfx.play("break")
	say("막기가 무너졌다!", Color(1.0, 0.7, 0.45))


## 지금 막기나 반격을 쓸 수 있는가(자동 플레이와 신호가 읽는다)
func guard_ready(soon: float = 0.0) -> bool:
	return guard_cooldown <= maxf(soon, Balance.EPS) and (counters() or (not guard_broken and guard_gauge > Balance.GUARD_RAISE + 5.0))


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
		State.GUARD_WINDUP when counters():
			_channel(input)
		State.GUARD_WINDUP:
			if _done(Balance.GUARD_WINDUP):
				_enter(State.GUARD_HOLD)
		State.GUARD_HOLD when counters():
			if _done(counter_window()):
				if input.is_held(&"guard") and _may_channel():
					_enter(State.GUARD_WINDUP)
				else:
					_leave()
					_enter(State.GUARD_RECOVER)
		State.GUARD_HOLD:
			if not input.is_held(&"guard") and _done(_guard_least()):
				_leave()
				_enter(State.GUARD_RECOVER)
		State.GUARD_RECOVER:
			if _done(COUNTER_MISS if counters() else Balance.GUARD_RECOVERY):
				_enter(State.FREE)
		State.THROW_WINDUP:
			if _done(q_windup()):
				# _fire_q가 돌진 등 다른 상태로 옮기면 그대로 둔다
				_enter(State.THROW_RECOVER)
				_fire_q()
		State.THROW_RECOVER:
			if _done(q_recovery()):
				_enter(State.FREE)
		State.LEAP_RECOVER:
			if _done(leap_recovery()):
				_enter(State.FREE)
		State.E_WINDUP:
			_wind_e(input)
		State.DASH:
			if _done(Balance.DASH_TIME + Balance.DASH_RECOVERY):
				_enter(State.FREE)
				game.event("dash_end", {"pos": position, "from": dash.origin})
		State.HURT:
			if _done(Balance.HURT_STAGGER):
				_enter(State.FREE)


func _wind_e(_input: PlayerInput) -> void:
	if _done(e_windup()):
		_enter(State.FREE)
		_fire_e()
		game.event("e_start", {"pos": position})


## 바로 끝나는 E는 _fire_e 끝에서 부른다
func _spend_e(reach: float) -> void:
	e_cooldown = _m("e_cooldown", Balance.E_COOLDOWN)
	game.event("e_end", {"pos": position, "radius": reach})


## 공격이 끝나는 틱. 계속 누르고 있으면 넘친 시간을 다음 타로 넘겨 빈틈 없이 잇는다
func _end_attack(input: PlayerInput) -> void:
	var data: Dictionary = attacks()[attack_step - 1]
	var total: float = data["windup"] + data["active"] + data["recovery"]
	if not _done(total):
		return
	var carry := maxf(state_time - total, 0.0)
	combo_time = Balance.COMBO_WINDOW
	if (input.is_held(&"attack") or buffer == &"attack") and _may_attack():
		_start(&"attack")
		state_time = carry
	else:
		_enter(State.FREE)


## 탄이 떨어지는 등 공격할 수 없는 때가 있는 모험가용
func _may_attack() -> bool:
	return true


## 막기 유물은 막아 낼 때마다 나가고, 막지 않아도 기본 공격이 맞으면 REPLY_WAIT초에 한 번 나간다.
## 막으려고 공격을 멈추지 않아도 쓸모가 있게 하려는 것이다
func press_on(struck: Enemy) -> void:
	if reply_wait > Balance.EPS or struck.dead or not game.mods.listens("guard"):
		return
	reply_wait = REPLY_WAIT
	game.sham("guard", {"attacker": struck, "source": struck.position, "pos": position, "amount": 0.0, "dealt": 0.0, "near": true})


## 맞아야 나가는 유물은 공격을 대쉬로 흘려도 나간다. 잘 피하는 사람에게도 쓸모가 있게 하려는 것이다
func _near_miss(hit: Combat.Hit) -> void:
	if near_wait > Balance.EPS or not game.mods.listens("hurt"):
		return
	near_wait = NEAR_WAIT
	var foe := hit.attacker as Enemy
	game.sham("hurt", {"attacker": foe if foe != null and not foe.dead else null, "source": hit.source, "pos": position, "amount": NEAR_AMOUNT, "dealt": 0.0, "near": true})


## 지금 동작을 벗어날 때의 뒤처리
func _leave() -> void:
	if state == State.GUARD_WINDUP or state == State.GUARD_HOLD:
		guard_cooldown = _guard_wait()
	elif state == State.ATTACK:
		combo_time = Balance.COMBO_WINDOW


func _guard_wait() -> float:
	return _m("guard_cooldown", COUNTER_WAIT) if counters() else 0.0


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
			return can_again() if away() else q_ready()
		&"guard":
			return _can_guard(open)
		&"attack":
			return _may_attack() and (open or (not counters() and state == State.GUARD_HOLD and not game.input.is_held(&"guard") and _done(Balance.GUARD_RECOVERY)))
	return false


func _can_guard(open: bool) -> bool:
	return guard_cooldown <= Balance.EPS and (counters() or not guard_broken) and (open or state == State.ATTACK)


func _try_buffer(delta: float) -> void:
	if buffer == &"":
		return
	if _can_start(buffer):
		# 저절로 나가는 기술은 스스로 쓴 것으로 치지 않는다
		if buffer in [&"skill_q", &"skill_e"] and not _self_cast:
			deeds += 1
		_start(buffer)
		return
	buffer_time -= delta
	if buffer_time < -Balance.EPS:
		buffer = &""


## 좌·우클릭은 누르고 있으면 가능해지는 즉시 실행한다. 우클릭이 우선
func _try_held(input: PlayerInput) -> void:
	if input.is_held(&"guard") and _holds_guard() and _can_start(&"guard"):
		_start(&"guard")
	elif input.is_held(&"attack") and state != State.ATTACK and _can_start(&"attack"):
		_start(&"attack")


## 반격은 누를 때마다 한 번이다
func _holds_guard() -> bool:
	return not counters()


## 우클릭이 막기 대신 하는 일을 했으면 true(방패 불러들이기)
func _guard_command() -> bool:
	return false


## 지금 휘두르면 몇 번째 타격인가
func first_step() -> int:
	return combo_next


## 기본 공격을 시작하는 순간. 가까운 적을 쫓는 모험가가 방향을 고친다(net/foresight.gd도 부른다)
func _lock_on() -> void:
	pass


func _start(action: StringName) -> void:
	if buffer == action:
		buffer = &""
	if action == &"guard" and _guard_command():
		return
	_leave()
	match action:
		&"attack":
			_face_cursor()
			attack_step = first_step()
			_lock_on()
			hit_list.clear()
			_enter(State.ATTACK)
		&"guard":
			_enter(State.GUARD_HOLD if counters() else State.GUARD_WINDUP)
			_guard_began()
			if not counters():
				_wear(Balance.GUARD_RAISE)
		&"skill_q":
			if away():
				_again()
			else:
				_face_cursor()
				_guard_spent = game.input.is_held(&"guard")
				_enter(State.THROW_WINDUP)
		&"dash":
			_face_cursor()
			var dir := game.input.move_dir()
			dash.start(position, facing if dir == Vector3.ZERO else dir, game.mods)
			knock_time = 0.0
			_enter(State.DASH)
			_dashed()
			game.event("dash_start", {"pos": position, "dir": dash.velocity.normalized()})
		&"skill_e":
			_gain_over(e_over())
			game.stats["e_used"] += 1
			_enter(State.E_WINDUP)


## E를 누르는 순간 얻는 보호막
func e_over() -> float:
	return Balance.E_OVER_GAIN


## 몸을 던져 target까지 간다. 지나는 적은 damage를 받는다(0이면 스치기만)
func leap_to(target: Vector3, damage: float, speed: float = Balance.LEAP_SPEED, stops: bool = true) -> void:
	leap_target = Shapes.clamp_room(Vector3(target.x, 0, target.z), radius)
	leap_from = position
	leap_speed = speed
	leap_limit = Shapes.flat_distance(position, leap_target) / maxf(speed, 1.0) + 0.2
	leap_damage = damage
	leap_stops = stops
	facing = Shapes.flat_dir(position, leap_target, facing)
	hit_list.clear()
	knock_time = 0.0
	_enter(State.LEAP)


func _face_cursor() -> void:
	if Shapes.flat_distance(position, game.input.point) > Balance.AIM_DEADZONE:
		facing = Shapes.flat_dir(position, game.input.point, facing)


func gain_over(amount: float) -> void:
	_gain_over(amount)


func _gain_over(amount: float) -> void:
	var had := over
	over = minf(over + amount, _m("max_over", Balance.OVER_MAX))
	if game.credit != "" and game.host != null:
		game.host.tally("mend", game.credit, maxf(over - had, 0.0))
	over_idle = 0.0


## 공격의 판정 구간: 전진하며 부채꼴 안의 적을 한 번씩 때린다
func _swing(delta: float) -> void:
	var data: Dictionary = attacks()[attack_step - 1]
	var active: float = data["active"]
	var since: float = state_time - data["windup"]
	if since < -Balance.EPS:
		return
	var previous := since - delta * _swing_pace()
	# 판정 구간이 끝난 뒤
	if previous >= active - Balance.EPS:
		return
	var gained := clampf(since / active, 0.0, 1.0) - clampf(previous / active, 0.0, 1.0)
	if data["step"] > 0.0:
		position = Shapes.clamp_room(position + facing * (_m("attack_step", data["step"]) * gained), radius)
	if previous < -Balance.EPS:
		combo_next = attack_step % attacks().size() + 1
		deeds += 1
		_strike_began(data)
		veil_time = 0.0
		game.event("swing", {"pos": position, "dir": facing, "step": attack_step})
	_strike(data)


## 판정이 시작되는 순간 한 번. 쏘는 모험가는 여기서 쏜다
func _strike_began(data: Dictionary) -> void:
	# 함께할 때 내 화면에서 먼저 그린 베기는 다시 그리지 않는다
	if game.net == null or not game.net.sight.foretold(self):
		show_attack(data)


## 휘두르는 모습과 소리. 맞지 않아도 소리가 난다
func show_attack(data: Dictionary) -> void:
	_show_swing(data)
	var sound := swing_sound()
	if sound != "":
		game.sfx.play(sound, 0.0 if self == game.me.hero else 8.0)


## 지금 타격의 휘두르는 소리. 쏘거나 던지는 모험가는 쏘는 소리가 따로 있으므로 비워 둔다
func swing_sound() -> String:
	return ["swing_blade", "swing_blade2", "swing_big"][clampi(attack_step, 1, 3) - 1]


## 휘두르는 모습. 규칙은 넣지 않는다(net/foresight.gd가 먼저 부르기도 한다). 쏘는 모험가는 비워 둔다
func _show_swing(data: Dictionary) -> void:
	game.feedback.slash(position, facing, attack_step, _m("attack_range", data["range"]), _m("attack_angle", data["angle"]), tone())


## 판정 구간의 매 틱
func _strike(data: Dictionary) -> void:
	var reach := _m("attack_range", data["range"])
	var angle := _m("attack_angle", data["angle"])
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


## 몸을 던져 가는 이동: 지나는 적을 치고, 도착하거나 단단한 적에 막히면 끝난다
func _leap(delta: float) -> void:
	var gap := Shapes.flat_distance(position, leap_target)
	var step := minf(leap_speed * delta, gap)
	var dir := Shapes.flat_dir(position, leap_target, facing)
	var blocker: Enemy = null
	for enemy: Enemy in game.enemies:
		if not enemy.solid() or not leap_stops:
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
			if leap_damage > 0.0:
				game.combat.apply(enemy, leap_damage, "heavy", from, self, ["q", "leap"])
			_grazed(enemy)
	# 가장자리나 적에게 밀려 더 다가갈 수 없거나, 걸릴 시간을 넘기면 그 자리에 내린다. 아니면 영원히 달려들게 된다
	var left := Shapes.flat_distance(position, leap_target)
	if state == State.LEAP and (blocker != null or left <= Balance.EPS or left > gap - step * 0.05 or state_time > leap_limit):
		_arrive(blocker)


## 몸을 던져 지나간 길의 모습. 모험가마다 기술의 이름에 맞게 바꾼다
func _show_rush(from: Vector3, to: Vector3, width: float) -> void:
	game.feedback.along("streak", from, to, width, tone())


func _arrive(blocker: Enemy) -> void:
	if leap_damage > 0.0:
		_show_rush(leap_from, position, _m("leap_width", Balance.LEAP_WIDTH))
	_landed(blocker)
	position = Shapes.clamp_room(position, radius)
	_enter(State.LEAP_RECOVER)
	game.event("leap_end", {"pos": position, "dir": facing})


func _move(delta: float) -> void:
	var speed := _pace_of()
	if speed > 0.0:
		if not statuses.is_empty():
			speed *= Status.factor(self, "speed")
		position = Shapes.clamp_room(position + game.input.move_dir() * speed * delta, radius)
	_separate()


## 지금 상태의 걷는 속도
func _pace_of() -> float:
	match state:
		State.FREE:
			var speed := _m("move_speed", Balance.MOVE_SPEED)
			# 싸움이 끝나면 보상과 문까지 빨리 걷는다
			if game.host is RunDirector and game.phase == Game.Phase.READY:
				speed *= RunRules.STROLL
			return speed
		State.ATTACK, State.THROW_WINDUP, State.THROW_RECOVER:
			return _m("move_speed", attack_speed())
		State.GUARD_WINDUP, State.GUARD_HOLD, State.GUARD_RECOVER:
			return _m("guard_move_speed", guard_speed())
	return 0.0


## 돌진·대쉬 중이 아니면 적과 겹치지 않는다(포드는 언제나)
func _separate() -> void:
	var passing := state == State.LEAP or dash.invuln > Balance.EPS
	for enemy: Enemy in game.enemies:
		if not enemy.targetable or enemy.hollow or (passing and not enemy.solid()):
			continue
		var limit := enemy.radius + radius
		if Shapes.flat_distance(position, enemy.position) < limit:
			var away_dir := Shapes.flat_dir(enemy.position, position, -facing)
			position = Shapes.clamp_room(Vector3(enemy.position.x, 0, enemy.position.z) + away_dir * limit, radius)


func _tick_e(delta: float) -> void:
	if e_time <= 0.0:
		return
	e_time -= delta
	if e_time > Balance.EPS:
		return
	e_time = 0.0
	e_cooldown = _m("e_cooldown", Balance.E_COOLDOWN)
	_end_e()


## E가 발밑의 고리만큼 닿는 기술인가. 한 사람을 고르거나 스스로를 강하게 하는 E는 고리를 그리지 않는다
func e_area() -> bool:
	return true


## E가 이어지는 동안 쓰러지지 않는가
func _undying() -> bool:
	return false


## 상태 이상과 바닥 장판: 경직과 무적이 없다
func _drain(hit: Combat.Hit) -> Dictionary:
	if hit.tags.has("zone") and dash.invuln > Balance.EPS:
		return {"result": "ignored", "dealt": 0.0}
	var before := hp
	hp = maxf(hp - hit.amount, 1.0 if _undying() else 0.0)
	_check_death()
	return {"result": "hit", "dealt": maxf(before - hp, 0.0) if not dead else before}


## 떨어졌다가 안전한 자리로 돌아온다
func land(at: Vector3) -> void:
	_leave()
	_enter(State.FREE)
	position = at
	knock_time = 0.0
	invuln = maxf(invuln, 1.0)


## 쓰러졌다가 일어선다
func stand_up(back: float) -> void:
	dead = false
	hp = clampf(back, 1.0, max_hp())
	hitstop = 0.0
	knock_time = 0.0
	over = 0.0
	statuses.clear()
	invuln = maxf(invuln, 2.0)
	_enter(State.FREE)


func _check_death() -> void:
	if hp > 0.0:
		return
	var back := game.host.try_revive() if game.host != null else 0.0
	if back > 0.0:
		game.seat.harm.risen = true
		hp = minf(back, max_hp())
		invuln = 2.0
	else:
		dead = true
		if _guard != null:
			_guard.up = false
			_streak.emitting = false


## 막는 자세가 이 방향의 공격을 막는가
func _covers(source: Vector3) -> bool:
	var to := Shapes.flat_dir(position, source, facing)
	return facing.angle_to(to) <= deg_to_rad(guard_angle() * 0.5) + Balance.EPS


## 막는 넓이(도). 360이면 온몸
func guard_angle() -> float:
	return 360.0 if counters() else Balance.GUARD_ANGLE


## 막기 이펙트의 이름과 가짓수(GuardLook). 정령처럼 상황에 따라 바뀌는 사람은 바꾼다
func guard_look() -> Array:
	return [id, 0]


## 막기 이펙트가 도는 각도. 둘레를 도는 것이 있는 사람만 쓴다
func guard_turn() -> float:
	return 0.0


## 막아 낸 공격 하나에 닳는 게이지
func _wear_of(hit: Combat.Hit) -> float:
	return minf(hit.amount * Balance.GUARD_HIT, Balance.GUARD_HIT_MOST)


## 막는 자세로 받을 수 있는 공격인가
func _stops(hit: Combat.Hit) -> bool:
	return not hit.tags.has("unblockable")


## 막았을 때 피해를 어떻게 바꾸는가. 돌려준 사전이 비면 막지 못한 것이다
## 반격은 보호막을 주지 않는다. 보호막을 더 얻게 하는 물건을 가졌을 때만 그만큼 얻는다
func _block(hit: Combat.Hit) -> Dictionary:
	var gained := hit.amount * _m("guard_convert", 0.0 if counters() else Balance.GUARD_CONVERT)
	if gained > 0.0:
		_gain_over(gained)
	return {"result": "blocked", "dealt": 0.0}


func receive(hit: Combat.Hit) -> Dictionary:
	if out_of_sight and not dead:
		return {"result": "ignored", "dealt": 0.0}
	if hit.tags.has("status") and not dead:
		return _drain(hit)
	if dash.invuln > Balance.EPS and not dead:
		game.event("evade", {"attacker": hit.attacker, "pos": position})
		_near_miss(hit)
		_evaded(hit)
	if dead or invuln > Balance.EPS or dash.invuln > Balance.EPS or state == State.E_WINDUP or state == State.LEAP:
		return {"result": "ignored", "dealt": 0.0}
	if is_blocking() and _stops(hit) and _covers(hit.source):
		var stopped := _block(hit)
		if not stopped.is_empty():
			_blocked(hit)
			if counters() and not dead:
				_countered()
			elif not counters():
				_wear(_wear_of(hit))
			if _guard != null:
				_guard.struck(game.feedback, position, Shapes.flat_dir(position, hit.source, facing))
			return stopped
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
	hp = maxf(hp - (hit.amount - absorbed), 1.0 if _undying() else 0.0)
	var dealt := absorbed + before - hp
	invuln = _m("hurt_invuln", Balance.HURT_INVULN)
	_leave()
	_enter(State.HURT)
	_check_death()
	_was_hurt(hit, dealt)
	return {"result": "hit", "dealt": dealt}


## 대쉬의 무적으로 공격을 흘렸다
func _evaded(_hit: Combat.Hit) -> void:
	pass


## 반격 자세: 발밑의 고리가 줄어드는 동안이 받아칠 수 있는 시간이다
func _show_stance() -> void:
	var on := counters() and is_blocking()
	if on and _stance == null:
		_stance = Shapes.sector(1.0, 360.0, Color(tone().lightened(0.3), 0.95), 0.8)
		_stance.position.y = 0.07
		add_child(_stance)
	if _stance != null:
		_stance.visible = on
		if on:
			_stance.scale = Vector3.ONE * lerpf(1.55, 0.6, clampf(state_time / maxf(counter_window(), 0.01), 0.0, 1.0))


func _update_visual() -> void:
	_body.rotation.y = Shapes.yaw(facing)
	_body.visible = invuln <= 0.0 or counter_safe > 0.0 or flash > 0.0 or int(invuln / Balance.BLINK) % 2 == 0
	if veil_time > 0.0 and Engine.get_process_frames() % 3 == 0:
		_body.visible = false
	_block_arc.visible = is_blocking() and not counters()
	_show_stance()
	if _guard != null:
		_guard.up = is_blocking()
		if _guard.up:
			var look := guard_look()
			_guard.shape(look[0], deg_to_rad(guard_angle() * 0.5), look[1])
			_guard.turn = guard_turn()
	if _streak != null:
		_streak.emitting = state in [State.DASH, State.LEAP] and Look.on
	_e_ring.visible = e_area() and (e_time > 0.0 or state == State.E_WINDUP)
	if _e_ring.visible:
		var size := _m("e_radius", Balance.E_RADIUS) / Balance.E_RADIUS
		_e_ring.scale = Vector3(size, 1, size)
