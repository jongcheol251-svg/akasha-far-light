class_name CallCut
extends Control
## 지원을 부른 순간: 유물의 주인이 화면 왼쪽을 스치며 누가 무엇으로 돕는지 알린다. 게임은 멈추지 않는다

const TIME := 1.15

var who: String = ""
var title: String = ""
var note: String = ""
var tone: Color = Color.WHITE
var clock: float = 0.0
var _face: Texture2D


static func play(hud: Hud, owner_id: String, name_of: String, color: Color, full: bool) -> void:
	if not FightBanner.wanted():
		return
	var old := hud.get_node_or_null("CallCut")
	if old != null:
		hud.remove_child(old)
		old.queue_free()
	var out := CallCut.new()
	out.name = "CallCut"
	out.who = owner_id
	out.title = name_of
	out.note = "%s의 전력 지원!" % Texts.NAMES[owner_id] if full else "%s의 지원" % Texts.NAMES[owner_id]
	out.note = Words.josa(out.note)
	out.tone = color
	out._face = Portraits.face(owner_id, "determined" if owner_id == "lisha" else "happy")
	out.set_anchors_preset(Control.PRESET_FULL_RECT)
	out.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(out)


func _process(delta: float) -> void:
	clock += minf(delta / maxf(Engine.time_scale, 0.01), 0.05)
	if clock >= TIME:
		queue_free()
	queue_redraw()


func _draw() -> void:
	var come := 1.0 - pow(1.0 - clampf(clock / 0.2, 0.0, 1.0), 3.0)
	var leave := pow(clampf((clock - TIME + 0.25) / 0.25, 0.0, 1.0), 2.0)
	var alpha := come * (1.0 - leave)
	var wide := size.x * 0.34
	var x := -wide * (1.0 - come) - wide * 0.4 * leave
	var top := size.y * 0.36
	var tall := 132.0
	var dark := Color(tone.darkened(0.72), 0.94 * alpha)
	draw_polygon(PackedVector2Array([Vector2(x, top), Vector2(x + wide, top), Vector2(x + wide - 60, top + tall), Vector2(x, top + tall)]),
		PackedColorArray([dark, Color(dark, 0.0), Color(dark, 0.0), dark]))
	for y: float in [top, top + tall]:
		draw_polyline_colors(PackedVector2Array([Vector2(x, y), Vector2(x + wide, y)]), PackedColorArray([Color(tone, alpha), Color(tone, 0.0)]), 3.0, true)
	if _face != null:
		draw_texture_rect_region(_face, Rect2(x + 14, top - 30, 162, 162), Rect2(_face.get_width() * 0.12, 0, _face.get_width() * 0.76, _face.get_height() * 0.76), Color(1, 1, 1, alpha))
	var at := Vector2(x + 186, top + 58)
	for row: Array in [[note, 18, tone.lightened(0.45), Chart.body()], [title, 30, Color.WHITE, Chart.serif()]]:
		draw_string_outline(row[3], at, row[0], HORIZONTAL_ALIGNMENT_LEFT, -1, row[1], 7, Color(0.01, 0.015, 0.06, 0.9 * alpha))
		draw_string(row[3], at, row[0], HORIZONTAL_ALIGNMENT_LEFT, -1, row[1], Color(row[2], alpha))
		at.y += 38.0
