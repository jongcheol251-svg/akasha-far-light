class_name PartyScreen
extends Screen
## 파티 모집소: 방을 열거나, 열려 있는 방을 찾거나, 초대 코드로 바로 들어가 일행을 모은다. 연결은 net/link.gd가 맡고, 이 화면을 닫아도 이어진다

const CARD := Vector2(224, 230)
## 방의 모드: 이름과 목록에서 쓰는 색
const KINDS := {false: ["보통 탐사", Color(0.45, 0.8, 1.0)], true: ["보스 러시", Color(1.0, 0.5, 0.44)]}
const ABOUT := "친구와 바로 잇기 위해, 함께하는 사람끼리는 지금 쓰는 인터넷 주소를 서로 알게 됩니다.\n주소를 알아내려고 Google과 Cloudflare의 주소 확인 서버에 물어보고, 주소는 암호로 잠가 무료 쪽지 서버(ntfy.sh)를 거쳐 전합니다.\n방 목록도 이 쪽지 서버를 거칩니다. 목록에는 방 제목과 모드, 닉네임, 모험가만 보이고 서버에는 남지 않습니다.\n방을 여는 동안 집의 공유기에 이 게임이 쓸 길 하나를 열어 달라고 부탁하고, 끝나면 닫습니다."
## 화면이 없는 시험에서 쓰는 클립보드
static var board: String = ""

var link: Link
## 방에 들기 전의 쪽: ""(처음), "make"(방 만들기), "find"(방 찾기), "code"(방 바로 입장). 방 안에서는 "make"가 방 설정이다
var _page: String = ""
var _title: LineEdit = null
## 방 만들기: 제목, 모드, 비밀번호, 인원, 목록에 올리기
var _name_edit: LineEdit = null
var _word_edit: LineEdit = null
var _room_title: String = ""
var _room_word: String = ""
var _room_most: int = Party.MOST
var _room_listed: bool = true
var _room_rush: bool = false
## 방 찾기: 들어갈 수 있는 방만 보기, 이 모드만 보기(빈 글이면 모두), 비밀번호를 적는 중인 방
var _only_open: bool = false
var _only_kind: String = ""
var _knock: String = ""
var _knock_word: String = ""
var _list: ScrollContainer = null
var _fields: Array[LineEdit] = []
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
	_name_edit = null
	_word_edit = null
	_list = null
	_fields.clear()
	_hand_shown = link.by_hand()
	link.lobby.look(link.mode == Link.Mode.OFF and _page == "find")
	if link.lobby.changed.is_connected(_again) != link.lobby.looking():
		if link.lobby.looking():
			link.lobby.changed.connect(_again)
		else:
			link.lobby.changed.disconnect(_again)
	var aboard := app.game != null and app.game.host is Ship
	var titles := {"make": "방 만들기", "find": "방 찾기", "code": "방 바로 입장"}
	if link.mode == Link.Mode.OFF and _page != "":
		add_title(titles[_page])
	elif link.together() and link.party.title != "":
		add_title(link.party.title if _page != "make" else "방 설정")
	else:
		add_title("함께 탐사 떠나기" if aboard and link.together() else "파티 모집소")
	match link.mode:
		Link.Mode.OFF:
			match _page:
				"make": _build_make()
				"find": _build_find()
				"code": _build_code()
				_: _build_start()
		Link.Mode.ASKING:
			add_label("연결할 길을 찾고 있습니다…", 20)
			add_button("그만두기", _leave, _line())
		Link.Mode.CALLING:
			_build_reply()
		_:
			if _page == "make" and link.hosting:
				_build_make()
			else:
				_page = ""
				_build_room()


## 연결의 상태가 바뀌면 다시 그린다. 고르던 단추를 그대로 가리킨다
func _again() -> void:
	if not is_inside_tree():
		return
	var at := -1
	for i in buttons.size():
		if buttons[i].has_focus():
			at = i
	var field := -1
	var caret := 0
	for i in _fields.size():
		if _fields[i].has_focus():
			field = i
			caret = _fields[i].caret_column
	var rolled := _list.scroll_vertical if _list != null else 0
	clear()
	build()
	if _list != null:
		hold_scroll(_list, rolled)
	if field >= 0 and field < _fields.size():
		_fields[field].grab_focus()
		_fields[field].edit()
		_fields[field].caret_column = caret
	elif at >= 0 and at < buttons.size() and not buttons[at].disabled:
		buttons[at].grab_focus()
	else:
		focus_first()


