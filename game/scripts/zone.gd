class_name Zone
extends Node3D
## 바닥 장판, 폭탄, 함정. 예고(delay) 뒤 time 동안 interval마다 원 안을 때린다.
## spec: radius, damage, delay, time(0이면 한 번), interval, cycle(>0이면 그만큼 쉬고 되풀이),
##       roam(터질 때마다 다른 자리로 옮김), foes(적을 때림), stun(때린 적을 이만큼 기절시킴. 보스는 빼고), from(막을 때의 방향. 없으면 장판의 자리), lisha(리샤를 때림), tags, status{id,power}, color, attacker, then(끝날 때 생기는 다음 장판 spec),
##       wide(고인 동안 이 크기까지 넓어짐), line(유물의 효과로 터짐), struck(사람이 맞을 때마다 부름), near(지뢰: 사람이 이만큼 다가올 때까지 기다렸다가 delay를 센다), life(지뢰가 저절로 꺼지기까지)

## 고여 있는 장판은 너그럽다. 몸의 가운데가 이만큼 안으로 들어가 이만큼 서 있어야 다친다. 막 터지는 순간은 가장자리를 스친 것을 봐준다
const TOE := 0.2
const STAND := 0.3
const GRAZE := 0.35

var game: Game
## 깔아 놓은 사람(적이 깐 것은 그때 노리던 사람). 적에게 주는 피해는 이 사람의 유물을 따른다
var by: Seat
var spec: Dictionary = {}
var radius: float = 1.0
var delay: float = 0.0
var left: float = 0.0
var beat: float = 0.0
var done: bool = false
## 아직 아무도 밟지 않은 지뢰
var waiting: bool = false
## 이 장판을 깐 효과(main.gd의 credit)
var credit: String = ""
var _life: float = 0.0
## 모험가 id → 이 장판 안에 서 있은 시간
var _stood: Dictionary = {}
## 이번에 고이고 나서 처음 때리는가
var _first: bool = true
var _mine: MeshInstance3D
var _outline: MeshInstance3D
var _fill: MeshInstance3D
## 터질 때 솟는 불길이나 물기둥(spec의 plume이 색)
var _plume: Plume
var _plume_time: float = 0.0
## 불길이 솟는 자리의 격자나 틈, 날아오는 폭탄. 화면이 있을 때만 만든다
var _vent: Vent
var _lob: Lob
var _flight: float = 1.0
## 남아 있는 장판에서 피어오르는 조각
var _haze: CPUParticles3D
var _leaving: bool = false
## 누구의 어느 공격인가 [이름, 공격]
var cause: Array = []


static func _kinds(of: Dictionary) -> Array[String]:
	var out: Array[String] = []
	out.assign(of.get("tags", []))
	return out


func setup(owner_game: Game, at: Vector3, new_spec: Dictionary) -> void:
	game = owner_game
	by = game.seat
	credit = game.credit
	spec = new_spec
	if spec.get("lisha", false):
		cause = Harm.label(game.cause, spec["attacker"] if is_instance_valid(spec.get("attacker")) else null, _kinds(spec))
	position = Vector3(at.x, 0, at.z)
	radius = spec.get("radius", 1.5)
	delay = spec.get("delay", 0.0)
	left = spec.get("time", 0.0)
	waiting = spec.has("near")
	_life = spec.get("life", 8.0)
	var color: Color = spec.get("color", Color(0.7, 0.2, 1.0))
	if waiting:
		_mine = Shapes.cylinder(0.3, 0.16, color.lerp(Color(0.2, 0.2, 0.26), 0.6), Vector3(0, 0.1, 0))
		_mine.add_child(Shapes.sphere(0.11, color.lightened(0.4), Vector3(0, 0.12, 0)))
		add_child(_mine)
	# 적의 공격은 다른 예고와 같은 모습으로, 우리 편의 장판은 조용하게
	if spec.get("lisha", false) and delay > 0.0:
		_outline = Warn.area(radius, 360.0, color, false)
		_fill = Warn.area(radius, 360.0, color, true)
	else:
		# 우리 편의 장판은 속이 비쳐 보이고 테만 또렷하다. 밟으면 다치는 것과 헷갈리지 않는다
		var ours: bool = spec.get("foes", false) and not spec.get("lisha", false) and Look.can_draw()
		_outline = Shapes.sector(radius, 360.0, Color(color, 0.8), maxf(radius - 0.09, 0.0)) if ours else Shapes.sector(radius, 360.0, Color(color, 0.22))
		_fill = Shapes.sector(radius, 360.0, Color(color, 0.2 if ours else 0.5))
		_fill.position.y = 0.05
	add_child(_outline)
	add_child(_fill)
	if spec.has("plume"):
		_plume = Plume.new()
		add_child(_plume)
		_plume.setup(radius, spec["plume"])
	if Look.can_draw():
		_dress(color)
	_show()


