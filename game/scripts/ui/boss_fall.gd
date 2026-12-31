class_name BossFall
extends Control
## 보스가 쓰러지는 장면: 화면 위아래가 좁아지고 카메라가 다가가면, 몸에서 빛이 갈라져 나오다가 한순간 오므라들고 터진다.
## 규칙은 run_director가 정한 시간만큼 기다릴 뿐이고 여기서는 그리기만 한다. 보스마다 터지는 모양이 다르다(STYLES)

const LONG := 3.6
## 전체 길이에 대한 비율: 빛이 새기 시작, 오므라듦, 터짐
const CRACK := 0.1
const HUSH := 0.6
const BURST := 0.68
## machine: 불꽃과 쇳조각, tree: 잎, water: 물기둥, light: 별이 되어 하늘로, soul: 빛의 조각
const STYLES := {"raider_red": "machine", "raider_blue": "machine", "raider_green": "machine", "leviathan": "water", "leviathan_tail": "water", "serpent_mystic": "water", "elder_treant": "tree", "grand_inquisitor": "soul",
	"merc_spear": "soul", "merc_axe": "soul", "vamp_lady": "soul", "vamp_lord": "soul", "fox_miko": "soul", "light_source": "light", "light_blade": "light", "light_eye": "light", "light_core": "light"}
const TONES := {"machine": Color(1.0, 0.62, 0.25), "water": Color(0.45, 0.85, 1.0), "tree": Color(0.6, 0.95, 0.45), "soul": Color(1.0, 0.75, 0.45), "light": Color(1.0, 0.92, 0.65)}

## 시험용: 화면이 없어도 띄운다
static var forced: bool = false

var game: Game
var info: Dictionary
var total: float = LONG
var clock: float = 0.0
var style: String = "soul"
var _ghost: DotActor = null
var _bulk: Node3D = null
var _shafts: LightShafts
var _cracks: int = 0
var _gone: bool = false
var _hummed: bool = false
var _slowed: bool = false
var _tone: Color


static func wanted() -> bool:
	return forced or Look.can_draw()


## 쓰러지는 순간의 모습을 적어 둔다. 보스는 곧 지워진다
static func note(owner_game: Game, foe: Enemy) -> Dictionary:
	var out := {"kind": foe.kind, "at": foe.position, "radius": foe.radius, "name": (foe as Foe).data.get("name", "") if foe is Foe else ""}
	var dot: Variant = owner_game.stage._dots.get(foe.get_instance_id()) if owner_game.stage != null else null
	if is_instance_valid(dot):
		out["shot"] = (dot as DotActor).shot()
	else:
		foe.start_flash(Color.WHITE, 0.0)
		foe._apply_flash(false)
		var copy := foe.body.duplicate() as Node3D
		out["bulk"] = copy
		out["place"] = foe.body.global_transform
	return out


static func play(owner_game: Game, fallen: Dictionary, time: float) -> void:
	var out := BossFall.new()
	out.name = "BossFall"
	out.game = owner_game
	out.info = fallen
	out.total = time
	out.style = STYLES.get(fallen["kind"], "soul")
	out._tone = TONES[out.style]
	out.set_anchors_preset(Control.PRESET_FULL_RECT)
	out.mouse_filter = Control.MOUSE_FILTER_IGNORE
	owner_game.hud.add_child(out)


func _ready() -> void:
	if info.has("shot"):
		_ghost = DotActor.ghost(info["shot"])
		_ghost.tune("burn", _tone)
		_ghost.tune("rise", 1.0)
		game.add_child(_ghost)
	elif info.has("bulk"):
		_bulk = info["bulk"]
		game.add_child(_bulk)
		_bulk.global_transform = info["place"]
	_shafts = LightShafts.make(14, _tone, 5.5 + float(info["radius"]), 7)
	game.add_child(_shafts)
	game.sfx.play("break")
	hush(game, true)
	if Feedback.shake_scale > 0.0 and game.net == null:
		_slowed = true
		Engine.time_scale = 0.35


func _exit_tree() -> void:
	_free_time()
	hush(game, false)
	if is_instance_valid(game):
		game.camera_rig.let_go()
	for node: Variant in [_ghost, _bulk, _shafts]:
		if is_instance_valid(node):
			(node as Node).queue_free()


func _free_time() -> void:
	if _slowed:
		_slowed = false
		Engine.time_scale = 1.0


