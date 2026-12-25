class_name Game
extends Node3D
## 전투 한 칸의 갱신 순서. 모든 규칙 갱신은 tick 하나에서 정해진 순서로 한다.
## host가 없으면 훈련실(물결 3번), 있으면 host(한 판의 진행자나 탐사선)가 흐름을 정한다.

enum Phase { READY, STARTING, FIGHT, ENDING, RESULT }

var phase: Phase = Phase.READY
var phase_time: float = 0.0
var won: bool = false
var paused: bool = false
var tick_count: int = 0
var stats: Dictionary = {}

var input := PlayerInput.new()
var combat: Combat
var turns: Turns
var waves: Waves
var camera_rig: CameraRig
var feedback: Feedback
var sfx: Sfx
## 지금 조작하는 모험가
var hero: Hero
## 자동 플레이와 예전 시험이 쓰는 이름. hero와 같다
var lisha: Hero:
	get:
		return hero
var shield: Shield
var hud: Hud
var enemies: Array[Enemy] = []
var projectiles: Array[Projectile] = []
var rings: Array[ShockRing] = []

## 훈련실에서는 비어 있다
var host: RoomHost = null
var mods := Mods.new()
var zones: Array[Zone] = []
var props: Array[Prop] = []
var focus_prop: Prop = null
## 적의 공격 선택 등 전투 안의 난수(한 판에서는 구역마다 시드가 정해진다)
var fight_rng := RandomNumberGenerator.new()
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
	add_child(feedback)
	sfx = Sfx.new()
	add_child(sfx)
	hero = Heroes.make(host.hero_id() if host != null else "lisha")
	Words.hero = hero.id
	add_child(hero)
	shield = Shield.new()
	add_child(shield)
	hero.setup(self)
	shield.setup(self)
	# 방패는 리샤만 쓴다
	shield.visible = hero is Lisha
	hud = Hud.new()
	add_child(hud)
	hud.setup(self)
	if Look.can_draw():
		stage = Stage.new()
		add_child(stage)
		stage.setup(self)
	restart()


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
		terrain.build(layout.get("patches", []), layout.get("terrain_seed", 0))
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
	terrain.build(layout.get("patches", []), layout.get("terrain_seed", 0))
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
	focus_prop = null
	waves.reset()
	turns.reset()
	feedback.reset()
	sfx.stop_all()
	input.release_all()


## host가 새 구역을 연다. layout: half, cut, pillars, color, start
func load_room(layout: Dictionary) -> void:
	_clear_field()
	Arena.use(layout)
	_build_room(layout)
	phase = Phase.READY
	phase_time = 0.0
	hero.enter(Shapes.clamp_room(layout.get("start", Balance.LISHA_START), hero.radius))
	shield.reset()
	if stage != null:
		stage.open_room()
	camera_rig.reset(hero.position)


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


## 사건을 진행자와 보정에 알린다. 이름은 README의 목록
func event(title: String, ctx: Dictionary) -> void:
	if not is_watched():
		return
	ctx["game"] = self
	if host != null:
		host.notify(title, ctx)
	mods.emit(title, ctx)


func set_frozen(value: bool) -> void:
	frozen = value
	input.release_all()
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
	hero.reset()
	shield.reset()
	camera_rig.reset(hero.position)
	hud.result_panel.visible = false
	set_paused(false)


func set_paused(value: bool) -> void:
	paused = value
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
	elif not paused and phase != Phase.RESULT:
		input.handle(input_event)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		input.release_all()
		# 앱 없이 전투 장면만 띄운 시험에는 on_quit가 없다
		if on_quit.is_valid() and not paused and not frozen and phase in [Phase.STARTING, Phase.FIGHT]:
			set_paused(true)


func _physics_process(delta: float) -> void:
	tick_count += 1
	if paused or frozen:
		return
	if input.cursor_override != null:
		input.cursor = input.cursor_override
	elif Keys.pad:
		input.read_pad()
		input.cursor = input.pad_cursor(hero.position, hero.facing, enemies)
	else:
		input.stick = Vector2.ZERO
		input.cursor = camera_rig.floor_point(get_viewport().get_mouse_position())
	_tick(delta)
	input.end_tick()


func _tick(delta: float) -> void:
	if phase == Phase.RESULT:
		return
	if phase == Phase.ENDING:
		phase_time -= delta
		hero.tick_flash(delta)
		feedback.tick(delta)
		camera_rig.tick(delta, hero.position)
		if phase_time <= Balance.EPS:
			phase = Phase.RESULT
			input.release_all()
			if host != null:
				host.finished(won)
			else:
				hud.show_result(won)
		return
	if phase == Phase.READY and host == null:
		_tick_device()
	mods.tick(delta, self)
	hero.tick(delta)
	if hero is Lisha:
		shield.tick(delta)
	hero.tick_things(delta)
	for enemy: Enemy in enemies.duplicate():
		enemy.tick(delta)
	_separate_enemies()
	turns.tick(delta)
	for shot: Projectile in projectiles.duplicate():
		shot.tick(delta)
		if shot.done:
			projectiles.erase(shot)
			shot.queue_free()
	for ring: ShockRing in rings.duplicate():
		ring.tick(delta)
		if ring.done:
			rings.erase(ring)
			ring.queue_free()
	for zone: Zone in zones.duplicate():
		zone.tick(delta)
		if zone.done:
			zones.erase(zone)
			zone.queue_free()
	terrain.tick(delta)
	if is_watched():
		Status.tick(hero, delta, self)
		for enemy: Enemy in enemies.duplicate():
			Status.tick(enemy, delta, self)
	_prune()
	_tick_phase(delta)
	feedback.tick(delta)
	camera_rig.tick(delta, hero.position)


func _tick_device() -> void:
	if input.was_pressed(&"interact") and Shapes.flat_distance(hero.position, Balance.DEVICE_POS) <= Balance.DEVICE_RANGE + Balance.EPS:
		phase = Phase.STARTING
		phase_time = Balance.START_DELAY


func _tick_props() -> void:
	focus_prop = null
	var best := INF
	for prop in props:
		var distance := Shapes.flat_distance(prop.position, hero.position)
		if prop.enabled and distance <= prop.reach and distance < best:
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
		if hero.dead:
			_finish(false)
		else:
			_tick_props()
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
	elif hero.dead:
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
	if is_watched():
		enemy.max_hp = mods.stat("boss_hp" if enemy.is_boss else "enemy_hp", enemy.max_hp)
		enemy.hp = enemy.max_hp
		enemy.speed = mods.stat("enemy_speed", enemy.speed)
		enemy.pace = mods.stat("enemy_pace", 1.0)
		if mark == "+":
			enemy.make_elite()
		event("spawn", {"target": enemy, "pos": pos})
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
			enemy.queue_free()
