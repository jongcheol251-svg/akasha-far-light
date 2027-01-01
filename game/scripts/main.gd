class_name Game
extends Node3D
## 전투 한 칸의 갱신 순서. 모든 규칙 갱신은 tick 하나에서 정해진 순서로 한다.
## host가 없으면 물결 3번의 기준 전투(재미 기준을 재는 시험 전용), 있으면 host(한 판의 진행자, 탐사선, 훈련장)가 흐름을 정한다.

enum Phase { READY, STARTING, FIGHT, ENDING, RESULT }

var phase: Phase = Phase.READY
var phase_time: float = 0.0
var won: bool = false
var paused: bool = false
var tick_count: int = 0
var stats: Dictionary = {}

## 일행의 자리. 혼자면 하나다. 첫 자리가 방장이다
var seats: Array[Seat] = [Seat.new()]
## 이 화면의 사람
var me: Seat = seats[0]
## 지금 차례인 사람. take로만 바꾼다
var seat: Seat = seats[0]
var input: PlayerInput:
	get:
		return seat.input
var combat: Combat
var turns: Turns
var waves: Waves
var camera_rig: CameraRig
var feedback: Feedback
var sfx: Sfx
## 지금 차례인 사람의 모험가
var hero: Hero:
	get:
		return seat.hero
## 자동 플레이와 예전 시험이 쓰는 이름. hero와 같다
var lisha: Hero:
	get:
		return hero
var shield: Shield:
	get:
		return seat.shield
var hud: Hud
var enemies: Array[Enemy] = []
var projectiles: Array[Projectile] = []
var rings: Array[ShockRing] = []

## 기준 전투에서는 비어 있다
var host: RoomHost = null
## 인터넷으로 함께하는 탐사(net/shared_run.gd). 있으면 한 틱씩 그쪽이 부르고, 멈춤과 선택 화면은 내 화면에만 있다
var net: SharedRun = null
## 손님의 화면에서 내 모험가를 앞서 보여 주는 만큼(net/foresight.gd). 카메라도 따라간다
var lead: Vector3 = Vector3.ZERO
var mods: Mods:
	get:
		return seat.mods
	set(value):
		seat.mods = value
var zones: Array[Zone] = []
## 맵 전체 공격이 올 때의 안전지대
var shelters: Shelters = Shelters.new(self)
## 지금 일하는 효과("relic:storm_attack"). 장판과 상태 이상도 이것을 이어받아, 결산에서 누가 낸 피해인지 안다
var credit: String = ""
## 지금 다치게 할 수 있는 것: 움직이는 적 하나 또는 [이름, 공격]. 탄과 장판과 고리는 태어날 때 이것을 이어받아, 쓰러졌을 때 누구의 공격이었는지 안다(run/harm.gd)
var cause: Variant = []
## 쓰러진 동안 대신 보고 있는 사람. 내 화면에만 있고 규칙에는 쓰지 않는다
var eyes: Seat = null
var props: Array[Prop] = []
## 준 피해의 숫자
var numbers: DamagePops
var focus_prop: Prop:
	get:
		return seat.focus_prop
	set(value):
		seat.focus_prop = value
## 적의 공격 선택 등 전투 안의 난수(한 판에서는 구역마다 시드가 정해진다)
var fight_rng := RandomNumberGenerator.new()
## 이 구역에서 나타난 적의 수. 적마다 차례대로 번호를 준다
var _born: int = 0
## 선택 화면이 열려 전투가 멈췄다
var frozen: bool = false
## 있으면 '종료' 단추가 게임을 끄는 대신 부른다
var on_quit: Callable = Callable()
## 일시정지 창에서 다른 화면을 여는 함수("log" 또는 "settings"). 앱이 넣는다
var on_menu: Callable = Callable()
var room_root: Node3D
var terrain: Terrain
## 2.5D 화면. 화면이 없는 시험에서는 비어 있다
var stage: Stage = null
var world: WorldEnvironment
var sun: DirectionalLight3D