## 장면이 나오는 동안 화면의 정보와 알림을 감춘다
static func hush(owner_game: Game, on: bool) -> void:
	if not is_instance_valid(owner_game) or not is_instance_valid(owner_game.hud):
		return
	for node in owner_game.hud.get_children():
		if node is Control and not node is BossFall and not node is AwakenScene:
			(node as Control).modulate.a = 0.0 if on else 1.0


func _middle() -> Vector3:
	return Vector3(info["at"]) + Vector3(0, 1.2 + float(info["radius"]) * 0.5, 0)


func _process(delta: float) -> void:
	if game.paused:
		return
	# 시계는 규칙이 기다리는 시간과 같이 간다. 느려진 동안에는 둘 다 느리다
	clock += delta
	if _slowed and clock >= 0.22:
		_free_time()
	var t := clock / total
	if t >= 1.0:
		queue_free()
		return
	var away := Vector3(info["at"]) - game.me.hero.position
	if t < 0.93:
		game.camera_rig.hold(0.66 if t < BURST else 0.85, Vector3(away.x, 0, away.z - 0.8))
	else:
		game.camera_rig.let_go()
	_show_body(t)
	var spill := smoothstep(CRACK, HUSH, t)
	_shafts.open = int(spill * 14.0) + (1 if t > CRACK else 0)
	_shafts.power = (0.45 + spill * 0.75) * (1.0 - smoothstep(HUSH, BURST - 0.015, t)) if t < BURST else 1.5 * (1.0 - smoothstep(BURST, BURST + 0.14, t))
	_shafts.show_at(_middle(), game.camera_rig.camera, delta)
	# 빛줄기가 하나씩 터질 때마다 작은 폭발
	if t < HUSH and _shafts.open > _cracks:
		_cracks = _shafts.open
		var way := _cracks * 2.4
		var at := _middle() + Vector3(cos(way), sin(way * 1.7) * 0.6, sin(way) * 0.4) * (0.5 + float(info["radius"]) * 0.6)
		game.feedback.plainly(game.feedback.burst.bind(at, 0.45, _tone) if style == "machine" and _cracks % 3 == 1 else game.feedback.spark.bind(at, _tone))
		game.feedback.shake(0.1 + 0.02 * _cracks, 0.16)
		if _cracks % 3 == 1:
			game.sfx.play("break" if style == "machine" else "bell")
	if t >= HUSH - 0.32 and not _hummed:
		_hummed = true
		game.sfx.play("launch_hum")
	if t >= BURST and not _gone:
		_gone = true
		_blow()
	queue_redraw()


func _show_body(t: float) -> void:
	var tremble := smoothstep(CRACK, HUSH, t) * (1.0 - smoothstep(HUSH, HUSH + 0.02, t))
	var shift := Vector3(sin(clock * 71.0), 0, 0) * 0.09 * tremble
	var pinch := smoothstep(HUSH, BURST, t)
	if _ghost != null:
		var camera := game.camera_rig.camera
		var wide: Vector3 = info["shot"]["scale"]
		var form := Vector3(maxf(1.0 - pinch * 0.92, 0.05), 1.0 + pinch * 0.55, 1.0)
		_ghost.visible = t < BURST or style in ["light", "tree"]
		if t >= BURST:
			# 빛과 나무는 터진 뒤에도 조각이 되어 서서히 떠오른다
			form = Vector3.ONE
			shift = Vector3(0, (t - BURST) * 2.6, 0)
			_ghost.tune("gone", 0.35 + (t - BURST) / (1.0 - BURST) * 0.85)
		_ghost.global_basis = camera.global_basis * Basis.from_scale(wide * form) * Basis(Vector3.BACK, 0.1 * tremble * sin(clock * 9.0))
		_ghost.global_position = Vector3(info["shot"]["at"]) + shift + camera.global_basis.y * float(info["shot"]["middle"]) * wide.y * form.y
		var glow := maxf(1.0 - clock / 0.25, 0.0) if t < CRACK else smoothstep(CRACK, BURST, t) * 0.95
		_ghost.tune("flash", Color(_tone.lerp(Color.WHITE, 0.6), glow if Actor.flash_enabled else glow * 0.5))
	elif _bulk != null:
		# 해룡은 몸부림치다가 물속으로 가라앉는다
		var place: Transform3D = info["place"]
		var sink := smoothstep(HUSH - 0.1, 1.0, t)
		_bulk.global_transform = Transform3D(place.basis * Basis(Vector3.BACK, 0.16 * tremble * sin(clock * 7.0) + sink * 0.5), place.origin + shift + Vector3(0, -7.0 * sink, 0))


