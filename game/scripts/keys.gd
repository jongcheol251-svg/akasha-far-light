class_name Keys
extends RefCounted
## 조작 키의 이름, 바꾼 키, 게임패드 배치. 화면의 글에 적힌 키 이름(좌클릭, Q, F …)도 지금 쓰는 것으로 바꿔 준다.
## 처음 배치는 project.godot의 입력 맵이고, 바꾼 것은 저장의 settings.keys에 {동작: ["key"|"mouse", 번호]}로,
## 게임패드는 settings.pads에 {동작: ["b"(단추)|"a"(방아쇠), 번호]}로 남는다.

## [동작, 화면에 보이는 이름, 글에 적힌 키 이름]
const LIST := [["move_up", "위로 이동", "W"], ["move_down", "아래로 이동", "S"], ["move_left", "왼쪽으로 이동", "A"], ["move_right", "오른쪽으로 이동", "D"],
	["attack", "공격", "좌클릭"], ["guard", "막기·반격", "우클릭"], ["skill_q", "기술 1", "Q"], ["skill_e", "기술 2", "E"], ["dash", "대쉬", "SPACE"],
	["interact", "상호작용", "F"], ["support", "지원 요청", "R"], ["reroll", "다시 뽑기", "T"], ["relic_list", "가진 유물", "I"], ["stats", "능력치", "C"], ["map", "지도", "M"], ["peek", "유물 훑어보기(누르는 동안)", "V"],
	["helpers", "조력자 보기(누르는 동안)", "TAB"], ["terms", "효과 자세히(누르는 동안)", "SHIFT"]]
## 게임패드의 처음 배치: [단추(b) 또는 축(a), 번호, 이름]. 오른쪽 엄지는 조준을 맡으므로 공격과 기술은 어깨 단추에 둔다
const PAD := {"attack": ["a", JOY_AXIS_TRIGGER_RIGHT, "RT"], "guard": ["a", JOY_AXIS_TRIGGER_LEFT, "LT"], "skill_q": ["b", JOY_BUTTON_RIGHT_SHOULDER, "RB"],
	"skill_e": ["b", JOY_BUTTON_LEFT_SHOULDER, "LB"], "dash": ["b", JOY_BUTTON_A, "A"], "interact": ["b", JOY_BUTTON_X, "X"], "support": ["b", JOY_BUTTON_Y, "Y"],
	"reroll": ["b", JOY_BUTTON_B, "B"], "relic_list": ["b", JOY_BUTTON_DPAD_UP, "↑"], "stats": ["b", JOY_BUTTON_DPAD_DOWN, "↓"], "map": ["b", JOY_BUTTON_BACK, "BACK"], "peek": ["b", JOY_BUTTON_LEFT_STICK, "LS"],
	"helpers": ["b", JOY_BUTTON_DPAD_RIGHT, "→"], "terms": ["b", JOY_BUTTON_RIGHT_STICK, "RS"], "pause": ["b", JOY_BUTTON_START, "START"]}
## 단추의 이름. 플레이스테이션의 패드면 PAD_SONY의 이름을 쓴다
const PAD_NAMES := {"b0": "A", "b1": "B", "b2": "X", "b3": "Y", "b4": "BACK", "b6": "START", "b7": "LS", "b8": "RS", "b9": "LB", "b10": "RB",
	"b11": "↑", "b12": "↓", "b13": "←", "b14": "→", "a4": "LT", "a5": "RT"}
const PAD_SONY := {"b0": "×", "b1": "○", "b2": "□", "b3": "△", "b4": "CREATE", "b6": "OPTIONS", "b7": "L3", "b8": "R3", "b9": "L1", "b10": "R1", "a4": "L2", "a5": "R2"}
## 멈춤과 집 단추는 다른 일을 하므로 고를 수 없다. 스틱은 이동과 조준을 맡는다
const PAD_TAKEN := [JOY_BUTTON_START, JOY_BUTTON_GUIDE]
const TRIGGERS := [JOY_AXIS_TRIGGER_LEFT, JOY_AXIS_TRIGGER_RIGHT]
const MOUSE := {1: "좌클릭", 2: "우클릭", 3: "휠 클릭", 4: "휠 위로", 5: "휠 아래로", 8: "옆 단추 1", 9: "옆 단추 2"}
const KEY_NAMES := {"Space": "SPACE", "Escape": "ESC", "Shift": "SHIFT", "Ctrl": "CTRL", "Alt": "ALT", "Enter": "ENTER", "Tab": "TAB", "Up": "↑", "Down": "↓", "Left": "←", "Right": "→"}
## 이 키들은 다른 일을 하므로 고를 수 없다
const TAKEN := [KEY_ESCAPE, KEY_F2, KEY_F3, KEY_ENTER, KEY_KP_ENTER]

