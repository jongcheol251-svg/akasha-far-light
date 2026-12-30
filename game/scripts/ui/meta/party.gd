class_name PartyScreen
extends Screen
## 파티 모집소: 방을 열거나 초대 코드로 들어가 일행을 모은다. 연결은 net/link.gd가 맡고, 이 화면을 닫아도 이어진다

const CARD := Vector2(224, 246)
## 화면이 없는 시험에서 쓰는 클립보드
static var board: String = ""

var link: Link
var _title: LineEdit = null
## 초대 코드를 넣는 칸과, 화면을 다시 그려도 남는 글
var _entry: LineEdit = null
var _typed: String = ""
## 답장 코드를 손으로 주고받는 칸을 펼쳤는가
var _hand: bool = false
var _hand_shown: bool = false
var _note: Label = null
var _said: String = ""
var _pings: Dictionary = {}
var _wait: float = 0.0


func build() -> void:
	link = app.link
	if not link.changed.is_connected(_again):
		link.changed.connect(_again)
	_pings.clear()
	_title = null
	_entry = null
	_hand_shown = link.by_hand()
	var aboard := app.game != null and app.game.host is Ship
	add_title("함께 탐사 떠나기" if aboard and link.together() else "파티 모집소")
	match link.mode:
		Link.Mode.OFF:
			_build_start()
		Link.Mode.ASKING:
			add_label("연결할 길을 찾고 있습니다…", 20)
			add_button("그만두기", _leave, _line())
		Link.Mode.CALLING:
			_build_reply()
		_:
			_build_room()


## 연결의 상태가 바뀌면 다시 그린다. 고르던 단추를 그대로 가리킨다
func _again() -> void:
	if not is_inside_tree():
		return
	var at := -1
	for i in buttons.size():
		if buttons[i].has_focus():
			at = i
	clear()
	build()
	if at >= 0 and at < buttons.size() and not buttons[at].disabled:
		buttons[at].grab_focus()
	else:
		focus_first()


func _line() -> HBoxContainer:
	var line := HBoxContainer.new()
	line.alignment = BoxContainer.ALIGNMENT_CENTER
	line.add_theme_constant_override("separation", 14)
	box.add_child(line)
	return line


## 안 된 까닭은 붉게, 알아 둘 것은 노랗게, 방금 한 일은 초록으로
func _say(quiet: String = "") -> void:
	if link.problem != "":
		_note = add_label(link.problem, 17, Color(1.0, 0.62, 0.55))
	elif _said != "":
		_note = add_label(_said, 17, Color(0.6, 1.0, 0.75))
	else:
		_note = add_label(link.warning if link.warning != "" else quiet, 17, Color(1.0, 0.85, 0.5) if link.warning != "" else Chart.SOFT)


# --- 처음 ---

func _build_start() -> void:
	add_label("친구와 초대 코드를 주고받아 함께 탐사를 떠납니다. (%d명까지)\n서로 다른 집에 있어도 됩니다. 저마다 자기 성장 기록으로 싸우고, 얻은 것도 각자 가져갑니다." % Party.MOST, 18, Chart.SOFT)
	var line := _line()
	add_label("닉네임", 20, Chart.TITLE, line)
	_title = _field(app.save.data["settings"]["name"], "원하는 닉네임을 적어 주세요", 320, line)
	_title.max_length = Party.NAME_LENGTH
	add_button("방 만들기", _open, line)
	var enter := _line()
	add_label("초대 코드", 20, Chart.TITLE, enter)
	_entry = _field(_typed, "친구에게 받은 초대 코드를 넣어 주세요", 460, enter)
	_entry.max_length = 400
	_entry.text_changed.connect(func(text: String) -> void: _typed = text)
	_entry.text_submitted.connect(func(_text: String) -> void: _join())
	add_button("붙여넣기", _fill, enter)
	add_button("입장", _join, enter)
	_say("방을 만드는 사람은 초대 코드를 친구에게 보내고, 친구는 받은 코드를 넣고 [입장]을 누르면 됩니다.")
	add_label("초대 코드에는 지금 쓰는 인터넷 주소가 들어 있습니다. 함께할 친구에게만 보내 주세요.\n주소를 알아내려고 Google과 Cloudflare의 주소 확인 서버에 물어보고, 들어가는 사람의 주소는 암호로 잠가\n무료 쪽지 서버(ntfy.sh)를 거쳐 방장에게 전합니다. 닉네임이나 게임 기록은 보내지 않습니다.\n방을 여는 동안 집의 공유기에 이 게임이 쓸 길 하나를 열어 달라고 부탁하고, 끝나면 닫습니다.", 14, Chart.DIM)
	add_button("닫기", close, _line())


## 글을 적는 칸
func _field(text: String, hint: String, wide: float, parent: Container) -> LineEdit:
	var out := LineEdit.new()
	out.text = text
	out.placeholder_text = hint
	out.custom_minimum_size = Vector2(wide, 40)
	out.add_theme_font_size_override("font_size", 19)
	var edge := StyleBoxFlat.new()
	edge.bg_color = Color(0.02, 0.03, 0.1)
	edge.border_color = Color(Chart.GOLD, 0.7)
	edge.set_border_width_all(1)
	edge.set_content_margin_all(8)
	out.add_theme_stylebox_override("normal", edge)
	parent.add_child(out)
	return out