func _turn(page: String) -> void:
	_page = page
	_said = ""
	_knock = ""
	link.problem = ""
	link.lobby.give_up()
	if page == "make" and link.mode == Link.Mode.OFF:
		var settings: Dictionary = app.save.data["settings"]
		_room_title = str(settings["room_title"])
		_room_most = clampi(int(settings["room_most"]), Party.LEAST, Party.MOST)
		_room_listed = settings["room_listed"] == true
		_room_rush = app.save.rushing
		_room_word = ""
	clear()
	build()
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
	add_label("친구와 함께 탐사를 떠납니다. (%d명까지) 서로 다른 집에 있어도 됩니다.\n저마다 자기 성장 기록으로 싸우고, 얻은 것도 각자 가져갑니다." % Party.MOST, 18, Chart.SOFT)
	var line := _line()
	add_label("닉네임", 20, Chart.TITLE, line)
	_title = _field(app.save.data["settings"]["name"], "원하는 닉네임을 적어 주세요", 320, line)
	_title.max_length = Party.NAME_LENGTH
	var ways := _line()
	for way: Array in [["방 만들기", "make", "방을 열고 친구를 기다립니다"], ["방 찾기", "find", "열려 있는 방 가운데 고릅니다"], ["방 바로 입장", "code", "친구에게 받은 초대 코드로 들어갑니다"]]:
		var column := VBoxContainer.new()
		column.custom_minimum_size.x = 270
		column.add_theme_constant_override("separation", 4)
		ways.add_child(column)
		add_button(way[0], func() -> void:
			_keep_name()
			_turn(way[1]), column).custom_minimum_size.y = 58
		add_label(way[2], 14, Chart.DIM, column)
	_say("")
	add_label(ABOUT, 14, Chart.DIM)
	add_button("닫기", close, _line())


## 방 바로 입장: 초대 코드
func _build_code() -> void:
	add_label("친구가 보낸 초대 코드를 붙여 넣고 [입장]을 누르면 그 방으로 바로 들어갑니다.\n목록에 없는 방이나 비밀번호가 걸린 방에도 들어갈 수 있습니다.", 18, Chart.SOFT)
	var enter := _line()
	add_label("초대 코드", 20, Chart.TITLE, enter)
	_entry = _field(_typed, "친구에게 받은 초대 코드를 넣어 주세요", 460, enter)
	_entry.max_length = 400
	_entry.text_changed.connect(func(text: String) -> void: _typed = text)
	_entry.text_submitted.connect(func(_text: String) -> void: _join())
	add_button("붙여넣기", _fill, enter)
	add_button("입장", _join, enter)
	_say("")
	add_button("뒤로", _turn.bind(""), _line())


# --- 방 만들기와 방 설정 ---

func _build_make() -> void:
	var inside := link.together()
	var name_line := _line()
	add_label("방 제목", 20, Chart.TITLE, name_line)
	_name_edit = _field(_room_title, _usual_title(), 460, name_line)
	_name_edit.max_length = Lobby.TITLE_LENGTH
	_name_edit.text_changed.connect(func(text: String) -> void: _room_title = text)
	var kind := _line()
	add_label("모드", 20, Chart.TITLE, kind)
	for rush: bool in KINDS:
		add_button(("◆ " if rush == _room_rush else "") + KINDS[rush][0], func() -> void:
			_room_rush = rush
			_again(), kind).disabled = app.online.active()
	add_label("보스만 차례로 만나는 도전입니다. 위험 항로 계약은 적용되지 않습니다." if _room_rush else "지역을 차례로 지나 빛의 근원까지 갑니다. 방장의 위험 항로 계약을 따릅니다.", 15, Chart.SOFT)
	var many := _line()
	add_label("인원", 20, Chart.TITLE, many)
	for count in range(Party.LEAST, Party.MOST + 1):
		var button := add_button(("◆ " if count == _room_most else "") + "%d명" % count, func() -> void:
			_room_most = count
			_again(), many)
		button.disabled = inside and count < link.party.members.size()
	var open := _line()
	add_label("방 목록", 20, Chart.TITLE, open)
	for item: Array in [["목록에 보이기", true], ["숨기기", false]]:
		add_button(("◆ " if item[1] == _room_listed else "") + item[0], func() -> void:
			_room_listed = item[1]
			_again(), open)
	if _room_listed:
		var lock := _line()
		add_label("비밀번호", 20, Chart.TITLE, lock)
		_word_edit = _field(_room_word, "비워 두면 누구나 들어옵니다", 320, lock)
		_word_edit.max_length = Lobby.WORD_LENGTH
		_word_edit.text_changed.connect(func(text: String) -> void: _room_word = text)
		_say("[방 찾기]의 목록에 방 제목과 모드, 닉네임, 모인 모험가가 보입니다. 비밀번호가 없으면 이 게임을 가진 누구나 들어올 수 있습니다.")
	else:
		_say("목록에 보이지 않습니다. 초대 코드를 받은 친구만 들어올 수 있습니다.")
	var doing := _line()
	if inside:
		add_button("바꾸기", _change, doing)
	else:
		add_button("방 열기", _open, doing)
	add_button("뒤로", _turn.bind(""), doing)


