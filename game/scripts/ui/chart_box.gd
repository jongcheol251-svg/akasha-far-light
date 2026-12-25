class_name ChartBox
extends StyleBox
## 별자리 항해도의 창과 단추 바탕. 값을 @export로 두어야 duplicate()가 함께 베낀다. plate는 금빛 두 줄 테두리의 창, line은 위아래 선만 있는 단추

@export var top: Color = Chart.DUSK
@export var bottom: Color = Chart.NIGHT
@export var edge: Color = Chart.GOLD
## 네 귀퉁이의 별
@export var stars: bool = false
## 창인가(테두리를 모두 두르고 안쪽에 옅은 선을 하나 더 긋는다)
@export var framed: bool = false
## 고른 단추의 왼쪽 별
@export var marked: bool = false
## 바깥으로 번지는 빛
@export var glow: bool = false


static func plate(color: Color, margin: float, corners: bool = true) -> ChartBox:
	var out := ChartBox.new()
	out.framed = true
	out.stars = corners
	out.edge = color
	out.top.a = 0.96
	out.bottom.a = 0.97
	out.set_content_margin_all(margin)
	return out


static func line(fill: Color, color: Color, mark: bool = false) -> ChartBox:
	var out := ChartBox.new()
	out.top = fill
	out.bottom = Color(fill, fill.a * (0.2 if mark else 1.0))
	out.edge = color
	out.marked = mark
	out.content_margin_left = 38
	out.content_margin_right = 38
	out.content_margin_top = 9
	out.content_margin_bottom = 9
	return out


func _get_draw_rect(rect: Rect2) -> Rect2:
	return rect.grow(16.0 if glow else 11.0)


func _draw(to: RID, rect: Rect2) -> void:
	var a := rect.position
	var b := rect.end
	if glow:
		for i in 5:
			_frame(to, rect.grow(2.0 + i * 2.5), Color(edge, 0.2 - i * 0.036), 3.0)
	RenderingServer.canvas_item_add_polygon(to, [a, Vector2(b.x, a.y), b, Vector2(a.x, b.y)], [top, top, bottom, bottom] if framed else [top, bottom, bottom, top])
	if framed:
		_frame(to, rect, edge, 1.5)
		_frame(to, rect.grow(-5.0), Color(edge, edge.a * 0.35), 1.0)
	else:
		for y: float in [a.y, b.y]:
			RenderingServer.canvas_item_add_line(to, Vector2(a.x, y), Vector2(b.x, y), edge, 1.2)
	if stars:
		for spot: Vector2 in [a, Vector2(b.x, a.y), b, Vector2(a.x, b.y)]:
			_star(to, spot, 9.0)
	if marked:
		_star(to, Vector2(a.x + 19, rect.get_center().y), 9.0)


func _frame(to: RID, rect: Rect2, color: Color, wide: float) -> void:
	var a := rect.position
	var b := rect.end
	for side: Array in [[a, Vector2(b.x, a.y)], [Vector2(b.x, a.y), b], [b, Vector2(a.x, b.y)], [Vector2(a.x, b.y), a]]:
		RenderingServer.canvas_item_add_line(to, side[0], side[1], color, wide)


func _star(to: RID, at: Vector2, r: float) -> void:
	var color := edge if not marked else Color.WHITE
	var points := Chart.star_points(at, r)
	RenderingServer.canvas_item_add_polygon(to, points, [color])
	points.append(points[0])
	RenderingServer.canvas_item_add_polyline(to, points, [color], 0.8, true)
