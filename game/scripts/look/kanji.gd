class_name Kanji
extends Control
## 기술의 이름을 붓글씨 한 글자로 화면에 쾅 찍는다. 같은 낱말의 글자가 이어지면 오른쪽에 세로로 쌓이고, 네 글자가 모이면 한꺼번에 다시 울린다.
## 글꼴을 쓰지 않는다. 획을 점으로 적어 두고 붓 자국을 직접 그린다. 보이기만 한다

const WORDS: Array[String] = ["怪力亂神", "百鬼夜行"]
## 글자마다의 획. 100칸 안의 점이다
const STROKES := {
	"怪": [[14, 32, 9, 50], [32, 28, 38, 41], [23, 7, 23, 94], [45, 15, 86, 14, 74, 36, 43, 57], [52, 23, 68, 43, 95, 56], [51, 69, 87, 68], [69, 55, 69, 90], [42, 91, 96, 91]],
	"力": [[14, 35, 82, 33, 79, 68, 70, 92, 57, 82], [48, 6, 46, 44, 34, 72, 10, 94]],
	"亂": [[46, 5, 11, 13], [12, 20, 17, 29], [26, 18, 29, 28], [43, 15, 36, 28], [14, 35, 43, 34, 29, 45], [9, 48, 9, 66], [9, 48, 50, 48, 50, 66], [27, 51, 20, 61, 37, 60], [14, 71, 46, 70, 32, 85, 8, 96], [18, 77, 32, 88, 52, 95], [64, 7, 64, 83, 72, 93, 92, 92, 95, 74]],
	"神": [[24, 5, 31, 16], [9, 28, 41, 27, 26, 48, 7, 63], [26, 46, 26, 95], [32, 50, 43, 61], [53, 24, 53, 71], [53, 24, 91, 24, 91, 71], [53, 47, 91, 47], [53, 70, 91, 70], [72, 5, 72, 96]],
	"百": [[8, 14, 92, 13], [50, 15, 41, 33], [24, 35, 24, 95], [24, 35, 77, 35, 77, 95], [24, 62, 77, 62], [24, 90, 77, 90]],
	"鬼": [[51, 3, 42, 17], [21, 19, 21, 55], [21, 19, 79, 19, 79, 55], [21, 36, 79, 36], [50, 19, 50, 54], [21, 54, 79, 54], [42, 55, 36, 76, 10, 95], [56, 55, 56, 84, 64, 94, 92, 93, 95, 78], [76, 62, 67, 78, 84, 77], [82, 68, 89, 82]],
	"夜": [[50, 3, 50, 16], [9, 19, 91, 18], [32, 25, 22, 46, 6, 61], [24, 45, 24, 95], [57, 26, 49, 48, 38, 61], [54, 39, 85, 38, 70, 69, 37, 96], [54, 52, 63, 62], [50, 63, 68, 81, 95, 95]],
	"行": [[34, 5, 24, 19, 9, 30], [37, 28, 24, 48, 7, 61], [24, 47, 24, 95], [48, 19, 91, 18], [44, 45, 95, 44], [75, 45, 75, 86, 68, 94, 58, 86]]}
const SLAM := 0.09
const BIG := 0.5
const SETTLE := 0.26
const STAY := 9.0
const LAST := 1.5

var game: Game
## {sign, tone, clock, slot, seed}
var _marks: Array[Dictionary] = []
var _full: float = -1.0
static var _brushed: Dictionary = {}


static func stamp(owner_game: Game, sign_: String, color: Color) -> void:
	owner_game.sfx.play("stamp", -5.0)
	owner_game.feedback.shake(0.5, 0.3)
	if not Look.can_draw() or owner_game.hud == null:
		return
	var board := owner_game.hud.get_node_or_null("Kanji") as Kanji
	if board == null:
		board = Kanji.new()
		board.name = "Kanji"
		board.game = owner_game
		board.set_anchors_preset(Control.PRESET_FULL_RECT)
		board.mouse_filter = Control.MOUSE_FILTER_IGNORE
		owner_game.hud.add_child(board)
		owner_game.hud.move_child(board, 0)
	board._put(sign_, color)


func _put(sign_: String, color: Color) -> void:
	# 바로 앞 글자에 이어지는 글자면 그 밑에 쌓는다
	var follows := false
	if not _marks.is_empty():
		for word in WORDS:
			var at := word.find(sign_)
			follows = follows or at > 0 and word[at - 1] == _marks[-1]["sign"] and _marks[-1]["clock"] < STAY
	if not follows:
		_marks.clear()
	_full = -1.0
	_marks.append({"sign": sign_, "tone": color, "clock": 0.0, "slot": _marks.size(), "shake": randf() * 9.0})


func _process(delta: float) -> void:
	if _marks.is_empty():
		return
	for mark in _marks:
		mark["clock"] += delta
	if _marks.size() == 4:
		if _full < 0.0 and _marks[-1]["clock"] > BIG + SETTLE:
			_full = 0.0
			game.sfx.play("stamp", -3.0)
			game.feedback.shake(0.4, 0.25)
		elif _full >= 0.0:
			_full += delta
	if _marks[-1]["clock"] > STAY or _full > LAST:
		_marks.clear()
	queue_redraw()


