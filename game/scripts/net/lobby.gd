class_name Lobby
extends RefCounted
## 열려 있는 멀티 방의 목록. 게임을 가진 사람이 모두 아는 쪽지함(mailbox.gd) 하나에서 만난다. 규칙은 studio/design/multiplayer.md
## 목록을 연 사람이 "방 있나요?" 하고 물으면 방장들이 그때 답한다. 서버에는 아무것도 남지 않으므로 꺼진 방은 저절로 사라진다
## 방의 소개에는 인터넷 주소가 없다. 들어가려는 사람이 저만의 쪽지함을 열고 부탁하면, 방장이 그리로 초대 코드를 보낸다

signal changed
## 부탁의 답. code가 비어 있으면 why에 까닭(Link.REASONS의 열쇠)
signal answered(code: String, why: String)

const PLACE := "akasha far light rooms"
const VERSION := 1
const TITLE_LENGTH := 20
const WORD_LENGTH := 16
const ROOMS_MAX := 60
## 목록을 보는 동안 다시 묻는 때와, 소식이 없는 방을 지우는 때(초)
const ASK_EVERY := 45.0
const OLD := 100.0
## 부탁하고 기다리는 시간
const WAIT := 16.0
## 방장이 답하는 수의 한도. 전달 서버가 하루에 받아 주는 수가 정해져 있다
const BUDGET := 20.0
const REFILL := 1.0 / 20.0
const GAP := 2.0

## 방의 이름표 → 소개(sound를 거친 것)와 age
var rooms: Dictionary = {}
## 부탁하는 중인 방의 이름표
var asking: String = ""
var _look: bool = false
var _look_left: float = 0.0
var _ear: Mailbox = null
var _posts: Array[Mailbox] = []
var _back: Mailbox = null
var _ask: Dictionary = {}
var _ask_left: float = 0.0
## 방장: 내 방의 소개, 비밀번호, 초대 코드, 문 닫을 때 밝히는 비밀
var _mine: Dictionary = {}
var _word: String = ""
var _code: String = ""
var _secret: String = ""
var _due: bool = false
var _gap: float = 0.0
var _budget: float = BUDGET
var _served: Dictionary = {}


static func key() -> PackedByteArray:
	return PLACE.sha256_buffer().slice(0, Invite.KEY_SIZE)


static func _name_of(secret: String) -> String:
	return secret.sha256_text().left(12)


# --- 목록 보기 ---

func look(on: bool) -> void:
	if on == _look:
		return
	_look = on
	_look_left = 0.0
	if not on:
		rooms.clear()


func looking() -> bool:
	return _look


## 지금 다시 묻는다
func refresh() -> void:
	rooms.clear()
	_look_left = 0.0
	changed.emit()


## 목록을 가져올 수 있는 상태인가. 1 듣고 있음, 0 여는 중, -1 안 됨
func state() -> int:
	if not Mailbox.on() or _ear != null and _ear.failed >= 2:
		return -1
	return 1 if _ear != null and _ear.works else 0


## 방장에게 초대 코드를 부탁한다. 답은 answered로 온다
func ask(id: String, word: String) -> void:
	give_up()
	asking = id
	var back := Crypto.new().generate_random_bytes(Invite.KEY_SIZE)
	_back = Mailbox.new(back)
	_ask = {"v": VERSION, "ask": id, "back": back.hex_encode(), "proof": _proof(word, id, back)}
	_ask_left = WAIT


func give_up() -> void:
	asking = ""
	_ask = {}
	if _back != null:
		_back.close()
		_back = null


static func _proof(word: String, id: String, back: PackedByteArray) -> String:
	if word == "":
		return ""
	return Crypto.new().hmac_digest(HashingContext.HASH_SHA256, (id + word).to_utf8_buffer(), back).hex_encode().left(32)


# --- 방장 ---

## 방을 목록에 올려 둔다. 날마다 달라지는 것만 넘기면 바뀐 때에만 다시 알린다
func show(about: Dictionary, word: String, code: String) -> void:
	if _secret == "":
		_secret = Crypto.new().generate_random_bytes(12).hex_encode()
	about["v"] = VERSION
	about["id"] = _name_of(_secret)
	_word = word
	_code = code
	if about != _mine:
		_mine = about
		_due = true


func hide() -> void:
	if _mine.is_empty():
		return
	_post({"v": VERSION, "gone": _secret})
	_mine = {}
	_secret = ""
	_due = false
	_served.clear()


# --- 흐름 ---

func tick(delta: float) -> void:
	if not Mailbox.on():
		if asking != "":
			_answer("", "quiet")
		return
	for post in _posts.duplicate():
		post.tick(delta)
		if post.done():
			post.close()
			_posts.erase(post)
	_budget = minf(_budget + delta * REFILL, BUDGET)
	_gap -= delta
	if not _look and _mine.is_empty() and asking == "":
		if _ear != null:
			_ear.close()
			_ear = null
		return
	if _ear == null:
		_ear = Mailbox.new(key())
	var before := state()
	_ear.tick(delta)
	for text in _ear.got:
		_hear(JSON.parse_string(text))
	_ear.got.clear()
	if _look and state() != before:
		changed.emit()
	if _ear.works and _due and _gap <= 0.0 and _budget >= 1.0:
		_due = false
		_gap = GAP
		_budget -= 1.0
		_post(_mine)
	if _look:
		_tick_look(delta)
	if asking != "":
		_tick_ask(delta)


