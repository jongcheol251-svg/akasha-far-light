class_name GradeTip
extends Control
## 등급이 적힌 글에 마우스를 올리면 뜨는 설명: 일반에서 신화까지의 차례, 나올 확률, 이 유물의 등급마다의 수치.
## watch로 글이나 단추에 붙인다. 게임패드와 글쇠로는 그 카드를 고른 채 SHIFT(상세보기)를 누르고 있으면 뜬다

const WIDE := 372.0
const ABOUT: Array[String] = ["가장 흔한 등급", "일반보다 수치가 큼", "희귀보다 수치가 큼", "가장 높은 등급"]
const MORE := "이름은 같아도 등급이 높으면 수치가 더 큽니다. ★이 붙은 보상에서는 희귀 이상만 나옵니다. 등급은 사건이나 계약에서 오르고, 레벨은 등급과 따로 오릅니다."
const APART := "전설과 융합 유물에는 등급이 없습니다. 정해진 유물을 모았을 때만 나옵니다."

var _data: Dictionary = {}
var _now: int = -1
var _card: Control = null
var _panel: PanelContainer = null


## on: 등급이 적힌 자리. data: 그 유물(없어도 된다), now: 지금의 등급, card: 고르면 함께 켤 단추
static func watch(on: Control, data: Dictionary = {}, now: int = -1, card: Control = null) -> GradeTip:
	var out := GradeTip.new()
	out._data = data
	out._now = now
	out._card = card
	out.mouse_filter = Control.MOUSE_FILTER_IGNORE
	out.set_anchors_preset(Control.PRESET_FULL_RECT)
	on.add_child(out)
	return out


## 등급마다의 수치. 등급이 달라도 같은 것은 적지 않는다
static func numbers(data: Dictionary, rarity: int) -> String:
	var out: PackedStringArray = []
	for key: String in data.get("show", {}):
		var spec: Variant = data["show"][key]
		if spec is Dictionary and spec.has("rarity") and Mods.value(spec, {"rarity": 0}) != Mods.value(spec, {"rarity": 3}):
			out.append(Mods._written(spec, Mods.value(spec, {"rarity": rarity, "level": 1})))
	return ", ".join(out)


static func chance(rarity: int) -> String:
	var rare: float = Offers.CHANCES["base"][0]
	var epic: float = Offers.CHANCES["base"][1]
	return ["약 %d%%" % roundi((1.0 - rare - epic) * 100.0), "약 %d%%" % roundi(rare * 100.0), "약 %d%%" % roundi(epic * 100.0), "영웅 유물을 올리거나 바꿀 때만"][rarity]


## 다른 유물을 보게 되었을 때
func about(data: Dictionary) -> void:
	_data = data
	if _panel != null:
		_panel.queue_free()
		_panel = null


func shown() -> bool:
	return _panel != null and _panel.visible


func _process(_delta: float) -> void:
	var host := get_parent() as Control
	var on := host.is_visible_in_tree() and (not Keys.pad and host.get_global_rect().has_point(host.get_global_mouse_position()) or _card != null and _card.has_focus() and TermBox.held())
	if not on:
		if _panel != null:
			_panel.visible = false
		return
	if _panel == null:
		_make()
	_panel.visible = true
	_panel.reset_size()
	var area := get_viewport_rect().size
	var near := _card.get_global_rect() if _card != null else host.get_global_rect()
	# 읽고 있는 글을 가리지 않게 옆에 둔다
	var at := Vector2(near.end.x + 10.0, host.global_position.y)
	if at.x + _panel.size.x > area.x - 8.0:
		at.x = near.position.x - _panel.size.x - 10.0
	_panel.global_position = at.clamp(Vector2(8, 8), (area - _panel.size - Vector2(8, 8)).max(Vector2(8, 8)))


func _make() -> void:
	_panel = PanelContainer.new()
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.top_level = true
	_panel.z_index = 40
	_panel.add_theme_stylebox_override("panel", ChartBox.plate(Chart.GOLD, 16))
	add_child(_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 7)
	_panel.add_child(box)
	_line(box, "유물의 등급", 18, Chart.TITLE, Chart.serif())
	for i in Offers.RARITY_NAMES.size():
		if i >= int(_data.get("least", 0)):
			box.add_child(_row(i))
	box.add_child(Chart.Divider.new(300.0))
	_line(box, MORE, 14, Chart.SOFT)
	_line(box, APART, 14, Chart.DIM)


func _row(i: int) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var tone: Color = Offers.RARITY_COLORS[i]
	var bar := ColorRect.new()
	bar.color = Color(tone, 1.0 if i == _now else 0.55)
	bar.custom_minimum_size = Vector2(5 if i == _now else 3, 0)
	row.add_child(bar)
	var title := _line(row, Offers.RARITY_NAMES[i], 17, tone.lightened(0.2), Chart.strong())
	title.autowrap_mode = TextServer.AUTOWRAP_OFF
	title.custom_minimum_size.x = 42
	var texts := VBoxContainer.new()
	texts.add_theme_constant_override("separation", 0)
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(texts)
	var value := numbers(_data, i)
	_line(texts, ("수치 %s" % value if value != "" else ABOUT[i]) + ("  ← 지금" if i == _now else ""), 15, Chart.TEXT if i == _now else Chart.SOFT)
	_line(texts, "나올 확률: " + chance(i), 13, Chart.DIM)
	return row


func _line(to: Container, text: String, letters: int, tone: Color, with: Font = null) -> Label:
	var out := Label.new()
	out.text = Words.whole(text)
	out.add_theme_font_size_override("font_size", letters)
	out.add_theme_color_override("font_color", tone)
	if with != null:
		out.add_theme_font_override("font", with)
	out.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if to is VBoxContainer and to.get_parent() is PanelContainer:
		out.custom_minimum_size.x = WIDE
	out.mouse_filter = Control.MOUSE_FILTER_IGNORE
	to.add_child(out)
	return out


## 올려 볼 수 있다는 표시로 글 아래에 점선을 긋는다
func _draw() -> void:
	var host := get_parent() as Label
	if host == null:
		return
	var wide := minf(host.get_theme_font("font").get_string_size(host.text, HORIZONTAL_ALIGNMENT_LEFT, -1, host.get_theme_font_size("font_size")).x, size.x)
	var from := (size.x - wide) * 0.5 if host.horizontal_alignment == HORIZONTAL_ALIGNMENT_CENTER else 0.0
	draw_dashed_line(Vector2(from, size.y), Vector2(from + wide, size.y), Color(host.get_theme_color("font_color"), 0.7), 1.0, 3.0)