## 붓으로 그은 한 획: 처음은 굵게 눌리고, 가운데는 가늘어졌다가, 끝은 삐쳐 나간다. [가운데, 굵기, 조각들]
static func _brush(sign_: String) -> Array:
	if _brushed.has(sign_):
		return _brushed[sign_]
	var middle := PackedVector2Array()
	var wide := PackedFloat32Array()
	var quads: Array[PackedVector2Array] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = sign_.unicode_at(0)
	for stroke: Array in STROKES[sign_]:
		var curve := Curve2D.new()
		var points := PackedVector2Array()
		for i in range(0, stroke.size(), 2):
			points.append(Vector2(stroke[i], stroke[i + 1]) - Vector2(50, 50))
		for i in points.size():
			var bend := Vector2.ZERO
			if i > 0 and i + 1 < points.size():
				bend = (points[i + 1] - points[i - 1]).normalized() * 3.0
			curve.add_point(points[i], -bend, bend)
		var long := curve.get_baked_length()
		var steps := maxi(int(long / 2.0), 5)
		var left := PackedVector2Array()
		var right := PackedVector2Array()
		for i in steps + 1:
			var k := float(i) / steps
			var at := curve.sample_baked(long * k)
			var next := curve.sample_baked(minf(long * k + 0.8, long)) - curve.sample_baked(maxf(long * k - 0.8, 0.0))
			var side := next.normalized().orthogonal()
			var thick := lerpf(6.6, 4.3, smoothstep(0.0, 0.35, k)) + 1.6 * smoothstep(0.55, 0.85, k)
			thick *= lerpf(1.0, 0.2, smoothstep(0.9, 1.0, k)) * lerpf(0.55, 1.0, smoothstep(0.0, 0.05, k))
			left.append(at + side * (thick + rng.randf_range(-0.5, 0.5)))
			right.append(at - side * (thick + rng.randf_range(-0.5, 0.5)))
			middle.append(at)
			wide.append(thick)
		for i in steps:
			quads.append(PackedVector2Array([left[i], left[i + 1], right[i + 1], right[i]]))
	_brushed[sign_] = [middle, wide, quads]
	return _brushed[sign_]


## fat이 있으면 그만큼 두꺼운 먹 테두리를 그린다
func _glyph(sign_: String, at: Vector2, tall: float, color: Color, fat: float = 0.0) -> void:
	var unit := tall / 100.0
	var made := _brush(sign_)
	draw_set_transform(at, 0.0, Vector2(unit, unit))
	for i in made[0].size():
		draw_circle(made[0][i], maxf(made[1][i] * (1.0 if fat > 0.0 else 0.86), 1.2) + fat, color)
	if fat <= 0.0:
		for quad: PackedVector2Array in made[2]:
			if absf((quad[1] - quad[0]).cross(quad[3] - quad[0])) > 0.05 and Geometry2D.triangulate_polygon(quad).size() == 6:
				draw_colored_polygon(quad, color)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw() -> void:
	if _marks.is_empty():
		return
	var side := size.y * 0.115
	for mark in _marks:
		var age: float = mark["clock"]
		var tone: Color = mark["tone"]
		var slot := Vector2(size.x - side * 0.95, size.y * 0.27 + side * 1.06 * int(mark["slot"]))
		var middle := Vector2(size.x * 0.5, size.y * 0.29)
		var go := smoothstep(BIG, BIG + SETTLE, age)
		var tall := lerpf(size.y * 0.42, side, go)
		var at := middle.lerp(slot, go)
		var ink := 1.0
		if age < SLAM:
			# 화면 밖에서 내리꽂힌다
			tall *= lerpf(3.2, 1.0, pow(age / SLAM, 2.0))
			ink = age / SLAM
		else:
			var jolt := clampf(1.0 - (age - SLAM) / 0.22, 0.0, 1.0) * Feedback.shake_scale
			at += Vector2(sin(age * 97.0 + mark["shake"]), cos(age * 83.0)) * 11.0 * jolt
			tall *= 1.0 + 0.1 * jolt
		if go <= 0.0 and age >= SLAM:
			_splash(at, tall, tone, age - SLAM, mark["shake"])
		var shine := clampf(1.0 - (age - SLAM) / 0.12, 0.0, 1.0) if age >= SLAM else 0.0
		if _full >= 0.0:
			shine = clampf(1.0 - _full / 0.25, 0.0, 1.0)
			tall *= 1.0 + 0.3 * shine
			ink = clampf((LAST - _full) / 0.4, 0.0, 1.0)
		elif go >= 1.0:
			ink = clampf((STAY - age) / 0.5, 0.0, 1.0)
		_glyph(mark["sign"], at, tall, Color(0.03, 0.0, 0.02, ink), 3.4)
		_glyph(mark["sign"], at, tall, Color(tone.lerp(Color(1.0, 0.96, 0.86), 0.25 + 0.75 * shine), ink))


## 찍힌 자리에서 사방으로 튀는 먹과 번지는 고리
func _splash(at: Vector2, tall: float, tone: Color, age: float, turn: float) -> void:
	var k := clampf(age / 0.38, 0.0, 1.0)
	if k >= 1.0:
		return
	draw_arc(at, tall * (0.45 + 0.75 * sqrt(k)), 0.0, TAU, 48, Color(tone.lightened(0.5), (1.0 - k) * 0.7), 14.0 * (1.0 - k) + 1.0, true)
	for i in 22:
		var way := Vector2.from_angle(turn + TAU * i / 22.0 + 0.19 * sin(i * 5.3))
		var far := tall * (0.42 + (0.35 + 0.3 * absf(sin(i * 2.7))) * sqrt(k))
		var long := tall * 0.16 * (1.0 - k) * (0.6 + 0.4 * absf(cos(i * 3.1)))
		draw_line(at + way * far, at + way * (far + long), Color(0.04, 0.0, 0.02, 0.9 * (1.0 - k)), 13.0 * (1.0 - k) + 2.0, true)
		draw_line(at + way * far, at + way * (far + long * 0.8), Color(tone.lightened(0.3), 1.0 - k), 6.0 * (1.0 - k) + 1.0, true)