func _ready() -> void:
	combat = Combat.new(self)
	numbers = DamagePops.new()
	turns = Turns.new(self)
	waves = Waves.new(self)
	# 앞서 하던 판의 방 모양이 남아 있을 수 있다
	Arena.reset()
	_build_world()
	terrain = Terrain.new()
	terrain.game = self
	add_child(terrain)
	_build_room({"device": host == null})
	camera_rig = CameraRig.new()
	add_child(camera_rig)
	camera_rig.setup()
	feedback = Feedback.new()
	feedback.camera_rig = camera_rig
	feedback.game = self
	add_child(feedback)
	sfx = Sfx.new()
	add_child(sfx)
	for who in seats:
		seat_person(who)
	take(me)
	Words.hero = hero.id
	hud = Hud.new()
	add_child(hud)
	hud.setup(self)
	if Look.can_draw():
		stage = Stage.new()
		add_child(stage)
		stage.setup(self)
	restart()


## 자리에 모험가를 세운다
func seat_person(who: Seat) -> void:
	var was := seat
	take(who)
	who.hero = Heroes.make(host.hero_id() if host != null else "lisha")
	add_child(hero)
	who.shield = Shield.new()
	add_child(shield)
	hero.setup(self)
	shield.setup(self)
	# 방패는 리샤만 쓴다
	shield.visible = hero is Lisha
	if was.hero != null:
		take(was)


func _build_room(layout: Dictionary) -> void:
	if room_root != null:
		room_root.queue_free()
	room_root = Node3D.new()
	add_child(room_root)
	var half := Arena.half
	var floor_color: Color = layout.get("color", Color(0.2, 0.23, 0.28))
	var line := floor_color.lightened(0.1)
	if Arena.floor != null:
		RoomView.build(room_root, Arena.floor, floor_color, line, layout.get("sea", false))
		terrain.build(layout.get("patches", []), layout.get("terrain_seed", 0), layout.get("gimmicks", []))
		return
	room_root.add_child(Shapes.box(Vector3(half.x * 2, 0.2, half.y * 2), floor_color, Vector3(0, -0.1, 0)))
	# 거리감을 위한 바닥 선
	var columns := int((half.x - 0.5) / 2.0)
	var rows := int((half.y - 0.5) / 2.0)
	for i in range(-columns, columns + 1):
		room_root.add_child(Shapes.box(Vector3(0.03, 0.01, half.y * 2), line, Vector3(i * 2.0, 0.005, 0)))
	for i in range(-rows, rows + 1):
		room_root.add_child(Shapes.box(Vector3(half.x * 2, 0.01, 0.03), line, Vector3(0, 0.005, i * 2.0)))
	var wall := Color(0.42, 0.45, 0.52)
	room_root.add_child(Shapes.box(Vector3(half.x * 2 + 1, 1.2, 0.5), wall, Vector3(0, 0.6, -half.y - 0.25)))
	room_root.add_child(Shapes.box(Vector3(half.x * 2 + 1, 0.4, 0.5), wall, Vector3(0, 0.2, half.y + 0.25)))
	room_root.add_child(Shapes.box(Vector3(0.5, 1.2, half.y * 2), wall, Vector3(-half.x - 0.25, 0.6, 0)))
	room_root.add_child(Shapes.box(Vector3(0.5, 1.2, half.y * 2), wall, Vector3(half.x + 0.25, 0.6, 0)))
	if Arena.cut > 0.0:
		for corner: Vector2 in [Vector2(1, 1), Vector2(1, -1), Vector2(-1, 1), Vector2(-1, -1)]:
			var block := Shapes.box(Vector3(Arena.cut * sqrt(2.0), 0.5, 0.5), wall,
				Vector3(corner.x * (half.x - Arena.cut * 0.5 + 0.17), 0.25, corner.y * (half.y - Arena.cut * 0.5 + 0.17)))
			block.rotation.y = corner.x * corner.y * PI * 0.25
			room_root.add_child(block)
	terrain.build(layout.get("patches", []), layout.get("terrain_seed", 0), layout.get("gimmicks", []))
	if layout.get("device", false):
		room_root.add_child(Shapes.box(Vector3(1.0, 0.8, 1.0), Color(0.2, 0.7, 0.65), Balance.DEVICE_POS + Vector3(0, 0.4, 0)))


func _build_world() -> void:
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-60, 30, 0)
	add_child(sun)
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.05, 0.06, 0.09)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.6, 0.6, 0.7)
	environment.ambient_light_energy = 0.6
	world = WorldEnvironment.new()
	world.environment = environment
	add_child(world)


