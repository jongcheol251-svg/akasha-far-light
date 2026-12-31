class_name HazardCry
extends Control
## 화면 중상단의 알림판. 소식(news)과 적의 공격 예고(shout, hold)가 뜬다. 예고는 바닥의 표시와 지시선만으로 알 수 없는 것만, 짧게 적는다.
## 설정에서 예고를 끄거나 흐릴 수 있다. 꺼도 안전한 자리로 이끄는 화살표는 남는다. 게임을 멈추지 않고 클릭도 막지 않는다. 모양은 AlertCard 하나다.
## shout: 잠깐 뜨는 알림("파난군의 폭격!"). 크게 나왔다가 조금 작아져 남아 있는다. 새것이 오면 앞의 것은 아래로 내려간다.
## hold와 release: 그 공격이 끝날 때까지 떠 있는 안내. 남은 시간의 띠, 가야 할 자리의 화살표를 함께 그린다

const LEAST := 3.2
const PER_LETTER := 0.045
const MOST := 3
## 공격 예고를 띄우는가, 얼마나 또렷한가(설정)
static var on: bool = true
static var clear: float = 1.0
## 크게 떠 있는 시간과, 그 뒤의 크기
const LOUD := 1.5
const QUIET := 0.74

var game: Game
var cards: Array[Dictionary] = []
## 이름 → {title, note, tone, sign, left(남은 비율을 돌려주는 함수)}, 있으면 함께: spots(자리의 목록), radius, inside(그 자리에 있는가), calm(있을 때의 [제목, 설명])
var held: Dictionary = {}
## 마지막으로 그린 판의 아래쪽
var bottom: float = 0.0
var _beat: float = 0.0


static func board(owner_game: Game) -> HazardCry:
	if not Look.can_draw() or owner_game.hud == null:
		return null
	var out := owner_game.hud.get_node_or_null("HazardCry") as HazardCry
	if out == null:
		out = HazardCry.new()
		out.name = "HazardCry"
		out.game = owner_game
		out.set_anchors_preset(Control.PRESET_FULL_RECT)
		out.mouse_filter = Control.MOUSE_FILTER_IGNORE
		owner_game.hud.add_child(out)
	return out


static func time_for(words: String, about: String) -> float:
	return LEAST + PER_LETTER * (words.length() + about.length())


static func apply(settings: Dictionary) -> void:
	on = settings["cry"]
	clear = clampf(1.0 - float(settings["cry_dim"]), 0.1, 1.0)


static func shout(owner_game: Game, words: String, color: Color, about: String = "", time: float = 0.0) -> void:
	if on:
		_post(owner_game, words, color, about, time, "danger")


static func _post(owner_game: Game, words: String, color: Color, about: String, time: float, sign_: String) -> void:
	var out := board(owner_game)
	if out == null:
		return
	out.cards = out.cards.filter(func(card: Dictionary) -> bool: return card["title"] != words)
	out.cards.push_front({"title": words, "note": Keys.say(about), "tone": color, "sign": sign_, "clock": 0.0, "total": maxf(time, time_for(words, about))})
	out.cards.resize(mini(out.cards.size(), MOST))


## 모으거나 잃은 것, 새로 생긴 것 같은 소식. 문장이 여럿이면 첫 문장이 제목이 된다
static func news(owner_game: Game, text: String) -> void:
	var cut := text.length()
	for mark: String in [". ", "! ", ": "]:
		var at := text.find(mark)
		if at > 3 and text.length() > 24:
			cut = mini(cut, at + 1)
	_post(owner_game, text.substr(0, cut).trim_suffix(":"), AlertCard.TONES["news"], text.substr(cut).strip_edges(), 0.0, "news")


static func hold(owner_game: Game, id: String, item: Dictionary) -> void:
	var out := board(owner_game)
	if out != null:
		item["clock"] = 0.0
		out.held[id] = item


static func release(owner_game: Game, id: String) -> void:
	if not is_instance_valid(owner_game) or owner_game.hud == null:
		return
	var out := owner_game.hud.get_node_or_null("HazardCry") as HazardCry
	if out != null:
		out.held.erase(id)


## 다른 글이 겹치지 않게 내려가 있을 자리
static func below(owner_game: Game, least: float) -> float:
	var out := owner_game.hud.get_node_or_null("HazardCry") as HazardCry
	return least if out == null or out.cards.is_empty() and out.held.is_empty() else maxf(least, out.bottom + 12.0)


func _process(delta: float) -> void:
	_beat += delta
	for card in cards:
		card["clock"] += delta
	for id: String in held:
		held[id]["clock"] += delta
	cards = cards.filter(func(card: Dictionary) -> bool: return card["clock"] < card["total"])
	queue_redraw()