func _dress(color: Color) -> void:
	if spec.has("plume") and not spec.get("bare", false):
		_vent = Vent.new()
		add_child(_vent)
		_vent.setup(radius, spec["plume"], spec.get("roam", false))
	elif not waiting and "bomb" in spec.get("tags", []) and delay > 0.0 and is_instance_valid(spec.get("attacker")):
		_flight = delay
		_lob = Lob.new()
		add_child(_lob)
		_lob.setup((spec["attacker"] as Node3D).position - position, radius, color)
	if spec.has("taste"):
		_garnish(spec["taste"])
	if spec.has("light"):
		# 터지기 전에는 빛알이 가운데로 모여든다
		_haze = Plume.cubes(self, 14, 0.55, radius, spec["light"], 0.1, 0.4, 0.13)
		_haze.gravity = Vector3(0, 1.2, 0)
		_haze.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
		_haze.emission_ring_axis = Vector3.UP
		_haze.emission_ring_height = 0.1
		_haze.emission_ring_radius = radius
		_haze.emission_ring_inner_radius = radius * 0.8
		_haze.radial_accel_min = -radius * 9.0
		_haze.radial_accel_max = -radius * 6.0
	elif not spec.has("plume") and spec.get("time", 0.0) > 0.0:
		_haze = Plume.cubes(self, clampi(int(radius * radius * 5.0), 8, 36), 0.8, radius * 0.8, color, 0.5, 1.4, 0.12)
		_haze.gravity = Vector3.ZERO
		_haze.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
		_haze.emission_ring_axis = Vector3.UP
		_haze.emission_ring_height = 0.1
		_haze.emission_ring_radius = radius * 0.9
		_haze.emission_ring_inner_radius = 0.0
		_haze.emitting = false


## 플로레인의 장판: 그 맛의 재료가 바닥에 흩어져 있다
func _garnish(taste: String) -> void:
	for i in clampi(int(radius * radius * 1.3), 3, 14):
		var bit: Node3D
		match taste:
			"spicy":
				bit = Voxel.solid("pepper", [i % 2])
			"sweet":
				bit = Voxel.solid("bubble", [0.12, Color(1.0, 0.82, 0.35)])
			_:
				bit = Voxel.solid("leaf", [i % 2])
		var turn := i * 2.39996
		bit.position = Vector3(sin(turn), 0, cos(turn)) * radius * 0.88 * sqrt((i + 0.5) / clampi(int(radius * radius * 1.3), 3, 14)) + Vector3(0, 0.14, 0)
		bit.rotation = Vector3(-0.9, turn, 0.3)
		bit.scale = Vector3.ONE * 0.95
		add_child(bit)


## 누가 다가왔는가
func _tick_mine(delta: float) -> void:
	_life -= delta
	_mine.scale = Vector3.ONE * (1.0 + 0.12 * sin(_life * 7.0))
	if game.standing().any(func(who: Seat) -> bool: return Shapes.flat_distance(who.hero.position, position) <= float(spec["near"]) + who.hero.radius):
		waiting = false
		game.sfx.play("cue")
	elif _life <= 0.0:
		done = true


