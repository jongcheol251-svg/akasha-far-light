class_name BossIntro
extends Screen
## 지역의 보스를 만나는 순간의 대결 장면: 왼쪽에 모험가, 오른쪽에 보스의 초상화가 미끄러져 들어오고 가운데에 VS가 박힌다.
## 처음 만난 보스는 길게, 다시 만나면 짧게 보여 준다. 엔터를 꾹 누르면 넘어가고, 설정에서 아예 끌 수도 있다. 화면이 없는 시험에서는 뜨지 않는다

const LONG := 3.4
const SHORT := 1.9
## 미끄러져 들어오는 시간, VS가 박히는 때, 갈라져 나가는 시간
const SLIDE := 0.34
const SLAM := 0.5
const OUT := 0.32
const GAP := 26.0
const GOLD := Color(1.0, 0.86, 0.5)

## 시험용: 화면이 없어도 띄운다
static var forced: bool = false

var who: String = "lisha"
var kinds: Array = []
var clock: float = 0.0
var total: float = LONG
var _slammed: bool = false
## 아래부터: 판과 모험가, 보스의 도트, 이름과 VS
var _stage: Control
var _foes: Control
var _front: Control
static var _bounds: Dictionary = {}
var _face_art: Texture2D
## 보스의 초상화. 하나라도 없으면 비워 두고 도트로 그린다
var _foe_art: Array[Texture2D] = []
var _lines: Array[Vector3] = []
var hold: HoldSkip


static func wanted() -> bool:
	return forced or Look.can_draw()


## 만난 적이 있으면 짧게
static func meet(save: Save, hero: String, bosses: Array) -> BossIntro:
	var out := BossIntro.new()
	out.who = hero
	out.kinds = bosses
	var key := "vs_%s" % bosses[0]
	out.total = SHORT if save.data["seen"].has(key) else LONG
	save.data["seen"][key] = true
	return out


func build() -> void:
	_panel.get_parent().visible = false
	_shade.color = Color(0, 0, 0, 0)
	modulate.a = 1.0
	_face_art = Portraits.face(who, {"sirius": "angry", "florain": "angry", "boden": "broadcast_grin"}.get(who, Portraits.OWN.get(who, "neutral")))
	for kind: String in kinds:
		_foe_art.append(Portraits.boss(kind))
	if _foe_art.has(null):
		_foe_art.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(kinds)
	for i in 46:
		_lines.append(Vector3(rng.randf(), rng.randf(), rng.randf()))
	_stage = _layer(_paint, CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS)
	_foes = _layer(_paint_foes, CanvasItem.TEXTURE_FILTER_NEAREST)
	_front = _layer(_paint_front, CanvasItem.TEXTURE_FILTER_LINEAR)
	hold = add_hold(skip)
	_play("versus_in")


func _layer(paint: Callable, filter: CanvasItem.TextureFilter) -> Control:
	var out := Control.new()
	out.set_anchors_preset(Control.PRESET_FULL_RECT)
	out.mouse_filter = Control.MOUSE_FILTER_IGNORE
	out.texture_filter = filter
	out.draw.connect(paint)
	add_child(out)
	return out


func redraw() -> void:
	for part: Control in [_stage, _foes, _front]:
		part.queue_redraw()


func _play(title: String) -> void:
	if app.game != null:
		app.game.sfx.play(title)


func skip() -> void:
	if clock > 0.2:
		clock = maxf(clock, total - OUT)


func _process(delta: float) -> void:
	# 처음 그릴 때 그림을 불러오느라 걸린 시간은 세지 않는다
	clock += minf(delta, 0.05)
	if clock >= SLAM and not _slammed:
		_slammed = true
		_play("versus")
	if clock >= total:
		close()
		return
	redraw()


func _input(event: InputEvent) -> void:
	hold.hear(event)


func _unhandled_input(_event: InputEvent) -> void:
	pass


# --- 그리기 ---

static func boss_color(kind: String) -> Color:
	var color: Color = Bosses.find(kind)["color"]
	return Color.from_hsv(color.h, clampf(color.s, 0.35, 0.8), 0.95)


