class_name Loading
extends CanvasLayer
## 불러오는 동안 화면을 덮는 그림. 게임이 멈춘 것으로 보이지 않게 한다.
## cover를 부르면 그 자리에서 바로 화면에 나오고, 불러오기가 끝나 화면이 다시 매끄러워지면 스스로 걷힌다.
## 켤 때 가장 먼저 쓰이므로 다른 스크립트를 부르지 않는다. 화면이 없는 시험에서는 만들어지지 않고, 부르는 쪽은 그대로 이어진다.

## 별이 지나는 길(boot.png에 그려진 별자리. Chart.NightSky와 같다)
const ROUTE: Array[Vector2] = [Vector2(0.09, 0.9), Vector2(0.26, 0.79), Vector2(0.375, 0.84), Vector2(0.5, 0.65), Vector2(0.595, 0.6), Vector2(0.72, 0.34)]
const NIGHT := Color(0.035, 0.05, 0.15)
## 별이 길을 한 번 가는 시간, 가장 짧게 보이는 시간, 걷히는 시간, 불러오기가 끝난 뒤 이보다 오래 기다리지는 않는 시간(초)
const TRIP := 2.2
const LEAST := 0.4
const FADE := 0.25
const MOST := 4.0
## 이보다 긴 장면은 아직 준비 중으로 본다(밀리초). 이만큼 매끄러운 장면이 이어지면 걷는다.
## 늘 느린 컴퓨터에서는 앞 장면과 길이가 비슷하면 매끄러운 것으로 친다
const ROUGH := 50
const SMOOTH := 4
## 구역을 옮기는 데 이보다 오래 걸리는 컴퓨터에서는 옮길 때마다 덮는다(밀리초)
const SLOW_ROOM := 250
## 이보다 오래 걸리면 안내를 덧붙인다(초)
const LONG := 5.0

static var main: Loading = null
## 세워 두었던 게임이 다시 움직일 때 부를 것
static var after: Callable = Callable()

var picture: Texture2D
var font: Font
## 덮고 있는가, 걷히는 중인가
var on: bool = false
var leaving: bool = false
var detail: String = ""
## 켤 때처럼 부르는 쪽이 끝났다고 할 때까지 걷지 않는다
var held: bool = false
var _pane: Control
var _shade: float = 0.0
var _from: int = 0
var _last: int = 0
var _took: int = 0
var _done: int = 0
var _calm: int = 0
## 이만큼의 장면은 매끄러워도 걷지 않는다(look/warmup.gd가 이펙트를 미리 그리는 동안)
var _wait: int = 0
var _froze: bool = false
## 이어지는 동안 잡아 두는 자원. 이름 → [자원]
var _kept: Dictionary = {}
## 화면이 매끄러울 때 뒤에서 하나씩 읽어 둘 파일들
var later: Array[String] = []
var _reading: Array[String] = []
var _room_from: int = 0
var _room_frames: int = 0
var _room_time: int = 0
## 시험용: 덮은 까닭과 덮여 있던 시간
var log: Array = []


func _init() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	picture = load("res://assets/boot.png")
	font = load("res://assets/fonts/Pretendard-Medium.ttf")
	_pane = Control.new()
	_pane.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pane.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_pane)


func _enter_tree() -> void:
	main = self


func _exit_tree() -> void:
	if main == self:
		main = null


## 화면이 있으면 하나를 만들어 준다
static func ensure(tree: SceneTree) -> void:
	if main == null and DisplayServer.get_name() != "headless":
		tree.root.add_child.call_deferred(Loading.new())


## 지금 바로 덮는다. freeze: 걷힐 때까지 게임을 세워 둔다(함께할 때는 세울 수 없다)
static func cover(text: String = "", freeze: bool = true) -> void:
	if main != null and main.is_inside_tree():
		main._cover(text, freeze)


static func busy() -> bool:
	return main != null and main.on and not main.leaving


## 구역을 옮기기 직전에 부른다. 지난번에 오래 걸린 컴퓨터에서만 덮는다
static func room(freeze: bool) -> void:
	if main == null:
		return
	if main._room_time > SLOW_ROOM and not busy():
		cover("", freeze)
	main._room_from = Time.get_ticks_msec()
	main._room_frames = 0


## 파일들을 다른 실에서 미리 읽어 잡아 둔다. 그동안 별이 움직인다. 같은 이름으로 다시 부르면 앞의 것은 놓는다
static func fetch(key: String, paths: Array) -> void:
	if main != null and main.is_inside_tree():
		main._fetch(key, paths)


static func has(key: String) -> bool:
	return main == null or main._kept.has(key)


static func let_go(key: String) -> void:
	if main != null:
		main._kept.erase(key)


## 앞으로 frames장이 지날 때까지 걷지 않는다
static func wait(frames: int) -> void:
	if busy():
		main._wait = maxi(main._wait, frames)


func _cover(text: String, freeze: bool) -> void:
	detail = text
	if not busy():
		_from = Time.get_ticks_msec()
		_pane.mouse_filter = Control.MOUSE_FILTER_STOP
	on = true
	leaving = false
	_shade = 1.0
	_calm = 0
	_took = 0
	if freeze and not _froze:
		_froze = true
		get_tree().paused = true
	elif not freeze:
		_thaw()
	show_now()


## 다음 장면을 기다리지 않고 지금 화면에 내보낸다
func show_now() -> void:
	_paint()
	RenderingServer.force_draw()
	_last = Time.get_ticks_msec()
	_done = _last