func _usual_title() -> String:
	var called: String = app.save.data["settings"]["name"]
	return "%s의 방" % (called if called != "" else "모험가")


## 지금 적은 대로의 방. 제목, 인원, 공개 여부는 다음에도 쓰고, 비밀번호는 남기지 않는다
func _setup() -> Dictionary:
	var settings: Dictionary = app.save.data["settings"]
	settings["room_title"] = _room_title.strip_edges() if _room_title.strip_edges() != _usual_title() else ""
	settings["room_most"] = _room_most
	settings["room_listed"] = _room_listed
	app.save.write()
	_choose(_room_rush)
	return {"title": _room_title if Lobby.clean(_room_title) != "" else _usual_title(), "most": _room_most, "listed": _room_listed, "word": _room_word if _room_listed else ""}


## 방장이 방의 모드를 정한다. 연 뒤에 바꾸면 모두의 준비가 풀린다
func _choose(rush: bool) -> void:
	if app.online.active():
		return
	app.save.rushing = rush
	link.pledge(Contracts.sound(app.save.pledged()), Companions.pinned(app.save))


func _change() -> void:
	link.set_room(_setup())
	_turn("")
	_said = "방 설정을 바꾸었습니다."
	_again()


# --- 방 찾기 ---

func _build_find() -> void:
	var lobby := link.lobby
	var found: Array = lobby.rooms.values()
	if _only_open:
		found = found.filter(func(room: Dictionary) -> bool: return _shut(room) == "")
	if _only_kind != "":
		found = found.filter(func(room: Dictionary) -> bool: return KINDS[room["rush"]][0] == _only_kind)
	found.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var left := [int(_shut(a) != ""), int(a["run"]), int(a["lock"]), a["title"], a["id"]]
		var right := [int(_shut(b) != ""), int(b["run"]), int(b["lock"]), b["title"], b["id"]]
		return left < right)
	var top := _line()
	add_button("새로 고침", func() -> void:
		_said = ""
		link.problem = ""
		lobby.refresh(), top)
	add_button("빠른 입장", _quick.bind(found), top).disabled = lobby.asking != "" or found.all(func(room: Dictionary) -> bool: return _shut(room) != "" or room["lock"])
	add_button("모든 방 보기" if _only_open else "들어갈 수 있는 방만 보기", func() -> void:
		_only_open = not _only_open
		_again(), top)
	add_button("모드: %s" % (_only_kind if _only_kind != "" else "모두"), func() -> void:
		var turns := ["", KINDS[false][0], KINDS[true][0]]
		_only_kind = turns[(turns.find(_only_kind) + 1) % turns.size()]
		_again(), top)
	_list = ScrollContainer.new()
	_list.custom_minimum_size = Vector2(980, 360)
	_list.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_list.follow_focus = true
	box.add_child(_list)
	var rows := VBoxContainer.new()
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.add_theme_constant_override("separation", 8)
	_list.add_child(rows)
	for room: Dictionary in found:
		_room_row(room, rows)
	if found.is_empty():
		var word := "열려 있는 방이 없습니다. 방을 만들어 친구를 기다려 보세요."
		match lobby.state():
			-1: word = "방 목록을 가져오지 못했습니다. 인터넷 연결을 확인한 뒤 [새로 고침]을 눌러 주세요.\n초대 코드로는 그대로 들어갈 수 있습니다."
			0: word = "방 목록을 가져오고 있습니다…"
			_:
				if not lobby.rooms.is_empty():
					word = "지금 고른 조건에 맞는 방이 없습니다. 위의 단추로 조건을 바꿔 보세요."
		add_label("\n\n\n\n" + word, 19, Chart.SOFT, rows)
	if lobby.asking != "":
		_say("방장에게 알리고 있습니다…")
	else:
		_say("방을 고르면 방장에게 내 닉네임과 모험가가 보입니다.")
	add_button("뒤로", _turn.bind(""), _line())