## 빗금으로 나뉜 한쪽 판. side는 -1이 왼쪽
func _slab(size_now: Vector2, side: float, shift: float) -> PackedVector2Array:
	var top := size_now.x * 0.5 + 92.0 + side * GAP * 0.5
	var low := size_now.x * 0.5 - 92.0 + side * GAP * 0.5
	var edge := -400.0 if side < 0.0 else size_now.x + 400.0
	var out := PackedVector2Array([Vector2(edge, 0), Vector2(top, 0), Vector2(low, size_now.y), Vector2(edge, size_now.y)])
	for i in out.size():
		out[i].x += side * shift
	return out


func _come() -> float:
	return 1.0 - pow(1.0 - clampf(clock / SLIDE, 0.0, 1.0), 3.0)


func _leave_now() -> float:
	return pow(clampf((clock - (total - OUT)) / OUT, 0.0, 1.0), 2.0)


## 두 판이 가운데에서 벌어진 거리
func _shift() -> float:
	return _stage.size.x * 0.62 * maxf(1.0 - _come(), _leave_now())


func _hit() -> float:
	return clampf((clock - SLAM) / 0.22, 0.0, 1.0)


func _quake() -> Vector2:
	if not _slammed or _hit() >= 1.0:
		return Vector2.ZERO
	return Vector2(sin(clock * 91.0), cos(clock * 77.0)) * 14.0 * (1.0 - _hit()) * Feedback.shake_scale


func _paint() -> void:
	var area := _stage.size
	var shift := _shift()
	_stage.draw_set_transform(_quake())
	_stage.draw_rect(Rect2(-40, -40, area.x + 80, area.y + 80), Color(0.01, 0.015, 0.05, 0.94 * _come() * (1.0 - _leave_now())))
	var mine := Portraits.color(who)
	var theirs := boss_color(kinds[0])
	for item: Array in [[-1.0, mine], [1.0, theirs]]:
		_side_panel(area, item[0], item[1], shift)
	_draw_hero(area, shift)
	_draw_foe_art(area, shift)


func _paint_front() -> void:
	var area := _stage.size
	var hit := _hit()
	var leave := _leave_now()
	_front.draw_set_transform(_quake())
	_draw_names(area, _shift(), Portraits.color(who), boss_color(kinds[0]))
	if clock >= SLAM and leave < 1.0:
		_draw_vs(area, hit, 1.0 - leave)
	if _slammed and hit < 1.0 and Actor.flash_enabled:
		_front.draw_rect(Rect2(-40, -40, area.x + 80, area.y + 80), Color(1, 1, 1, 0.75 * (1.0 - hit) * (1.0 - hit)))


func _side_panel(area: Vector2, side: float, tone: Color, shift: float) -> void:
	var slab := _slab(area, side, shift)
	var deep := Color(tone.darkened(0.82), 1.0)
	var near := Color(tone.darkened(0.5), 1.0)
	_stage.draw_polygon(slab, PackedColorArray([deep, near, near.darkened(0.25), deep]))
	# 빠르게 지나가는 빛줄기. 두 편이 서로를 향해 흐른다
	for line in _lines:
		var y := line.y * area.y
		var speed := 500.0 + line.z * 1300.0
		var wide := 60.0 + line.z * 240.0
		var limit := area.x * 0.5 - (y / area.y - 0.5) * 184.0
		var along := fposmod(line.x * area.x + clock * speed, limit + wide * 2.0) - wide * 2.0
		var from := along if side < 0.0 else area.x - along
		var to := from + wide * (1.0 if side < 0.0 else -1.0)
		if side < 0.0:
			to = minf(to, limit - GAP)
			if from >= to:
				continue
		else:
			to = maxf(to, limit + GAP)
			if from <= to:
				continue
		_stage.draw_line(Vector2(from + side * shift, y), Vector2(to + side * shift, y), Color(tone, 0.08 + line.z * 0.2), 1.0 + line.z * 3.0)
	# 가운데로 난 밝은 모서리
	_stage.draw_line(slab[1], slab[2], tone.lightened(0.45), 5.0, true)