## 마지막으로 만진 것이 게임패드인가
static var pad: bool = false
## 그 게임패드가 플레이스테이션의 것인가
static var sony: bool = false
## 저장된 게임패드 배치
static var _pads: Dictionary = {}
static var _first: Dictionary = {}
static var _swap: Dictionary = {}
static var _said: Dictionary = {}
static var _token: RegEx = null


## 저장된 키를 입력 맵에 넣는다
static func apply(saved: Dictionary, pads: Dictionary = {}) -> void:
	_pads = pads
	if _first.is_empty():
		for action: StringName in InputMap.get_actions():
			if not String(action).begins_with("ui_"):
				_first[String(action)] = InputMap.action_get_events(action)
	for action: String in _first:
		InputMap.action_erase_events(action)
		var events: Array = _first[action].duplicate()
		var mine := event_of(saved.get(action, []))
		if mine != null:
			events = [mine]
		if PAD.has(action):
			events.append(_pad_event(pad_now(action)))
		for event: InputEvent in events:
			InputMap.action_add_event(action, event)
	# 엔진의 '확인'과 '취소'에는 게임패드의 단추가 없다. 바꿀 수 없는 것이라 배치와 따로 넣는다
	for item: Array in [["ui_accept", JOY_BUTTON_A], ["ui_cancel", JOY_BUTTON_B]]:
		var press := _pad_event(["b", item[1]])
		if not InputMap.action_has_event(item[0], press):
			InputMap.action_add_event(item[0], press)
	_refresh()


static func event_of(data: Variant) -> InputEvent:
	if not data is Array or data.size() != 2:
		return null
	if data[0] == "mouse":
		var button := InputEventMouseButton.new()
		button.device = -1
		button.button_index = int(data[1]) as MouseButton
		return button
	var key := InputEventKey.new()
	key.device = -1
	key.physical_keycode = int(data[1]) as Key
	return key


static func _pad_event(data: Array) -> InputEvent:
	if data[0] == "b":
		var button := InputEventJoypadButton.new()
		button.device = -1
		button.button_index = data[1]
		return button
	var axis := InputEventJoypadMotion.new()
	axis.device = -1
	axis.axis = data[1]
	axis.axis_value = 1.0
	return axis


## 누른 것을 저장할 모양으로. 쓸 수 없는 키면 빈 배열
static func read(event: InputEvent) -> Array:
	if event is InputEventMouseButton:
		return ["mouse", int(event.button_index)]
	if event is InputEventKey:
		var code: int = event.physical_keycode if event.physical_keycode != 0 else event.keycode
		return [] if code in TAKEN or code == 0 else ["key", code]
	return []


## 동작에 키를 준다. 다른 동작이 쓰던 키면 서로 맞바꾼다. 바뀐 짝의 동작 이름을 돌려준다
static func assign(saved: Dictionary, action: String, data: Array) -> String:
	var before := now(action)
	var other := ""
	for item: Array in LIST:
		if item[0] != action and now(item[0]) == data:
			other = item[0]
			saved[other] = before
	saved[action] = data
	apply(saved, _pads)
	return other


## 지금 쓰는 게임패드의 단추 [종류, 번호]. 저장된 것이 이상하면 처음 배치
static func pad_now(action: String) -> Array:
	if not PAD.has(action):
		return []
	var mine: Variant = _pads.get(action)
	if action != "pause" and mine is Array and mine.size() == 2 and (mine[1] is int or mine[1] is float):
		var number := int(mine[1])
		if (mine[0] is String and mine[0] == "a" and number in TRIGGERS) or (mine[0] is String and mine[0] == "b" and number >= 0 and number < JOY_BUTTON_SDL_MAX and not number in PAD_TAKEN):
			return [mine[0], number]
	return PAD[action].slice(0, 2)


## 게임패드에서 누른 것을 저장할 모양으로. 쓸 수 없는 단추나 덜 당긴 방아쇠면 빈 배열
static func read_pad(event: InputEvent) -> Array:
	if event is InputEventJoypadButton:
		return [] if event.button_index in PAD_TAKEN or event.button_index < 0 else ["b", int(event.button_index)]
	if event is InputEventJoypadMotion and event.axis in TRIGGERS and event.axis_value > 0.5:
		return ["a", int(event.axis)]
	return []