func _clear_field() -> void:
	for enemy in enemies:
		enemy.queue_free()
	enemies.clear()
	for shot in projectiles:
		shot.queue_free()
	projectiles.clear()
	for ring in rings:
		ring.queue_free()
	rings.clear()
	for zone in zones:
		zone.queue_free()
	zones.clear()
	for prop in props:
		prop.queue_free()
	props.clear()
	for who in seats:
		who.focus_prop = null
		who.late.clear()
		who.input.release_all()
	waves.reset()
	turns.reset()
	feedback.reset()
	sfx.stop_all()


## 적이 남긴 공격(탄, 고리, 장판, 바닥의 예고)을 모두 지운다
func clear_hostile() -> void:
	for shot in projectiles:
		shot.queue_free()
	projectiles.clear()
	for ring in rings:
		ring.queue_free()
	rings.clear()
	shelters.clear()
	for zone: Zone in zones.duplicate():
		if zone.spec.get("lisha", false):
			zones.erase(zone)
			zone.queue_free()
	for who in seats:
		who.late.clear()


## host가 새 구역을 연다. layout: half, cut, pillars, color, start
func load_room(layout: Dictionary) -> void:
	numbers.clear()
	_clear_field()
	Arena.use(layout)
	_build_room(layout)
	phase = Phase.READY
	phase_time = 0.0
	_born = 0
	for i in seats.size():
		take(seats[i])
		# 함께면 나란히 선다
		var aside := Vector3((i - (seats.size() - 1) * 0.5) * MATE_GAP, 0, 0)
		hero.enter(Shapes.clamp_room(layout.get("start", Balance.LISHA_START) + aside, hero.radius))
		shield.reset()
		seat.focus = hero.position
		seat.raised = 0.0
		seat.harm.next_room(hero.hp, hero.max_hp())
	take(seats[0])
	eyes = null
	if stage != null:
		stage.open_room()
	camera_rig.reset(me.hero.position)


func add_prop(at: Vector3, spec: Dictionary) -> Prop:
	var prop := Prop.new()
	add_child(prop)
	prop.setup(at, spec)
	props.append(prop)
	return prop


func add_zone(at: Vector3, spec: Dictionary) -> Zone:
	var zone := Zone.new()
	add_child(zone)
	zone.setup(self, at, spec)
	zones.append(zone)
	return zone


## 보정이나 진행자가 전투의 사건을 볼 필요가 있는가. 훈련실은 false
func is_watched() -> bool:
	return host != null or not mods.entries.is_empty()


# --- 일행 ---

const MATE_GAP := 1.5
## 적이 노릴 사람을 다시 고르는 간격(초)과, 이미 노리는 적 하나마다 멀게 치는 거리, 노리던 사람을 가깝게 치는 거리
const RETHINK := 0.8
const CROWD := 1.6
const LOYAL := 2.0


## 차례를 바꾼다. 이 뒤로 game.hero, game.mods, game.input은 이 사람의 것이다
func take(who: Seat) -> void:
	if who == seat:
		return
	seat = who
	if feedback != null:
		feedback.mine = who == me
	if host != null:
		host.turn(who)


func seat_of(who: Hero) -> Seat:
	for item in seats:
		if item.hero == who:
			return item
	return seat


## 서 있는 사람들. 혼자면 언제나 그 한 사람이다
func standing() -> Array[Seat]:
	return seats if seats.size() == 1 else seats.filter(func(s: Seat) -> bool: return not s.hero.dead)


## 서 있는 사람마다 차례를 주고 부른다. 넓은 공격이 일행 모두를 살필 때 쓴다
func each(work: Callable) -> void:
	if seats.size() == 1:
		work.call()
		return
	var was := seat
	for who in standing():
		take(who)
		work.call()
	take(was)


## 화면에 비출 사람: 쓰러진 동안 고른 사람, 아니면 나
func eye() -> Seat:
	return eyes if eyes != null and me.is_down() and eyes in others() else me


## 화면을 볼 수 있는 다른 사람들. 자리의 차례가 곧 누를 번호다
func others() -> Array[Seat]:
	return seats.filter(func(s: Seat) -> bool: return s != me and not s.away and s.hero != null)