func _draw_hero(area: Vector2, shift: float) -> void:
	if _face_art == null:
		return
	var tall := area.y * 0.98
	var drift := lerpf(-26.0, 10.0, clampf(clock / total, 0.0, 1.0))
	var at := Vector2(area.x * 0.235 - tall * 0.5 - shift + drift, area.y - tall + 6.0)
	_clip_art(_face_art, Rect2(at + Vector2(-16, 10), Vector2(tall, tall)), _slab(area, -1.0, shift), Color(0, 0, 0, 0.4))
	_clip_art(_face_art, Rect2(at, Vector2(tall, tall)), _slab(area, -1.0, shift), Color.WHITE)


## 보스의 초상화. 둘이면 첫째가 앞에 서고 둘째가 그 뒤 바깥쪽에 선다
func _draw_foe_art(area: Vector2, shift: float) -> void:
	var alone := _foe_art.size() == 1
	var tall := area.y * (0.98 if alone else 0.88)
	var drift := lerpf(-26.0, 10.0, clampf(clock / total, 0.0, 1.0))
	for i in range(_foe_art.size() - 1, -1, -1):
		var at := Vector2(area.x * (0.765 if alone else 0.665 + 0.215 * i) - tall * 0.5 + shift - drift, area.y - tall + 6.0)
		_clip_art(_foe_art[i], Rect2(at + Vector2(16, 10), Vector2(tall, tall)), _slab(area, 1.0, shift), Color(0, 0, 0, 0.4))
		_clip_art(_foe_art[i], Rect2(at, Vector2(tall, tall)), _slab(area, 1.0, shift), Color.WHITE)


## 초상화를 빗금 안쪽만 그린다
func _clip_art(art: Texture2D, to: Rect2, slab: PackedVector2Array, tone: Color) -> void:
	var square := PackedVector2Array([to.position, to.position + Vector2(to.size.x, 0), to.end, to.position + Vector2(0, to.size.y)])
	for part in Geometry2D.intersect_polygons(square, slab):
		var uvs := PackedVector2Array()
		for p in part:
			uvs.append((p - to.position) / to.size)
		_stage.draw_colored_polygon(part, tone, uvs, art)


## 초상화가 아직 없는 보스는 게임에서 보던 도트를 크게 키워 그린다
func _paint_foes() -> void:
	if not _foe_art.is_empty():
		return
	var area := _stage.size
	var shift := _shift()
	_foes.draw_set_transform(_quake())
	var count := kinds.size()
	for i in range(count - 1, -1, -1):
		var about := Bosses.find(kinds[i])
		var sheet := DotActor.sheet_for(kinds[i], about)
		if sheet == "":
			continue
		var info: Dictionary = DotSheets.ALL[sheet]
		var cell := Vector2(info["cell"])
		var row: int = info["rows"]["windup" if clock >= SLAM and int(clock * 3.0) % 2 == 0 else "idle"][0]
		# 칸의 여백을 뺀 몸의 크기에 맞춘다
		var body := _body_of(sheet, cell, info["rows"]["idle"][0])
		var room := area * (Vector2(0.4, 0.66) if count == 1 else Vector2(0.23, 0.52))
		var zoom := maxf(floorf(minf(room.y / body.size.y, room.x / body.size.x) * 2.0) * 0.5, 1.0)
		var wide := cell * zoom
		var spot := Vector2(area.x * (0.775 if count == 1 else 0.68 + 0.19 * i) + shift - lerpf(-26.0, 10.0, clampf(clock / total, 0.0, 1.0)), area.y * (0.83 if i == 0 else 0.7))
		var box_now := Rect2((spot - Vector2(body.get_center().x, body.end.y) * zoom).round(), wide)
		var middle := spot - Vector2(0, body.size.y * zoom * 0.5)
		var tone := boss_color(kinds[i])
		_foes.draw_circle(middle, body.size.y * zoom * 0.68, Color(tone, 0.12))
		_foes.draw_circle(middle, body.size.y * zoom * 0.54, Color(tone, 0.13))
		var part := Rect2(Vector2(0, row * cell.y), cell)
		_art(sheet, Rect2(box_now.position + Vector2(18, 12), wide), part, Color(0, 0, 0, 0.45))
		_art(sheet, box_now, part, Color.WHITE.lerp(Color(about["tint"]).lightened(0.35), 0.55) if about.get("stand_in", "") == sheet else Color.WHITE)