## 게임패드의 단추를 준다. 다른 동작이 쓰던 단추면 서로 맞바꾸고 그 동작의 이름을 돌려준다
static func assign_pad(saved: Dictionary, pads: Dictionary, action: String, data: Array) -> String:
	apply(saved, pads)
	var before := pad_now(action)
	var other := ""
	for item: Array in LIST:
		if item[0] != action and pad_now(item[0]) == data:
			other = item[0]
			pads[other] = before
	pads[action] = data
	apply(saved, pads)
	return other


static func pad_name(data: Array) -> String:
	if data.is_empty():
		return "없음"
	var id := "%s%d" % data
	return PAD_SONY[id] if sony and PAD_SONY.has(id) else PAD_NAMES.get(id, "단추 %d" % data[1])


## 창에서 칸을 옮기고 고르고 닫는 단추인가. 창이 떠 있는 동안은 여기에 준 다른 동작보다 앞선다
static func steers(event: InputEvent) -> bool:
	return event is InputEventJoypadButton and event.button_index in [JOY_BUTTON_A, JOY_BUTTON_B, JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT]


## 창이 떠 있을 때 동작을 눌렀는가
static func hit(event: InputEvent, action: StringName) -> bool:
	return event.is_action_pressed(action) and not steers(event)


## 지금 쓰는 키보드·마우스 입력
static func now(action: String) -> Array:
	for event: InputEvent in InputMap.action_get_events(action):
		if event is InputEventMouseButton or event is InputEventKey:
			return read(event)
	return []


static func label(action: String, on_pad: bool = pad) -> String:
	if on_pad and PAD.has(action):
		return pad_name(pad_now(action))
	if action == "pause":
		return "ESC"
	var data := now(action)
	if data.is_empty():
		return "없음"
	if data[0] == "mouse":
		return MOUSE.get(int(data[1]), "마우스 %d" % int(data[1]))
	var text := OS.get_keycode_string(int(data[1]) as Key)
	return KEY_NAMES.get(text, text)


static func use_pad(value: bool, title: String = "") -> void:
	var made := title.to_lower()
	var other := ["ps3", "ps4", "ps5", "dualshock", "dualsense", "playstation", "sony"].any(func(word: String) -> bool: return made.contains(word)) if value else sony
	if pad != value or sony != other:
		pad = value
		sony = other
		_refresh()


static func _refresh() -> void:
	_said.clear()
	_swap.clear()
	for item: Array in LIST:
		var text := label(item[0])
		if text != item[2]:
			_swap[item[2]] = text


## 글에 적힌 키 이름을 지금 쓰는 것으로 바꾼다. 처음 배치 그대로면 글도 그대로다
static func say(text: String) -> String:
	if _swap.is_empty() or text == "":
		return text
	if _said.has(text):
		return _said[text]
	if text.contains("\u2060"):
		# 줄이 끊기지 않게 이어 둔 글(Words.whole)은 풀어서 바꾸고 다시 잇는다
		_said[text] = Words.whole(say(text.replace("\u2060", "")))
		return _said[text]
	if _token == null:
		# 키 이름은 앞뒤에 다른 영문자나 숫자가 붙지 않는다. 뒤의 조사는 바뀐 이름의 받침에 맞춘다
		_token = RegEx.create_from_string("(좌클릭|우클릭|(?<![A-Za-z0-9])(?:SPACE|SHIFT|TAB|[QEFRTIMV])(?![A-Za-z0-9.]))(?:(으로|로|을|를|은|는|이|가|과|와)(?![가-힣]))?")
	var out := ""
	var from := 0
	for found in _token.search_all(text):
		var key := found.get_string(1)
		if not _swap.has(key):
			continue
		out += text.substr(from, found.get_start() - from) + String(_swap[key])
		var tail := found.get_string(2)
		for pair: String in ["(으)로", "을(를)", "은(는)", "이(가)", "과(와)"]:
			if tail != "" and (tail in ["으로", "로"] if pair == "(으)로" else pair.contains(tail)):
				tail = pair
				break
		out += tail
		from = found.get_end()
	out = Words.josa(out + text.substr(from))
	if _said.size() > 600:
		_said.clear()
	_said[text] = out
	return out