## 들어갈 수 없는 까닭. 들어갈 수 있으면 빈 글
func _shut(room: Dictionary) -> String:
	if room["build"] != Link.build():
		return "다른 버전"
	return "자리 없음" if room["count"] >= room["most"] else ""


func _room_row(room: Dictionary, rows: Container) -> void:
	var shut := _shut(room)
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", ChartBox.plate(Color(0.4, 0.46, 0.66) if shut != "" else (Color(0.95, 0.65, 0.4) if room["run"] else Color(0.45, 0.8, 1.0)), 6, shut == ""))
	rows.add_child(frame)
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 12)
	var edge := MarginContainer.new()
	edge.add_theme_constant_override("margin_left", 12)
	edge.add_theme_constant_override("margin_right", 6)
	edge.add_theme_constant_override("margin_top", 3)
	edge.add_theme_constant_override("margin_bottom", 3)
	edge.add_child(line)
	frame.add_child(edge)
	line.add_child(_badge(room["rush"], shut == ""))
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_theme_constant_override("separation", 0)
	line.add_child(words)
	var head := add_label(room["title"] if room["title"] != "" else "%s의 방" % room["host"], 20, Chart.TITLE if shut == "" else Chart.DIM, words)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	var state := "모이는 중"
	if room["run"]:
		var region: String = Regions.ALL[room["region"]]["name"]
		state = "도전 중 (%s)" % region if room["rush"] else "탐사 중 (%s %d구역)" % [region, room["spot"]]
	var under := add_label("방장 %s   %s%s%s" % [room["host"], state, "   위험도 %d" % room["heat"] if room["heat"] > 0 else "", "   비밀번호 있음" if room["lock"] else ""], 15, Chart.SOFT if shut == "" else Chart.DIM, words)
	under.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	for id: String in room["heroes"]:
		var face := TextureRect.new()
		face.texture = Portraits.small(id)
		face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		face.custom_minimum_size = Vector2(46, 46)
		face.tooltip_text = Heroes.ALL[id]["name"]
		line.add_child(face)
	add_label("%d / %d" % [room["count"], room["most"]], 20, Chart.TEXT if shut == "" else Chart.DIM, line).custom_minimum_size.x = 62
	if _knock == room["id"] and shut == "":
		_word_edit = _field(_knock_word, "비밀번호", 190, line)
		_word_edit.max_length = Lobby.WORD_LENGTH
		_word_edit.text_changed.connect(func(text: String) -> void: _knock_word = text)
		_word_edit.text_submitted.connect(func(_text: String) -> void: _enter(room["id"], _knock_word))
	var go := add_button(shut if shut != "" else ("들어가는 중" if link.lobby.asking == room["id"] else ("중간에 합류" if room["run"] else "입장")), func() -> void:
		if room["lock"] and _knock != room["id"]:
			_knock = room["id"]
			_knock_word = ""
			_again()
			if _word_edit != null:
				_word_edit.grab_focus()
				_word_edit.edit()
		else:
			_enter(room["id"], _knock_word if room["lock"] else ""), line)
	go.disabled = shut != "" or link.lobby.asking != ""
	go.custom_minimum_size.x = 130
	go.size_flags_vertical = Control.SIZE_SHRINK_CENTER


