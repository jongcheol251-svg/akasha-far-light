class_name BenchScreen
extends MetaScreen
## 장비 정비대: 부품을 내고 지금 모험가의 개조 부품 하나를 골라 붙인다. 맡는 사람은 루이다.
## 왼쪽에서 루이가 가리키는 것마다 한마디씩 하고, 맡기면 모루 위의 무기를 그 자리에서 두드려 준다(Anvil)
## 정비대를 아직 들이지 않았으면 이 화면에서 바로 들인다

## 망치질 한 번이 떨어지는 때와 모두 끝나는 때(초)
const BLOWS: Array[float] = [0.75, 1.35, 1.85, 2.65]
const WORK_TIME := 3.7
const IDLE := 8.0

## [표정, 말]
const HELLO := {
	"": [["happy", "어서 와요! 모루는 벌써 데워 놨어요. 볼트가 꼬리로 부채질했거든요."], ["curious", "그 장비, 잠깐만 올려 봐도 돼요? 정말 잠깐만요!"], ["happy", "떠나기 전에 하나만 고쳐 봐요. 하나만 바꿔도 느낌이 확 달라져요!"]],
	"louis": [["curious", "내 검은 내가 고쳐야죠. 볼트, 집게 좀 물어 와!"], ["happy", "직접 쓰고 직접 고치면 어디가 아픈지 바로 알아요."]],
	"lisha": [["concerned", "리샤, 방패 테두리가 또 휘었어요. 대체 뭘 막은 거예요?"]],
	"boden": [["surprised", "찍는 중이에요? 그럼 불꽃은 왼쪽에서 튀게 할게요!"]],
	"baekha": [["curious", "청명검은… 제가 만져도 되는 거 맞죠? 방금 저를 쳐다본 것 같은데요."]],
	"sirius": [["happy", "시리우스 씨 주먹은 고치는 보람이 있어요. 아, 부품값은 먼저 받을게요!"]],
	"rubelia": [["curious", "오닉스는 물, 페블스는 돌이죠? 담금질이랑 받침, 부탁해도 돼요?"]],
	"bryn": [["surprised", "낫에서 싹이 났어요! …자르면 안 되는 거죠? 알겠어요, 피해서 두드릴게요."]],
	"robin": [["neutral", "활은 망치보다 사포예요. 그래도 고정쇠는 두드려야 하니까, 놀라지 마세요!"]],
	"florain": [["concerned", "이 그을음, 냄비예요, 활이에요? 둘 다라고요? 그럼 둘 다 닦을게요."]],
	"cheshire": [["surprised", "어, 지팡이가 방금 사라졌는데요? …제 주머니에 있네요. 언제 넣었어요!"]],
	"iskazena": [["concerned", "도끼날이 많이 닳았어요. 램프 친구들이 놀라지 않게 살살 할게요."]],
}
const MUTTER := [["curious", "볼트, 그건 간식이 아니라 나사야. 뱉어!"], ["happy", "모든 톱니바퀴는 맞물리는 법이에요. 안 맞물리면 아직 덜 깎은 거고요."],
	["neutral", "쇠는 식기 전에, 생각은 식은 다음에. 스승님 말씀이에요."], ["curious", "이 부품, 어디서 났어요? 처음 보는 나사산인데요!"],
	["concerned", "외우주까지 가요? 그럼 이음새를 한 번 더 조여 둘게요."], ["happy", "설계도는 서른두 장째예요. 서른한 장은 볼트가 깔고 자요."],
	["neutral", "망치는 세게 말고 정확하게요. 세게 치면 손만 아파요."], ["surprised", "앗, 거기 뜨거워요! 장갑, 장갑!"], ["curious", "아까 엔진 소리가 반음 올라갔어요. 기분이 좋은가 봐요."]]
## 가리킨 개조 부품에 하는 말. 부품마다 순서대로 돌아간다
const EYEING := [["curious", "오, 그거요? 도면은 이미 머릿속에 있어요!"], ["happy", "좋은 선택이에요! 저도 그거 만들어 보고 싶었거든요."], ["neutral", "그건 손이 좀 가요. 그래도 제대로 해 드릴게요."],
	["surprised", "그걸 붙인다고요? 와, 무게 중심부터 다시 잡아야겠는데요!"], ["curious", "볼트, 저건 어떻게 생각해? …꼬리 흔드네요. 좋대요!"], ["happy", "시험해 봤을 때 벽이 뚫렸어요. 효과는 확실해요!"]]
