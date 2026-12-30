class_name LinkBanner
extends Control
## 공명과 각성이 처음 켜지는 순간의 연출. 두 유물의 별자리가 이어지고 이름이 뜬다. 게임은 멈추지 않고 결과에도 영향이 없다.
## 여러 개가 한꺼번에 켜지면 차례로 보여 준다. 화면이 없는 시험에서는 뜨지 않는다

const LONG := 3.4
const LONG_BIG := 4.2
const LONG_TOP := 6.0

## 시험용: 화면이 없어도 띄운다
static var forced: bool = false

var game: Game
var queue: Array = []
var clock: float = 0.0
var _said: bool = false


## items: [{source, id, pair: [[계열, 그림, 이름], …]}]
static func show_in(owner_game: Game, items: Array) -> void:
	if not (forced or Look.can_draw()) or owner_game.hud == null:
		return
	var out := owner_game.hud.get_node_or_null("LinkBanner") as LinkBanner
	if out == null:
		out = LinkBanner.new()
		out.name = "LinkBanner"
		out.game = owner_game
		out.set_anchors_preset(Control.PRESET_FULL_RECT)
		out.mouse_filter = Control.MOUSE_FILTER_IGNORE
		owner_game.hud.add_child(out)
	out.queue.append_array(items)


## 켜진 것 하나를 그리는 데 필요한 것: 실제로 맞물린 유물들
static func item_of(mods: Mods, hero: String, source: String, id: String) -> Dictionary:
	var data := Links.find(source, id)
	var pair: Array = []
	var held := mods.of_source("relic")
	if source == "resonance":
		for group: Array in data["needs"]:
			for entry in held:
				if entry["id"] in group:
					pair.append([entry["data"]["line"], Offers.icon(hero, entry["data"]), entry["data"]["name"]])
					break
	else:
		for entry in held:
			if entry["data"]["line"] == id or entry["data"].get("line2", "") == id:
				pair.append([entry["data"]["line"], Offers.icon(hero, entry["data"]), entry["data"]["name"]])
	return {"source": source, "id": id, "pair": pair}


static func _long(item: Dictionary) -> float:
	return {"resonance": LONG, "zenith": LONG_TOP}.get(item["source"], LONG_BIG)


func _process(delta: float) -> void:
	if queue.is_empty():
		queue_free()
		return
	if game.paused or game.frozen:
		visible = false
		return
	visible = not Peek.shown
	var big: bool = queue[0]["source"] != "resonance"
	if not _said:
		_said = true
		game.sfx.play("awaken" if big else "resonate")
	clock += minf(delta / maxf(Engine.time_scale, 0.01), 0.05)
	if clock >= _long(queue[0]):
		queue.pop_front()
		clock = 0.0
		_said = false
	queue_redraw()