## 방의 모드를 알리는 표. 들어갈 수 없는 방이면 어둡다
func _badge(rush: bool, bright: bool) -> Control:
	var tone: Color = KINDS[rush][1]
	var plate := StyleBoxFlat.new()
	plate.bg_color = Color(tone.darkened(0.72), 0.95)
	plate.border_color = tone
	plate.set_border_width_all(1)
	plate.set_content_margin_all(4)
	var out := PanelContainer.new()
	out.add_theme_stylebox_override("panel", plate)
	out.custom_minimum_size.x = 92
	out.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	out.modulate.a = 1.0 if bright else 0.55
	add_label(KINDS[rush][0], 16, tone.lightened(0.35), out)
	return out


func _enter(id: String, word: String) -> void:
	_said = ""
	link.enter(id, word, _called(), app.save.data["hero"])


func _quick(found: Array) -> void:
	for room: Dictionary in found:
		if _shut(room) == "" and not room["lock"]:
			_enter(room["id"], "")
			return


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
	_fields.append(out)
	return out


func _fill() -> void:
	_typed = paste().strip_edges().left(400)
	_entry.text = _typed


func _keep_name() -> void:
	if _title != null and app.save.data["settings"]["name"] != _title.text.strip_edges():
		app.save.data["settings"]["name"] = _title.text.strip_edges()
		app.save.write()


func _called() -> String:
	var text: String = app.save.data["settings"]["name"]
	return text if text != "" else "모험가"


func _open() -> void:
	_said = ""
	_page = ""
	var setup := _setup()
	setup["contracts"] = app.save.pledged()
	link.open_room(_called(), app.save.data["hero"], setup)


