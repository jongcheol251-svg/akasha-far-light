class_name Screens
extends CanvasLayer
## 선택 화면을 하나씩 띄운다. 열려 있는 동안 전투는 멈춘다.
## ask 요청: {title, body, options[{title, note, text, color, enabled}], on_pick(번호), cancel(닫기 단추 글자, 없으면 꼭 골라야 함),
##            on_cancel, reroll(Callable), reroll_text, second(또 하나의 단추. second_text와 second_off), who와 mood(있으면 얼굴 그림이 나오는 대화창), talk(이야기만 넘기는 대화), look("title"이면 제목 화면)}
## 카드에 line(별자리 색), kind(유물 계열), icon(그림 파일)이 있으면 유물 카드 모양이 된다

var app: App
var current: Screen = null
## 게임을 켠 뒤에 들은 말. 지난 대화 화면이 보여 준다
var spoken: Array[Dictionary] = []
const SPOKEN_MAX := 80
## 뒤에 전투나 탐사선이 없을 때 보이는 밤하늘
var _sky: Chart.NightSky


func _ready() -> void:
	_sky = Chart.NightSky.new()
	_sky.visible = false
	add_child(_sky)


func _init() -> void:
	layer = 10


## 화면을 서서히 나타나게 한다. 화면마다 _process를 따로 쓰므로 여기서 한꺼번에 맡는다(빠지면 투명한 채로 남는다)
func _process(delta: float) -> void:
	if current != null:
		current.modulate.a = minf(current.modulate.a + delta * 8.0, 1.0)


func ask(request: Dictionary) -> void:
	var screen := ChoiceScreen.new()
	screen.request = request
	open(screen)


## 탐사선의 자리와 휴식 구역의 '물건 교체'가 쓰는 화면
func station(id: String, info: Dictionary = {}) -> void:
	app.open_station(id, info)


func open(screen: Screen) -> void:
	# 화면이 이어서 바뀔 때는 깜박이지 않게 곧바로, 처음 뜰 때는 서서히
	screen.modulate.a = 1.0 if current != null else 0.0
	close()
	current = screen
	screen.app = app
	screen.screens = self
	_sky.visible = app.game == null
	add_child(screen)
	screen.build()
	screen.focus_first()
	if app.game != null:
		app.game.set_frozen(true)
		app.game.hud.quiet = not screen is ChoiceScreen or (screen as ChoiceScreen).request.has("who")


func hear(who: String, title: String, text: String) -> void:
	if not spoken.is_empty() and spoken[-1]["text"] == text:
		return
	spoken.append({"who": who, "title": title, "text": text})
	if spoken.size() > SPOKEN_MAX:
		spoken.pop_front()


func close() -> void:
	if current == null:
		return
	current.queue_free()
	remove_child(current)
	current = null
	_sky.visible = false
	if app.game != null:
		app.game.set_frozen(false)
		app.game.hud.quiet = false