func _draw() -> void:
	if queue.is_empty():
		return
	var item: Dictionary = queue[0]
	var big: bool = item["source"] != "resonance"
	var data := Links.find(item["source"], item["id"])
	var total := _long(item)
	var come := 1.0 - pow(1.0 - clampf(clock / 0.35, 0.0, 1.0), 3.0)
	var leave := clampf((clock - total + 0.4) / 0.4, 0.0, 1.0)
	var alpha := come * (1.0 - leave)
	if alpha <= 0.0:
		return
	var tone := Links.color(data)
	var middle := Vector2(size.x * 0.5, size.y * (0.27 if big else 0.25) + FightBanner.shift(game))
	var tall := 104.0 if big else 88.0
	var reach := size.x * 0.34 * lerpf(0.5, 1.0, come)
	var dark := Color(0.01, 0.015, 0.06, 0.82 * alpha)
	for side: float in [-1.0, 1.0]:
		var near := middle.x + side * reach * 0.55
		var far := middle.x + side * reach
		draw_polygon(PackedVector2Array([Vector2(middle.x, middle.y - tall), Vector2(near, middle.y - tall), Vector2(near, middle.y + tall), Vector2(middle.x, middle.y + tall)]), PackedColorArray([dark, dark, dark, dark]))
		draw_polygon(PackedVector2Array([Vector2(near, middle.y - tall), Vector2(far, middle.y - tall), Vector2(far, middle.y + tall), Vector2(near, middle.y + tall)]), PackedColorArray([dark, Color(dark, 0.0), Color(dark, 0.0), dark]))
		for edge: float in [-tall, tall]:
			draw_polyline_colors(PackedVector2Array([Vector2(middle.x, middle.y + edge), Vector2(near, middle.y + edge), Vector2(far, middle.y + edge)]), PackedColorArray([Color(tone, alpha), Color(tone, 0.8 * alpha), Color(tone, 0.0)]), 1.6, true)
	# 별자리: 유물에서 유물로 선이 뻗는다
	var pair: Array = item["pair"]
	var y := middle.y - tall + 40.0
	var gap := 210.0 if not big else 74.0
	var points := PackedVector2Array()
	for i in pair.size():
		points.append(Vector2(middle.x + (i - (pair.size() - 1) * 0.5) * gap, y + (0.0 if not big else (6.0 if i % 2 == 0 else -6.0))))
	var drawn := clampf((clock - 0.25) / 0.55, 0.0, 1.0) * maxf(points.size() - 1, 0.0)
	for i in points.size() - 1:
		var part := clampf(drawn - i, 0.0, 1.0)
		if part <= 0.0:
			break
		var from: Color = Relics.LINES[pair[i][0]]["color"]
		var to: Color = Relics.LINES[pair[i + 1][0]]["color"]
		for k in 3:
			draw_line(points[i], points[i].lerp(points[i + 1], part), Color(from.lerp(to, 0.5), alpha * [0.16, 0.35, 1.0][k]), [11.0, 5.0, 1.8][k], true)
		Chart.star(self, points[i].lerp(points[i + 1], part), 9.0 + 3.0 * sin(clock * 9.0), Color(1.0, 0.97, 0.85, alpha))
	draw_set_transform(Vector2.ZERO)
	# 상징: 공명은 두 유물의 선이 만나는 자리에, 각성은 이름의 양옆에 떠오른다
	var emblem := Links.art(item["source"], item["id"])
	if emblem != "" and drawn >= maxf(points.size() - 1, 0.0):
		var swell := clampf((clock - 0.8) / 0.25, 0.0, 1.0)
		var side := 66.0 * lerpf(1.6, 1.0, swell)
		var spots: Array = [Vector2(middle.x, y)]
		if big:
			var reach_name := Chart.serif().get_string_size(data["name"], HORIZONTAL_ALIGNMENT_LEFT, -1, 38).x * 0.5 + 48.0
			spots = [Vector2(middle.x - reach_name, y + 74), Vector2(middle.x + reach_name, y + 74)]
		for spot: Vector2 in spots:
			draw_texture_rect(Chart.art_of(emblem), Rect2(spot - Vector2.ONE * side * 0.5, Vector2.ONE * side), false, Color(1, 1, 1, alpha * swell))
	for i in points.size():
		var pop := clampf((clock - 0.08 * i) / 0.25, 0.0, 1.0)
		if pop > 0.0 and alpha > 0.35:
			Chart.medal(self, points[i], (52.0 if not big else 46.0) * lerpf(1.5, 1.0, pop), pair[i][0], pair[i][1])
	var ink := func(text: String, at_y: float, font: Font, points_size: int, color: Color) -> void:
		var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, points_size).x
		draw_string_outline(font, Vector2(middle.x - wide * 0.5, at_y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, points_size, 7, Color(0.01, 0.015, 0.06, 0.9 * alpha))
		draw_string(font, Vector2(middle.x - wide * 0.5, at_y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, points_size, Color(color, alpha))
	if not big:
		for i in pair.size():
			var font := Chart.body()
			var wide := font.get_string_size(pair[i][2], HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
			var left := i == 0
			draw_string(font, Vector2(points[i].x - 36 - wide if left else points[i].x + 36, y + 5), pair[i][2], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(Chart.SOFT, alpha))
	ink.call(Links.kind_of(item["source"]), y + 48, Chart.strong(), 15, tone.lightened(0.35))
	ink.call(data["name"], y + 86, Chart.serif(), 38 if big else 34, tone.lerp(Color.WHITE, 0.6))
	var text := Words.whole(Mods.describe(data, {"data": data}))
	var lines := _fold(text, 620.0)
	for i in lines.size():
		ink.call(lines[i], y + 112 + i * 21, Chart.body(), 16, Chart.TEXT)


## 가운데 맞춘 두 줄
static func _fold(text: String, room: float) -> PackedStringArray:
	var out: PackedStringArray = [""]
	for word in text.split(" "):
		var next := (out[-1] + " " + word).strip_edges()
		if Chart.body().get_string_size(next, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x > room:
			out.append(word)
		else:
			out[-1] = next
	return out