func _draw() -> void:
	bottom = size.y * 0.2 + FightBanner.shift(game)
	for id: String in held.keys():
		_draw_held(held[id])
	for i in cards.size():
		var card := cards[i]
		var age: float = card["clock"]
		var ink := clampf(age / 0.1, 0.0, 1.0) * clampf((float(card["total"]) - age) / 0.4, 0.0, 1.0) * (1.0 if card["sign"] == "news" else clear)
		# 크게 튀어나와 읽힌 뒤에 작아진다. 안내가 떠 있거나 아래로 밀린 것은 처음부터 작다
		var loud := 0.0 if i > 0 or not held.is_empty() else 1.0 - smoothstep(LOUD, LOUD + 0.4, age)
		var grow := 1.0 + 0.35 * pow(clampf(1.0 - age / 0.18, 0.0, 1.0), 2.0)
		var jolt := Vector2(randf_range(-1, 1), randf_range(-1, 1)) * 4.0 * Feedback.shake_scale * clampf(1.0 - age / 0.35, 0.0, 1.0)
		var high := AlertCard.draw(self, Vector2(size.x * 0.5, bottom) + jolt, card["title"], card["note"], card["tone"], card["sign"], lerpf(QUIET, 1.0, loud) * grow, ink)
		bottom += high / grow + 8.0


## arrows가 있으면 글 없이 화살표만 그린다
func _draw_held(item: Dictionary) -> void:
	var tone: Color = item["tone"]
	var home: bool = item.has("inside") and item["inside"].call()
	if on and not item.get("arrows", false):
		_draw_words(item, tone, home)
	if item.has("spots") and not home:
		_lead(item["spots"].call(), tone)


func _draw_words(item: Dictionary, tone: Color, home: bool) -> void:
	var words: Array = item["calm"] if home and item.has("calm") else [item["title"], item["note"]]
	var age: float = item["clock"]
	var grow := 1.0 + 0.3 * pow(clampf(1.0 - age / 0.18, 0.0, 1.0), 2.0)
	# 아직 자리에 들지 않았으면 판이 숨 쉬듯 커졌다 작아진다
	if not home:
		grow *= 1.0 + 0.025 * sin(_beat * 9.0)
	bottom += AlertCard.draw(self, Vector2(size.x * 0.5, bottom), words[0], words[1], tone, item["sign"], grow, clampf(age / 0.1, 0.0, 1.0) * clear, item["left"].call()) + 12.0


## 발밑에서 가장 가까운 자리로 이어지는 화살표와, 화면 밖에 있는 자리의 방향과 거리
func _lead(spots: Array, tone: Color) -> void:
	if spots.is_empty() or game.me.hero.dead:
		return
	var from := game.me.hero.position
	var near: Vector3 = spots[0]
	for at: Vector3 in spots:
		if Shapes.flat_distance(at, from) < Shapes.flat_distance(near, from):
			near = at
	var way := Shapes.flat_dir(from, near, Vector3.FORWARD)
	var far := Shapes.flat_distance(from, near)
	var hud := game.hud
	var step := 1.15
	var at := 1.2 + fposmod(_beat * 2.6, step)
	while at < minf(far, 9.0):
		var a: Vector2 = hud._screen_pos(from + way * at)
		var b: Vector2 = hud._screen_pos(from + way * (at + 0.42))
		var dir := (b - a).normalized()
		var side := dir.orthogonal() * 13.0
		var ink := clampf(at / 1.8, 0.0, 1.0) * clampf((minf(far, 9.0) - at) / 1.2, 0.0, 1.0)
		draw_polyline(PackedVector2Array([a - dir * 9.0 + side, a + dir * 5.0, a - dir * 9.0 - side]), Color(0.01, 0.02, 0.05, 0.7 * ink), 9.0, true)
		draw_polyline(PackedVector2Array([a - dir * 9.0 + side, a + dir * 5.0, a - dir * 9.0 - side]), Color(tone, ink), 5.0, true)
		at += step
	for spot: Vector3 in spots:
		if game.camera_rig.is_on_screen(spot):
			continue
		var center := size * 0.5
		var dir := Vector2(spot.x - game.camera_rig.focus.x, spot.z - game.camera_rig.focus.z).normalized()
		var reach := minf((center.x - 74) / maxf(absf(dir.x), 0.001), (center.y - 96) / maxf(absf(dir.y), 0.001))
		var tip := center + dir * reach
		var big := 1.0 + 0.12 * sin(_beat * 9.0)
		draw_circle(tip, 31.0 * big, Color(AlertCard.PLATE, 0.92))
		draw_arc(tip, 31.0 * big, 0, TAU, 32, tone, 2.5, true)
		AlertCard._sign(self, "safe", tip, tone, 1.0)
		var side := dir.orthogonal() * 15.0
		draw_colored_polygon(PackedVector2Array([tip + dir * 56.0 * big, tip + dir * 37.0 + side, tip + dir * 37.0 - side]), tone)
		var text := "%dm" % roundi(Shapes.flat_distance(from, spot))
		var wide := Chart.strong().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
		var under := tip + Vector2(-wide * 0.5, 54 if dir.y < 0.6 else -42)
		draw_string_outline(Chart.strong(), under, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, 6, Color(0.01, 0.01, 0.04))
		draw_string(Chart.strong(), under, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, tone.lightened(0.4))
