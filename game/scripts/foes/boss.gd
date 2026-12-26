class_name Boss
extends Foe
## 단계와 무적이 있는 적. 공격 차례를 기다리지 않고 스스로 공격한다.
## 체력 막대가 둘 이상이면 data["bars"]에 막대마다 {hp, open, phases}를 적는다. 없으면 data 자체가 막대 하나다.

const SHIFT_TIME := 1.0

var bars: Array = []
var bar: int = 0
var next_phase: int = 0
## 단계가 바뀌는 동안의 무적
var shifting: float = 0.0
## 이 적들이 모두 쓰러질 때까지 무적
var wards: Array[Enemy] = []
## 함께할 때 부하를 부를 때까지 남은 시간
var _help_left: float = -1.0


func build() -> void:
	super.build()
	is_boss = true
	immovable = true
	bars = data.get("bars", [data])
	_open(bars[0])


func bar_height() -> float:
	return -50.0  # 머리 위 대신 화면 위의 큰 막대로 보인다


func _open(spec: Dictionary) -> void:
	next_phase = 0
	_use(spec.get("open", range(attacks.size())))


func _use(numbers: Array) -> void:
	for i in attacks.size():
		attacks[i].enabled = numbers.has(i)


func is_attacking() -> bool:
	return false


func wants_attack() -> bool:
	return false


func is_warded() -> bool:
	return not wards.is_empty()


func tick(delta: float) -> void:
	if shifting > 0.0 or is_warded():
		shifting = maxf(shifting - delta, 0.0)
		wards = wards.filter(func(e: Variant) -> bool: return is_instance_valid(e) and not e.dead)
		targetable = shifting <= Balance.EPS and wards.is_empty()
	_tick_help(delta)
	super.tick(delta)


## 셋 이상이면 때때로 그 지역의 작은 적을 부른다. 앞서 부른 것이 남아 있으면 기다린다
func _tick_help(delta: float) -> void:
	var every := game.crowd("help")
	if every <= 0.0 or dead or shifting > 0.0 or is_warded() or not game.host is RunDirector:
		return
	if _help_left < 0.0:
		_help_left = every * 0.6
	_help_left -= delta
	if _help_left > 0.0:
		return
	_help_left = every
	if game.enemies.any(func(e: Enemy) -> bool: return e != self and e.is_boss and e.serial < serial) or game.enemies.count(self) == 0 or _helpers() > 0:
		return
	var kinds := EncounterBuilder.pool((game.host as RunDirector).state.region, 2).filter(func(kind: String) -> bool: return Foes.ALL[kind]["cost"] <= 1.5 and not Foes.ALL[kind].has("builtin"))
	if kinds.is_empty():
		return
	call_around({kinds[game.fight_rng.randi_range(0, kinds.size() - 1)]: 2})


func _helpers() -> int:
	var out := 0
	for enemy in game.enemies:
		if not enemy.is_boss and not enemy.dead:
			out += 1
	return out


func behave(delta: float) -> void:
	if attack == Attack.NONE and cooldown <= 0.0 and shifting <= 0.0 and not usable().is_empty() \
			and game.sees(position) and not _other_winding():
		begin_attack()
	super.behave(delta)


## 보스가 둘일 때 예고가 동시에 시작되지 않게 한다
func _other_winding() -> bool:
	return game.enemies.any(func(e: Enemy) -> bool:
		return e != self and e.is_boss and e.attack == Attack.WINDUP and e.attack_time < 0.6)


func _phases() -> Array:
	return bars[bar].get("phases", [])


## 한 번에 큰 피해를 받아도 단계를 건너뛰지 않는다
func receive(hit: Combat.Hit) -> void:
	var phases := _phases()
	if next_phase < phases.size():
		hit.amount = minf(hit.amount, maxf(hp - max_hp * float(phases[next_phase]["at"]), 0.0))
	elif bar + 1 < bars.size():
		hit.amount = minf(hit.amount, maxf(hp - 1.0, 0.0))
	super.receive(hit)
	if dead:
		return
	if next_phase < phases.size():
		if hp <= max_hp * float(phases[next_phase]["at"]) + 0.01:
			next_phase += 1
			_shift(phases[next_phase - 1])
	elif bar + 1 < bars.size() and hp <= 1.01:
		bar += 1
		max_hp = game.world_stat("boss_hp", bars[bar].get("hp", data["hp"])) * game.crowd("boss")
		hp = max_hp
		_open(bars[bar])
		_shift(bars[bar])


func _shift(spec: Dictionary) -> void:
	cancel_attack(0.0)
	shifting = SHIFT_TIME
	targetable = false
	game.feedback.plainly(game.feedback.shockwave.bind(position, 4.0))
	game.sfx.play("shock")
	if spec.has("attacks") and spec["attacks"][0] is int:
		_use(spec["attacks"])
	speed *= spec.get("speed_mul", 1.0)
	if spec.has("summon"):
		var called := call_around(spec["summon"]) if spec.get("around", false) else call_in(spec["summon"])
		if spec.get("invuln", false):
			wards = called
	game.event_world("boss_phase", {"target": self, "phase": next_phase, "bar": bar, "pos": position})


## 방 둘레에 고르게 부른다
func call_around(kinds: Dictionary) -> Array[Enemy]:
	var names: Array[String] = []
	for title: String in kinds:
		for i in int(kinds[title]):
			names.append(title)
	var out: Array[Enemy] = []
	Reinforce.call_out(game)
	for i in names.size():
		# 둘이면 좌우로 마주 선다
		var turn := TAU * i / names.size() + (PI * 0.5 if names.size() == 2 else 0.0)
		var called := game.spawn_enemy(names[i], Shapes.clamp_room(Vector3(sin(turn) * Arena.half.x * 0.6, 0, cos(turn) * Arena.half.y * 0.6), 0.8))
		called.caller = self
		called.cooldown = 1.0 + 0.3 * i
		SpawnMark.arrive(game, called.position, false)
		out.append(called)
	return out


func react(_hit: Combat.Hit) -> void:
	pass