## 쓰러진 동안 숫자 키(게임패드는 LB와 RB)로 다른 사람의 화면을 본다
func _look_over(event: InputEvent) -> bool:
	if seats.size() < 2 or not me.is_down() or phase == Phase.ENDING or phase == Phase.RESULT or not event.is_pressed() or event.is_echo():
		return false
	var list := others()
	if event is InputEventKey:
		var code := (event as InputEventKey).physical_keycode
		var at := code - KEY_1 if code >= KEY_1 and code <= KEY_9 else code - KEY_KP_1
		if at < 0 or at >= list.size():
			return false
		eyes = list[at] if eye() != list[at] else null
		return true
	if event is InputEventJoypadButton:
		var way := {JOY_BUTTON_LEFT_SHOULDER: -1, JOY_BUTTON_RIGHT_SHOULDER: 1}.get((event as InputEventJoypadButton).button_index, 0) as int
		if way == 0 or list.is_empty():
			return false
		# 내 자리도 차례에 넣어 돈다
		var next := posmod(list.find(eye()) + 1 + way, list.size() + 1)
		eyes = null if next == 0 else list[next - 1]
		return true
	return false


## 모두 쓰러졌는가
func all_down() -> bool:
	return seats.all(func(s: Seat) -> bool: return s.hero.dead)


## 숨은 모험가는 적의 차례 동안 분신의 자리에 있는 것으로 친다. 진짜 자리를 돌려준다
func _hide() -> Dictionary:
	var real := {}
	for who in seats:
		var at := who.hero.veiled()
		if at != Vector3.INF and not who.hero.dead:
			real[who] = who.hero.position
			who.hero.position = at
			who.hero.out_of_sight = true
	return real


## 적의 차례: 그 적이 노리는 사람으로 바꾼다
func face(enemy: Enemy) -> void:
	if seats.size() > 1:
		if enemy.rethink <= tick_count or enemy.prey == null or enemy.prey.hero.dead:
			_pick_prey(enemy)
		take(enemy.prey)


## 가까운 사람을 노리되, 이미 몰린 사람은 멀게 친다. 도발하면 그 사람만 본다. 공격하는 도중에는 바꾸지 않는다
func _pick_prey(enemy: Enemy) -> void:
	var before := enemy.prey
	var alive := standing()
	if alive.is_empty():
		enemy.prey = before if before != null else seats[0]
		return
	enemy.rethink = tick_count + int(RETHINK * 60.0)
	if before != null and not before.hero.dead:
		if enemy.attack != Enemy.Attack.NONE:
			return
	if enemy.taunt > 0.0 and enemy.taunter in alive:
		enemy.prey = enemy.taunter
	else:
		var best := INF
		for who in alive:
			var away := Shapes.flat_distance(enemy.position, who.hero.position) - (LOYAL if who == before else 0.0)
			for other in enemies:
				away += CROWD if other != enemy and not other.dead and other.prey == who else 0.0
			if away < best:
				best = away
				enemy.prey = who
	if enemy.prey != before:
		enemy.forget_route()


## 적과 방을 바꾸는 수치: 방장의 것에 나머지 사람의 계약을 곱한다
func world_stat(title: String, base: float, ctx: Dictionary = {}) -> float:
	var out := seats[0].mods.stat(title, base, ctx)
	for i in range(1, seats.size()):
		out *= seats[i].mods.stat(title, 1.0, ctx) / float(seats[i].mods.scale.get(title, 1.0))
	if host is RunDirector:
		out *= Rush.hard((host as RunDirector).state, title)
	return out


## 인원에 따라 적의 체력이나 수에 곱하는 값
func crowd(what: String) -> float:
	var people := 0
	for who in seats:
		if not who.away:
			people += 1
	return Party.scales[clampi(people, 1, Party.MOST)][what]


## 지금 차례인 사람의 화면 안인가. 적은 노리는 사람의 화면 안에서만 공격을 시작한다
func sees(point: Vector3) -> bool:
	# 함께면 창의 크기나 화면 설정과 상관없이 누구에게나 같은 넓이로 본다
	return camera_rig.is_on_screen(point) if seats.size() == 1 and net == null else CameraRig.covers(point, seat.focus)


