class_name RushRecordScreen
extends Screen
## 지난 보스 러시 다시 보기. 저장에 남은 도전(Rush.RECENT번까지)의 정산표를 새것부터 보인다

const WIDE := 980.0

var shown: int = 0
var _tabs: Array[Button] = []
var _body: VBoxContainer


func build() -> void:
	_panel.add_theme_stylebox_override("panel", ChartBox.plate(Chart.GOLD, 22.0))
	box.add_theme_constant_override("separation", 8)
	box.custom_minimum_size.x = WIDE
	add_title("지난 보스 러시")
	var list: Array = app.save.data["rush"]["recent"]
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 8)
	box.add_child(row)
	for i in list.size():
		var item: Dictionary = list[i]
		var tab := add_button("%s · %s" % [Heroes.ALL[item["hero"]]["name"], result(item)], _turn.bind(i), row)
		tab.add_theme_font_size_override("font_size", 15)
		_tabs.append(tab)
	_body = VBoxContainer.new()
	_body.add_theme_constant_override("separation", 6)
	box.add_child(_body)
	add_button("닫기", close).size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_turn(0)


static func result(item: Dictionary) -> String:
	if item["won"]:
		return "완주 %s" % Rush.clock(item["time"])
	return "보스 %d" % item["fights"].filter(func(fight: Dictionary) -> bool: return fight["how"] == "won" and not fight["challenge"]).reduce(func(sum: int, fight: Dictionary) -> int: return sum + fight["kinds"].size(), 0)


func _turn(index: int) -> void:
	shown = index
	for i in _tabs.size():
		_tabs[i].modulate = Color.WHITE if i == shown else Color(0.72, 0.72, 0.82)
	for child in _body.get_children():
		_body.remove_child(child)
		child.queue_free()
	var item: Dictionary = app.save.data["rush"]["recent"][shown]
	var line := ("위험도 %d     " % item["heat"] if int(item.get("heat", 0)) > 0 else "") + "전투 시간 %s     입힌 피해 %s     받은 피해 %s" % [Rush.clock(item["time"]), ResultScreen.comma(item["dealt"]), ResultScreen.comma(item["taken"])]
	if not item["pay"].is_empty():
		line += "     가져온 것  " + Rush.pay_text(item["pay"])
	add_label(line, 16, Chart.SOFT, _body)
	_body.add_child(RushLog.new(item, WIDE))


func _unhandled_input(event: InputEvent) -> void:
	if not walk(event):
		super(event)