func tick(delta: float) -> void:
	if waiting:
		_tick_mine(delta)
		return
	if _haze != null:
		_haze.emitting = (delay > 0.12 if spec.has("light") else delay <= Balance.EPS and left > 0.0) and Look.on
	if _plume != null:
		_plume_time = maxf(_plume_time - delta, 0.0)
		_plume.tick(delta, _fill.visible and delay > Balance.EPS)
	if _leaving and _plume_time <= 0.0:
		# 다음에 터질 자리를 미리 보여 준다
		_leaving = false
		position = game.terrain.free_spot(radius, position, [], not spec.get("wet", false))
	if delay > Balance.EPS:
		delay -= delta
		_show()
		if delay > Balance.EPS:
			return
		delta = 0.0
		beat = 0.0
		_first = true
	if spec.has("wide") and left > 0.0:
		# 고인 독은 앞의 60% 동안 점점 넓어진다
		radius = lerpf(spec["radius"], spec["wide"], clampf((1.0 - left / float(spec["time"])) / 0.6, 0.0, 1.0))
		for mark: MeshInstance3D in [_outline, _fill]:
			mark.scale = Vector3(1, 1, 1) * (radius / float(spec["radius"]))
	if spec.get("lisha", false) and left > 0.0:
		game.each(_stand.bind(delta))
	left -= delta
	beat -= delta
	if beat <= Balance.EPS:
		beat += spec.get("interval", 0.5)
		_pulse()
	if left > Balance.EPS:
		return
	if spec.get("cycle", 0.0) > 0.0:
		delay = spec["cycle"]
		_leaving = spec.get("roam", false)
		left = spec.get("time", 0.0)
	else:
		done = true
		if spec.has("then"):
			game.add_zone(position, spec["then"])


func _show() -> void:
	# 함정은 터지기 0.8초 전부터 차오른다
	var warn: float = minf(spec.get("warn", 0.8), maxf(spec.get("cycle", spec.get("delay", 0.8)), 0.01))
	var ratio := 1.0 if delay <= 0.0 else 1.0 - clampf(delay / warn, 0.0, 1.0)
	# hollow: 터진 뒤의 모습은 깐 쪽이 따로 그린다
	_fill.visible = ratio > 0.0 and not waiting and not (delay <= Balance.EPS and spec.get("hollow", false))
	if _vent != null:
		_vent.heat(ratio if delay > 0.0 else 1.0)
	if _lob != null:
		_lob.fly(1.0 - clampf(delay / _flight, 0.0, 1.0))
	# 막을 수 없는 공격과 같은 신호: 터지기 직전에 하얗게 빛난다
	_fill.material_overlay = FoeAttack.glow() if spec.get("lisha", false) and delay > 0.0 and delay <= FoeAttack.PURPLE_CUE else null
	_fill.scale = Vector3(maxf(ratio, 0.01), 1, maxf(ratio, 0.01))