func _tick_look(delta: float) -> void:
	_look_left -= delta
	if _look_left <= 0.0 and _ear.works:
		_look_left = ASK_EVERY
		_post({"v": VERSION, "who": true})
	var gone := false
	for id: String in rooms.keys():
		rooms[id]["age"] += delta
		if rooms[id]["age"] > OLD:
			rooms.erase(id)
			gone = true
	if gone:
		changed.emit()


func _tick_ask(delta: float) -> void:
	_ask_left -= delta
	_back.tick(delta)
	# 답을 들을 귀가 열린 뒤에 부탁한다
	if _back.works and not _ask.is_empty():
		_post(_ask)
		_ask = {}
	for text in _back.got:
		if text.begins_with("no "):
			_answer("", text.trim_prefix("no "))
		else:
			_answer(text, "")
		return
	if _ask_left <= 0.0:
		_answer("", "quiet")


func _answer(code: String, why: String) -> void:
	give_up()
	answered.emit(code, why)


func _post(what: Dictionary) -> void:
	_send(key(), JSON.stringify(what))


func _send(to: PackedByteArray, text: String) -> void:
	if _posts.size() >= 12:
		return
	var post := Mailbox.new(to, text)
	post.times = 3
	post.once = true
	_posts.append(post)


## 누구나 쓸 수 있는 쪽지함이라 무엇이 와도 모양부터 확인한다
func _hear(said: Variant) -> void:
	if not said is Dictionary or _number(said.get("v")) != VERSION:
		return
	if said.has("who"):
		_due = _due or not _mine.is_empty()
	elif said.has("ask"):
		_serve(said)
	elif said.get("gone") is String:
		if rooms.erase(_name_of(said["gone"])):
			changed.emit()
	elif _look:
		var room := sound(said)
		if room.is_empty() or room["id"] == _mine.get("id", "") or not rooms.has(room["id"]) and rooms.size() >= ROOMS_MAX:
			return
		rooms[room["id"]] = room
		changed.emit()


## 들어오려는 사람에게 초대 코드를 보낸다. 같은 부탁에는 한 번만 답한다
func _serve(said: Dictionary) -> void:
	if _mine.is_empty() or said["ask"] != _mine["id"] or not said.get("back") is String or not said.get("proof") is String:
		return
	var back := (said["back"] as String).hex_decode() if (said["back"] as String).length() == Invite.KEY_SIZE * 2 and (said["back"] as String).is_valid_hex_number() else PackedByteArray()
	if back.size() != Invite.KEY_SIZE or _served.has(said["back"]) or _served.size() > 200:
		return
	_served[said["back"]] = true
	if _word != "" and said["proof"] != _proof(_word, _mine["id"], back):
		_send(back, "no word")
	elif _mine["count"] >= _mine["most"]:
		_send(back, "no full")
	else:
		_send(back, _code)


static func _number(value: Variant) -> int:
	return int(value) if value is float or value is int else -1


## 남이 보낸 방의 소개. 모양이 다르면 비어 있다
static func sound(said: Dictionary) -> Dictionary:
	for text: String in ["id", "title", "host"]:
		if not said.get(text) is String:
			return {}
	if (said["id"] as String).length() != 12 or not (said["id"] as String).is_valid_hex_number() or not said.get("heroes") is Array or not said.get("lock") is bool or not said.get("run") is bool:
		return {}
	var most := _number(said.get("most"))
	var count := _number(said.get("count"))
	if most < Party.LEAST or most > Party.MOST or count < 1 or count > most:
		return {}
	var heroes := (said["heroes"] as Array).filter(func(id: Variant) -> bool: return id is String and Heroes.ALL.has(id)).slice(0, Party.MOST)
	return {"id": said["id"], "title": clean(said["title"]), "host": Link.clean(said["host"]), "heroes": heroes, "count": count, "most": most, "lock": said["lock"], "run": said["run"], "rush": said.get("rush") is bool and said["rush"],
		"region": clampi(_number(said.get("region")), 0, Regions.ALL.size() - 1), "spot": clampi(_number(said.get("spot")), 0, 99), "heat": clampi(_number(said.get("heat")), 0, 99),
		"build": _number(said.get("build")), "age": 0.0}


## 방 제목으로 쓸 수 있는 글
static func clean(text: String) -> String:
	var out := ""
	for letter in text:
		if letter.unicode_at(0) >= 32 and letter.unicode_at(0) != 127:
			out += letter
	return out.strip_edges().left(TITLE_LENGTH).strip_edges()


func close() -> void:
	give_up()
	for post in _posts:
		post.close()
	_posts.clear()
	if _ear != null:
		_ear.close()
		_ear = null
