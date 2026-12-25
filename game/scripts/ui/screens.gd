class_name Screens
extends CanvasLayer
## 선택 화면을 하나씩 띄운다. 열려 있는 동안 전투는 멈춘다.
## ask 요청: {title, body, options[{title, note, text, color, enabled}], on_pick(번호), cancel(닫기 단추 글자, 없으면 꼭 골라야 함),
##            on_cancel, reroll(Callable), reroll_text, who와 mood(있으면 얼굴 그림이 나오는 대화창)}

var app: App
var current: Screen = null
## 게임을 켠 뒤에 들은 말. 지난 대화 화면이 보여 준다
var spoken: Array[Dictionary] = []
const SPOKEN_MAX := 80


func _init() -> void:
	layer = 10


func ask(request: Dictionary) -> void:
	var screen := ChoiceScreen.new()
	screen.request = request
	open(screen)


## 탐사선의 자리와 휴식 구역의 '물건 교체'가 쓰는 화면
func station(id: String, info: Dictionary = {}) -> void:
	app.open_station(id, info)


func open(screen: Screen) -> void:
	close()
	current = screen
	screen.app = app
	screen.screens = self
	add_child(screen)
	screen.build()
	screen.focus_first()
	if app.game != null:
		app.game.set_frozen(true)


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
	if app.game != null:
		app.game.set_frozen(false)
