class_name Boss
extends Foe
## 단계와 무적이 있는 적. 공격 차례를 기다리지 않고 스스로 공격한다.
## 체력 막대가 둘 이상이면 data["bars"]에 막대마다 {hp, open, phases}를 적는다. 없으면 data 자체가 막대 하나다.
## signs(대표 공격): {first(싸움을 시작하고 처음 나올 때까지의 초), every(그 뒤로 다시 나올 때까지), order([공격 번호, …] 차례로 돌아가며), bar(적으면 그 막대에서만 잰다)}
##   번호 대신 [번호, 번호, …]를 적으면 그것들을 쉬지 않고 이어 쓴다. 여기에 든 공격은 평소에 하나씩 써도 된다
##   때가 되면 하던 공격을 마치는 대로 쓴다. 그 전에 쓰러뜨리면 나오지 않는다. 여기에 적은 공격은 다른 때에는 쓰지 않는다
## gash(초): 대표 공격을 마치면 이만큼 빈틈이 벌어져 가만히 있고, 그동안 더 아프게 맞는다
## storm, pace(막대 자료): 그 막대부터의 곁들이는 공격과 행동의 빠르기

const SHIFT_TIME := 1.0
## 광폭화한 뒤 행동의 빠르기와 공격 사이의 쉼
const FURY_PACE := 1.05
const FURY_REST := 0.75
## 이 공격을 하는 동안에는 storm을 섞지 않는다(피할 자리가 없어진다)
const CALM: Array[String] = ["logs", "safe", "verdict", "lanes", "cage", "tide", "bloomfall", "edict", "penance", "meteors", "sextant", "bells", "torii", "twins", "beats", "sortie", "moonlit", "carouse", "trine", "airs", "antler", "sake", "gaze", "planet",
	"maw", "boulder", "rampage", "stride", "hundred", "tag", "night", "parade", "hands", "orrery", "stasis", "rewind", "spiral", "devour", "tears"]
## 빈틈에 맞는 피해의 배율
const GASH_HURT := 1.3

var bars: Array = []
var bar: int = 0
var next_phase: int = 0
## 체력이 절반이 되면 광폭화한다(단계 자료의 rage). 행동이 빨라지고, 공격마다 적어 둔 rage의 값으로 세지고, storm이 섞인다
var furious: bool = false
var _storm_left: float = 0.0
## 단계가 바뀌는 동안의 무적
var shifting: float = 0.0
## 이 적들이 모두 쓰러질 때까지 무적
var wards: Array[Enemy] = []
## 함께할 때 부하를 부를 때까지 남은 시간
var _help_left: float = -1.0
## 다음 막대로 넘어가며 각성하는 동안 남은 시간. 그동안 무적이고, 방 가운데로 돌아가 모습을 바꾼다
var awaken: float = 0.0
var _awake_spec: Dictionary = {}
var _awake_from: Vector3 = Vector3.ZERO

## 각성: 가운데로 돌아가는 시간, 모습이 바뀐 뒤 다시 싸우기까지
const AWAKE_HOME := 1.2
const AWAKE_REST := 1.3

## 저절로 줄어드는 마지막 막대(막대 자료의 drain초)를 감싼 빛의 껍질
var _husk: MeshInstance3D
## 대표 공격까지 남은 시간, 몇 번째인가, 지금 그 공격을 하는 중인가(때리기까지 했는가)
var sign_left: float = INF
var _sign: int = 0
var _acting: bool = false
var _struck: bool = false
## 이어 쓰는 대표 공격의 몇 번째인가
var _link: int = 0
var _wait: float = 0.0
var gash: float = 0.0
var _crack: MeshInstance3D = null


func build() -> void:
	super.build()
	is_boss = true
	immovable = true
	bars = data.get("bars", [data])
	# 보스 러시의 계약 '때 이른 분노'
	var early := game.world_stat("rage_early", 0.0)
	if early > 0.0:
		bars = bars.duplicate(true)
		for spec: Dictionary in bars:
			for phase: Dictionary in spec.get("phases", []):
				if phase.get("rage", false):
					phase["at"] = float(phase["at"]) + early
	_open(bars[0])
	sign_left = float(data.get("signs", {}).get("first", INF))


