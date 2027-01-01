class_name ChoiceScreen
extends Screen
## 여러 개 중 하나를 고르는 화면. 유물, 상점, 이야기, 결과, 타이틀이 함께 쓴다.

const MAX_WIDTH := 960.0
## 카드 말고 제목, 설명, 아래 단추가 차지하는 높이
const REST_HEIGHT := 280.0
const CARD_MARGIN := 18
const CARD_EDGE := 12

var request: Dictionary = {}
var _still: float = 0.0
var _turns: int = 0
## 잠시 숨겼는가. 숨긴 동안에는 기술 칸과 싸움터가 보이고, 다시 여는 단추만 남는다
var folded: bool = false
var _reopen: Button = null
var _tucked: Array[Control] = []


func build() -> void:
	can_cancel = request.has("cancel")
	on_close = request.get("on_cancel", Callable())
	guard = request.get("guard", 0.0)
	var options: Array = request.get("options", [])
	var cards := options.any(func(o: Dictionary) -> bool: return o.get("text", "") != "" or o.get("note", "") != "")
	if request.has("who"):
		# 유물 창은 카드가 커서 얼굴 위에 말이 들어갈 자리가 있다. 상점처럼 낮은 창은 말과 카드를 모두 얼굴 옆에 둔다
		wide = request.has("bond") and not request.get("talk", false)
		speak(request["who"], request.get("mood", "neutral"), request["title"], request["body"])
		if request.has("note"):
			add_label(request["note"], 15 if not request.has("note_color") else 18, request.get("note_color", Chart.DIM)).horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	elif request.get("look", "") == "title":
		_lay_title()
	else:
		add_title(request.get("title", ""))
	if request.get("body", "") != "" and not request.has("who"):
		var body := add_label(request["body"], 20, Chart.SOFT)
		if request.get("look", "") == "title":
			body.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			body.add_theme_font_override("font", Chart.serif())
			body.add_theme_font_size_override("font_size", 24)
			var gap := Control.new()
			gap.custom_minimum_size.y = 22
			box.add_child(gap)
		elif body.get_combined_minimum_size().x > MAX_WIDTH:
			body.custom_minimum_size.x = MAX_WIDTH
			body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if request.get("talk", false):
		_lay_talk()
		return
	var holder: Container = box
	var under: Container = box
	var scroll: ScrollContainer = null
	if wide and _face != null:
		under = _split()
	if cards:
		var grid := GridContainer.new()
		grid.columns = clampi(options.size(), 1, 4 if options.size() <= 4 or request.has("who") else 5)
		grid.add_theme_constant_override("h_separation", 14)
		grid.add_theme_constant_override("v_separation", 14)
		grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		scroll = ScrollContainer.new()
		scroll.follow_focus = true
		scroll.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		# 고른 카드의 빛이 잘리지 않을 만큼 둘레를 비운다
		var edge := MarginContainer.new()
		for side: String in ["left", "right", "top", "bottom"]:
			edge.add_theme_constant_override("margin_" + side, CARD_EDGE)
		edge.add_child(grid)
		scroll.add_child(edge)
		under.add_child(scroll)
		holder = grid
	elif _side != null:
		holder = _side
	for i in options.size():
		_add_option(options[i], i, cards, holder)
	if scroll != null:
		# 카드가 많으면 카드만 굴리고, 아래 단추는 언제나 화면 안에 둔다
		var need := holder.get_combined_minimum_size() + Vector2.ONE * CARD_EDGE * 2.0
		var room := get_viewport_rect().size.y - REST_HEIGHT
		scroll.custom_minimum_size = Vector2(need.x + (16.0 if need.y > room else 0.0), minf(need.y, room))
	if cards:
		if options.any(func(o: Dictionary) -> bool: return not Words.notes(o.get("text", "")).is_empty()):
			add_label(TermBox.HINT, 13, Chart.DIM, under)
		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 14)
		under.add_child(row)
		_add_rest(row)
		if app != null and app.game != null and app.game.host is RunDirector:
			add_button("잠시 숨기기 (V)", fold.bind(true), row)
			_add_reopen()
		var many := row.get_child_count()
		if many > 3:
			row.add_theme_constant_override("separation", 8)
		for button: Button in row.get_children():
			# 얼굴이 왼쪽을 차지하는 창에 단추 넷이 한 줄로 들어가게 좁힌다
			button.custom_minimum_size.x = (250 if request.has("who") else 260) if many <= 3 else 168
			if many > 3:
				button.add_theme_font_size_override("font_size", 16)
	else:
		_add_rest(null)


