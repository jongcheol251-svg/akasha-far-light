class_name CafeScreen
extends MetaScreen
## 모험가 카페: 다음 탐사에 가져갈 커피와 보급품 하나씩, 그리고 재화 바꾸기. 주인은 플로레인이다.
## 왼쪽의 주인은 가리키는 것마다 한마디씩 하고, 가만히 있으면 혼잣말을 한다. 커피를 주문하면 그 자리에서 내려 준다(Counter)
## 카페를 아직 짓지 않았으면 이 화면에서 바로 짓는다

## 커피가 다 내려지는 시간
const BREW_TIME := 3.4
## 혼잣말이 바뀌는 시간
const IDLE := 8.0

## [표정, 말]
const HELLO := {
	"": [["huffy", "왔으면 앉아. 서서 마시면 무슨 맛인지도 모르잖아."], ["neutral", "오늘 원두 상태 좋아. 운 좋네, 너."], ["happy", "마침 물이 딱 좋은 온도야. 타이밍은 인정해 줄게."]],
	"florain": [["neutral", "내 가게니까 내 커피도 내가 내려야지. …설거지도 나고."], ["huffy", "주인이 탐사 나가면 가게는 누가 보냐고? 덩굴이 봐. 브린이 심어 놨어."]],
	"lisha": [["concerned", "리샤, 너는 뜨거운 거 급하게 마시지 마. 혀 데고도 괜찮다고 하잖아."]],
	"boden": [["angry", "카메라 꺼. 여긴 촬영 금지야. …김이 렌즈에 서리잖아, 바보야."]],
	"baekha": [["neutral", "너는 차 쪽이지? 안 팔아. 대신 물은 제대로 데워 줄게."]],
	"sirius": [["surprised", "마셔도 되는 거야? 너 기계잖아. …향은 안다고? 그럼 됐어."]],
	"rubelia": [["happy", "오닉스한테 물 좀 부탁해도 돼? 저 애 물이 제일 맑아."]],
	"louis": [["angry", "드리퍼 분해하지 마! 저번에도 나사가 하나 남았잖아!"]],
	"bryn": [["huffy", "포도는 거기 두고 와. 커피에 넣으면 맛있을 거라는 말, 두 번은 안 속아."]],
	"robin": [["neutral", "말없이 앉아서 끝까지 마시고 가는 손님. 난 그런 손님이 제일 좋더라."]],
	"cheshire": [["huffy", "각설탕으로 마술하지 마. 세 개째 사라졌어. 나 다 세고 있거든?"]],
	"iskazena": [["concerned", "한 잔은 네 거고, 한 잔은 램프 친구들 거? …알았어. 식기 전에 향이라도 맡으라고 해."]],
}
const MUTTER := [["neutral", "물은 끓자마자 붓지 마. 조금 식혀서 부어야 안 써."], ["huffy", "뭘 그렇게 오래 골라. 배가 떠나겠다."],
	["happy", "향 난다. 솔직히 마실 때보다 내릴 때가 더 좋아."], ["neutral", "인간들은 커피를 탄 맛으로 마시더라. 이해는 안 가는데, 나쁘진 않아."],
	["concerned", "외우주까지 간다고? 그럼 진한 걸로 해. 거긴 밤이 길어."], ["huffy", "맛없으면 말해. 안 고쳐 주겠지만, 왜 맛없는지는 가르쳐 줄게."],
	["neutral", "이 컵, 이 빠졌네. 버리긴 아까우니까 화분으로 써야지."], ["happy", "아까 새가 창가에 앉았다 갔어. 우주선 창가에. …진짜라니까?"],
	["sad", "엄마는 커피를 안 마셨어. 그래서 이건 내 메뉴야. 처음부터 끝까지."], ["neutral", "다녀오면 컵 가져와. 돌아온 컵만 다시 써 주거든."]]
