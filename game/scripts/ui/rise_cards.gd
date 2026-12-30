class_name RiseCards
extends Control
## 무작위로 고른 유물의 레벨이나 등급이 오르는 장면: 가진 유물의 카드들이 옆으로 스쳐 가다가, 오를 카드에서 멈춰 빛나며 오른다.
## 게임을 멈추지 않고 위에 덧그리기만 한다. 결과는 이미 정해져 있다. 화면이 없는 시험에서는 뜨지 않는다(FightBanner.wanted)

const CARD := Vector2(126, 158)
const PITCH := 140.0
const COME := 0.18
const LEAVE := 0.28
## 처음 스쳐 가는 카드의 수, 오르는 카드 사이에 끼우는 카드의 수
const RUN_UP := 7
const BETWEEN := 1
## 마지막으로 멈춘 카드의 뒤에 보이는 카드의 수
const TAIL := 3
## 카드가 멈추고 나서 오르기까지
const BEAT := 0.1

var game: Game
## 지나가는 카드: {name, line, art, was(글), now(글), tone(테두리), glow(오른 뒤의 테두리), id}. 오르지 않는 카드에는 now가 없다
var cards: Array[Dictionary] = []
## [카드의 차례, 닿는 때, 떠나는 때]
var stops: Array[Array] = []
var clock: float = 0.0
var _rung: int = 0


## risen: [유물, "level"|"rarity", 전, 후] …  deck: 오르기 전에 가지고 있던 유물들
static func play(owner_game: Game, hero: String, deck: Array, risen: Array) -> RiseCards:
	if risen.is_empty() or not FightBanner.wanted():
		return null
	var old := _now(owner_game)
	if old != null:
		# 앞의 것이 아직 지나가는 중이면 그 뒤에 이어 붙인다
		old._add(hero, deck, risen)
		return old
	var layer := CanvasLayer.new()
	layer.name = "RiseCards"
	layer.layer = 12
	owner_game.add_child(layer)
	var out := RiseCards.new()
	out.name = "Cards"
	out.game = owner_game
	out.set_anchors_preset(Control.PRESET_FULL_RECT)
	out.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(out)
	out._add(hero, deck, risen)
	return out


## 지나가는 동안 다른 유물의 힘으로 더 올랐다(extra_level)
static func bump(owner_game: Game, id: String, level: int) -> void:
	var on := _now(owner_game)
	if on == null:
		return
	for card in on.cards:
		if card["id"] == id and card.has("now") and card["what"] == "level":
			card["now"] = "레벨 %d" % level


static func _now(owner_game: Game) -> RiseCards:
	var on := owner_game.get_node_or_null("RiseCards/Cards") as RiseCards
	return null if on == null or on.is_queued_for_deletion() or on.clock >= on.total() - LEAVE else on


func _add(hero: String, deck: Array, risen: Array) -> void:
	var others := deck.filter(func(e: Dictionary) -> bool: return not risen.any(func(r: Array) -> bool: return r[0]["id"] == e["id"]))
	if others.is_empty():
		others = deck
	# 몇 장뿐이면 같은 카드가 돌고 돌지 않게 짧게 지나간다
	var run_up := mini(RUN_UP, others.size() * 2)
	var many := risen.size() > 2
	var at := randi_range(0, maxi(others.size() - 1, 0))
	# 이어 붙일 때는 앞서 뒤에 세워 둔 카드가 사이를 채운다
	var when := maxf(clock, COME) if stops.is_empty() else float(stops[-1][2])
	for i in risen.size():
		for k in (run_up if stops.is_empty() else (0 if i == 0 else BETWEEN)):
			if not others.is_empty():
				cards.append(_card(hero, others[at % others.size()]))
				at += 1
		var up: Array = risen[i]
		var card := _card(hero, up[0])
		card["what"] = up[1]
		if up[1] == "level":
			card["was"] = "레벨 %d" % up[2]
			card["now"] = "레벨 %d" % up[3]
			card["glow"] = Chart.GOLD
		else:
			card["was"] = Offers.RARITY_NAMES[up[2]]
			card["now"] = Offers.RARITY_NAMES[up[3]]
			card["tone"] = Offers.RARITY_COLORS[up[2]]
			card["glow"] = Offers.RARITY_COLORS[up[3]]
		cards.append(card)
		when += 0.6 if i == 0 and stops.is_empty() else (0.2 if many else 0.3)
		var rest := 0.42 if many else 0.85
		stops.append([cards.size() - 1, when, when + rest])
		when += rest
	for k in mini(TAIL, others.size()):
		cards.append(_card(hero, others[(at + k) % others.size()]))


static func _card(hero: String, entry: Dictionary) -> Dictionary:
	var data: Dictionary = entry["data"]
	return {"id": entry["id"], "name": data["name"], "line": data["line"], "art": Offers.icon(hero, data), "was": "레벨 %d" % entry["level"], "tone": Offers.RARITY_COLORS[clampi(entry["rarity"], 0, 3)]}


func total() -> float:
	return (float(stops[-1][2]) if not stops.is_empty() else 0.0) + LEAVE


