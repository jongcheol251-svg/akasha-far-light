class_name SkillTip
extends PanelContainer
## 기술 칸에 마우스를 올리면 뜨는 설명창. 내용은 SkillInfo가 만든다.
## 싸우는 중에는 조준하다 스친 것일 수 있으므로, 단추를 누르지 않은 채 잠깐 머물러야 뜬다

const WAIT := 0.12
const WAIT_FIGHT := 0.45
const WIDE := 400.0
## 한 줄로 세우는 수. 넘으면 두 줄로 나눈다
const COLUMN := 4
const MOST := 10

var _shown: String = ""
var _over: String = ""
var _stay: float = 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	# 전투를 알리는 띠보다 앞에 보인다
	z_index = 20
	var style := ChartBox.plate(Chart.GOLD, 16)
	add_theme_stylebox_override("panel", style)


## spots: 이번에 그린 칸들 {slot, rect}. busy면 싸우는 중
func follow(hud: Hud, spots: Array[Dictionary], mouse: Vector2, busy: bool, delta: float) -> void:
	var now := ""
	var spot := Rect2()
	for item in spots:
		if (item["rect"] as Rect2).has_point(mouse):
			now = item["slot"]
			spot = item["rect"]
	if now == "" or (busy and Input.get_mouse_button_mask() != 0):
		hide_now()
		return
	_stay = _stay + delta if now == _over else 0.0
	_over = now
	if not visible and _stay < (WAIT_FIGHT if busy else WAIT):
		return
	var info := SkillInfo.of(hud.game.hero, now)
	var detail := TermBox.held()
	var key := str(info) + str(detail)
	if key != _shown:
		_shown = key
		_fill(info, detail, Words.crit_times(hud.game.hero.game.mods))
	visible = true
	modulate.a = 0.93 if busy else 1.0
	reset_size()
	var area := hud.get_viewport().get_visible_rect().size
	position = Vector2(clampf(spot.get_center().x - size.x * 0.5, 12.0, area.x - size.x - 12.0), maxf(spot.position.y - 62.0 - size.y, 8.0))


## 지금 설명을 보고 있는 칸. 없으면 비어 있다
func looking() -> String:
	return _over if visible else ""


func hide_now() -> void:
	visible = false
	_over = ""
	_stay = 0.0


func _label(text: String, letters: int, tone: Color, wide: float = 0.0, with: Font = null) -> Label:
	var out := Label.new()
	out.text = Words.whole(Keys.say(text)) if wide > 0.0 else Keys.say(text)
	out.add_theme_font_size_override("font_size", letters)
	out.add_theme_color_override("font_color", tone)
	if with != null:
		out.add_theme_font_override("font", with)
	if wide > 0.0:
		out.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		out.custom_minimum_size.x = wide
	out.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return out


func _fill(info: Dictionary, detail: bool, crit: String) -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	var items: Array = info["items"]
	var columns := 2 if items.size() > COLUMN else 1
	var wide := WIDE * columns + (18.0 if columns > 1 else 0.0)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	add_child(box)
	# 이름과 누르는 단추는 칸 아래에 이미 적혀 있으므로 여기서는 쓰지 않는다
	box.add_child(Chart.rich(Keys.say(info["say"]), 16, Chart.TEXT, wide))
	if not info["facts"].is_empty():
		box.add_child(_label("   ".join(info["facts"]), 15, Color(0.62, 0.88, 1.0), wide, Chart.strong()))
	if not items.is_empty():
		box.add_child(Chart.Divider.new(minf(wide, 340.0)))
		var grid := GridContainer.new()
		grid.columns = columns
		grid.add_theme_constant_override("h_separation", 18)
		grid.add_theme_constant_override("v_separation", 8)
		box.add_child(grid)
		for item: Dictionary in items.slice(0, MOST):
			grid.add_child(_row(item))
	if items.size() > MOST:
		box.add_child(_label("그 밖에 %d개 (I)" % (items.size() - MOST), 14, Chart.DIM, wide))
	if not info["all"].is_empty():
		box.add_child(_label("모든 기술: " + ", ".join(info["all"]), 14, Chart.SOFT, wide))
	_add_terms(box, info, detail, crit, wide)


## 설명에 나온 버프와 디버프의 풀이. 평소에는 볼 수 있다는 것만 알린다
func _add_terms(box: Container, info: Dictionary, detail: bool, crit: String, wide: float) -> void:
	var said: Array = [info["say"]]
	for item: Dictionary in info["items"].slice(0, MOST):
		said.append(item["text"])
	var notes := Words.notes("\n".join(said), crit)
	if notes.is_empty():
		return
	if not detail:
		box.add_child(_label(TermBox.HINT, 13, Chart.DIM))
		return
	box.add_child(Chart.Divider.new(minf(wide, 340.0)))
	TermBox.fill(box, notes, wide)


func _row(item: Dictionary) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.add_child(Chart.Medal.new(item["line"], item["icon"], 40.0))
	var texts := VBoxContainer.new()
	texts.add_theme_constant_override("separation", 0)
	row.add_child(texts)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	texts.add_child(head)
	head.add_child(_label(item["name"], 16, (item["color"] as Color).lightened(0.35), 0.0, Chart.strong()))
	if item["note"] != "":
		head.add_child(_label(item["note"], 13, Chart.DIM))
	texts.add_child(Chart.rich(Keys.say(item["text"]), 14, Chart.SOFT, WIDE - 50.0))
	return row