const TASTE := {
	"morning": ["neutral", "쓴 거 잘 마셔? 손끝까지 확 깨는 맛이야. 주먹질에는 이거지."],
	"latte": ["happy", "우유는 귀리로 낸 거야. 속이 든든해야 맞아도 덜 아파."],
	"cold": ["neutral", "열두 시간 동안 한 방울씩 내렸어. 머리가 맑아지면 손도 빨라지거든."],
	"mocha": ["huffy", "단 거 먹으면 돈이 더 잘 보인대. 시리우스가 한 말이야. 난 몰라."],
	"evening": ["concerned", "잠은 자야지. 이건 싸우고 나서 숨 고를 때 생각나는 맛이야."],
	"starlight": ["happy", "특급 원두야. 아무한테나 안 내줘. …뭐, 너니까 내주는 거야."],
	"wallet": ["neutral", "봉투? 어제 남은 거스름돈이야. 도시락이라도 사 먹어."],
	"chip": ["huffy", "루이가 맡기고 간 거. 밥그릇 옆에 두지 말라니까."],
	"loupe": ["neutral", "원두 고를 때 쓰는 돋보기야. 유물도 볼 줄 알면 좋은 놈 나쁜 놈 다 보여."],
	"filter": ["happy", "커피는 물이 제일 중요해. 치료 장치 물도 이걸로 거르면 훨씬 나아."],
	"soles": ["concerned", "발밑 조심해. 용암 밟고 절뚝거리면서 들어오면 진짜 화낸다."],
}
const SERVED := {
	"morning": ["happy", "자. 뜨거우니까 불어서 마셔. 눈이 번쩍 뜨일걸?"], "latte": ["happy", "거품 봐. 새 모양이야. …오리 아니거든?"],
	"cold": ["neutral", "얼음은 녹기 전에. 천천히 말고, 그렇다고 원샷도 말고."], "mocha": ["huffy", "입가에 묻었어. 나 말고, 네가 닦아."],
	"evening": ["neutral", "다 마시면 바로 가지 말고 십 분만 앉아 있어. 그것도 메뉴야."], "starlight": ["happy", "별이 떠 있지? 잔 바닥까지 있어. 끝까지 마셔 봐."],
}
const PACKED := ["neutral", "빠뜨린 거 없는지 두 번 봤어. 그래도 네가 한 번 더 봐."]
const TRADED := ["neutral", "셈은 맞지? 나 이런 걸로 안 속여."]
const POOR := ["huffy", "모자라. 외상은 안 돼. 그건 시리우스네 가게고."]
const TAKEN := ["neutral", "그건 이미 준비했어. 다녀와서 또 와."]

var counter: Counter
var _mood: String = "neutral"
var _said: String = ""
var _quiet: float = 0.0
var _turn: int = 0
## 재화 바꾸기: 내는 것, 받는 것, 몇 번째 단계
var _pay: String = "part"
var _get: String = "beans"
var _step: int = 1


func title_text() -> String:
	return "모험가 카페"


func money_ids() -> Array:
	return ["shard", "part", "card", "beans", "floatstone", "fine_beans", "antimatter"]


func built() -> bool:
	return Works.owned(save, "cafe")


func build() -> void:
	if _said == "":
		_turn = randi() % MUTTER.size()
		var greet: Array = HELLO[""] if randf() < 0.4 else HELLO.get(save.data["hero"], HELLO[""])
		_say(greet[randi() % greet.size()])
	if not built():
		_build_empty()
		return
	add_title(title_text())
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 22)
	box.add_child(body)
	if counter == null:
		counter = Counter.new()
	else:
		counter.get_parent().remove_child(counter)
	counter.screen = self
	body.add_child(counter)
	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 8)
	body.add_child(right)
	var money: PackedStringArray = []
	for id: String in money_ids():
		money.append("%s %d" % [Save.CURRENCIES[id], save.data["money"][id]])
	add_label("   ".join(money), 16, Color(1.0, 0.85, 0.45), right)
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