## 방 전체의 사건. 사람마다 자기 유물이 듣는다
func event_all(title: String, make: Callable) -> void:
	var was := seat
	for who in seats:
		take(who)
		event(title, make.call())
	take(was)


## 적이 나타나는 일처럼 방장의 계약만 듣는 사건
func event_world(title: String, ctx: Dictionary) -> void:
	var was := seat
	take(seats[0])
	event(title, ctx)
	take(was)


## 사건을 진행자와 보정에 알린다. 이름은 README의 목록
func event(title: String, ctx: Dictionary) -> void:
	if not is_watched():
		return
	ctx["game"] = self
	if host != null:
		host.notify(title, ctx)
	var painter := feedback.by
	feedback.by = seat
	mods.emit(title, ctx)
	feedback.by = painter


## 정말로 일어난 것은 아니지만 일어난 셈 치는 사건. 유물과 공명만 듣고 진행자(도전 목표와 기록)에게는 알리지 않는다
func sham(title: String, ctx: Dictionary) -> void:
	ctx["game"] = self
	ctx["sham"] = true
	var painter := feedback.by
	feedback.by = seat
	mods.emit(title, ctx)
	feedback.by = painter


func set_frozen(value: bool) -> void:
	frozen = value
	if net != null:
		net.rest_keys(not value and not paused)
		return
	for who in seats:
		who.input.release_all()
	if not value:
		input.sync_held()


## 전부 초기화해 시작 상태로
func restart() -> void:
	if host == null:
		Arena.reset()
	_clear_field()
	stats = {"time": 0.0, "wave": 0, "taken": 0.0, "blocked": 0.0, "e_used": 0}
	phase = Phase.READY
	phase_time = 0.0
	won = false
	for who in seats:
		take(who)
		hero.reset()
		shield.reset()
	take(me)
	camera_rig.reset(hero.position)
	hud.result_panel.visible = false
	set_paused(false)


func set_paused(value: bool) -> void:
	paused = value
	if net != null:
		net.rest_keys(not value and not frozen)
	else:
		input.release_all()
		if not value:
			input.sync_held()
	hud.pause_panel.visible = value
	if value:
		hud.pause_focus.grab_focus()


func quit_game() -> void:
	if on_quit.is_valid():
		on_quit.call()
	else:
		get_tree().quit()


func _unhandled_input(input_event: InputEvent) -> void:
	if frozen:
		return
	if input_event.is_action_pressed(&"pause"):
		# 쓰러진 뒤에 멈추고 나가면 그 결과가 저장되지 않으므로 막는다
		if phase != Phase.RESULT and phase != Phase.ENDING:
			set_paused(not paused)
	elif paused and input_event is InputEventJoypadButton and input_event.is_action_pressed(&"ui_cancel"):
		set_paused(false)
	elif not paused and _look_over(input_event):
		get_viewport().set_input_as_handled()
	elif not paused and phase != Phase.RESULT:
		(net.keys if net != null else input).handle(input_event)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		if net != null:
			# 함께할 때는 혼자 멈출 수 없다. 손만 뗀다
			net.keys.release_all()
			return
		input.release_all()
		# 앱 없이 전투 장면만 띄운 시험에는 on_quit가 없다
		if on_quit.is_valid() and not paused and not frozen and phase in [Phase.STARTING, Phase.FIGHT]:
			set_paused(true)


func _physics_process(delta: float) -> void:
	if net != null:
		return
	tick_count += 1
	if paused or frozen:
		return
	aim(input)
	for who in seats:
		if who != me and who.input.cursor_override != null:
			who.input.cursor = who.input.cursor_override
	_tick(delta)
	for who in seats:
		who.input.end_tick()


## 내 마우스나 게임패드가 가리키는 자리를 읽는다
func aim(keys: PlayerInput) -> void:
	keys.lift = Vector3.ZERO
	if keys.cursor_override != null:
		keys.cursor = keys.cursor_override
	elif Keys.pad:
		keys.read_pad()
		var reach := me.hero.placing()
		keys.cursor = keys.glide(me.hero.position, reach, get_physics_process_delta_time()) if reach > 0.0 else keys.pad_cursor(me.hero.position, me.hero.facing, enemies)
	else:
		keys.stick = Vector2.ZERO
		var mouse := get_viewport().get_mouse_position()
		keys.cursor = camera_rig.floor_point(mouse)
		keys.lift = camera_rig.floor_point(mouse, Balance.AIM_HEIGHT) - keys.cursor