## 한 칸 안에서 그림이 있는 자리
static func _body_of(sheet: String, cell: Vector2, row: int) -> Rect2:
	if not _bounds.has(sheet):
		var image := Chart.art_of("res://assets/dots/%s.png" % sheet).get_image()
		_bounds[sheet] = Rect2(image.get_region(Rect2i(0, row * int(cell.y), int(cell.x), int(cell.y))).get_used_rect())
	return _bounds[sheet]


func _art(sheet: String, to: Rect2, from: Rect2, tone: Color) -> void:
	_foes.draw_texture_rect_region(Chart.art_of("res://assets/dots/%s.png" % sheet), to, from, tone)


func _draw_names(area: Vector2, shift: float, mine: Color, theirs: Color) -> void:
	var late := 1.0 - pow(1.0 - clampf((clock - 0.24) / 0.3, 0.0, 1.0), 3.0)
	var slide := shift + 420.0 * (1.0 - late)
	var y := area.y - 128.0
	_plate(Rect2(-slide, y, area.x * 0.43, 86), mine, Heroes.ALL[who]["name"], Heroes.ALL[who]["title"], HORIZONTAL_ALIGNMENT_LEFT)
	var title := " & ".join(kinds.map(func(kind: String) -> String: return Bosses.find(kind)["name"]))
	_plate(Rect2(area.x * 0.57 + slide, y, area.x * 0.43, 86), theirs, title, Bosses.find(kinds[0]).get("title", ""), HORIZONTAL_ALIGNMENT_RIGHT)


func _plate(area: Rect2, tone: Color, title: String, note: String, side: HorizontalAlignment) -> void:
	var left := side == HORIZONTAL_ALIGNMENT_LEFT
	var lean := 34.0
	var points := PackedVector2Array([area.position, area.position + Vector2(area.size.x, 0), area.end, area.position + Vector2(0, area.size.y)])
	if left:
		points[1].x += lean
	else:
		points[3].x -= lean
	_front.draw_colored_polygon(points, Color(0.02, 0.03, 0.1, 0.9))
	_front.draw_line(points[0], points[1], tone, 3.0, true)
	_front.draw_line(points[3], points[2], Color(tone, 0.6), 1.5, true)
	var inner := area.size.x - 92.0
	var size_value := 38
	while size_value > 20 and Chart.serif().get_string_size(title, side, -1, size_value).x > inner:
		size_value -= 2
	var x := area.position.x + 46.0
	_front.draw_string(Chart.serif(), Vector2(x, area.position.y + 45), title, side, inner, size_value, Color.WHITE)
	_front.draw_string(Chart.serif(), Vector2(x, area.position.y + 73), note, side, inner, 20, tone.lightened(0.45))


func _draw_vs(area: Vector2, hit: float, alpha: float) -> void:
	var at := Vector2(area.x * 0.5, area.y * 0.44)
	var grow := lerpf(2.6, 1.0, 1.0 - pow(1.0 - hit, 3.0))
	for ring: Array in [[250.0, 0.2], [190.0, 0.35]]:
		_front.draw_colored_polygon(Chart.star_points(at, ring[0] * lerpf(0.4, 1.0, hit)), Color(GOLD, ring[1] * alpha))
	var font := Chart.serif()
	var size_value := int(150 * grow)
	var wide := font.get_string_size("VS", HORIZONTAL_ALIGNMENT_LEFT, -1, size_value).x
	var spot := at + Vector2(-wide * 0.5, size_value * 0.36)
	_front.draw_string_outline(font, spot + Vector2(6, 8), "VS", HORIZONTAL_ALIGNMENT_LEFT, -1, size_value, 26, Color(0, 0, 0, 0.6 * alpha))
	_front.draw_string_outline(font, spot, "VS", HORIZONTAL_ALIGNMENT_LEFT, -1, size_value, 18, Color(0.25, 0.07, 0.05, alpha))
	_front.draw_string(font, spot, "VS", HORIZONTAL_ALIGNMENT_LEFT, -1, size_value, Color(GOLD, alpha))
