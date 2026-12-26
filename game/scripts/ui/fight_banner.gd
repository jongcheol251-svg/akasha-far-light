class_name FightBanner
extends Control
## 전투의 시작과 끝을 알리는 짧은 띠. 게임을 멈추지 않고 위에 덧그리기만 하므로 싸움의 결과에는 영향이 없다.
## 시작: 화면을 덮은 두 판이 빗금을 따라 갈라지며 구역이 드러나고 '돌입' 띠가 스친다. 적은 등장 표시가 1초 있으므로 그 전에 다 걷힌다.
## 끝: 마지막 적이 쓰러지면 잠깐 느려지고, 빛의 선이 퍼지며 '전투 종료'와 걸린 시간, 받을 보상이 나온다.
## 화면이 없는 시험에서는 뜨지 않는다. 근거는 studio/design/combat-banners.md

const OPEN := 0.42
const START := 1.55
const END := 1.9
const END_BOSS := 3.0
## 느려지는 정도와 시간(실제 시간)
const SLOW := 0.3
const SLOW_TIME := 0.38
const SLOW_BOSS := 0.7
const GOOD := Color(1.0, 0.86, 0.5)

## 시험용: 화면이 없어도 띄운다
static var forced: bool = false

var game: Game
var title: String = ""
var note: String = ""
var tone: Color = GOOD
var total: float = START
var ending: bool = false
var big: bool = false
## 덮은 판을 여는가
var covered: bool = false
var clock: float = 0.0
var _slow: float = 0.0


static func wanted() -> bool:
	return forced or Look.can_draw()


static func _show(owner_game: Game, words: Array, color: Color) -> FightBanner:
	var old := owner_game.hud.get_node_or_null("FightBanner")
	if old != null:
		owner_game.hud.remove_child(old)
		old.queue_free()
	var out := FightBanner.new()
	out.name = "FightBanner"
	out.game = owner_game
	out.title = words[0]
	out.note = Words.josa(words[1])
	out.tone = color
	out.set_anchors_preset(Control.PRESET_FULL_RECT)
	out.mouse_filter = Control.MOUSE_FILTER_IGNORE
	owner_game.hud.add_child(out)
	return out


static func enter(owner_game: Game, words: Array, color: Color, cover: bool) -> void:
	if not wanted():
		return
	_show(owner_game, words, color).covered = cover
	owner_game.sfx.play("dive")


static func clear(owner_game: Game, words: Array, boss: bool, slow: bool = true) -> void:
	if not wanted():
		return
	var out := _show(owner_game, words, GOOD)
	out.ending = true
	out.big = boss
	out.total = END_BOSS if boss else END
	# 화면 흔들림을 끈 사람에게는 느려지는 연출도 하지 않는다
	if slow and Feedback.shake_scale > 0.0 and owner_game.net == null:
		out._slow = SLOW_BOSS if boss else SLOW_TIME
		Engine.time_scale = SLOW
	owner_game.sfx.play("cleared")


## 띠가 떠 있는 동안 다른 알림을 아래로 내린다
static func shift(owner_game: Game) -> float:
	return 96.0 if owner_game.hud.get_node_or_null("FightBanner") != null else 0.0


func _process(delta: float) -> void:
	# 느려진 동안에도 띠는 제 속도로 움직인다
	var real := minf(delta / maxf(Engine.time_scale, 0.01), 0.05)
	if _slow > 0.0:
		_slow -= real
		if _slow <= 0.0 or game.paused or game.frozen:
			_free_time()
	if not game.paused:
		clock += real
	if clock >= total:
		queue_free()
		return
	queue_redraw()


func _exit_tree() -> void:
	if _slow > 0.0:
		_free_time()


func _free_time() -> void:
	_slow = 0.0
	Engine.time_scale = 1.0


# --- 그리기 ---

func _draw() -> void:
	if covered and clock < OPEN:
		_draw_doors(pow(clampf(clock / OPEN, 0.0, 1.0), 2.4))
	if ending:
		_draw_sweep()
	_draw_band()


## 빗금으로 맞물린 두 판이 양옆으로 열린다
func _draw_doors(open: float) -> void:
	var lean := 92.0
	var shift_x := (size.x * 0.5 + lean + 60.0) * open
	for side: float in [-1.0, 1.0]:
		var edge := -400.0 if side < 0.0 else size.x + 400.0
		var points := PackedVector2Array([Vector2(edge, 0), Vector2(size.x * 0.5 + lean, 0), Vector2(size.x * 0.5 - lean, size.y), Vector2(edge, size.y)])
		for i in points.size():
			points[i].x += side * shift_x
		var deep := Color(Chart.NIGHT.darkened(0.3), 1.0)
		var near := Color(Chart.NIGHT.lerp(tone, 0.24), 1.0)
		draw_polygon(points, PackedColorArray([deep, near, near.darkened(0.25), deep]))
		draw_line(points[1], points[2], tone.lightened(0.4), 4.0, true)
		for i in 3:
			var off := Vector2(side * (26.0 + i * 20.0), 0)
			draw_line(points[1] + off, points[2] + off, Color(tone, 0.4 - i * 0.12), 1.5, true)