## 말 아래를 둘로 나눈다. 왼쪽은 얼굴이 서는 자리와 그 위의 모은 유물, 오른쪽은 카드
func _split() -> Container:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 0)
	box.add_child(row)
	var left := MarginContainer.new()
	left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left.custom_minimum_size.x = FACE_LEFT + FACE_SIZE - TALK_SIDE - Screen.WIDE_LEFT + 12.0
	left.add_theme_constant_override("margin_top", CARD_EDGE + 2)
	row.add_child(left)
	left.add_child(BondCard.make(request["bond"][0], request["bond"][1]))
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 12)
	row.add_child(right)
	return right


## 마우스를 올린 카드, 없으면 고른 카드의 설명을 푼다
func termed() -> Array:
	if folded or request.get("talk", false):
		return []
	var options: Array = request.get("options", [])
	var at := -1
	for i in mini(options.size(), buttons.size()):
		if (buttons[i].is_hovered() and not Keys.pad) or (at < 0 and buttons[i].has_focus()):
			at = i
	return [options[at].get("text", ""), buttons[at].get_global_rect()] if at >= 0 else []


func _add_reopen() -> void:
	_reopen = Button.new()
	_reopen.text = Keys.say("선택지 다시 보기 (V)")
	_reopen.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_reopen.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_reopen.offset_top = 14.0
	_reopen.visible = false
	_reopen.pressed.connect(fold.bind(false))
	add_child(_reopen)


func refocus() -> void:
	if folded:
		_reopen.grab_focus()
	else:
		focus_first()


## 고르기 전에 내 기술과 싸움터를 볼 수 있게 창을 숨기거나 다시 연다. 고르는 일은 그대로 남아 있다
func fold(on: bool) -> void:
	if _reopen == null or folded == on:
		return
	folded = on
	if on:
		_tucked.clear()
		for part: Control in get_children().filter(func(c: Node) -> bool: return c is Control and c != _reopen and c != _terms and c.visible):
			_tucked.append(part)
	for part in _tucked:
		part.visible = not on
	_reopen.visible = on
	app.game.hud.quiet = not on and request.has("who")
	if on:
		_reopen.grab_focus()
	else:
		focus_first()


func _input(event: InputEvent) -> void:
	super(event)
	if _reopen != null and guard <= 0.0 and Keys.hit(event, &"peek"):
		get_viewport().set_input_as_handled()
		fold(not folded)


func _unhandled_input(event: InputEvent) -> void:
	if not folded:
		super(event)
	elif event.is_action_pressed(&"pause") or event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		fold(false)


## 고르는 동안 가끔 말을 걸어온다. 오래 고민하면 재촉하는 말로 바뀐다(request.chatter: calm, late, gap, after)
func _process(delta: float) -> void:
	super(delta)
	if not request.has("chatter") or _speech == null:
		return
	var plan: Dictionary = request["chatter"]
	_still += delta
	if _still < float(plan["gap"]) * (_turns + 1):
		return
	_turns += 1
	var early := int(float(plan["after"]) / float(plan["gap"]))
	var pool: Array = plan["calm"] if _turns <= early else plan["late"]
	var line: Array = pool[(_turns - 1) % pool.size() if _turns <= early else mini(_turns - early - 1, pool.size() - 1)]
	if _turns - early > pool.size() and _turns > early:
		return
	change_words(request["who"], line[0], request["title"], line[1])


## 이야기만 이어지는 대화: 단추 대신 창 아래 구석의 작은 안내. 창 아무 곳이나 눌러도 넘어간다
func _lay_talk() -> void:
	var line := HBoxContainer.new()
	line.alignment = BoxContainer.ALIGNMENT_END
	line.size_flags_vertical = Control.SIZE_EXPAND | Control.SIZE_SHRINK_END
	line.add_theme_constant_override("separation", 10)
	box.add_child(line)
	add_button(request["options"][0]["title"], _pick.bind(0), line)
	_add_rest(line)
	for button in buttons:
		button.add_theme_font_size_override("font_size", 16)
		for state: String in ["normal", "hover", "focus", "pressed"]:
			var style: ChartBox = button.get_theme_stylebox(state).duplicate()
			style.content_margin_left = 34
			style.content_margin_right = 20
			style.content_margin_top = 4
			style.content_margin_bottom = 4
			if state == "normal":
				style.top.a = 0.0
				style.bottom.a = 0.0
				style.edge.a = 0.0
			button.add_theme_stylebox_override(state, style)
	for part: Control in [_shade, _panel]:
		part.gui_input.connect(func(event: InputEvent) -> void:
			if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and guard <= 0.0:
				_pick(0))


