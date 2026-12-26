class_name AwakenScene
extends Control
## 마지막 보스의 각성: 빛의 근원이 방 가운데로 돌아가 떠오르면 흩어진 빛이 몰려들고, 터지며 새 모습과 이름이 드러난다.
## 규칙(무적, 자리, 모습을 바꾸는 때)은 foes/boss.gd의 _tick_awaken이 맡고 여기서는 그리기만 한다

static var forced: bool = false

var game: Game
var boss: Boss
var total: float = 4.4
var clock: float = 0.0
var _shafts: LightShafts
var _gather: CPUParticles3D
var _burst: bool = false
var _hummed: bool = false


static func wanted() -> bool:
	return forced or Look.can_draw()


static func play(owner_game: Game, who: Boss, time: float) -> void:
	var out := AwakenScene.new()
	out.name = "AwakenScene"
	out.game = owner_game
	out.boss = who
	out.total = time
	out.set_anchors_preset(Control.PRESET_FULL_RECT)
	out.mouse_filter = Control.MOUSE_FILTER_IGNORE
	owner_game.hud.add_child(out)


func _ready() -> void:
	_shafts = LightShafts.make(18, Color(1.0, 0.85, 0.45), 8.0, 3)
	game.add_child(_shafts)
	# 바깥에서 가운데로 몰려드는 빛
	_gather = CPUParticles3D.new()
	var cube := BoxMesh.new()
	cube.size = Vector3.ONE * 0.13
	cube.material = StageSet.light(Color(1.0, 0.9, 0.55), 2.0)
	_gather.mesh = cube
	_gather.amount = 90
	_gather.lifetime = 0.9
	_gather.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE_SURFACE
	_gather.emission_sphere_radius = 6.0
	_gather.gravity = Vector3.ZERO
	_gather.radial_accel_min = -16.0
	_gather.radial_accel_max = -12.0
	_gather.initial_velocity_max = 0.0
	_gather.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_gather.emitting = false
	game.add_child(_gather)
	game.sfx.play("warn")
	BossFall.hush(game, true)


func _exit_tree() -> void:
	BossFall.hush(game, false)
	if is_instance_valid(game):
		game.camera_rig.let_go()
	for node: Variant in [_shafts, _gather]:
		if is_instance_valid(node):
			(node as Node).queue_free()


func _process(delta: float) -> void:
	if not is_instance_valid(boss) or boss.dead:
		queue_free()
		return
	if game.paused:
		return
	clock = total - boss.awaken
	if boss.awaken <= 0.0:
		queue_free()
		return
	var turn := total - Boss.AWAKE_REST
	var away := boss.position - game.me.hero.position
	if boss.awaken > 0.45:
		game.camera_rig.hold(0.8 if clock < turn else 0.95, Vector3(away.x, 0, away.z - 1.2))
	else:
		game.camera_rig.let_go()
	var at := boss.position + Vector3(0, 1.6 + boss.body.position.y, 0)
	_gather.position = at
	_gather.emitting = clock > Boss.AWAKE_HOME * 0.7 and clock < turn - 0.6
	var charge := smoothstep(Boss.AWAKE_HOME, turn, clock)
	_shafts.open = int(charge * 18.0)
	_shafts.power = charge * 0.9 if clock < turn else 1.7 * (1.0 - smoothstep(turn, turn + 0.55, clock))
	_shafts.show_at(at, game.camera_rig.camera, delta)
	if charge > 0.0 and not _hummed:
		_hummed = true
		game.sfx.play("launch_hum")
	if clock < turn and charge > 0.0:
		game.feedback.shake(0.05 + charge * 0.16, 0.1)
	if clock >= turn and not _burst:
		_burst = true
		for tone: Color in [Color(1.0, 0.85, 0.45), Color(0.65, 0.5, 1.0)]:
			game.feedback.plainly(game.feedback.area.bind(boss.position, 4.5, tone))
		game.feedback.plainly(game.feedback.fall.bind(boss.position, Color(1.0, 0.95, 0.75)))
		game.sfx.play("versus")
	queue_redraw()


func _draw() -> void:
	var turn := total - Boss.AWAKE_REST
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.0, 0.08, 0.28 * smoothstep(0.3, turn, clock) * (1.0 - smoothstep(turn, turn + 0.2, clock))))
	if clock >= turn + 0.16:
		_draw_name(turn)
	BossFall.bars(self, smoothstep(0.0, 0.35, clock) * (1.0 - smoothstep(total - 0.4, total, clock)))


func _draw_name(turn: float) -> void:
	var since := clock - turn
	if Actor.flash_enabled:
		draw_rect(Rect2(Vector2.ZERO, size), Color(1.0, 0.96, 0.82, 0.85 * (1.0 - smoothstep(0.0, 0.5, since))))
	var alpha := smoothstep(0.12, 0.35, since) * (1.0 - smoothstep(total - 0.35, total - 0.05, clock))
	var words := String(boss.bars[boss.bar].get("name", "")).get_slice(" · ", 1)
	var font := Chart.serif()
	var big := 54
	var wide := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, big).x
	var at := Vector2((size.x - wide) * 0.5, size.y * 0.8)
	draw_string_outline(font, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, big, 14, Color(0.05, 0.02, 0.15, 0.85 * alpha))
	draw_string(font, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, big, Color(1.0, 0.93, 0.7, alpha))
	for side: float in [-1.0, 1.0]:
		var from := size.x * 0.5 + side * (wide * 0.5 + 24.0)
		draw_line(Vector2(from, at.y - 18.0), Vector2(from + side * 130.0 * alpha, at.y - 18.0), Color(Chart.GOLD, alpha), 2.0, true)
		Chart.star(self, Vector2(from, at.y - 18.0), 8.0 * alpha)