func _pulse() -> void:
	_plume_time = Plume.TIME
	if _mine != null:
		_mine.visible = false
		if Voxel.ready():
			game.feedback.burst(position, radius * 0.5, spec.get("color", Color.WHITE))
	if _plume != null:
		_plume.burst()
	if spec.has("line"):
		RelicFx.area(game.feedback, spec["line"], position, radius)
	if _lob != null:
		_lob.queue_free()
		_lob = null
		if Voxel.ready():
			game.feedback.burst(position, radius * 0.5, spec.get("color", Color.WHITE))
		Plume.scatter(game, position + Vector3(0, 0.2, 0), 34, radius * 0.35, spec.get("color", Color.WHITE), radius * 5.5, 0.24)
	elif spec.has("light"):
		if Voxel.ready():
			_shine(spec["light"])
	elif _mine == null and _plume == null and spec.get("lisha", false) and spec.get("time", 0.0) <= 0.0 and Voxel.ready():
		# 날아오는 것도 솟는 것도 없는 공격은 터지는 모습이라도 보인다
		game.feedback.area(position, radius, spec.get("color", Color.WHITE))
		Plume.scatter(game, position + Vector3(0, 0.2, 0), 18, radius * 0.4, spec.get("color", Color.WHITE), radius * 4.0, 0.18)
	var tags: Array[String] = []
	tags.assign(spec.get("tags", ["unblockable"]))
	var damage: float = spec.get("damage", 0.0)
	var status: Dictionary = spec.get("status", {})
	var attacker: Variant = spec.get("attacker")
	var from: Object = attacker if is_instance_valid(attacker) else null
	if spec.get("lisha", false):
		game.each(_scald.bind(damage, status, from, tags, _first and spec.get("delay", 0.0) > 0.0 or float(spec.get("time", 0.0)) <= 0.0))
	_first = false
	if not spec.get("foes", false):
		return
	var hurt := damage
	if tags.has("trap"):
		hurt = game.world_stat("trap_damage", damage)
	for enemy: Enemy in game.enemies.duplicate():
		if enemy.targetable and Shapes.flat_distance(position, enemy.position) <= radius + enemy.radius:
			var hit_tags: Array[String] = ["effect"]
			hit_tags.append_array(tags)
			game.combat.apply(enemy, hurt, "effect", position, null, hit_tags)
			if not status.is_empty():
				Status.add(game, enemy, status["id"], status["power"])
			if spec.has("stun") and not enemy.dead and not enemy.is_boss:
				enemy.cancel_attack(0.6)
				enemy.stun = maxf(enemy.stun, spec["stun"])
			if spec.get("wet", false) and not enemy.dead:
				Status.soak(enemy)


## 빛이 터진다: 하늘로 뻗는 빛줄기와, 바닥을 따라 퍼지는 여덟 갈래 빛살
func _shine(tone: Color) -> void:
	game.feedback.bloom("radiance", position, radius, tone, [], 0.55)
	game.feedback.bloom("stars", position, radius * 1.1, Color(1.0, 1.0, 0.94), [], 0.6)
	game.feedback.flare(position + Vector3(0, 1.0, 0), tone, radius * 3.4, 3.2)


## 이 장판 안에 서 있은 시간을 센다. 벗어나면 금세 준다
func _stand(delta: float) -> void:
	var id := game.hero.get_instance_id()
	var inside := Shapes.flat_distance(position, game.hero.position) <= radius - TOE and not game.hero.state in [Hero.State.DASH, Hero.State.LEAP]
	_stood[id] = clampf(float(_stood.get(id, 0.0)) + (delta if inside else -2.0 * delta), 0.0, STAND + 0.2)


## 원 안에 선 모험가를 때린다. burst는 막 터지는 순간이라 서 있은 시간을 묻지 않는다
func _scald(damage: float, status: Dictionary, from: Object, tags: Array[String], burst: bool = true) -> void:
	if Shapes.flat_distance(position, game.hero.position) > (radius + game.hero.radius * GRAZE if burst else radius - TOE):
		return
	if not burst and float(_stood.get(game.hero.get_instance_id(), 0.0)) < STAND:
		return
	var fight := game
	# 결과는 조금 뒤에 정해질 수 있고 그때 이 장판은 이미 없을 수 있다. 장판의 것을 쓰지 않는다
	var struck: Callable = spec.get("struck", Callable())
	game.combat.apply(game.hero, damage, "hurt", spec.get("from", position), from, tags, func(result: String) -> void:
		if result == "hit" and struck.is_valid():
			struck.call()
		if result != "ignored" and not status.is_empty():
			Status.add(fight, fight.hero, status["id"], status["power"]))
	if spec.get("wet", false):
		Status.soak(game.hero)