## 카페를 짓기 전: 빈 주방과 공사 단추
func _build_empty() -> void:
	add_title("비어 있는 주방")
	var cost: Dictionary = Works.ALL["cafe"]["cost"]
	fold(add_label("휴게실 한쪽의 주방에 먼지가 쌓여 있습니다. 화덕과 물길을 손보면 카페를 열 수 있습니다.\n카페가 열리면 커피와 보급품을 준비할 수 있고, 플로레인이 주인으로 찾아옵니다.", 18, Chart.SOFT), 640)
	add_label("가진 부품 %d" % save.data["money"]["part"], 17, Color(1.0, 0.85, 0.45))
	var start := add_button("카페 짓기  (%s)" % cost_text(cost), func() -> void:
		Works.build(save, "cafe")
		_said = ""
		_say(["happy", "여기 화덕, 괜찮은데? 좋아, 오늘부터 내 가게야. 구경만 할 거면 의자라도 닦아!"])
		if app.game != null:
			app.game.sfx.play("versus")
		save.write()
		clear()
		build()
		focus_first())
	start.disabled = not Works.can_build(save, "cafe")
	add_button("닫기", close)


func _say(line: Array) -> void:
	_mood = line[0]
	_said = line[1]
	_quiet = 0.0
	if counter != null:
		counter.tell(_mood, _said)


func _process(delta: float) -> void:
	super(delta)
	if counter == null or counter.busy():
		_quiet = 0.0
		return
	_quiet += delta
	if _quiet > IDLE:
		_turn += 1
		_say(MUTTER[_turn % MUTTER.size()])


func fill() -> void:
	heading("커피 내리기")
	_menu("brew")
	heading("보급품 꾸리기")
	_menu("kit")
	heading("재화 바꾸기")
	_exchange()
	add_label("커피와 보급품은 다음 탐사 한 번에만 듣습니다. 준비한 것은 바꿀 수 없습니다.", 14, DIM, list)


## 낼 재화와 받을 재화를 고르고 수를 정한다
func _exchange() -> void:
	var note := add_label("어떤 재화든 가치가 같은 만큼 다른 재화로 바꿀 수 있습니다. 바꿀 때마다 가치의 %d%%가 줄어듭니다." % roundi((1.0 - Cafe.KEEP) * 100.0), 14, DIM, list)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_pick_money("내는 재화", _pay, func(id: String) -> void:
		if id == _get:
			_get = _pay
		_pay = id)
	_pick_money("받는 재화", _get, func(id: String) -> void:
		if id == _pay:
			_pay = _get
		_get = id)
	var most := Cafe.deals(save, _pay, _get)
	_step = clampi(_step, 1, maxi(most, 1))
	var item := Cafe.deal(_pay, _get, _step)
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 6)
	list.add_child(line)
	for each: Array in [["−10", -10], ["−1", -1], ["+1", 1], ["+10", 10], ["최대", 1 << 30]]:
		var button := _small(each[0], func() -> void:
			_step = clampi(_step + int(each[1]), 1, maxi(Cafe.deals(save, _pay, _get), 1))
			rebuild(), line, 58)
		button.disabled = most == 0 or (_step <= 1 if each[1] < 0 else _step >= most)
	line = HBoxContainer.new()
	line.add_theme_constant_override("separation", 14)
	list.add_child(line)
	var text := add_label("%s %d  →  %s %d" % [Save.CURRENCIES[_pay], item[0], Save.CURRENCIES[_get], item[1]], 18, Color.WHITE if most > 0 else Color(1.0, 0.6, 0.55), line)
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var go := _small("바꾸기", func() -> void:
		if Cafe.trade(save, _pay, _get, _step):
			_say(TRADED)
			_step = 1
			changed(), line, 160)
	go.disabled = most == 0
	go.focus_entered.connect(_hear.bind(POOR if most == 0 else TRADED))


func _pick_money(title: String, now: String, pick: Callable) -> void:
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 5)
	list.add_child(line)
	var name_of := add_label(title, 15, HEAD, line)
	name_of.custom_minimum_size.x = 78
	name_of.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	name_of.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	name_of.custom_minimum_size.y = 36
	name_of.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	# 재화가 많아 한 줄에 다 놓이지 않으면 다음 줄로 넘어간다
	var flow := HFlowContainer.new()
	flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	flow.add_theme_constant_override("h_separation", 5)
	flow.add_theme_constant_override("v_separation", 4)
	line.add_child(flow)
	for id: String in money_ids():
		var button := _small(Save.CURRENCIES[id], func() -> void:
			pick.call(id)
			_step = 1
			rebuild(), flow, 0)
		button.tooltip_text = "%s 1개의 가치는 %d입니다." % [Save.CURRENCIES[id], Cafe.WORTH[id]]
		if id == now:
			button.add_theme_color_override("font_color", Color(1.0, 0.85, 0.45))
			button.add_theme_color_override("font_focus_color", Color(1.0, 0.85, 0.45))
			button.text = "◆ " + button.text