func _blow() -> void:
	var at := Vector3(info["at"])
	var big := 5.0 + float(info["radius"])
	game.feedback.plainly(game.feedback.shockwave.bind(at, big, _tone))
	game.feedback.plainly(game.feedback.area.bind(at, big * 0.6, _tone.lightened(0.4)))
	game.feedback.shake(0.75, 0.7)
	game.sfx.play("shock")
	game.sfx.play("launch_go")
	var pile := {"machine": [[Color(0.5, 0.53, 0.62), 46, 9.0, -16.0, 0.2], [Color(1.0, 0.6, 0.2), 40, 7.0, -4.0, 0.15]], "water": [[Color(0.5, 0.85, 1.0), 80, 10.0, -14.0, 0.18], [Color(0.9, 0.98, 1.0), 40, 6.0, -8.0, 0.13]],
		"tree": [[Color(0.45, 0.8, 0.35), 70, 6.0, -1.6, 0.17], [Color(0.9, 0.95, 0.5), 30, 4.0, 1.0, 0.12]], "soul": [[Color(1.0, 0.8, 0.5), 60, 7.0, -3.0, 0.15], [Color(0.95, 0.4, 0.45), 40, 5.0, 1.5, 0.12]],
		"light": [[Color(1.0, 0.93, 0.6), 90, 5.0, 3.0, 0.14], [Color(0.6, 0.9, 1.0), 50, 4.0, 4.0, 0.11], [Color(1.0, 0.65, 0.88), 50, 4.0, 4.0, 0.11]]}
	for item: Array in pile[style]:
		_scatter(item)
	if style == "machine":
		for i in 5:
			var way := TAU * i / 5.0
			game.feedback.plainly(game.feedback.burst.bind(at + Vector3(cos(way), 0.4, sin(way)) * 1.6, 1.6, _tone))
	elif style == "water":
		game.feedback.plainly(game.feedback.ribbons.bind(at, at + Vector3(0, 6.0, 0), 1.6, 8))
	else:
		game.feedback.plainly(game.feedback.fall.bind(at, _tone.lightened(0.3)))


func _scatter(item: Array) -> void:
	var out := CPUParticles3D.new()
	var cube := BoxMesh.new()
	cube.size = Vector3.ONE * float(item[4])
	cube.material = StageSet.light(item[0], 1.6)
	out.mesh = cube
	out.amount = item[1]
	out.one_shot = true
	out.explosiveness = 0.94
	out.lifetime = 1.5
	out.direction = Vector3.UP
	out.spread = 80.0
	out.gravity = Vector3(0, item[3], 0)
	out.initial_velocity_min = float(item[2]) * 0.3
	out.initial_velocity_max = item[2]
	out.damping_min = 1.0
	out.damping_max = 3.0
	out.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	out.emission_sphere_radius = 0.5 + float(info["radius"]) * 0.6
	out.angular_velocity_max = 200.0
	out.scale_amount_min = 0.5
	out.scale_amount_max = 1.5
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	out.position = _middle()
	game.add_child(out)
	out.emitting = true
	out.finished.connect(out.queue_free)


func _draw() -> void:
	var t := clock / total
	# 빛이 모일수록 둘레가 어두워지고, 터지는 순간 하얗게 번쩍인다
	var dim := smoothstep(CRACK, HUSH, t) * (1.0 - smoothstep(BURST, BURST + 0.06, t))
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.0, 0.0, 0.05, 0.2 * dim))
	if t >= BURST and Actor.flash_enabled:
		draw_rect(Rect2(Vector2.ZERO, size), Color(_tone.lerp(Color.WHITE, 0.7), 0.8 * (1.0 - smoothstep(BURST, BURST + (0.26 if style == "light" else 0.14), t))))
	bars(self, smoothstep(0.0, 0.08, t) * (1.0 - smoothstep(0.92, 1.0, t)))


## 위아래의 검은 띠
static func bars(on: Control, amount: float) -> void:
	var tall := on.size.y * 0.1 * amount
	on.draw_rect(Rect2(0, 0, on.size.x, tall), Color.BLACK)
	on.draw_rect(Rect2(0, on.size.y - tall, on.size.x, tall), Color.BLACK)