func _tick(delta: float) -> void:
	if phase == Phase.RESULT:
		return
	if phase == Phase.ENDING:
		phase_time -= delta
		for who in seats:
			who.hero.tick_flash(delta)
		feedback.tick(delta)
		numbers.tick(delta)
		camera_rig.tick(delta, hero.position)
		if phase_time <= Balance.EPS:
			phase = Phase.RESULT
			input.release_all()
			if net != null:
				net.over = true
			if host != null:
				host.finished(won)
			else:
				hud.show_result(won)
		return
	if phase == Phase.READY and host == null:
		_tick_device()
	for who in seats:
		take(who)
		feedback.by = who
		mods.tick(delta, self)
		hero.tick(delta)
		if hero is Lisha:
			shield.tick(delta)
		hero.tick_things(delta)
		if not who.late.is_empty():
			combat.tick_late(who, delta)
	feedback.by = null
	var real := _hide()
	for enemy: Enemy in enemies.duplicate():
		face(enemy)
		cause = enemy
		enemy.tick(delta)
		if enemy.affix != null and not enemy.dead:
			if enemy.affix.id in Harm.SPILLS:
				cause = [Harm.name_of(enemy), Affixes.ALL[enemy.affix.id]["name"]]
			enemy.affix.tick(delta)
	cause = []
	for who: Seat in real:
		who.hero.position = real[who]
		who.hero.out_of_sight = false
	take(seats[0])
	_separate_enemies()
	turns.tick(delta)
	shelters.tick(delta)
	for shot: Projectile in projectiles.duplicate():
		cause = shot.cause
		shot.tick(delta)
		if shot.done:
			projectiles.erase(shot)
			shot.queue_free()
	for ring: ShockRing in rings.duplicate():
		cause = ring.cause
		ring.tick(delta)
		if ring.done:
			rings.erase(ring)
			ring.queue_free()
	for zone: Zone in zones.duplicate():
		take(zone.by)
		feedback.by = null if zone.spec.get("lisha", false) else zone.by
		credit = zone.credit
		cause = zone.cause
		zone.tick(delta)
		credit = ""
		if zone.done:
			zones.erase(zone)
			zone.queue_free()
	cause = []
	feedback.by = null
	take(seats[0])
	terrain.tick(delta)
	if is_watched():
		for who in seats:
			take(who)
			Status.tick(hero, delta, self)
		take(seats[0])
		for enemy: Enemy in enemies.duplicate():
			Status.tick(enemy, delta, self)
	_prune()
	_tick_phase(delta)
	take(me)
	feedback.tick(delta)
	numbers.tick(delta)
	if eyes != null and eye() == me:
		eyes = null
	camera_rig.tick(delta, hero.position + lead if eyes == null else eyes.hero.position)
	for who in seats:
		who.focus = who.focus.lerp(who.hero.position, 1.0 - exp(-delta / Balance.CAMERA_LAG))


func _tick_device() -> void:
	if input.was_pressed(&"interact") and Shapes.flat_distance(hero.position, Balance.DEVICE_POS) <= Balance.DEVICE_RANGE + Balance.EPS:
		phase = Phase.STARTING
		phase_time = Balance.START_DELAY


func _tick_props() -> void:
	focus_prop = null
	var best := INF
	for prop in props:
		var distance := Shapes.flat_distance(prop.position, hero.position)
		if prop.enabled and not prop.done_by.has(seat.index) and distance <= prop.reach and distance < best:
			best = distance
			focus_prop = prop
	if focus_prop == null:
		return
	if input.was_pressed(&"reroll") and focus_prop.alt.is_valid():
		focus_prop.alt.call()
	elif input.was_pressed(&"interact"):
		focus_prop.use()