func _small(text: String, action: Callable, line: Container, wide: float) -> Button:
	var button := add_button(text, action, line)
	button.add_theme_font_size_override("font_size", 15)
	button.custom_minimum_size = Vector2(wide, 0)
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return button


func _menu(kind: String) -> void:
	var now: String = save.data["cafe"].get(kind, "")
	for id: String in Cafe.table(kind):
		var data: Dictionary = Cafe.table(kind)[id]
		var enough := Cafe.can_pay(save, data["cost"])
		row(data["name"], Mods.fill(data["desc"]), [["준비됨" if id == now else cost_text(data["cost"]), now == "" and enough, func() -> void:
			if not Cafe.order(save, kind, id):
				return
			if kind == "brew":
				counter.pour(id)
				_say(TASTE[id])
			else:
				_say(PACKED)
			changed()]], Color(0.65, 0.95, 0.7) if id == now else Color.WHITE)
		var button := buttons[-1]
		var word: Array = TAKEN if id == now else (TASTE[id] if enough or now != "" else POOR)
		button.focus_entered.connect(_hear.bind(word))
		button.mouse_entered.connect(_hear.bind(TASTE[id]))


## 가리킨 것에 한마디. 커피를 내리는 동안에는 말이 바뀌지 않는다
func _hear(line: Array) -> void:
	if counter != null and not counter.busy() and _said != line[1]:
		_say(line)


## 커피가 다 내려졌다
func served(id: String) -> void:
	_say(SERVED[id])