const WORKING := ["happy", "그럼 갑니다! 볼트, 불꽃 튀니까 뒤로!"]
const DONE := [["happy", "다 됐어요! 휘둘러 보세요. 아, 여기서 말고요!"], ["happy", "완성! 이음새 보이세요? 안 보이죠? 그게 자랑이에요."], ["curious", "됐어요! 다녀와서 어땠는지 꼭 알려 주세요. 적을 거예요!"]]
const POOR := ["concerned", "부품이 모자라요. 쓰던 톱니를 녹일 수도 없고… 조금만 더 모아 와요!"]
const TAKEN := ["neutral", "이번 건 벌써 붙였어요. 두 개를 한꺼번에 붙이면 서로 싸우거든요."]

var anvil: Anvil
var _mood: String = "curious"
var _said: String = ""
var _quiet: float = 0.0
var _turn: int = 0


func title_text() -> String:
	return "장비 정비대"


func built() -> bool:
	return Works.owned(save, "bench")


## 지금 떠날 모험가
func who() -> String:
	return (app.game.host as Home).hero_id() if app.game != null and app.game.host is Home else (save.data["hero"] as String)


func build() -> void:
	if _said == "":
		_turn = randi() % MUTTER.size()
		var greet: Array = HELLO[""] if randf() < 0.4 else HELLO.get(who(), HELLO[""])
		_say(greet[randi() % greet.size()])
	if not built():
		_build_empty()
		return
	add_title(title_text())
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 22)
	box.add_child(body)
	if anvil == null:
		anvil = Anvil.new()
	else:
		anvil.get_parent().remove_child(anvil)
	anvil.screen = self
	body.add_child(anvil)
	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 8)
	body.add_child(right)
	add_label("부품 %d" % save.data["money"]["part"], 17, Color(1.0, 0.85, 0.45), right)
	scroll = ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(720, 452)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	right.add_child(scroll)
	list = VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 8)
	scroll.add_child(list)
	fill()
	add_button("닫기", close)


## 정비대를 들이기 전: 천을 덮어 둔 작업대와 공사 단추
func _build_empty() -> void:
	add_title("천을 덮어 둔 작업대")
	fold(add_label("장비실 한가운데의 작업대가 천에 덮여 있습니다. 모루와 화로를 들이면 장비 정비대가 됩니다.\n떠나기 전에 부품을 내고 원하는 개조 부품 하나를 붙일 수 있고, 루이가 정비대를 맡습니다.", 18, Chart.SOFT), 660)
	add_label("가진 부양석 %d" % save.data["money"]["floatstone"], 17, Color(1.0, 0.85, 0.45))
	var start := add_button("정비대 들이기  (%s)" % cost_text(Works.ALL["bench"]["cost"]), func() -> void:
		Works.build(save, "bench")
		_said = ""
		_say(["happy", "진짜 모루다! 화로도 있어요! 볼트, 오늘부터 여기서 자자!"])
		if app.game != null:
			app.game.sfx.play("versus")
		save.write()
		clear()
		build()
		focus_first())
	start.disabled = not Works.can_build(save, "bench")
	add_button("닫기", close)


func fill() -> void:
	var hero := who()
	var now := Bench.chosen(save, hero)
	heading("%s의 장비에 붙일 개조 부품" % Heroes.ALL[hero]["name"])
	var note := add_label("하나만 고를 수 있고, 다음 탐사 한 번에만 붙습니다. 붙인 것은 탐사에서 얻는 개조 부품과 함께 셉니다(최대 %d개, 외우주에서는 %d개)." % [RunRules.UPGRADE_MAX[0], RunRules.UPGRADE_MAX[-1]], 14, DIM, list)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var enough := Cafe.can_pay(save, Bench.PRICE)
	var i := 0
	for id: String in Bench.options(hero):
		row(Upgrades.ALL[id]["name"], Mods.describe(Upgrades.ALL[id]), [["붙였음" if id == now else cost_text(Bench.PRICE), now == "" and enough, _order.bind(id)]], Color(0.65, 0.95, 0.7) if id == now else Color.WHITE)
		var button := buttons[-1]
		var word: Array = TAKEN if now != "" else (EYEING[i % EYEING.size()] if enough else POOR)
		button.focus_entered.connect(_hear.bind(word))
		button.mouse_entered.connect(_hear.bind(word))
		i += 1


