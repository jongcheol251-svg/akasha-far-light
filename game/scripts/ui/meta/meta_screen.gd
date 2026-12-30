class_name MetaScreen
extends Screen
## 탐사선 화면의 공통 모양: 제목, 가진 재화, 굴러가는 목록, 닫기. 사거나 고른 뒤에는 같은 자리를 보며 다시 그린다.
## 새 화면은 title_text, money_ids, fill()을 정한다.

const DIM := Chart.DIM
const HEAD := Chart.GOLD
const WIDTH := 1100

var scroll: ScrollContainer
var list: VBoxContainer


func title_text() -> String:
	return ""


## 화면 위에 보일 재화
func money_ids() -> Array:
	return []


func note_text() -> String:
	return ""


## list에 내용을 넣는다
func fill() -> void:
	pass


var save: Save:
	get:
		return app.save


func build() -> void:
	add_title(title_text())
	var money: PackedStringArray = []
	for id: String in money_ids():
		money.append("%s %d" % [Save.CURRENCIES[id], save.data["money"][id]])
	if not money.is_empty():
		add_label("   ".join(money), 18, Color(1.0, 0.85, 0.45))
	if note_text() != "":
		fold(add_label(note_text(), 16, DIM), WIDTH)
	scroll = ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(WIDTH, 440)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	box.add_child(scroll)
	list = VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 8)
	scroll.add_child(list)
	fill()
	add_button("닫기", close)


func fold(label: Label, width: float) -> Label:
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.x = width
	return label


## 한 줄: 왼쪽에 설명, 오른쪽에 단추들 [글자, 누를 수 있는가, 할 일]
func row(title: String, detail: String, actions: Array, color: Color = Color.WHITE, picture: Control = null) -> void:
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 10)
	list.add_child(line)
	if picture != null:
		line.add_child(picture)
	var texts := VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(texts)
	var head := add_label(title, 18, color, texts)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	if detail != "":
		var body := add_label(detail, 15, DIM, texts)
		body.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for item: Array in actions:
		var button := add_button(item[0], item[2], line)
		button.disabled = not item[1]
		button.add_theme_font_size_override("font_size", 16)
		button.custom_minimum_size = Vector2(150, 0)
		button.size_flags_vertical = Control.SIZE_SHRINK_CENTER


func heading(text: String) -> void:
	var label := add_label(text, 20, HEAD, list)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	label.add_theme_font_override("font", Chart.serif())


## 바꾼 것을 남기고 다시 그린다. 판 중에는 쓰지 않는다(다음 구역에 들어갈 때 함께 저장된다)
func changed() -> void:
	if app.run == null:
		save.write()
	rebuild()


## 굴리는 목록들. 다시 그려도 저마다의 자리를 지킨다
func lists() -> Array[ScrollContainer]:
	return [scroll]


func rebuild() -> void:
	var focused := buttons.find(get_viewport().gui_get_focus_owner())
	var was := lists().map(func(one: ScrollContainer) -> int: return one.scroll_vertical)
	clear()
	build()
	_focus_near(focused)
	var now := lists()
	for i in mini(was.size(), now.size()):
		hold_scroll(now[i], was[i])


## 눌렀던 단추가 잠겼으면 같은 줄의 단추, 그것도 없으면 그 다음의 누를 수 있는 단추
func _focus_near(focused: int) -> void:
	if buttons.is_empty():
		return
	var from := clampi(focused, 0, buttons.size() - 1)
	var order: Array = [from]
	for near: int in [from + 1, from - 1]:
		if near >= 0 and near < buttons.size() and buttons[near].get_parent() is HBoxContainer and buttons[near].get_parent() == buttons[from].get_parent():
			order.append(near)
	order.append_array(range(from, buttons.size()) + range(0, from))
	for index: int in order:
		if not buttons[index].disabled:
			buttons[index].grab_focus()
			return


func cost_text(cost: Dictionary) -> String:
	var parts: PackedStringArray = []
	for id: String in cost:
		parts.append("%s %d" % [Save.CURRENCIES[id], cost[id]])
	return ", ".join(parts)