func _tick_phase(delta: float) -> void:
	if host != null:
		host.tick(delta)
		stats["wave"] = waves.wave
		if all_down():
			if not (host.has_method("spares") and host.spares(delta)):
				_finish(false)
			return
		var here := room_root
		for who in seats:
			# 앞사람이 문을 열어 방이 바뀌었으면 다음 틱에 본다
			if room_root == here and not who.hero.dead:
				take(who)
				_tick_props()
		take(seats[0])
		return
	if phase == Phase.STARTING:
		phase_time -= delta
		if phase_time <= Balance.EPS:
			phase = Phase.FIGHT
			hero.ready_for_fight()
			stats["e_used"] = 0
			waves.start_wave(1)
	elif phase == Phase.FIGHT:
		stats["time"] += delta
		waves.tick(delta)
	stats["wave"] = waves.wave
	# 같은 틱에 둘 다면 승리
	if phase == Phase.FIGHT and waves.is_cleared():
		_finish(true)
	elif all_down():
		_finish(false)


func _finish(victory: bool) -> void:
	won = victory
	phase = Phase.ENDING
	phase_time = Balance.RESULT_DELAY


func spawn_enemy(kind: String, pos: Vector3) -> Enemy:
	var enemy: Enemy
	var data: Dictionary
	# 이름 끝의 +는 정예, *는 중간 보스
	var mark := kind.right(1)
	if mark == "+" or mark == "*":
		kind = kind.left(-1)
	match kind:
		"drone":
			enemy = Drone.new()
			data = Balance.DRONE
		"pod":
			enemy = Pod.new()
			data = Balance.POD
		"robot":
			enemy = Robot.new()
			data = Balance.ROBOT
		_:
			data = Foes.find(kind, mark == "*")
			enemy = Foes.make(data)
			enemy.kind = kind
	enemy.position = terrain.push_out(pos, 0.6)
	add_child(enemy)
	enemy.setup(self, data)
	enemy.position = Shapes.clamp_room(enemy.position, maxf(enemy.radius, 0.4))
	enemies.append(enemy)
	_born += 1
	enemy.serial = _born
	if is_watched():
		enemy.max_hp = world_stat("boss_hp" if enemy.is_boss else "enemy_hp", enemy.max_hp) * crowd("boss" if enemy.is_boss else "hp")
		enemy.hp = enemy.max_hp
		enemy.speed = world_stat("enemy_speed", enemy.speed)
		enemy.pace = world_stat("enemy_pace", 1.0)
		if mark == "+":
			enemy.make_elite()
			if host is RunDirector:
				enemy.affix = Affix.new(enemy, Affixes.roll((host as RunDirector).state.region, fight_rng))
				(host as RunDirector).meet_affix(enemy.affix.id)
		event_world("spawn", {"target": enemy, "pos": pos})
	return enemy


func fire(from: Enemy, dir: Vector3) -> void:
	var shot := Projectile.new()
	add_child(shot)
	shot.setup(self, from.position, dir)
	projectiles.append(shot)


func add_ring(center: Vector3) -> ShockRing:
	var ring := ShockRing.new()
	add_child(ring)
	ring.setup(self, center)
	rings.append(ring)
	return ring


func taunt(radius: float, time: float) -> void:
	for enemy in enemies:
		if Shapes.flat_distance(enemy.position, hero.position) <= radius + enemy.radius:
			enemy.taunt = time
			enemy.taunter = seat
			enemy.rethink = 0


func _separate_enemies() -> void:
	for i in enemies.size():
		for j in range(i + 1, enemies.size()):
			var a := enemies[i]
			var b := enemies[j]
			if not a.targetable or not b.targetable:
				continue
			var limit := a.radius + b.radius
			var distance := Shapes.flat_distance(a.position, b.position)
			if distance >= limit:
				continue
			var dir := Shapes.flat_dir(a.position, b.position, Vector3.RIGHT)
			var shift := dir * (limit - distance) * 0.5
			if not a.immovable:
				a.position = Shapes.clamp_room(a.position - shift, a.radius)
			if not b.immovable:
				b.position = Shapes.clamp_room(b.position + shift, b.radius)


func _prune() -> void:
	for enemy: Enemy in enemies.duplicate():
		if enemy.dead:
			enemies.erase(enemy)
			if enemy.affix != null:
				cause = [Harm.name_of(enemy), Affixes.ALL[enemy.affix.id]["name"]]
				enemy.affix.fall()
				cause = []
			for who in seats:
				if not who.hero.dead:
					who.hero.foe_fell(enemy)
			enemy.queue_free()
