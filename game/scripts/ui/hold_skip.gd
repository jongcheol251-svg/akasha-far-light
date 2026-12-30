class_name HoldSkip
extends Control
## 연출을 건너뛰려면 스페이스(게임패드는 A)를 꾹 누른다. 엔터도 된다. 연출이 시작되기 전부터 누르고 있던 것으로는 건너뛰지 않는다.
## 함께할 때는 꾹 누르는 것이 '건너뛰기에 한 표'이고, 모두가 누르면 넘어간다. 남의 표는 vote로 넣는다

signal agreed
## 내가 끝까지 눌렀다. 함께할 때 다른 사람에게 알린다
signal voted(who: int)

const HOLD := 0.7

var me: int = 0
var need: int = 1
var votes: Dictionary = {}
var held: float = 0.0
var _down: bool = false
var _over: bool = false


func _init(people: int = 1, mine: int = 0) -> void:
	need = maxi(people, 1)
	me = mine
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


static func is_key(event: InputEvent) -> bool:
	return (event is InputEventKey and (event as InputEventKey).keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]) \
		or (event is InputEventJoypadButton and (event as InputEventJoypadButton).button_index == JOY_BUTTON_A)


## 연출 동안의 누름은 게임으로 넘기지 않는다
func hear(event: InputEvent) -> void:
	if is_key(event) and not event.is_echo():
		_down = event.is_pressed()
	if event.is_pressed() and (event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton):
		get_viewport().set_input_as_handled()


func vote(who: int) -> void:
	if _over or votes.has(who):
		return
	votes[who] = true
	if votes.size() >= need:
		_over = true
		agreed.emit()


func _process(delta: float) -> void:
	if votes.has(me):
		held = HOLD
	else:
		held = minf(held + delta, HOLD) if _down else maxf(held - delta * 2.0, 0.0)
		if held >= HOLD:
			voted.emit(me)
			vote(me)
	queue_redraw()


func _draw() -> void:
	var at := Vector2(size.x - 44, size.y - 40)
	var key := Keys.pad_name(["b", JOY_BUTTON_A]) if Keys.pad else "Space"
	var words := key + " 꾹 눌러 건너뛰기"
	if need > 1:
		words = "%s  %d/%d" % ["건너뛰기에 한 표" if not votes.has(me) else "다른 사람을 기다리는 중", votes.size(), need]
		if not votes.has(me):
			words = key + " 꾹 눌러 " + words
	draw_circle(at, 17.0, Color(Chart.NIGHT, 0.75))
	draw_arc(at, 13.0, 0.0, TAU, 32, Color(1, 1, 1, 0.25), 3.0, true)
	if held > 0.0:
		draw_arc(at, 13.0, -PI * 0.5, -PI * 0.5 + TAU * held / HOLD, 32, Chart.GOLD, 4.0, true)
	var font := Chart.body()
	var wide := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
	draw_string_outline(font, at + Vector2(-28 - wide, 6), words, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, 5, Color(0, 0, 0, 0.8))
	draw_string(font, at + Vector2(-28 - wide, 6), words, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(1, 1, 1, 0.85))