func _fetch(key: String, paths: Array) -> void:
	var out: Array = []
	var waiting: Array[String] = []
	for path: String in paths:
		if ResourceLoader.has_cached(path):
			out.append(load(path))
		elif ResourceLoader.load_threaded_request(path) == OK:
			waiting.append(path)
	var until := Time.get_ticks_msec() + 30000
	while not waiting.is_empty() and Time.get_ticks_msec() < until:
		for path: String in waiting.duplicate():
			if ResourceLoader.load_threaded_get_status(path) != ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				waiting.erase(path)
				out.append(ResourceLoader.load_threaded_get(path))
		if on:
			show_now()
		OS.delay_msec(10)
	_kept[key] = out


## 몇 개씩만 읽어 화면을 방해하지 않는다
func _read_later() -> void:
	for path: String in _reading.duplicate():
		if ResourceLoader.load_threaded_get_status(path) != ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			_reading.erase(path)
			_kept.get_or_add("small", []).append(ResourceLoader.load_threaded_get(path))
	while _reading.size() < 4 and not later.is_empty():
		var next: String = later.pop_back()
		if ResourceLoader.load_threaded_request(next) == OK:
			_reading.append(next)


func _process(_delta: float) -> void:
	var now := Time.get_ticks_msec()
	if _room_from > 0:
		_room_frames += 1
		if _room_frames >= 3:
			_room_time = now - _room_from
			_room_from = 0
	if not on:
		if not later.is_empty() or not _reading.is_empty():
			_read_later()
		return
	var took := now - _last
	_last = now
	if leaving:
		# 막 걷기 시작했을 때의 긴 장면에 훅 사라지지 않게 한다
		_shade -= minf(took, 40) / 1000.0 / FADE
		if _shade <= 0.0:
			_close()
			return
	elif _wait > 0:
		_wait -= 1
		_took = took
		_done = now
	elif not held:
		_calm = _calm + 1 if took < ROUGH or absf(took - _took) < _took * 0.25 else 0
		_took = took
		if now - _from >= LEAST * 1000.0 and _calm >= SMOOTH or now - _done >= MOST * 1000.0:
			_leave()
	_paint()


func _leave() -> void:
	leaving = true
	log.append([detail, Time.get_ticks_msec() - _from])
	_pane.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_thaw()


func _thaw() -> void:
	if _froze:
		_froze = false
		get_tree().paused = false
		if after.is_valid():
			after.call()


func _close() -> void:
	on = false
	leaving = false
	RenderingServer.canvas_item_clear(_pane.get_canvas_item())


func _paint() -> void:
	var item := _pane.get_canvas_item()
	RenderingServer.canvas_item_clear(item)
	var size := _pane.get_viewport_rect().size
	var tone := Color(1, 1, 1, clampf(_shade, 0.0, 1.0))
	RenderingServer.canvas_item_add_rect(item, Rect2(Vector2.ZERO, size), Color(NIGHT, tone.a))
	# 켤 때의 첫 그림(boot_splash)과 똑같이 화면을 채우도록 키운다. 아주 좁은 창에서는 글자가 잘리지 않을 만큼만
	var art := picture.get_size()
	var grow := clampf(size.y / art.y, size.x / art.x, size.x / art.x * 1.12)
	var place := Rect2((size - art * grow) * 0.5, art * grow)
	RenderingServer.canvas_item_add_texture_rect(item, place, picture.get_rid(), false, tone)
	var spent := (Time.get_ticks_msec() - _from) / 1000.0
	_draw_star(item, place, fmod(spent / TRIP, 1.0), tone)
	var words := detail
	if held and spent > LONG:
		words = "처음 켤 때는 조금 더 걸립니다. 잠시만 기다려 주세요."
	if words != "":
		var unit := place.size.y / 720.0
		font.draw_string(item, place.position + Vector2(604, 658) * unit, words, HORIZONTAL_ALIGNMENT_RIGHT, 600 * unit, roundi(17 * unit), Color(0.86, 0.85, 0.94, tone.a))


## 별자리를 따라 먼 빛으로 가는 별과 그 꼬리
func _draw_star(item: RID, place: Rect2, along: float, tone: Color) -> void:
	var unit := place.size.y / 720.0
	for i in range(14, -1, -1):
		var back := along - i * 0.012
		if back < 0.0:
			continue
		var at := place.position + _spot(back) * place.size
		var glow := tone.a * minf(1.0, minf(along, 1.0 - along) * 8.0)
		if i > 0:
			RenderingServer.canvas_item_add_circle(item, at, (4.6 - i * 0.27) * unit, Color(1.0, 0.86, 0.55, glow * 0.4 * (1.0 - i / 15.0)))
			continue
		var points := PackedVector2Array()
		for k in 8:
			points.append(at + Vector2.UP.rotated(k * PI / 4.0) * (15.0 if k % 2 == 0 else 4.4) * unit)
		RenderingServer.canvas_item_add_polygon(item, points, PackedColorArray([Color(1.0, 0.96, 0.84, glow)]))


func _spot(along: float) -> Vector2:
	var whole := 0.0
	for i in ROUTE.size() - 1:
		whole += ROUTE[i].distance_to(ROUTE[i + 1])
	var left := smoothstep(0.0, 1.0, along) * whole
	for i in ROUTE.size() - 1:
		var step := ROUTE[i].distance_to(ROUTE[i + 1])
		if left <= step:
			return ROUTE[i].lerp(ROUTE[i + 1], left / step)
		left -= step
	return ROUTE[-1]