## 제목 화면: 밤하늘 왼쪽에 게임 이름과 차림표
func _lay_title() -> void:
	_shade.color.a = 0.0
	_panel.reparent(self, false)
	_panel.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_panel.resized.connect(func() -> void: _panel.position = Vector2(92, (size.y - _panel.size.y) * 0.5))
	_panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	box.add_theme_constant_override("separation", 5)
	var label := add_label(request["title"], 96, Chart.TITLE)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	label.add_theme_constant_override("line_spacing", 0)


func _add_rest(parent: Container) -> void:
	if request.has("second"):
		var button := add_button(request["second_text"], func() -> void:
			var action: Callable = request["second"]
			screens.close()
			action.call(), parent)
		button.disabled = request.get("second_off", false)
	if request.has("reroll"):
		add_button(request.get("reroll_text", "다시 뽑기"), func() -> void:
			var action: Callable = request["reroll"]
			screens.close()
			action.call(), parent)
	if can_cancel:
		add_button(request["cancel"], close, parent)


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
		if _side != null or request.get("look", "") == "title":
			button.alignment = HORIZONTAL_ALIGNMENT_LEFT
			button.add_theme_font_override("font", Chart.serif())
			button.add_theme_font_size_override("font_size", 19)
		if request.get("look", "") == "title":
			button.add_theme_stylebox_override("normal", ChartBox.line(Color(0, 0, 0, 0), Color(0, 0, 0, 0)))
			button.add_theme_stylebox_override("disabled", ChartBox.line(Color(0, 0, 0, 0), Color(0, 0, 0, 0)))
		return
	var many: int = request["options"].size()
	var relic := option.has("line")
	# 얼굴 그림이 왼쪽을 차지하는 대화창에서는 카드 넷이 한 줄에 들어가게 좁힌다
	button.custom_minimum_size = Vector2(180 if request.has("who") and many > 3 else ((246 if request.has("who") else 264) if relic and many < 5 else (212 if many > 4 else 236)), 396 if relic else 214)
	var tone: Color = Portraits.color(request["who"]) if request.has("who") else Chart.GOLD
	button.add_theme_stylebox_override("normal", ChartBox.plate(Color(Chart.GOLD, 0.42), 16, false))
	button.add_theme_stylebox_override("disabled", ChartBox.plate(Color(Chart.GOLD, 0.16), 16, false))
	var over := ChartBox.plate(Color(tone, 0.85), 16, false)
	button.add_theme_stylebox_override("hover", over)
	button.add_theme_stylebox_override("pressed", over)
	var chosen := ChartBox.plate(tone, 16)
	chosen.glow = true
	chosen.top = chosen.top.lerp(tone, 0.12)
	button.add_theme_stylebox_override("focus", chosen)
	var inner := VBoxContainer.new()
	inner.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, CARD_MARGIN)
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner.add_theme_constant_override("separation", 7)
	button.add_child(inner)
	var dim := Color(0.58, 0.58, 0.66) if button.disabled else Color.WHITE
	if relic:
		inner.add_child(Chart.Emblem.new(option["title"], option["line"], option.get("icon", ""), option.get("kind", "part")))
	var parts := _parts(option)
	for part: Array in parts:
		if part[3]:
			# 설명
			inner.add_child(Chart.rich(Keys.say(Words.josa(part[0])), part[1], part[2] * dim))
			continue
		var label := add_label(Words.whole(part[0]), part[1], part[2] * dim, inner)
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if part[0] == option.get("note", "") and option.get("relic", {}).get("tier", 3) < 3:
			GradeTip.watch(label, option["relic"], option["rarity"], button)
	# 카드의 높이를 글에 맞춘다
	button.custom_minimum_size.y = maxf(button.custom_minimum_size.y, _height(parts, button.custom_minimum_size.x - CARD_MARGIN * 2.0) + CARD_MARGIN * 2.0 + (155.0 if relic else 0.0))


## 카드에 들어갈 글 [글, 크기, 색, 왼쪽 맞춤인가]
func _parts(option: Dictionary) -> Array:
	var out := [[option["title"], 22, Chart.TEXT, false], [option.get("note", ""), 15, option.get("color", Chart.GOLD), false],
		[option.get("text", ""), 16, Chart.SOFT, true]]
	for link: Array in option.get("links", []):
		out.insert(3, [Words.josa(link[0]), 15, (link[1] as Color).lightened(0.35), true])
	return out.filter(func(part: Array) -> bool: return part[0] != "")


static func _height(parts: Array, width: float) -> float:
	var out := 0.0
	for part: Array in parts:
		var font := Chart.serif() if part[1] >= 22 else Chart.body()
		out += font.get_multiline_string_size(Words.whole(part[0]), HORIZONTAL_ALIGNMENT_LEFT, width, part[1]).y + 10.0
	return out


func _pick(index: int) -> void:
	var action: Callable = request.get("on_pick", Callable())
	screens.close()
	if action.is_valid():
		action.call(index)
