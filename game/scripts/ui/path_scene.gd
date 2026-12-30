class_name PathScene
extends Screen
## 항로 좌표를 찾고 중앙의 신전으로 돌아온 순간의 장면: 지나온 통로에서 빛무리가 흘러나와 바닥에 빛의 길을 놓고,
## 그 끝에서 빛의 근원으로 가는 문이 솟는다. 한 판에 한 번만 나온다. Space를 꾹 누르면 넘어가고, 화면이 없는 시험에서는 뜨지 않는다

const TRAVEL := 1.9
const START := 0.5
const OPEN := START + TRAVEL
const TOTAL := 4.4
const OUT := 0.45

## 시험용: 화면이 없어도 띄운다
static var forced: bool = false

var from: Vector3
var door: Prop
var clock: float = 0.0
var hold: HoldSkip
var opened: bool = false
var _road: LightRoad
var _form: Vector3
var _focus: Vector3
var _eye: Vector3
var _wide: float
var _hummed: bool = false


static func wanted() -> bool:
	return forced or FightBanner.wanted()


static func meet(start: Vector3, gate: Prop) -> PathScene:
	var out := PathScene.new()
	out.from = Vector3(start.x, 0, start.z)
	out.door = gate
	return out


func build() -> void:
	_panel.get_parent().visible = false
	_shade.color = Color(0, 0, 0, 0)
	modulate.a = 1.0
	_form = door.scale
	door.scale = _form * Vector3(1.0, 0.001, 1.0)
	door.visible = false
	var game := app.game
	# 가운데의 상점을 비켜 돌아간다
	_road = LightRoad.make(game, from, door.position + Vector3(0, 0, 1.0), 4.0 if from.x >= 0.0 else -4.0)
	_road.driven = true
	_road.travel = TRAVEL
	_road.stay = 60.0
	_focus = game.camera_rig.focus
	_eye = _focus
	_wide = game.camera_rig.wide
	hold = add_hold(skip)
	game.sfx.play("spirit")


func skip() -> void:
	if clock > 0.2:
		clock = maxf(clock, TOTAL - OUT)


func _process(delta: float) -> void:
	# 처음 그릴 때 그림을 불러오느라 걸린 시간은 세지 않는다
	var step := minf(delta, 0.05)
	clock += step
	_road.clock = maxf(clock - START, 0.0)
	_road.refresh()
	if clock >= START and not _hummed:
		_hummed = true
		app.game.sfx.play("launch_hum")
	if clock >= OPEN and not opened:
		_open()
	if opened:
		var t := clampf((clock - OPEN) / 0.5, 0.0, 1.0)
		door.scale = _form * Vector3(1.0, maxf(1.0 - pow(1.0 - t, 3.0) + 0.12 * sin(PI * t), 0.001), 1.0)
	_look(step)
	if clock >= TOTAL:
		close()
		return
	queue_redraw()


## 카메라는 빛무리의 머리를 따라가다가 문 앞에서 멈추고, 끝나면 모험가에게 돌아온다. 규칙은 카메라를 보지 않는다
func _look(step: float) -> void:
	var rig := app.game.camera_rig
	var back := smoothstep(TOTAL - OUT, TOTAL, clock)
	var target := _focus.lerp(_road.head().lerp(door.position + Vector3(0, 0, 2.2), smoothstep(OPEN - 0.4, OPEN, clock)), 1.0 - back)
	_eye = _eye.lerp(target, 1.0 - exp(-step * (9.0 if back > 0.0 else 5.0)))
	rig.wide = lerpf(_wide, 0.92, smoothstep(START, OPEN, clock) * (1.0 - back))
	rig.focus = _eye
	rig.camera.position = _eye + rig.offset()


func _open() -> void:
	opened = true
	door.visible = true
	var game := app.game
	var at := door.position
	game.feedback.plainly(game.feedback.shockwave.bind(at, 5.0, Color(1.0, 0.85, 0.5)))
	game.feedback.plainly(game.feedback.fall.bind(at, Color(1.0, 0.95, 0.75)))
	game.sfx.play("awaken")


## 넘겨도, 끝까지 보아도, 다른 화면이 덮어도 문은 제 모습으로 서 있다
func _exit_tree() -> void:
	if is_instance_valid(door):
		door.visible = true
		door.scale = _form
	if is_instance_valid(_road):
		# 놓인 길은 잠시 더 남았다가 사라진다
		_road.clock = maxf(_road.clock, _road.travel)
		_road.stay = _road.clock - _road.travel + 2.5
		_road.driven = false


func _input(event: InputEvent) -> void:
	hold.hear(event)


func _unhandled_input(_event: InputEvent) -> void:
	pass


func _draw() -> void:
	var gone := smoothstep(TOTAL - OUT, TOTAL, clock)
	BossFall.bars(self, smoothstep(0.0, 0.35, clock) * (1.0 - gone))
	if opened and Actor.flash_enabled:
		draw_rect(Rect2(Vector2.ZERO, size), Color(1.0, 0.95, 0.8, 0.45 * (1.0 - smoothstep(OPEN, OPEN + 0.35, clock))))
	_write("항로 좌표를 찾았습니다", 34, smoothstep(0.15, 0.5, clock) * (1.0 - smoothstep(OPEN - 0.3, OPEN, clock)))
	_write("빛의 근원으로 가는 길이 열렸습니다", 38, smoothstep(OPEN + 0.15, OPEN + 0.5, clock) * (1.0 - gone))


func _write(words: String, big: int, alpha: float) -> void:
	if alpha <= 0.0:
		return
	var font := Chart.serif()
	var wide := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, big).x
	var at := Vector2((size.x - wide) * 0.5, size.y * 0.8)
	draw_string_outline(font, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, big, 10, Color(0.01, 0.015, 0.06, 0.8 * alpha))
	draw_string(font, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, big, Color(1.0, 0.96, 0.85, alpha))
	for side: float in [-1.0, 1.0]:
		Chart.star(self, Vector2(size.x * 0.5 + side * (wide * 0.5 + 34.0), at.y - big * 0.34), 9.0, Color(Chart.GOLD, alpha))