func bar_height() -> float:
	return -50.0  # 머리 위 대신 화면 위의 큰 막대로 보인다


## 지금 흘러야 할 음악의 단계(data/boss_music.gd의 stages에서 몇 번째인가)
func music_stage() -> int:
	return bar


func _open(spec: Dictionary) -> void:
	next_phase = 0
	_use(spec.get("open", range(attacks.size())))
	_acting = false
	if _link > 0:
		_link = 0
		_sign += 1
		sign_left = maxf(_wait, 1.0)
	pace *= float(spec.get("pace", 1.0))
	if spec.has("storm"):
		data = data.duplicate()
		data["storm"] = spec["storm"]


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
	if awaken > 0.0:
		tick_flash(delta)
		_tick_awaken(delta)
		return
	_tick_help(delta)
	super.tick(delta)
	_tick_storm(delta)
	_tick_drain(delta)
	if dead or awaken > 0.0:
		return
	if gash > 0.0:
		gash = maxf(gash - delta, 0.0)
		if gash <= 0.0:
			_shut()
	_follow_sign(delta)


## 마지막 발악: 막대가 저절로 줄고, 때리면 더 빨리 준다. 다 닳으면 쓰러진다
func _tick_drain(delta: float) -> void:
	var span: float = bars[bar].get("drain", 0.0)
	if span <= 0.0 or dead or shifting > 0.0:
		return
	hp = maxf(hp - max_hp / span * delta, 1.0)
	if _husk != null:
		_husk.scale = Vector3.ONE * lerpf(0.72, 1.0, hp / max_hp) * (1.0 + 0.03 * sin(hp * 0.05))
	if hp <= 1.0:
		var tags_list: Array[String] = ["effect"]
		game.combat.apply(self, 9999.0, "effect", position, null, tags_list)


func _wrap() -> void:
	if not Look.can_draw():
		return
	_husk = Shapes.sphere(1.0, Color(1.0, 0.86, 0.45, 0.24), Vector3(0, 1.4, 0))
	(_husk.mesh as SphereMesh).radius = radius + 1.15
	(_husk.mesh as SphereMesh).height = (radius + 1.15) * 2.0
	_husk.material_override = Shapes.material(Color(1.0, 0.86, 0.45, 0.24), true)
	_husk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_husk)
	Plume.cubes(self, 40, 0.9, radius + 0.9, Color(1.0, 0.85, 0.4), 1.0, 3.0, 0.14).gravity = Vector3(0, 1.0, 0)


## 광폭화한 뒤에는 다른 공격을 하는 동안에도 때때로 하나가 더 나온다. storm: [간격, 공격 번호]
func _tick_storm(delta: float) -> void:
	var storm: Array = data.get("storm", [])
	if not furious or storm.is_empty() or dead or shifting > 0.0 or stun > 0.0 or is_warded():
		return
	_storm_left -= delta
	if _storm_left > 0.0 or not game.sees(position) or attack != Attack.NONE and current != null and current.spec["type"] in CALM or not game.rings.is_empty():
		return
	_storm_left = storm[0]
	attacks[storm[1]].set_meta("used", true)
	attacks[storm[1]].burst()


func enrage() -> void:
	furious = true
	pace *= FURY_PACE
	data = data.duplicate()
	data["rest"] = float(data.get("rest", 0.4)) * FURY_REST
	for i in attacks.size():
		if attacks[i].spec.has("rage"):
			var old := attacks[i]
			attacks[i] = FoeAttack.make(self, old.spec.merged(old.spec["rage"], true))
			attacks[i].enabled = old.enabled
	current = null
	_storm_left = float(data.get("storm", [6.0])[0]) * 0.6
	game.clear_hostile()
	if Look.can_draw():
		var aura := Shapes.sector(radius + 0.55, 360.0, Color(1.0, 0.16, 0.12, 0.9), radius + 0.3)
		aura.position.y = 0.06
		add_child(aura)
		Plume.cubes(self, 26, 0.8, radius * 0.9, Color(1.0, 0.2, 0.12), 1.0, 3.2, 0.15).gravity = Vector3(0, 1.5, 0)


