class_name Keys
extends RefCounted
## 조작 키의 이름, 바꾼 키, 게임패드 배치. 화면의 글에 적힌 키 이름(좌클릭, Q, F …)도 지금 쓰는 것으로 바꿔 준다.
## 처음 배치는 project.godot의 입력 맵이고, 바꾼 것은 저장의 settings.keys에 {동작: ["key"|"mouse", 번호]}로 남는다.

## [동작, 화면에 보이는 이름, 글에 적힌 키 이름]
const LIST := [["move_up", "위로 이동", "W"], ["move_down", "아래로 이동", "S"], ["move_left", "왼쪽으로 이동", "A"], ["move_right", "오른쪽으로 이동", "D"],
	["attack", "공격", "좌클릭"], ["guard", "막기·반격", "우클릭"], ["skill_q", "기술 1", "Q"], ["skill_e", "기술 2", "E"], ["dash", "대쉬", "SPACE"],
	["interact", "상호작용", "F"], ["support", "지원 요청", "R"], ["reroll", "다시 뽑기", "T"], ["relic_list", "가진 유물", "I"], ["stats", "능력치", "C"], ["map", "지도", "M"], ["peek", "유물 훑어보기(누르는 동안)", "V"]]
## 게임패드: [단추(b) 또는 축(a), 번호, 이름]. 오른쪽 엄지는 조준을 맡으므로 공격과 기술은 어깨 단추에 둔다
const PAD := {"attack": ["a", JOY_AXIS_TRIGGER_RIGHT, "RT"], "guard": ["a", JOY_AXIS_TRIGGER_LEFT, "LT"], "skill_q": ["b", JOY_BUTTON_RIGHT_SHOULDER, "RB"],
	"skill_e": ["b", JOY_BUTTON_LEFT_SHOULDER, "LB"], "dash": ["b", JOY_BUTTON_A, "A"], "interact": ["b", JOY_BUTTON_X, "X"], "support": ["b", JOY_BUTTON_Y, "Y"],
	"reroll": ["b", JOY_BUTTON_B, "B"], "relic_list": ["b", JOY_BUTTON_DPAD_UP, "↑"], "stats": ["b", JOY_BUTTON_DPAD_DOWN, "↓"], "map": ["b", JOY_BUTTON_BACK, "BACK"], "peek": ["b", JOY_BUTTON_LEFT_STICK, "LS"], "pause": ["b", JOY_BUTTON_START, "START"]}
const MOUSE := {1: "좌클릭", 2: "우클릭", 3: "휠 클릭", 4: "휠 위로", 5: "휠 아래로", 8: "옆 단추 1", 9: "옆 단추 2"}
const KEY_NAMES := {"Space": "SPACE", "Escape": "ESC", "Shift": "SHIFT", "Ctrl": "CTRL", "Alt": "ALT", "Enter": "ENTER", "Up": "↑", "Down": "↓", "Left": "←", "Right": "→"}
## 이 키들은 다른 일을 하므로 고를 수 없다
const TAKEN := [KEY_ESCAPE, KEY_F2, KEY_F3, KEY_ENTER, KEY_KP_ENTER, KEY_TAB]

## 마지막으로 만진 것이 게임패드인가
static var pad: bool = false
static var _first: Dictionary = {}
static var _swap: Dictionary = {}
static var _said: Dictionary = {}
static var _token: RegEx = null


## 저장된 키를 입력 맵에 넣는다
static func apply(saved: Dictionary) -> void:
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
			events.append(_pad_event(PAD[action]))
		for event: InputEvent in events:
			InputMap.action_add_event(action, event)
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
	apply(saved)
	return other


## 지금 쓰는 키보드·마우스 입력
static func now(action: String) -> Array:
	for event: InputEvent in InputMap.action_get_events(action):
		if event is InputEventMouseButton or event is InputEventKey:
			return read(event)
	return []


static func label(action: String, on_pad: bool = pad) -> String:
	if on_pad and PAD.has(action):
		return PAD[action][2]
	if action == "pause":
		return "ESC"
	var data := now(action)
	if data.is_empty():
		return "없음"
	if data[0] == "mouse":
		return MOUSE.get(int(data[1]), "마우스 %d" % int(data[1]))
	var text := OS.get_keycode_string(int(data[1]) as Key)
	return KEY_NAMES.get(text, text)


static func use_pad(value: bool) -> void:
	if pad != value:
		pad = value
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
	if _token == null:
		# 키 이름은 앞뒤에 다른 영문자나 숫자가 붙지 않는다. 뒤의 조사는 바뀐 이름의 받침에 맞춘다
		_token = RegEx.create_from_string("(좌클릭|우클릭|(?<![A-Za-z0-9])(?:SPACE|[QEFRTIMV])(?![A-Za-z0-9.]))(?:(으로|로|을|를|은|는|이|가|과|와)(?![가-힣]))?")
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