## 지금 가운데에 있는 차례(소수점은 넘어가는 중)
func place() -> float:
	var from := 0.0
	var left := COME
	for stop in stops:
		if clock < stop[1]:
			var way := clampf((clock - left) / maxf(stop[1] - left, 0.01), 0.0, 1.0)
			return lerpf(from, stop[0], 1.0 - pow(1.0 - way, 2.4))
		if clock < stop[2]:
			return stop[0]
		from = stop[0]
		left = stop[2]
	return from + pow(clampf((clock - left) / LEAVE, 0.0, 1.0), 2.0) * 0.6


func _process(delta: float) -> void:
	clock += minf(delta / maxf(Engine.time_scale, 0.01), 0.05)
	if _rung < stops.size() and clock >= stops[_rung][1] + BEAT:
		_rung += 1
		game.sfx.play("reward")
	if clock >= total():
		get_parent().queue_free()
	queue_redraw()


func _draw() -> void:
	var shade := clampf(clock / COME, 0.0, 1.0) * clampf((total() - clock) / LEAVE, 0.0, 1.0)
	var middle := Vector2(size.x * 0.5, size.y * 0.648)
	# 양옆으로 옅어지는 어두운 띠
	var tall := CARD.y * 0.5 + 16.0
	var dark := Color(Chart.NIGHT, 0.82 * shade)
	for side: float in [-1.0, 1.0]:
		draw_polygon([middle + Vector2(0, -tall), middle + Vector2(side * 520, -tall), middle + Vector2(side * 520, tall), middle + Vector2(0, tall)],
			[dark, Color(dark, 0.0), Color(dark, 0.0), dark])
		for y: float in [-tall, tall]:
			draw_polyline_colors([middle + Vector2(0, y), middle + Vector2(side * 460, y)], [Color(Chart.GOLD, 0.8 * shade), Color(Chart.GOLD, 0.0)], 1.5, true)
	var here := place()
	# 가운데의 카드가 맨 위에 오게 먼 것부터
	var order := range(maxi(floori(here) - 4, 0), mini(ceili(here) + 5, cards.size()))
	order.sort_custom(func(a: int, b: int) -> bool: return absf(a - here) > absf(b - here))
	for i: int in order:
		_draw_card(i, middle + Vector2((i - here) * PITCH, 0), absf(i - here), shade)


func _draw_card(i: int, at: Vector2, away: float, shade: float) -> void:
	var card := cards[i]
	var fade := shade * clampf(1.25 - away * 0.3, 0.0, 1.0)
	if fade <= 0.0:
		return
	# 오른 뒤에 흐른 시간. 아직이면 음수
	var up := -1.0
	for stop in stops:
		if stop[0] == i:
			up = clock - float(stop[1]) - BEAT
	var risen := up >= 0.0 and card.has("now")
	var pop := maxf(1.0 - up / 0.3, 0.0) if risen else 0.0
	var big := lerpf(1.0, 0.86, clampf(away, 0.0, 1.0)) + 0.12 * pop
	draw_set_transform(at, 0.0, Vector2.ONE * big)
	var tone: Color = card["glow"] if risen else card["tone"]
	var body := Rect2(-CARD * 0.5, CARD)
	if risen:
		# 퍼지는 빛
		var spread := clampf(up / 0.45, 0.0, 1.0)
		for k in 4:
			draw_rect(body.grow(4.0 + k * 4.0), Color(tone, 0.16 * fade * (1.0 - spread * 0.6)))
		draw_rect(body.grow(4.0 + 34.0 * spread), Color(tone, fade * (1.0 - spread)), false, 2.5, true)
	draw_rect(body, Color(0.045, 0.06, 0.17, 0.97 * fade))
	draw_rect(Rect2(body.position, Vector2(CARD.x, 62)), Color(tone, 0.16 * fade))
	draw_rect(body, Color(tone, fade), false, 2.0 if risen else 1.4, true)
	Chart.medal(self, Vector2(0, -34), 72.0, card["line"], card["art"], Color(1, 1, 1, fade))
	_write(card["name"], 26.0, 14, Color(Chart.TEXT, fade))
	_write(card["now"] if risen else card["was"], 55.0, 19 if risen else 16, Color(tone.lightened(0.25) if risen else Chart.SOFT, fade))
	if pop > 0.0:
		draw_rect(body, Color(1, 1, 1, 0.75 * pop * fade))
	if risen:
		# 위로 솟는 별
		for k in 6:
			var rise := fposmod(up * 1.3 + k * 0.17, 1.0)
			Chart.star(self, Vector2((k - 2.5) * 22.0, CARD.y * 0.5 - 10.0 - rise * (CARD.y + 20.0)), 4.5 * (1.0 - rise) + 1.0, Color(tone.lightened(0.3), fade * (1.0 - rise)))
	draw_set_transform(Vector2.ZERO)


## 카드의 너비에 맞춰 가운데에 쓴다. 긴 이름은 글자를 줄인다
func _write(text: String, y: float, high: int, color: Color) -> void:
	var font := Chart.strong()
	while high > 10 and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, high).x > CARD.x - 12.0:
		high -= 1
	draw_string(font, Vector2(-CARD.x * 0.5 + 4.0, y), text, HORIZONTAL_ALIGNMENT_CENTER, CARD.x - 8.0, high, color)