func _fill() -> void:
	_typed = paste().strip_edges().left(400)
	_entry.text = _typed


func _keep_name() -> String:
	var text := _title.text.strip_edges()
	app.save.data["settings"]["name"] = text
	app.save.write()
	return text if text != "" else "모험가"


func _open() -> void:
	_said = ""
	link.open_room(_keep_name(), app.save.data["hero"])


func _join() -> void:
	_said = ""
	if link.join_room(_typed, _keep_name(), app.save.data["hero"]):
		_typed = ""


# --- 손님: 저절로 이어지기를 기다린다. 오래 안 되면 답장 코드를 보여 준다 ---

func _build_reply() -> void:
	if not _hand_shown:
		add_label("방에 들어가고 있습니다…", 22)
		_say("보통 몇 초면 됩니다. 두 사람의 인터넷에 따라 1분쯤 걸릴 수도 있습니다.")
		var waiting := _line()
		add_button("그만두기", _leave, waiting)
		add_button("닫기", close, waiting)
		return
	add_label("저절로 이어지지 않아 한 번 더 손이 필요합니다.\n1. 답장 코드를 복사해서 방장에게 보내 주세요.\n2. 방장이 [연결이 안 될 때]를 누르고 답장 코드를 넣으면 이어집니다.", 19)
	_show_code()
	_say("그대로 기다려도 저절로 이어질 수 있습니다.")
	var doing := _line()
	add_button("답장 코드 복사", _copy, doing)
	add_button("그만두기", _leave, doing)
	add_button("닫기", close, doing)


func _show_code() -> void:
	var label := add_label(link.code, 15, Chart.GOLD)
	label.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	label.custom_minimum_size.x = 640


# --- 모인 방 ---

func _build_room() -> void:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	box.add_child(row)
	for i in Party.MOST:
		row.add_child(_slot(i))
	_faces()
	add_label("함께할 때는 아직 합류하지 않은 모험가도 고를 수 있습니다. 한 모험가는 한 사람만 맡습니다.\n탐사선 함교의 출발 장치에서도 준비하고 함께 떠날 수 있습니다.", 15, Chart.SOFT)
	var heat := Contracts.heat_of(link.party.contracts)
	var signed := link.party.contracts.keys().filter(func(id: String) -> bool: return int(link.party.contracts[id]) > 0).map(func(id: String) -> String: return "%s %d" % [Contracts.ALL[id]["name"], link.party.contracts[id]])
	fold(add_label("위험도 %d%s" % [heat, "   " + ", ".join(signed) if heat > 0 else "   맺은 계약이 없습니다"], 16, Color(1.0, 0.65, 0.58) if heat > 0 else Chart.DIM))
	var vow := app.helper_pinned()
	if vow != "":
		add_label("고정한 조력자  %s" % Texts.NAMES[vow], 16, Portraits.color(vow).lightened(0.45))
	if app.online.active():
		_say("함께 떠날 준비를 하고 있습니다…")
	elif link.hosting and link.party.members.size() < Party.MOST:
		_say("초대 코드를 친구에게 보내 주세요. 친구가 코드를 넣고 입장하면 저절로 들어옵니다.")
	elif link.moved:
		_say("고른 모험가가 먼저 온 사람과 겹쳐 '%s' 자리로 들어왔습니다. 얼굴을 눌러 바꿀 수 있습니다." % Heroes.ALL[link.hero()]["name"])
	else:
		_say("")
	if link.hosting:
		var codes := _line()
		var full := link.party.members.size() >= Party.MOST
		add_button("초대 코드 복사", _copy, codes).disabled = full
		if _hand or _hand_shown:
			add_button("복사한 답장 코드 넣기", _let_in, codes).disabled = full
		elif not full:
			add_button("연결이 안 될 때", func() -> void:
				_hand = true
				_said = "친구의 화면에 답장 코드가 나오면, 그것을 받아 복사한 뒤 [복사한 답장 코드 넣기]를 눌러 주세요."
				_again(), codes)
	var doing := _line()
	var ready: bool = link.party.find(link.me).get("ready", false)
	if link.hosting and link.party.members.size() >= Party.LEAST:
		# 방장은 따로 준비하지 않아도 된다. 모두 준비하면 단추가 켜진다
		var others := link.party.members.filter(func(m: Dictionary) -> bool: return not m["ready"] and m["id"] != link.me)
		var go := add_button("함께 출발" if others.is_empty() else "함께 출발 (%d명 준비 중)" % others.size(), _go, doing)
		go.disabled = not others.is_empty() or app.online.active()
	elif not link.hosting and ready:
		add_label("방장이 출발하기를 기다립니다", 16, Chart.SOFT, doing)
	if not link.hosting:
		add_button("준비 풀기" if ready else "준비", func() -> void: link.set_ready(not ready), doing)
	add_button("위험 항로 계약", func() -> void: app.open_station("contracts"), doing)
	add_button("방 닫기" if link.hosting else "방에서 나가기", _leave, doing)
	add_button("닫고 둘러보기", close, doing)