## 셋 이상이거나 보스 러시의 계약 '호위 부대'를 맺었으면 때때로 그 지역의 작은 적을 부른다. 앞서 부른 것이 남아 있으면 기다린다
func _tick_help(delta: float) -> void:
	var every := game.crowd("help")
	var escort := game.world_stat("escort", 0.0)
	if escort > 0.0:
		every = minf(every, escort) if every > 0.0 else escort
	if every <= 0.0 or not is_boss or dead or shifting > 0.0 or is_warded() or not game.host is RunDirector:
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
	if attack == Attack.NONE and cooldown <= 0.0 and sign_left > 0.0 and shifting <= 0.0 and not usable().is_empty() \
			and game.sees(position) and not _other_winding():
		begin_attack()
	super.behave(delta)


## 보스가 둘일 때 예고가 동시에 시작되지 않게 한다
func _other_winding() -> bool:
	return game.enemies.any(func(e: Enemy) -> bool:
		return e != self and e is Boss and e.attack == Attack.WINDUP and e.attack_time < 0.6)


func _phases() -> Array:
	return bars[bar].get("phases", [])


## 대표 공격의 때를 재고, 때가 되면 시작하고, 끝났는지 본다
func _follow_sign(delta: float) -> void:
	var signs: Dictionary = data.get("signs", {})
	if signs.is_empty():
		return
	var order: Array = signs["order"]
	var line: Array = order[_sign % order.size()] if order[_sign % order.size()] is Array else [order[_sign % order.size()]]
	var which := attacks[line[_link]]
	if _acting:
		if attack == Attack.NONE or current != which:
			_acting = false
			# 때려 보지도 못하고 끊겼으면 다시 한다
			if _struck and _link + 1 < line.size():
				_link += 1
				sign_left = 0.0
				return
			elif _struck:
				_sign += 1
				_link = 0
				sign_left = _wait
				_tear()
			else:
				sign_left = 0.0
		elif attack != Attack.WINDUP:
			_struck = true
	if shifting > 0.0 or is_warded() or bars[bar].has("drain") or signs.has("bar") and bar != int(signs["bar"]):
		return
	sign_left = maxf(sign_left - delta, 0.0)
	_wait = maxf(_wait - delta, 0.0)
	if sign_left > 0.0 or _acting or attack != Attack.NONE or stun > 0.0 or stagger > 0.0 or gash > 0.0 or not game.sees(position):
		return
	_acting = true
	_struck = false
	# 이어 쓰는 동안에도 다음 대표 공격까지의 시간은 첫 기술부터 잰다
	if _link == 0:
		_wait = float(signs["every"])
	sign_left = _wait
	which.set_meta("used", true)
	start_attack(which)


## 큰 공격을 마친 뒤의 빈틈
func _tear() -> void:
	var span: float = data.get("gash", 0.0)
	if span <= 0.0:
		return
	gash = span
	cooldown = maxf(cooldown, span)
	HazardCry.shout(game, "빈틈", Color(1.0, 0.88, 0.5), "지금 더 큰 피해를 줄 수 있습니다")
	game.sfx.play("break")
	if Look.can_draw():
		_crack = Shapes.sector(radius + 0.9, 360.0, Color(1.0, 0.86, 0.45, 0.85), radius + 0.55)
		_crack.position.y = 0.07
		add_child(_crack)
		Plume.cubes(self, 30, 0.8, radius * 0.9, Color(1.0, 0.86, 0.5), 1.2, 3.6, 0.15).gravity = Vector3(0, 1.4, 0)


