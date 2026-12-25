class_name ChoiceScreen
extends Screen
## 여러 개 중 하나를 고르는 화면. 유물, 상점, 이야기, 결과, 타이틀이 함께 쓴다.

const MAX_WIDTH := 960.0
## 카드 말고 제목, 설명, 아래 단추가 차지하는 높이
const REST_HEIGHT := 280.0

var request: Dictionary = {}


func build() -> void:
	can_cancel = request.has("cancel")
	on_close = request.get("on_cancel", Callable())
	guard = request.get("guard", 0.0)
	if request.has("who"):
		speak(request["who"], request.get("mood", "neutral"), request["title"], request["body"])
	else:
		add_label(request.get("title", ""), request.get("title_size", 30), Color(1.0, 0.9, 0.55))
	if request.get("body", "") != "" and not request.has("who"):
		var body := add_label(request["body"], 20, Color(0.85, 0.88, 0.95))
		if body.get_combined_minimum_size().x > MAX_WIDTH:
			body.custom_minimum_size.x = MAX_WIDTH
			body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var options: Array = request.get("options", [])
	var cards := options.any(func(o: Dictionary) -> bool: return o.get("text", "") != "" or o.get("note", "") != "")
	var holder: Container = box
	var scroll: ScrollContainer = null
	if cards:
		var grid := GridContainer.new()
		grid.columns = clampi(options.size(), 1, 4 if options.size() <= 4 else 5)
		grid.add_theme_constant_override("h_separation", 14)
		grid.add_theme_constant_override("v_separation", 14)
		grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		scroll = ScrollContainer.new()
		scroll.follow_focus = true
		scroll.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		scroll.add_child(grid)
		box.add_child(scroll)
		holder = grid
	for i in options.size():
		_add_option(options[i], i, cards, holder)
	if scroll != null:
		# 카드가 많으면 카드만 굴리고, 아래 단추는 언제나 화면 안에 둔다
		var need := holder.get_combined_minimum_size()
		var room := get_viewport_rect().size.y - REST_HEIGHT
		scroll.custom_minimum_size = Vector2(need.x + (16.0 if need.y > room else 0.0), minf(need.y, room))
	if request.has("reroll"):
		add_button(request.get("reroll_text", "다시 뽑기"), func() -> void:
			var action: Callable = request["reroll"]
			screens.close()
			action.call())
	if can_cancel:
		add_button(request["cancel"], close)


func focus_first() -> void:
	var index: int = request.get("focus", 0)
	if index != 0 and not buttons[index].disabled:
		buttons[index].grab_focus()
	else:
		super.focus_first()


func _add_option(option: Dictionary, index: int, card: bool, holder: Container) -> void:
	var button := add_button("" if card else option["title"], _pick.bind(index), holder)
	button.disabled = not option.get("enabled", true)
	if not card:
		button.custom_minimum_size = Vector2(320, 0)
		return
	# 얼굴 그림이 왼쪽을 차지하는 대화창에서는 카드 넷이 한 줄에 들어가게 좁힌다
	button.custom_minimum_size = Vector2(186 if request.has("who") and request["options"].size() > 3 else 230, 250)
	var inner := VBoxContainer.new()
	inner.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 12)
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner.add_theme_constant_override("separation", 8)
	button.add_child(inner)
	var dim := Color(0.55, 0.57, 0.62) if button.disabled else Color.WHITE
	var parts := [[option.get("note", ""), 15, option.get("color", Color(1.0, 0.85, 0.45)) * dim],
		[option["title"], 22, dim], [option.get("text", ""), 16, Color(0.8, 0.84, 0.9) * dim],
		["\n".join(Words.notes(option.get("text", ""))), 13, Color(0.6, 0.66, 0.78) * dim]]
	for part: Array in parts:
		if part[0] == "":
			continue
		var label := add_label(Words.whole(part[0]), part[1], part[2], inner)
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# 카드의 높이를 글에 맞춘다
	button.custom_minimum_size.y = maxf(button.custom_minimum_size.y, _height(parts, button.custom_minimum_size.x - 24.0) + 36.0)


static func _height(parts: Array, width: float) -> float:
	var font := shared_theme().default_font
	var out := 0.0
	for part: Array in parts:
		if part[0] != "":
			out += font.get_multiline_string_size(Words.whole(part[0]), HORIZONTAL_ALIGNMENT_CENTER, width, part[1]).y + 10.0
	return out


func _pick(index: int) -> void:
	var action: Callable = request.get("on_pick", Callable())
	screens.close()
	if action.is_valid():
		action.call(index)