func _order(id: String) -> void:
	if anvil.busy() or not Bench.order(save, who(), id):
		return
	anvil.work()
	_say(WORKING)
	changed()


## 망치질이 끝났다
func finished() -> void:
	_say(DONE[randi() % DONE.size()])


func _say(line: Array) -> void:
	_mood = line[0]
	_said = line[1]
	_quiet = 0.0
	if anvil != null:
		anvil.tell(_mood, _said)


## 가리킨 것에 한마디. 두드리는 동안에는 말이 바뀌지 않는다
func _hear(line: Array) -> void:
	if anvil != null and not anvil.busy() and _said != line[1]:
		_say(line)


func _process(delta: float) -> void:
	super(delta)
	if anvil == null or anvil.busy():
		_quiet = 0.0
		return
	_quiet += delta
	if _quiet > IDLE:
		_turn += 1
		_say(MUTTER[_turn % MUTTER.size()])


## 모루 너머의 루이와 말풍선, 모루 위의 무기, 그리고 망치질
class Anvil extends Control:
	const TALL := 500.0
	const WIDE := 400.0
	## 무기 도트 한 점의 크기와 놓인 자리
	const DOT := 5.0
	const TOP := 376.0
	const HIT := Vector2(214, 330)
	var screen: BenchScreen
	var clock: float = 0.0
	## 두드리기 시작한 뒤 흐른 시간. 음수면 쉬는 중
	var worked: float = -1.0
	var _front: Control
	var _face: Texture2D
	var _words := ""
	var _typed := 0.0
	var _hop := 0.0
	var _struck := 0
	var _shake := 0.0
	var _heat := 0.0
	## [자리, 빠르기, 남은 시간, 색]
	var _sparks: Array = []

	func _init() -> void:
		custom_minimum_size = Vector2(WIDE, TALL)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		clip_contents = true
		_front = Control.new()
		_front.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_front.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_front.draw.connect(_draw_front)
		add_child(_front)

	func _ready() -> void:
		if screen != null:
			tell(screen._mood, screen._said)

	func busy() -> bool:
		return worked >= 0.0

	func tell(mood: String, words: String) -> void:
		_face = Portraits.face("louis", mood)
		if words != _words:
			_words = words
			_typed = 0.0
			_hop = 1.0

	func work() -> void:
		worked = 0.0
		_struck = 0

	func _play(title: String) -> void:
		if screen.app.game != null:
			screen.app.game.sfx.play(title)

	func _process(delta: float) -> void:
		clock += delta
		_typed += delta * 34.0
		_hop = move_toward(_hop, 0.0, delta * 3.5)
		_shake = move_toward(_shake, 0.0, delta * 5.0)
		_heat = move_toward(_heat, 0.0, delta * (0.12 if busy() else 0.5))
		if busy():
			worked += delta
			while _struck < BenchScreen.BLOWS.size() and worked >= BenchScreen.BLOWS[_struck]:
				_strike()
			if worked >= BenchScreen.WORK_TIME:
				worked = -1.0
				screen.finished()
		for spark: Array in _sparks:
			spark[0] += spark[1] * delta
			spark[1].y += 620.0 * delta
			spark[2] -= delta
		_sparks = _sparks.filter(func(spark: Array) -> bool: return spark[2] > 0.0)
		queue_redraw()
		_front.queue_redraw()

	func _strike() -> void:
		_struck += 1
		var last := _struck == BenchScreen.BLOWS.size()
		_shake = 1.6 if last else 1.0
		_heat = minf(_heat + 0.34, 1.0)
		_hop = 0.8
		_play("perfect_louis" if last else "block")
		if last:
			_play("reward")
		for i in 34 if last else 14:
			var way := Vector2.from_angle(randf_range(-PI, 0.0)) * randf_range(120.0, 430.0 if last else 300.0)
			_sparks.append([HIT + Vector2(randf_range(-16, 16), 0), way, randf_range(0.25, 0.7), [Color(1.0, 0.95, 0.7), Color(1.0, 0.7, 0.25), Color(0.55, 0.95, 1.0)][i % 3]])

	func _draw() -> void:
		var tone := Portraits.color("louis")
		# 장비실의 벽: 걸린 연장과 화로의 불빛
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.075, 0.085, 0.13))
		for i in 6:
			draw_rect(Rect2(0, i * 70.0, WIDE, 3), Color(0.12, 0.14, 0.2))
			for k in 6:
				draw_circle(Vector2(20.0 + k * 72.0, i * 70.0 + 14.0), 2.4, Color(0.2, 0.23, 0.31), true, -1.0, true)
		draw_rect(Rect2(0, 46, WIDE, 6), Color(0.32, 0.23, 0.17))
		for i in 7:
			var x := 26.0 + i * 58.0
			var tall := 26.0 + (i * 37 % 23)
			var steel := Color(0.36, 0.4, 0.5)
			draw_line(Vector2(x, 50), Vector2(x, 54 + tall), Color(0.42, 0.29, 0.2) if i % 2 == 0 else steel, 6.0, true)
			if i % 3 == 0:
				draw_rect(Rect2(x - 12, 52 + tall, 24, 13), steel)
			elif i % 3 == 1:
				draw_arc(Vector2(x, 60 + tall), 9.0, 0.7, TAU - 0.7, 16, steel, 5.0, true)
			else:
				draw_line(Vector2(x - 8, 54 + tall), Vector2(x + 8, 54 + tall), steel, 6.0, true)
		var fire := 0.5 + sin(clock * 7.0) * 0.05 + sin(clock * 11.3) * 0.04 + _heat * 0.3
		draw_texture_rect(Vista._soft(), Rect2(Vector2(200, 190), Vector2(300, 300)), false, Color(1.0, 0.5, 0.2, fire))
		draw_texture_rect(Vista._soft(), Rect2(Vector2(-110, 40), Vector2(260, 260)), false, Color(0.35, 0.8, 1.0, 0.3))
		if _face != null:
			var lift := sin(_hop * PI) * 7.0 + sin(clock * 1.5) * 1.5
			draw_texture_rect(_face, Rect2(Vector2(2, 34 - lift), Vector2(396, 396)), false)
		# 모루와 작업대
		var push := Vector2(0, _shake * 2.0)
		draw_rect(Rect2(0, 414, WIDE, 86), Color(0.2, 0.14, 0.11))
		draw_rect(Rect2(0, 410, WIDE, 9), Color(0.42, 0.28, 0.19))
		draw_colored_polygon(_moved([Vector2(18, TOP - 6), Vector2(70, TOP - 10), Vector2(372, TOP - 10), Vector2(372, TOP + 12), Vector2(292, TOP + 16), Vector2(282, 416), Vector2(136, 416), Vector2(124, TOP + 16), Vector2(74, TOP + 8)], push), Color(0.24, 0.27, 0.36))
		draw_polyline(_moved([Vector2(18, TOP - 6), Vector2(70, TOP - 10), Vector2(372, TOP - 10)], push), Color(0.62, 0.7, 0.85), 3.0, true)
		_draw_words(tone)

	func _moved(points: Array, by: Vector2) -> PackedVector2Array:
		return PackedVector2Array(points.map(func(at: Vector2) -> Vector2: return at + by))

	## 모루 위: 무기, 달아오른 빛, 망치, 불똥
	func _draw_front() -> void:
		var art := WeaponDots.of(screen.who())
		var wide := Vector2(WeaponDots.SIZE) * DOT
		var at := Vector2((WIDE - wide.x) * 0.5, TOP - wide.y + 18.0 + _shake * 3.0)
		_front.draw_texture_rect(art, Rect2(at, wide), false, Color(1, 1, 1).lerp(Color(1.7, 1.05, 0.7), _heat))
		var worn := Bench.chosen(screen.save, screen.who()) != "" and not busy()
		if worn:
			for i in 4:
				var glow := maxf(sin(clock * 2.2 + i * 1.7), 0.0)
				Chart.star(_front, at + Vector2(48.0 + i * 76.0, 46.0 + (i % 2) * 58.0), 4.0 + glow * 6.0, Color(1.0, 0.92, 0.6, glow))
		if busy():
			_draw_hammer()
		if _shake > 0.4 and busy():
			var big := 2.0 if _struck == BenchScreen.BLOWS.size() else 1.0
			Chart.star(_front, HIT, 46.0 * big * _shake, Color(1.0, 0.95, 0.75, minf(_shake, 1.0)))
			Chart.star(_front, HIT, 24.0 * big * _shake, Color(1, 1, 1, minf(_shake, 1.0)))
		for spark: Array in _sparks:
			var side := 5.0 if spark[2] > 0.3 else 3.0
			_front.draw_rect(Rect2((spark[0] / DOT).round() * DOT, Vector2(side, side)), spark[3])

	## 망치: 치기 앞에 크게 들고, 치는 순간 떨어지고, 튕겨 오른다
	func _draw_hammer() -> void:
		var next := BenchScreen.BLOWS[mini(_struck, BenchScreen.BLOWS.size() - 1)]
		var before := BenchScreen.BLOWS[_struck - 1] if _struck > 0 else 0.0
		var turn := 0.0
		var out := 0.0
		if _struck >= BenchScreen.BLOWS.size():
			# 다 두드렸으면 들어서 치운다
			var part := clampf((worked - before) / 0.7, 0.0, 1.0)
			turn = ease(part, 0.4) * 0.9
			out = smoothstep(0.35, 1.0, part)
		else:
			var part := clampf((worked - before) / maxf(next - before, 0.01), 0.0, 1.0)
			var high := 1.25 if _struck == BenchScreen.BLOWS.size() - 1 else 0.95
			turn = high * (smoothstep(0.0, 0.62, part) if part < 0.8 else 1.0 - pow((part - 0.8) / 0.2, 2.0))
			out = 1.0 - smoothstep(0.0, 0.25, worked)
		# 손잡이 끝을 축으로 돈다
		var hand := HIT + Vector2(150, 26) + Vector2(140, 60) * out
		_front.draw_set_transform(hand, turn, Vector2.ONE)
		var edge := WeaponDots.EDGE
		_front.draw_rect(Rect2(-150, -36, 170, 20), edge)
		_front.draw_rect(Rect2(-145, -31, 160, 10), Color(0.55, 0.36, 0.22))
		_front.draw_rect(Rect2(-145, -31, 160, 5), Color(0.74, 0.5, 0.32))
		_front.draw_rect(Rect2(-180, -66, 50, 80), edge)
		_front.draw_rect(Rect2(-175, -61, 40, 70), Color(0.5, 0.56, 0.7))
		_front.draw_rect(Rect2(-175, -61, 15, 70), Color(0.8, 0.86, 0.96))
		_front.draw_rect(Rect2(-175, -6, 40, 15), Color(0.34, 0.38, 0.5))
		_front.draw_rect(Rect2(-165, -36, 20, 10), Color(0.4, 0.95, 1.0))
		# 장갑 낀 손
		_front.draw_rect(Rect2(-26, -46, 50, 42), edge)
		_front.draw_rect(Rect2(-21, -41, 40, 32), Color(0.62, 0.42, 0.26))
		_front.draw_rect(Rect2(-21, -41, 40, 10), Color(0.82, 0.6, 0.38))
		for i in 3:
			_front.draw_rect(Rect2(-11 + i * 10, -31, 3, 22), Color(0.42, 0.27, 0.17))
		_front.draw_rect(Rect2(19, -51, 90, 52), edge)
		_front.draw_rect(Rect2(24, -46, 90, 42), Color(0.9, 0.92, 0.96))
		_front.draw_rect(Rect2(24, -14, 90, 10), Color(0.66, 0.72, 0.84))
		_front.draw_set_transform(Vector2.ZERO)

	func _draw_words(tone: Color) -> void:
		var font := Chart.body()
		var words := Words.whole(_words)
		var para := TextParagraph.new()
		para.width = WIDE - 40.0
		para.break_flags = TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
		para.add_string(words, font, 17)
		var lines := para.get_line_count()
		var tall := 30.0 + lines * 24.0
		var spot := Rect2(6, TALL - tall - 6.0, WIDE - 12.0, tall)
		draw_style_box(ChartBox.plate(Color(tone, 0.7), 8, false), spot)
		draw_string(Chart.serif(), spot.position + Vector2(14, 20), "루이", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, tone.lightened(0.3))
		var left := int(_typed * 2.0)
		for i in lines:
			var span := para.get_line_range(i)
			if left <= span.x:
				break
			draw_string(font, spot.position + Vector2(14, 42 + i * 24), words.substr(span.x, mini(span.y, left) - span.x), HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Chart.TEXT)