func _shut() -> void:
	if is_instance_valid(_crack):
		_crack.queue_free()
	_crack = null


## 한 번에 큰 피해를 받아도 단계를 건너뛰지 않는다
func receive(hit: Combat.Hit) -> void:
	if gash > 0.0:
		hit.amount *= GASH_HURT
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
		next_bar()


func next_bar() -> void:
	bar += 1
	max_hp = game.world_stat("boss_hp", bars[bar].get("hp", data["hp"])) * game.crowd("boss")
	hp = max_hp
	_open(bars[bar])
	_shift(bars[bar])


func _shift(spec: Dictionary) -> void:
	cancel_attack(0.0)
	shifting = spec.get("shift", SHIFT_TIME)
	targetable = false
	game.feedback.plainly(game.feedback.shockwave.bind(position, 4.0))
	game.sfx.play("shock")
	if spec.get("rage", false):
		enrage()
	if spec.has("attacks") and spec["attacks"][0] is int:
		_use(spec["attacks"])
	speed *= spec.get("speed_mul", 1.0)
	if spec.has("awaken"):
		_begin_awaken(spec)
	for device: Dictionary in spec.get("gimmicks", []):
		game.terrain.add_gimmick(device)
	if spec.has("drain"):
		game.clear_hostile()
		_wrap()
	if spec.has("summon"):
		var called := call_around(spec["summon"]) if spec.get("around", false) else call_in(spec["summon"])
		if spec.get("invuln", false):
			wards = called
	game.event_world("boss_phase", {"target": self, "phase": next_phase, "bar": bar, "pos": position})


func _begin_awaken(spec: Dictionary) -> void:
	awaken = spec["awaken"]
	shifting = awaken
	_awake_spec = spec
	_awake_from = position
	stun = 0.0
	stagger = 0.0
	knock_time = 0.0
	game.clear_hostile()
	for enemy in game.enemies:
		if enemy.caller == self and not enemy.dead:
			enemy.dead = true
			enemy.visible = false
	if AwakenScene.wanted() and not spec.get("quiet", false):
		AwakenScene.play(game, self, awaken, spec)


func awake_home() -> Vector3:
	return game.terrain.push_out(Arena.floor.center if Arena.floor != null else Vector3.ZERO, radius)


## 가운데로 돌아가 떠오르고, 빛이 모였다가 터지며 새 모습이 된다
func _tick_awaken(delta: float) -> void:
	var total: float = _awake_spec["awaken"]
	var before := awaken
	awaken = maxf(awaken - delta, 0.0)
	var gone := total - awaken
	var home := awake_home()
	position = _awake_from.lerp(Vector3(home.x, position.y, home.z), smoothstep(0.0, AWAKE_HOME, gone))
	body.rotation.y = lerp_angle(body.rotation.y, 0.0, minf(delta * 6.0, 1.0))
	body.position.y = 0.9 * smoothstep(AWAKE_HOME * 0.6, AWAKE_HOME * 1.6, gone) * smoothstep(0.0, 0.5, awaken)
	if before > AWAKE_REST and awaken <= AWAKE_REST:
		_awake_turn()
		data = data.duplicate()
		data["sheet"] = _awake_spec.get("sheet", kind)
		body.scale = Vector3.ONE * float(_awake_spec.get("grow", 1.0)) if DotActor.sheet_for(kind, data) in [data.get("stand_in", ""), ""] else Vector3.ONE
		start_flash(Color.WHITE, 0.35)
		game.feedback.plainly(game.feedback.shockwave.bind(position, 8.0, Color(1.0, 0.85, 0.45)))
		game.feedback.shake(0.6, 0.6)
		game.sfx.play("shock")
	if awaken <= 0.0:
		body.position.y = 0.0
		# 가운데에 바위가 솟아 있었으면 비켜선다
		position = Shapes.clamp_room(position, radius)
		cooldown = 0.5


## 모습이 바뀌는 순간에 더 할 일
func _awake_turn() -> void:
	pass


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