## 끝날 때 가운데에서 양옆으로 퍼지는 빛
func _draw_sweep() -> void:
	var t := clampf(clock / 0.5, 0.0, 1.0)
	if t >= 1.0:
		return
	var out := 1.0 - pow(1.0 - t, 3.0)
	var y := _height()
	var reach := size.x * 0.62 * out
	var fade := 1.0 - t
	draw_colored_polygon(PackedVector2Array([Vector2(size.x * 0.5 - reach, y), Vector2(size.x * 0.5, y - 26.0 * fade), Vector2(size.x * 0.5 + reach, y), Vector2(size.x * 0.5, y + 26.0 * fade)]), Color(tone, 0.55 * fade))
	if Actor.flash_enabled:
		draw_rect(Rect2(Vector2.ZERO, size), Color(1.0, 0.97, 0.88, (0.3 if big else 0.16) * fade * fade))


func _height() -> float:
	return size.y * 0.235


func _draw_band() -> void:
	var come := 1.0 - pow(1.0 - clampf((clock - (0.12 if covered else 0.0)) / 0.26, 0.0, 1.0), 3.0)
	var leave := pow(clampf((clock - (total - 0.32)) / 0.32, 0.0, 1.0), 2.0)
	var alpha := come * (1.0 - leave)
	if alpha <= 0.0:
		return
	var y := _height()
	var tall := (62.0 if big else 50.0) * (1.0 - leave * 0.7)
	var dark := Color(0.01, 0.015, 0.06, 0.8 * alpha)
	var none := Color(dark, 0.0)
	# 왼쪽의 조작 안내를 가리지 않는 너비
	var reach := size.x * (0.3 if big else 0.21) * lerpf(0.4, 1.0, come)
	var middle := size.x * 0.5
	for side: float in [-1.0, 1.0]:
		var far := middle + side * reach
		var near := middle + side * reach * 0.5
		draw_polygon(PackedVector2Array([Vector2(middle, y - tall), Vector2(near, y - tall), Vector2(near, y + tall), Vector2(middle, y + tall)]), PackedColorArray([dark, dark, dark, dark]))
		draw_polygon(PackedVector2Array([Vector2(near, y - tall), Vector2(far, y - tall), Vector2(far, y + tall), Vector2(near, y + tall)]), PackedColorArray([dark, none, none, dark]))
		for edge: float in [-tall, tall]:
			draw_polyline_colors(PackedVector2Array([Vector2(middle, y + edge), Vector2(near, y + edge), Vector2(far, y + edge)]), PackedColorArray([Color(tone, alpha), Color(tone, 0.8 * alpha), Color(tone, 0.0)]), 1.6, true)
	var font := Chart.serif()
	var size_value := 56 if big else 44
	# 시작은 글자가 벌어졌다 모이고, 끝은 모였다가 천천히 벌어진다
	var spread := lerpf(38.0, 9.0, come) if not ending else 7.0 + clock * 5.0
	var widths: Array[float] = []
	var wide := -spread
	for letter in title:
		widths.append(font.get_string_size(letter, HORIZONTAL_ALIGNMENT_LEFT, -1, size_value).x)
		wide += widths[-1] + spread
	var x := middle - wide * 0.5
	var base := y + (4.0 if note != "" else 16.0) + (4.0 if big else 0.0)
	for i in title.length():
		draw_string_outline(font, Vector2(x, base), title[i], HORIZONTAL_ALIGNMENT_LEFT, -1, size_value, 10, Color(0.01, 0.015, 0.06, 0.9 * alpha))
		draw_string(font, Vector2(x, base), title[i], HORIZONTAL_ALIGNMENT_LEFT, -1, size_value, Color(tone.lerp(Color.WHITE, 0.45), alpha))
		x += widths[i] + spread
	for side: float in [-1.0, 1.0]:
		var at := Vector2(middle + side * (wide * 0.5 + 44.0), base - size_value * 0.33)
		Chart.star(self, at, 12.0, Color(tone, alpha))
		draw_line(at + Vector2(side * 18.0, 0), at + Vector2(side * (18.0 + 84.0 * come), 0), Color(tone, 0.7 * alpha), 1.4, true)
	if note != "":
		var body := Chart.body()
		var half := body.get_string_size(note, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x * 0.5
		var spot := Vector2(middle - half, y + tall - 14.0)
		draw_string_outline(body, spot, note, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, 6, Color(0.01, 0.015, 0.06, 0.9 * alpha))
		draw_string(body, spot, note, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.93, 0.94, 1.0, alpha))
