class_name MateCard
extends Control
## 동료가 공명, 각성, 초월을 얻었다는 알림: 왼쪽에 그 사람의 초상화와 '캐릭터·사람' 이름, 오른쪽에 얻은 것의 이름과 내용.
## 화면 위쪽에 잠깐 떴다가 스스로 사라진다. 여럿이면 차례로 보여 준다. 게임을 멈추지 않고 결과에도 영향이 없다.
## 내 것의 연출(LinkBanner)이나 전투의 시작과 끝을 알리는 띠가 떠 있으면 그것이 걷힐 때까지 기다린다

const WIDE := 640.0
const HIGH := 146.0
const FACE := 108.0
const TOP := 14.0
## 남의 화면을 보는 동안에는 위에 뜬 이름표를 비켜 내려온다
const TOP_WATCHING := 172.0
const HOLD := 4.6
## 뒤에 기다리는 것이 있으면 짧게
const HOLD_BUSY := 2.8
const COME := 0.3
const LEAVE := 0.3

var game: Game
var queue: Array[Dictionary] = []
var clock: float = 0.0
var _said: bool = false


static func show_in(owner_game: Game, who: Seat, source: String, id: String) -> void:
	if not (LinkBanner.forced or Look.can_draw()) or owner_game.hud == null:
		return
	var out := owner_game.hud.get_node_or_null("MateCard") as MateCard
	if out == null:
		out = MateCard.new()
		out.name = "MateCard"
		out.game = owner_game
		out.set_anchors_preset(Control.PRESET_FULL_RECT)
		out.mouse_filter = Control.MOUSE_FILTER_IGNORE
		owner_game.hud.add_child(out)
	out.queue.append(item_of(who, source, id))


## 그 사람의 기술 이름으로 풀어 쓴 내용까지 미리 담아 둔다
static func item_of(who: Seat, source: String, id: String) -> Dictionary:
	var data := Links.find(source, id)
	var mine := Words.hero
	Words.hero = who.kit.hero
	var text := Words.whole(Mods.describe(data, {"data": data}))
	Words.hero = mine
	return {"hero": who.kit.hero, "label": name_of(who.kit.hero, who.kit.name), "kind": Links.kind_of(source), "name": data["name"], "text": text, "tone": Links.color(data), "art": Links.art(source, id), "big": source != "resonance",
		# 그리는 동안 사라지지 않게 그림을 붙들어 둔다
		"face": Portraits.small(who.kit.hero)}


static func name_of(hero: String, person: String) -> String:
	var title: String = Heroes.ALL[hero]["name"]
	return title if person == "" else "%s·%s" % [title, person]


func hold() -> float:
	return HOLD if queue.size() < 2 else HOLD_BUSY


func waiting() -> bool:
	return clock <= 0.0 and (game.hud.get_node_or_null("LinkBanner") != null or game.hud.get_node_or_null("FightBanner") != null)


func _process(delta: float) -> void:
	if queue.is_empty():
		queue_free()
		return
	visible = not (game.paused or game.frozen or waiting() or Peek.shown)
	if not visible:
		return
	if not _said:
		_said = true
		game.sfx.play("resonate")
	clock += minf(delta / maxf(Engine.time_scale, 0.01), 0.05)
	if clock >= hold():
		queue.pop_front()
		clock = 0.0
		_said = false
	queue_redraw()


func _draw() -> void:
	if queue.is_empty() or clock <= 0.0:
		return
	var item := queue[0]
	var come := 1.0 - pow(1.0 - clampf(clock / COME, 0.0, 1.0), 3.0)
	var alpha := come * clampf((hold() - clock) / LEAVE, 0.0, 1.0)
	if alpha <= 0.0:
		return
	var tone: Color = item["tone"]
	var own := Portraits.color(item["hero"])
	var at := Vector2(roundf((size.x - WIDE) * 0.5), (TOP if game.eyes == null else TOP_WATCHING) - 26.0 * (1.0 - come))
	var body := Rect2(at, Vector2(WIDE, HIGH))
	if item["big"]:
		for k in 3:
			draw_rect(body.grow(3.0 + k * 4.0), Color(tone, 0.12 * alpha))
	draw_rect(body, Color(0.03, 0.04, 0.13, 0.93 * alpha))
	draw_rect(body, Color(tone, 0.9 * alpha), false, 1.6, true)
	# 왼쪽: 초상화와 이름표
	var left := FACE + 40.0
	draw_rect(Rect2(at, Vector2(left, HIGH)), Color(own, 0.17 * alpha))
	draw_line(at + Vector2(left, 0), at + Vector2(left, HIGH), Color(own, 0.8 * alpha), 1.4, true)
	var art: Texture2D = item["face"]
	var face := Rect2(at + Vector2((left - FACE) * 0.5, 6), Vector2.ONE * FACE)
	if art != null:
		draw_texture_rect(art, face, false, Color(1, 1, 1, alpha))
	draw_rect(face, Color(own, alpha), false, 1.6, true)
	draw_rect(Rect2(at + Vector2(0, HIGH - 27), Vector2(left, 27)), Color(own.darkened(0.62), 0.95 * alpha))
	_fit(item["label"], at + Vector2(6, HIGH - 8), left - 12.0, 15, Color(own.lightened(0.6), alpha))
	# 오른쪽: 상징, 갈래, 이름, 내용
	var x := at.x + left + 18.0
	var room := WIDE - left - 36.0
	if item["art"] != "":
		draw_texture_rect(Chart.art_of(item["art"]), Rect2(at + Vector2(left + 12, 10), Vector2.ONE * 54.0), false, Color(1, 1, 1, alpha))
		x += 56.0
	draw_string(Chart.strong(), Vector2(x, at.y + 27), "%s 획득" % item["kind"], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(tone.lightened(0.35), alpha))
	var high := 25
	while high > 15 and Chart.serif().get_string_size(item["name"], HORIZONTAL_ALIGNMENT_LEFT, -1, high).x > at.x + WIDE - 16.0 - x:
		high -= 1
	draw_string(Chart.serif(), Vector2(x, at.y + 55), item["name"], HORIZONTAL_ALIGNMENT_LEFT, -1, high, Color(tone.lerp(Color.WHITE, 0.6), alpha))
	var sized := 14
	while sized > 11 and lines_of(item["text"], room, sized) > 3:
		sized -= 1
	draw_multiline_string(Chart.body(), Vector2(at.x + left + 18.0, at.y + 87), item["text"], HORIZONTAL_ALIGNMENT_LEFT, room, sized, 3, Color(Chart.TEXT, alpha))


static func lines_of(text: String, room: float, sized: int) -> int:
	return roundi(Chart.body().get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, room, sized).y / Chart.body().get_height(sized))


## 칸에 맞춰 가운데에 쓴다. 긴 이름은 글자를 줄인다
func _fit(text: String, at: Vector2, room: float, high: int, color: Color) -> void:
	while high > 9 and Chart.strong().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, high).x > room:
		high -= 1
	draw_string(Chart.strong(), at, text, HORIZONTAL_ALIGNMENT_CENTER, room, high, color)