func _join() -> void:
	_said = ""
	if link.join_room(_typed, _called(), app.save.data["hero"]):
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
	add_label("%s   %d / %d명   %s" % [KINDS[Contracts.is_rush(link.party.contracts)][0], link.party.members.size(), link.party.most, ("방 목록에 보임, 비밀번호 있음" if link.party.locked else "방 목록에 보임") if link.party.listed else "초대 코드로만 들어올 수 있음"], 15, Chart.DIM)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	box.add_child(row)
	for i in link.party.most:
		row.add_child(_slot(i))
	_faces()
	add_label("아직 합류하지 않은 모험가도 고를 수 있습니다. 한 모험가는 한 사람만 맡으며, 탐사선 함교의 출발 장치에서도 함께 떠날 수 있습니다.", 15, Chart.SOFT)
	var rush := Contracts.is_rush(link.party.contracts)
	var heat := Contracts.heat_of(link.party.contracts)
	var signed := [] if rush else link.party.contracts.keys().filter(func(id: String) -> bool: return int(link.party.contracts[id]) > 0).map(func(id: String) -> String: return "%s %d" % [Contracts.ALL[id]["name"], link.party.contracts[id]])
	if rush:
		fold(add_label("보스 러시로 떠납니다. 보스만 차례로 만나며, 위험 항로 계약은 적용되지 않습니다.", 17, Color(1.0, 0.65, 0.58)))
	else:
		fold(add_label("위험도 %d%s" % [heat, "   " + ", ".join(signed) if heat > 0 else "   맺은 계약이 없습니다"], 16, Color(1.0, 0.65, 0.58) if heat > 0 else Chart.DIM))
	var vow := app.helper_pinned()
	if vow != "":
		add_label("고정한 조력자  %s" % Texts.NAMES[vow], 16, Portraits.color(vow).lightened(0.45))
	var running := not link.hosting and link.party.running and not app.online.active()
	if running and link.party.find(link.me).get("back", false):
		add_label("탐사하던 자리가 남아 있습니다. [이어서 합류하기]를 누르면 마지막에 하던 %s의 유물, 개조 부품, 크레딧을 그대로 이어받고,\n그 뒤에 일행이 얻은 보상만 고른 뒤 다음 구역에서 합류합니다." % Heroes.ALL[link.hero()]["name"], 17, Chart.GOLD)
		_say("")
	elif running:
		add_label("일행이 지금 탐사하고 있습니다. 모험가를 고르고 [합류하기]를 누르면, 일행이 지금까지 얻은 보상을 한꺼번에 고른 뒤\n다음 구역에서 합류합니다. 원두나 부품처럼 탐사 밖에서 쓰는 재화는 받지 못합니다.", 17, Chart.GOLD)
		_say("")
	elif app.online.active():
		_say("함께 떠날 준비를 하고 있습니다…")
	elif link.hosting and link.party.members.size() < link.party.most:
		_say("친구를 기다립니다. 초대 코드를 보내 주면 바로 들어올 수 있고, 먼저 떠나도 친구가 탐사 도중에 합류할 수 있습니다.")
	elif link.moved:
		_say("고른 모험가가 먼저 온 사람과 겹쳐 '%s' 자리로 들어왔습니다. 얼굴을 눌러 바꿀 수 있습니다." % Heroes.ALL[link.hero()]["name"])
	else:
		_say("")
	if link.hosting:
		var codes := _line()
		var full := link.party.members.size() >= link.party.most
		add_button("초대 코드 복사", _copy, codes).disabled = full
		add_button("방 설정", _open_setup, codes)
		if _hand or _hand_shown:
			add_button("복사한 답장 코드 넣기", _let_in, codes).disabled = full
		elif not full:
			add_button("연결이 안 될 때", func() -> void:
				_hand = true
				_said = "친구의 화면에 답장 코드가 나오면, 그것을 받아 복사한 뒤 [복사한 답장 코드 넣기]를 눌러 주세요."
				_again(), codes)
	var doing := _line()
	var ready: bool = link.party.find(link.me).get("ready", false)
	if running:
		add_button("이어서 합류하기" if link.party.find(link.me).get("back", false) else "합류하기", app.online.join_late, doing)
	elif link.hosting and link.party.members.size() == 1:
		add_button("혼자 먼저 출발", _go, doing).disabled = app.online.active()
	elif link.hosting:
		# 방장은 따로 준비하지 않아도 된다. 모두 준비하면 단추가 켜진다
		var others := link.party.members.filter(func(m: Dictionary) -> bool: return not m["ready"] and m["id"] != link.me)
		var go := add_button("함께 출발" if others.is_empty() else "함께 출발 (%d명 준비 중)" % others.size(), _go, doing)
		go.disabled = not others.is_empty() or app.online.active()
	elif not link.hosting and ready:
		add_label("방장이 출발하기를 기다립니다", 16, Chart.SOFT, doing)
	if not link.hosting and not running:
		add_button("준비 풀기" if ready else "준비", func() -> void: link.set_ready(not ready), doing)
	if link.hosting:
		add_button("보통 탐사로 바꾸기" if app.save.rushing else "보스 러시로 바꾸기", func() -> void:
			_choose(not app.save.rushing)
			_again(), doing).disabled = app.online.active()
	if not rush:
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
	face.custom_minimum_size = Vector2(134, 134)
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
		if link.hosting and not app.online.active():
			# 카드의 오른쪽 위에 겹쳐 놓아 카드가 길어지지 않게 한다
			var out := add_button("내보내기", func() -> void: link.kick(member["id"]), frame)
			out.add_theme_font_size_override("font_size", 12)
			for look: String in ["normal", "hover", "focus", "pressed"]:
				var plate := out.get_theme_stylebox(look).duplicate() as StyleBox
				plate.content_margin_left = 8.0 if look == "normal" else 24.0
				plate.content_margin_right = 8.0
				plate.content_margin_top = 2.0
				plate.content_margin_bottom = 2.0
				out.add_theme_stylebox_override(look, plate)
			out.custom_minimum_size = Vector2(84, 26)
			out.size_flags_horizontal = Control.SIZE_SHRINK_END
			out.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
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


func _open_setup() -> void:
	_room_title = link.party.title
	_room_most = link.party.most
	_room_listed = link.party.listed
	_room_rush = Contracts.is_rush(link.party.contracts)
	_room_word = link.word
	_turn("make")


func _leave() -> void:
	_page = ""
	_said = ""
	link.stop()
	if is_inside_tree() and link.mode == Link.Mode.OFF:
		_again()


## 안쪽 쪽에서 닫으면 한 걸음 뒤로 간다
func close() -> void:
	_keep_name()
	if _page != "":
		_turn("")
		return
	link.lobby.look(false)
	link.lobby.give_up()
	super.close()


func _exit_tree() -> void:
	if link != null:
		link.lobby.look(false)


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