static func fold(label: Label) -> void:
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.x = 900.0


## 모험가 바꾸기. 함께할 때는 아홉 명 모두 고를 수 있고, 다른 사람이 고른 모험가는 어둡다
func _faces() -> void:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 6)
	box.add_child(row)
	var mine := link.hero()
	for id: String in Heroes.ALL:
		var button := Button.new()
		button.custom_minimum_size = Vector2(64, 64)
		var face := TextureRect.new()
		face.texture = Portraits.small(id)
		face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		face.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 3)
		face.mouse_filter = Control.MOUSE_FILTER_IGNORE
		button.add_child(face)
		button.tooltip_text = Heroes.ALL[id]["name"]
		button.disabled = id != mine and not link.party.is_free(id)
		button.modulate = Color(0.32, 0.32, 0.4) if button.disabled else (Color.WHITE if id == mine else Color(0.75, 0.75, 0.84))
		button.pressed.connect(func() -> void: link.pick(id))
		row.add_child(button)


func _slot(index: int) -> Control:
	var member: Dictionary = link.party.members[index] if index < link.party.members.size() else {}
	var tone := Portraits.color(member["hero"]) if not member.is_empty() else Color(0.4, 0.46, 0.66)
	var frame := PanelContainer.new()
	frame.custom_minimum_size = CARD
	var style := ChartBox.plate(tone, 8, not member.is_empty())
	style.top = tone.darkened(0.6 if not member.is_empty() else 0.8)
	frame.add_theme_stylebox_override("panel", style)
	var inner := VBoxContainer.new()
	inner.alignment = BoxContainer.ALIGNMENT_CENTER
	inner.add_theme_constant_override("separation", 1)
	frame.add_child(inner)
	if member.is_empty():
		add_label("빈자리", 20, Color(0.62, 0.68, 0.84), inner)
		add_label("친구를 기다립니다", 14, Color(0.5, 0.55, 0.7), inner)
		return frame
	var face := TextureRect.new()
	face.texture = Portraits.small(member["hero"])
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	face.custom_minimum_size = Vector2(150, 150)
	inner.add_child(face)
	var mine: bool = member["id"] == link.me
	add_label(member["name"] + (" (나)" if mine else ""), 20, Chart.TITLE if mine else Chart.TEXT, inner)
	add_label(Heroes.ALL[member["hero"]]["name"], 15, tone.lightened(0.4), inner)
	var line := HBoxContainer.new()
	line.alignment = BoxContainer.ALIGNMENT_CENTER
	line.add_theme_constant_override("separation", 10)
	inner.add_child(line)
	if not link.party.is_host(member["id"]):
		add_label("준비 완료" if member["ready"] else "준비 중", 14, Color(0.6, 1.0, 0.7) if member["ready"] else Chart.DIM, line)
	if link.party.is_host(member["id"]):
		add_label("방장", 14, Chart.GOLD, line)
	else:
		_pings[member["id"]] = add_label("…", 14, Chart.DIM, line)
	return frame


# --- 코드 주고받기 ---

static func paste() -> String:
	return DisplayServer.clipboard_get() if DisplayServer.has_feature(DisplayServer.FEATURE_CLIPBOARD) else board


static func copy(text: String) -> void:
	if DisplayServer.has_feature(DisplayServer.FEATURE_CLIPBOARD):
		DisplayServer.clipboard_set(text)
	else:
		board = text


func _copy() -> void:
	copy(link.code)
	link.problem = ""
	_said = "%s 복사했습니다. 메신저에 붙여 넣어 %s에게 보내 주세요." % (["초대 코드를", "친구"] if link.hosting else ["답장 코드를", "방장"])
	_again()


func _let_in() -> void:
	_said = "답장 코드를 받았습니다. 친구와 길을 잇고 있습니다…"
	if not link.let_in(paste()):
		_said = ""


func _go() -> void:
	link.set_ready(true)
	app.online.begin()


func _leave() -> void:
	_said = ""
	link.stop()
	if is_inside_tree() and link.mode == Link.Mode.OFF:
		_again()


func close() -> void:
	if _title != null:
		_keep_name()
	super.close()


func _process(delta: float) -> void:
	super._process(delta)
	for id: int in _pings:
		var delay: Variant = link.delays.get(id)
		(_pings[id] as Label).text = PartyLayer.delay_text(delay)
		(_pings[id] as Label).add_theme_color_override("font_color", PartyLayer.delay_color(delay))
	if link.by_hand() != _hand_shown and link.mode in [Link.Mode.OPEN, Link.Mode.CALLING]:
		_again()
	_wait = _wait + delta if link.mode == Link.Mode.CALLING else 0.0
	if _wait > 75.0 and is_instance_valid(_note) and link.problem == "":
		_note.text = "아직 이어지지 않았습니다. 방장의 방이 열려 있는지 확인해 주세요. 답장 코드를 넣었는데도 안 되면 두 사람의 인터넷이 서로를 막는 것입니다."