## 카운터 너머의 주인과 말풍선, 그리고 커피를 내리는 모습
class Counter extends Control:
	const TALL := 500.0
	const WIDE := 400.0
	const COFFEE := {"morning": Color(0.2, 0.09, 0.04), "latte": Color(0.78, 0.58, 0.4), "cold": Color(0.26, 0.12, 0.06), "mocha": Color(0.42, 0.22, 0.13), "evening": Color(0.36, 0.19, 0.1), "starlight": Color(0.12, 0.1, 0.32)}
	var screen: CafeScreen
	var clock: float = 0.0
	## 내리는 중인 커피와 흐른 시간. 비어 있으면 쉬는 중
	var brewing: String = ""
	var poured: float = 0.0
	var _face: Texture2D
	var _words := ""
	var _typed := 0.0
	var _hop := 0.0

	func _init() -> void:
		custom_minimum_size = Vector2(WIDE, TALL)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		clip_contents = true

	func _ready() -> void:
		if screen != null:
			tell(screen._mood, screen._said)

	func busy() -> bool:
		return brewing != ""

	func tell(mood: String, words: String) -> void:
		_face = Portraits.face("florain", mood)
		if words != _words:
			_words = words
			_typed = 0.0
			_hop = 1.0

	func pour(id: String) -> void:
		brewing = id
		poured = 0.0
		_play("brew")

	func _play(title: String) -> void:
		if screen.app.game != null:
			screen.app.game.sfx.play(title)

	func _process(delta: float) -> void:
		clock += delta
		_typed += delta * 34.0
		_hop = move_toward(_hop, 0.0, delta * 3.5)
		if brewing != "":
			poured += delta
			if poured >= CafeScreen.BREW_TIME:
				var id := brewing
				brewing = ""
				_play("bell")
				screen.served(id)
		queue_redraw()

	func _draw() -> void:
		var tone := Portraits.color("florain")
		# 카페의 벽과 선반, 걸린 등
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.11, 0.065, 0.07))
		for i in 9:
			draw_line(Vector2(i * 50.0 + 8.0, 0), Vector2(i * 50.0 + 8.0, TALL), Color(0.15, 0.09, 0.085), 3.0)
		for shelf in 2:
			var y := 72.0 + shelf * 74.0
			draw_rect(Rect2(0, y, WIDE, 7), Color(0.33, 0.2, 0.13))
			for i in 9:
				var n := absi(hash(shelf * 31 + i))
				var tall := 20.0 + n % 20
				var jar: Color = [Color(0.55, 0.3, 0.17), Color(0.35, 0.45, 0.28), Color(0.72, 0.5, 0.24), Color(0.4, 0.26, 0.4)][n % 4]
				draw_rect(Rect2(12.0 + i * 44.0, y - tall, 26, tall), jar.darkened(0.25))
				draw_rect(Rect2(14.0 + i * 44.0, y - tall + 4, 5, tall - 8), Color(1, 1, 1, 0.16))
				draw_rect(Rect2(10.0 + i * 44.0, y - tall - 4, 30, 5), Color(0.5, 0.36, 0.24))
		for i in 3:
			var at := Vector2(66.0 + i * 134.0, 26.0 + sin(clock * 0.8 + i) * 1.6)
			draw_line(Vector2(at.x, 0), at, Color(0.05, 0.03, 0.03), 2.0)
			draw_texture_rect(Vista._soft(), Rect2(at - Vector2(110, 100), Vector2(220, 220)), false, Color(1.0, 0.75, 0.42, 0.42))
			draw_circle(at, 9.0, Color(1.0, 0.9, 0.66), true, -1.0, true)
		if _face != null:
			var lift := sin(_hop * PI) * 7.0 + sin(clock * 1.5) * 1.5
			draw_texture_rect(_face, Rect2(Vector2(2, 74 - lift), Vector2(396, 396)), false)
		# 카운터
		draw_rect(Rect2(0, 408, WIDE, 92), Color(0.25, 0.145, 0.095))
		draw_rect(Rect2(0, 404, WIDE, 12), Color(0.5, 0.31, 0.19))
		draw_line(Vector2(0, 404), Vector2(WIDE, 404), Color(1.0, 0.76, 0.45, 0.7), 2.0)
		var cup: String = screen.save.data["cafe"].get("brew", "")
		if busy():
			_draw_brew(Vector2(300, 404))
		elif cup != "":
			_draw_cup(Vector2(320, 404), COFFEE[cup], 1.0, cup)
		_draw_words(tone)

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
		draw_string(Chart.serif(), spot.position + Vector2(14, 20), "플로레인", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, tone.lightened(0.3))
		var left := int(_typed * 2.0)
		for i in lines:
			var span := para.get_line_range(i)
			if left <= span.x:
				break
			draw_string(font, spot.position + Vector2(14, 42 + i * 24), words.substr(span.x, mini(span.y, left) - span.x), HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Chart.TEXT)

	## 잔. full은 찬 만큼
	func _draw_cup(foot: Vector2, coffee: Color, full: float, id: String) -> void:
		var glass := id == "cold"
		var tall := 52.0
		var body := PackedVector2Array([foot + Vector2(-26, -tall), foot + Vector2(26, -tall), foot + Vector2(20, 0), foot + Vector2(-20, 0)])
		draw_arc(foot + Vector2(28, -tall * 0.55), 12.0, -PI * 0.5, PI * 0.5, 16, Color(0.95, 0.92, 0.86), 5.0, true)
		draw_colored_polygon(body, Color(0.75, 0.88, 0.95, 0.3) if glass else Color(0.95, 0.92, 0.86))
		var high := (tall - 9.0) * full
		if high > 1.0:
			var part := high / tall
			var wide := lerpf(18.0, 23.0, part)
			draw_colored_polygon(PackedVector2Array([foot + Vector2(-wide, -4 - high), foot + Vector2(wide, -4 - high), foot + Vector2(18, -4), foot + Vector2(-18, -4)]), Color(coffee, 0.95 if glass else 0.88))
			draw_line(foot + Vector2(-wide, -4 - high), foot + Vector2(wide, -4 - high), coffee.lightened(0.45), 3.0, true)
			if glass:
				for i in 3:
					draw_rect(Rect2(foot + Vector2(-14 + i * 11, -high - 2 + (i % 2) * 8), Vector2(9, 9)), Color(0.85, 0.95, 1.0, 0.65))
			if id == "starlight":
				for i in 4:
					Chart.star(self, foot + Vector2(-13 + i * 9, -12 - high * (0.25 + 0.17 * (i % 3))), 3.0 + sin(clock * 3.0 + i), Color(1.0, 0.95, 0.7))
		if full >= 0.6 and not glass:
			for i in 3:
				var points := PackedVector2Array()
				for step in 9:
					var part := step / 8.0
					points.append(foot + Vector2(-12 + i * 12 + sin(clock * 2.2 + i * 1.7 + part * 5.0) * 5.0 * part, -tall - 6 - part * 40.0))
				draw_polyline(points, Color(1, 1, 1, 0.26), 3.0, true)

	## 주전자가 기울고, 드리퍼를 지나 잔이 찬다
	func _draw_brew(foot: Vector2) -> void:
		var t := poured / CafeScreen.BREW_TIME
		var coffee: Color = COFFEE[brewing]
		var fill := smoothstep(0.2, 0.86, t)
		_draw_cup(foot, coffee, fill, brewing)
		# 드리퍼와 받침
		var top := foot + Vector2(0, -116)
		for side: float in [-1.0, 1.0]:
			draw_line(foot + Vector2(side * 44, 0), top + Vector2(side * 44, 34), Color(0.55, 0.36, 0.22), 5.0, true)
		draw_line(top + Vector2(-48, 34), top + Vector2(48, 34), Color(0.62, 0.42, 0.26), 6.0, true)
		draw_colored_polygon(PackedVector2Array([top + Vector2(-38, -14), top + Vector2(38, -14), top + Vector2(9, 42), top + Vector2(-9, 42)]), Color(0.93, 0.9, 0.84))
		var wet := smoothstep(0.12, 0.3, t) * (1.0 - smoothstep(0.8, 0.95, t))
		draw_colored_polygon(PackedVector2Array([top + Vector2(-33, -9), top + Vector2(33, -9), top + Vector2(7, 34), top + Vector2(-7, 34)]), Color(0.27, 0.14, 0.08))
		if wet > 0.0:
			for i in 7:
				draw_circle(top + Vector2(-24 + i * 8, -10 - absf(sin(clock * 5.0 + i * 1.3)) * 4.0 * wet), 5.0 * wet, Color(0.66, 0.46, 0.3), true, -1.0, true)
		if t > 0.18 and t < 0.9:
			var end := foot.y - 6.0 - 43.0 * fill
			draw_line(top + Vector2(0, 42), Vector2(foot.x + sin(clock * 20.0) * 0.6, end), coffee.lightened(0.12), 3.0, true)
		# 주전자: 들어와 기울고, 원을 그리며 붓고, 빠진다
		var come := smoothstep(0.0, 0.12, t) * (1.0 - smoothstep(0.8, 0.94, t))
		if come > 0.0:
			var spin := Vector2(cos(clock * 5.0) * 9.0, sin(clock * 5.0) * 3.0)
			var mouth := top + Vector2(0, -62) + spin + Vector2(160.0 * (1.0 - come), -30.0 * (1.0 - come))
			var steel := Color(0.72, 0.76, 0.82)
			draw_set_transform(mouth, -0.42 * come)
			draw_polyline(PackedVector2Array([Vector2(0, 0), Vector2(14, -8), Vector2(20, 14), Vector2(34, 24)]), steel, 6.0, true)
			draw_colored_polygon(PackedVector2Array([Vector2(30, -14), Vector2(82, -14), Vector2(90, 34), Vector2(24, 34)]), steel)
			draw_colored_polygon(PackedVector2Array([Vector2(36, -10), Vector2(44, -10), Vector2(38, 30), Vector2(30, 30)]), Color(1, 1, 1, 0.4))
			draw_line(Vector2(34, -18), Vector2(78, -18), steel.darkened(0.3), 6.0, true)
			draw_arc(Vector2(88, 8), 17.0, -PI * 0.5, PI * 0.5, 16, Color(0.36, 0.22, 0.14), 6.0, true)
			draw_set_transform(Vector2.ZERO)
			if wet > 0.0:
				draw_line(mouth + Vector2(-1, 2), Vector2(mouth.x - 1.0, top.y - 9.0), Color(0.75, 0.9, 1.0, 0.8 * wet), 3.0, true)
