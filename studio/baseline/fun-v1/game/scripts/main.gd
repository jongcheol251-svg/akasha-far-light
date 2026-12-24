class_name Game
extends Node3D
## 전투 시험의 흐름과 갱신 순서. 모든 규칙 갱신은 tick 하나에서 정해진 순서로 한다.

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
var lisha: Lisha
var shield: Shield
var hud: Hud
var enemies: Array[Enemy] = []
var projectiles: Array[Projectile] = []
var rings: Array[ShockRing] = []


func _ready() -> void:
	combat = Combat.new(self)
	turns = Turns.new(self)
	waves = Waves.new(self)
	_build_room()
	camera_rig = CameraRig.new()
	add_child(camera_rig)
	camera_rig.setup()
	feedback = Feedback.new()
	feedback.camera_rig = camera_rig
	add_child(feedback)
	sfx = Sfx.new()
	add_child(sfx)
	lisha = Lisha.new()
	add_child(lisha)
	shield = Shield.new()
	add_child(shield)
	lisha.setup(self)
	shield.setup(self)
	hud = Hud.new()
	add_child(hud)
	hud.setup(self)
	restart()


func _build_room() -> void:
	var half := Balance.ROOM_HALF
	add_child(Shapes.box(Vector3(half.x * 2, 0.2, half.y * 2), Color(0.2, 0.23, 0.28), Vector3(0, -0.1, 0)))
	# 거리감을 위한 바닥 선
	for i in range(-5, 6):
		add_child(Shapes.box(Vector3(0.03, 0.01, half.y * 2), Color(0.27, 0.31, 0.37), Vector3(i * 2.0, 0.005, 0)))
	for i in range(-4, 5):
		add_child(Shapes.box(Vector3(half.x * 2, 0.01, 0.03), Color(0.27, 0.31, 0.37), Vector3(0, 0.005, i * 2.0)))
	var wall := Color(0.42, 0.45, 0.52)
	add_child(Shapes.box(Vector3(half.x * 2 + 1, 1.2, 0.5), wall, Vector3(0, 0.6, -half.y - 0.25)))
	add_child(Shapes.box(Vector3(half.x * 2 + 1, 0.4, 0.5), wall, Vector3(0, 0.2, half.y + 0.25)))
	add_child(Shapes.box(Vector3(0.5, 1.2, half.y * 2), wall, Vector3(-half.x - 0.25, 0.6, 0)))
	add_child(Shapes.box(Vector3(0.5, 1.2, half.y * 2), wall, Vector3(half.x + 0.25, 0.6, 0)))
	add_child(Shapes.box(Vector3(1.0, 0.8, 1.0), Color(0.2, 0.7, 0.65), Balance.DEVICE_POS + Vector3(0, 0.4, 0)))
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-60, 30, 0)
	add_child(light)
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.05, 0.06, 0.09)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.6, 0.6, 0.7)
	environment.ambient_light_energy = 0.6
	var world := WorldEnvironment.new()
	world.environment = environment
	add_child(world)


## 전부 초기화해 시작 상태로
func restart() -> void:
	for enemy in enemies:
		enemy.queue_free()
	enemies.clear()
	for shot in projectiles:
		shot.queue_free()
	projectiles.clear()
	for ring in rings:
		ring.queue_free()
	rings.clear()
	waves.reset()
	turns.reset()
	feedback.reset()
	sfx.stop_all()
	input.release_all()
	stats = {"time": 0.0, "wave": 0, "taken": 0.0, "blocked": 0.0, "e_used": 0}
	phase = Phase.READY
	phase_time = 0.0
	won = false
	lisha.reset()
	shield.reset()
	camera_rig.reset(lisha.position)
	hud.result_panel.visible = false
	set_paused(false)


func set_paused(value: bool) -> void:
	paused = value
	input.release_all()
	if not value:
		input.sync_held()
	hud.pause_panel.visible = value


func quit_game() -> void:
	get_tree().quit()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"pause"):
		if phase != Phase.RESULT:
			set_paused(not paused)
	elif not paused and phase != Phase.RESULT:
		input.handle(event)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		input.release_all()


func _physics_process(delta: float) -> void:
	tick_count += 1
	if paused:
		return
	if input.cursor_override != null:
		input.cursor = input.cursor_override
	else:
		input.cursor = camera_rig.floor_point(get_viewport().get_mouse_position())
	_tick(delta)
	input.end_tick()


func _tick(delta: float) -> void:
	if phase == Phase.RESULT:
		return
	if phase == Phase.ENDING:
		phase_time -= delta
		lisha.tick_flash(delta)
		feedback.tick(delta)
		camera_rig.tick(delta, lisha.position)
		if phase_time <= Balance.EPS:
			phase = Phase.RESULT
			input.release_all()
			hud.show_result(won)
		return
	if phase == Phase.READY:
		_tick_device()
	lisha.tick(delta)
	shield.tick(delta)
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
	_prune()
	_tick_phase(delta)
	feedback.tick(delta)
	camera_rig.tick(delta, lisha.position)


func _tick_device() -> void:
	if input.was_pressed(&"interact") and Shapes.flat_distance(lisha.position, Balance.DEVICE_POS) <= Balance.DEVICE_RANGE + Balance.EPS:
		phase = Phase.STARTING
		phase_time = Balance.START_DELAY


func _tick_phase(delta: float) -> void:
	if phase == Phase.STARTING:
		phase_time -= delta
		if phase_time <= Balance.EPS:
			phase = Phase.FIGHT
			lisha.ready_for_fight()
			stats["e_used"] = 0
			waves.start_wave(1)
	elif phase == Phase.FIGHT:
		stats["time"] += delta
		waves.tick(delta)
	stats["wave"] = waves.wave
	# 같은 틱에 둘 다면 승리
	if phase == Phase.FIGHT and waves.is_cleared():
		_finish(true)
	elif lisha.dead:
		_finish(false)


func _finish(victory: bool) -> void:
	won = victory
	phase = Phase.ENDING
	phase_time = Balance.RESULT_DELAY


func spawn_enemy(kind: String, pos: Vector3) -> Enemy:
	var enemy: Enemy
	var data: Dictionary
	match kind:
		"drone":
			enemy = Drone.new()
			data = Balance.DRONE
		"pod":
			enemy = Pod.new()
			data = Balance.POD
		_:
			enemy = Robot.new()
			data = Balance.ROBOT
	enemy.position = pos
	add_child(enemy)
	enemy.setup(self, data)
	enemies.append(enemy)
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
		if Shapes.flat_distance(enemy.position, lisha.position) <= radius + enemy.radius:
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
