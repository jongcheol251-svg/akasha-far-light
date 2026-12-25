class_name RegionIntro
extends Screen
## 새 지역에 들어설 때의 돌입 장면: 별빛이 쏟아지는 어둠 속에 지역의 이름이 나타나고, 두 판이 갈라지며 그 지역이 드러난다.
## 처음 가는 지역은 길게, 다시 가면 짧게. 아무 키나 누르면 넘어간다. 화면이 없는 시험에서는 뜨지 않는다

const LONG := 3.2
const SHORT := 1.9
const OUT := 0.5
const ORDER: Array[String] = ["첫 번째 지역", "두 번째 지역", "세 번째 지역", "마지막 지역"]
const TONES: Array[Color] = [Color(0.55, 0.82, 1.0), Color(0.42, 0.9, 0.82), Color(1.0, 0.62, 0.5), Color(0.78, 0.68, 1.0)]

var region: int = 0
var note: String = ""
var clock: float = 0.0
var total: float = LONG
var _told: bool = false


static func meet(save: Save, state: RunState) -> RegionIntro:
	var out := RegionIntro.new()
	out.region = state.region
	var key := "region_%d" % state.region
	out.total = SHORT if save.data["seen"].has(key) else LONG
	save.data["seen"][key] = true
	if state.region == 3:
		out.note = "빛의 근원으로 가는 항로 좌표를 찾으세요."
	else:
		var left := int(Regions.ALL[state.region]["rooms"]) - state.index
		out.note = "%d번 구역  ·  보스까지 %d구역" % [state.number, left]
	return out


func build() -> void:
	_panel.get_parent().visible = false
	_shade.color = Color(0, 0, 0, 0)
	modulate.a = 1.0
	if app.game != null:
		app.game.sfx.play("arrive")


func skip() -> void:
	if clock > 0.2:
		clock = maxf(clock, total - OUT)


func _process(delta: float) -> void:
	# 새 지역을 불러오느라 걸린 시간은 세지 않는다
	clock += minf(delta, 0.05)
	if clock >= total - OUT and not _told:
		_told = true
		if app.game != null:
			app.game.sfx.play("dive")
	if clock >= total:
		close()
		return
	queue_redraw()


func _input(event: InputEvent) -> void:
	if (event is InputEventKey and event.pressed and not event.echo) or (event is InputEventMouseButton and event.pressed) or (event is InputEventJoypadButton and event.pressed):
		skip()
		get_viewport().set_input_as_handled()


func _unhandled_input(_event: InputEvent) -> void:
	pass


func _draw() -> void:
	var tone := TONES[region]
	var open := pow(clampf((clock - (total - OUT)) / OUT, 0.0, 1.0), 2.4)
	var lean := 110.0
	var shift := (size.x * 0.5 + lean + 60.0) * open
	for side: float in [-1.0, 1.0]:
		var edge := -400.0 if side < 0.0 else size.x + 400.0
		var points := PackedVector2Array([Vector2(edge, 0), Vector2(size.x * 0.5 + lean, 0), Vector2(size.x * 0.5 - lean, size.y), Vector2(edge, size.y)])
		for i in points.size():
			points[i].x += side * shift
		var deep := Chart.NIGHT.darkened(0.45)
		var near := Color(Chart.NIGHT.lerp(tone, 0.2), 1.0)
		draw_polygon(points, PackedColorArray([deep, near, near, deep]))
		if open > 0.0:
			draw_line(points[1], points[2], tone.lightened(0.4), 5.0, true)
	var show_now := 1.0 - clampf(open * 3.0, 0.0, 1.0)
	if show_now <= 0.0:
		return
	_draw_stars(tone, show_now)
	_draw_title(tone, show_now)


## 가운데에서 바깥으로 쏟아지는 별빛. 처음에는 길고 빠르다가 잦아든다
func _draw_stars(tone: Color, alpha: float) -> void:
	var middle := size * Vector2(0.5, 0.46)
	var calm := 1.0 - pow(1.0 - clampf(clock / 0.9, 0.0, 1.0), 3.0)
	for i in 130:
		var a := absi(hash(i * 17 + 5))
		var way := Vector2.RIGHT.rotated(float(a % 6283) / 1000.0)
		var pace := 0.5 + float(a / 6283 % 100) / 100.0
		var far := fposmod(float(a / 97 % 1000) / 1000.0 + (calm * 0.75 + clock * 0.03) * pace, 1.0)
		var from := 60.0 + far * far * size.x * 0.62
		var long := lerpf(150.0, 3.0, calm) * pace * (0.3 + far)
		draw_line(middle + way * from, middle + way * (from + long), Color(tone.lerp(Color.WHITE, 0.5), alpha * minf(far * 3.0, 1.0) * (0.25 + 0.5 * pace)), 1.2 + far * 1.4, true)


func _draw_title(tone: Color, alpha: float) -> void:
	var middle := size * Vector2(0.5, 0.46)
	var come := 1.0 - pow(1.0 - clampf((clock - 0.28) / 0.5, 0.0, 1.0), 3.0)
	if come <= 0.0:
		return
	alpha *= come
	for ring: Array in [[300.0, 0.05], [215.0, 0.08]]:
		draw_colored_polygon(Chart.star_points(middle + Vector2(0, -8), ring[0] * lerpf(0.6, 1.0, come)), Color(tone, ring[1] * alpha))
	_line(ORDER[region], Chart.body(), 21, middle.y - 78.0, tone.lightened(0.35), alpha, 6.0)
	_line(Regions.ALL[region]["name"], Chart.serif(), 82, middle.y + 26.0, Color(1.0, 0.98, 0.92), alpha, lerpf(46.0, 12.0, come))
	var reach := 330.0 * come
	for side: float in [-1.0, 1.0]:
		draw_line(Vector2(middle.x + side * 16.0, middle.y + 62.0), Vector2(middle.x + side * reach, middle.y + 62.0), Color(Chart.GOLD, 0.8 * alpha), 1.5, true)
		Chart.star(self, Vector2(middle.x + side * reach, middle.y + 62.0), 7.0, Color(Chart.GOLD, alpha))
	Chart.star(self, Vector2(middle.x, middle.y + 62.0), 12.0, Color(Chart.GOLD, alpha))
	_line(note, Chart.body(), 21, middle.y + 102.0, Color(0.88, 0.9, 1.0), alpha * clampf((clock - 0.6) / 0.3, 0.0, 1.0), 1.0)


func _line(text: String, font: Font, size_value: int, y: float, color: Color, alpha: float, spread: float) -> void:
	var wide := -spread
	for letter in text:
		wide += font.get_string_size(letter, HORIZONTAL_ALIGNMENT_LEFT, -1, size_value).x + spread
	var x := size.x * 0.5 - wide * 0.5
	for letter in text:
		draw_string_outline(font, Vector2(x, y), letter, HORIZONTAL_ALIGNMENT_LEFT, -1, size_value, 10, Color(0.01, 0.015, 0.06, 0.7 * alpha))
		draw_string(font, Vector2(x, y), letter, HORIZONTAL_ALIGNMENT_LEFT, -1, size_value, Color(color, alpha))
		x += font.get_string_size(letter, HORIZONTAL_ALIGNMENT_LEFT, -1, size_value).x + spread
