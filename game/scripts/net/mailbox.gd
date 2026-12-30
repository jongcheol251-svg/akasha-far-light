class_name Mailbox
extends RefCounted
## 답장 코드를 대신 나르는 쪽지함. 손님이 제 주소를 암호로 잠가 무료 전달 서버(ntfy.sh)에 남기면 방장이 바로 받는다.
## 쪽지함의 이름과 암호는 모두 초대 코드 속의 열쇠에서 나오므로, 초대 코드를 모르면 찾을 수도 읽을 수도 없다.
## 서버에는 남겨 두지 않게 부탁한다(Cache: no). 쪽지가 안 되면 예전처럼 답장 코드를 손으로 주고받는다(ui/meta/party.gd)

const REAL := {"host": "ntfy.sh", "port": 443, "tls": true}
## 손님이 쪽지를 다시 보내는 때(초). 방장이 잠깐 끊겼을 수 있어 여러 번 보낸다
const AGAIN: Array[float] = [0.0, 4.0, 10.0, 20.0, 35.0, 60.0, 90.0]
const RETRY: Array[float] = [2.0, 5.0, 10.0, 20.0, 30.0]
const LINE_MAX := 4096

## 시험에서는 이 컴퓨터 안의 가짜 서버로 바꾼다. 화면이 없는 시험은 진짜 서버를 쓰지 않는다
static var place: Dictionary = REAL

## 보내는 쪽이 같은 쪽지를 보내는 수. 목록의 쪽지(lobby.gd)는 한두 번만 보낸다
var times: int = AGAIN.size()
## 서버가 받았으면 더 보내지 않는다
var once: bool = false
## 방장이 받은 답장 코드들. 읽은 쪽이 비운다
var got: Array[String] = []
## 서버가 쪽지를 받았는가(손님), 듣고 있는가(방장)
var works: bool = false
## 잇달아 안 된 횟수
var failed: int = 0
var _key: PackedByteArray
var _text: String = ""
var _http: HTTPClient = null
var _asked: bool = false
var _wait: float = 0.0
var _time: float = 0.0
var _sent: int = 0
var _held: PackedByteArray = []
var _posting: bool = false


static func on() -> bool:
	return Look.can_draw() or place != REAL


## text가 있으면 그것을 보내는 손님, 없으면 기다리는 방장
func _init(key: PackedByteArray, text: String = "") -> void:
	_key = key
	_text = text


## 보낼 것을 다 보냈는가
func done() -> bool:
	return _http == null and _text != "" and (_sent >= times or once and works)


func close() -> void:
	if _http != null:
		_http.close()
		_http = null


func tick(delta: float) -> void:
	if not on():
		return
	_time += delta
	_wait -= delta
	if _http == null:
		if _text != "":
			if _sent >= times or _time < AGAIN[_sent]:
				return
		elif _wait > 0.0:
			return
		_http = HTTPClient.new()
		_asked = false
		_held.clear()
		_posting = _text != ""
		if _posting:
			_sent += 1
			_wait = 8.0
		if _http.connect_to_host(place["host"], place["port"], TLSOptions.client() if place["tls"] else null) != OK:
			_lost()
			return
	_http.poll()
	match _http.get_status():
		HTTPClient.STATUS_RESOLVING, HTTPClient.STATUS_CONNECTING, HTTPClient.STATUS_REQUESTING:
			if _posting and _wait <= 0.0:
				_lost()
		HTTPClient.STATUS_CONNECTED:
			if not _asked:
				_ask()
			elif _posting:
				_finish(_http.get_response_code())
			else:
				_lost()
		HTTPClient.STATUS_BODY:
			if _posting:
				_finish(_http.get_response_code())
			elif _http.get_response_code() != 200:
				_lost()
			else:
				works = true
				failed = 0
				_read(_http.read_response_body_chunk())
		_:
			_lost()


func _ask() -> void:
	_asked = true
	var path := "/" + room(_key)
	var error: int
	if _posting:
		error = _http.request(HTTPClient.METHOD_POST, path, ["Cache: no", "Firebase: no", "Content-Type: text/plain"], lock(_key, _text))
	else:
		error = _http.request(HTTPClient.METHOD_GET, path + "/json", ["Accept: application/x-ndjson"])
	if error != OK:
		_lost()


func _finish(answer: int) -> void:
	works = works or answer == 200
	failed = 0 if answer == 200 else failed + 1
	close()


func _lost() -> void:
	failed += 1
	_wait = RETRY[mini(failed - 1, RETRY.size() - 1)]
	close()


## 한 줄에 사건 하나씩 온다
func _read(chunk: PackedByteArray) -> void:
	_held.append_array(chunk)
	var end := _held.find(10)
	while end >= 0:
		var said: Variant = JSON.parse_string(_held.slice(0, end).get_string_from_utf8()) if end > 0 else null
		_held = _held.slice(end + 1)
		if said is Dictionary and said.get("event") == "message" and said.get("message") is String and got.size() < 16:
			var text := unlock(_key, said["message"])
			if text != "":
				got.append(text)
		end = _held.find(10)
	if _held.size() > LINE_MAX:
		_held.clear()


# --- 이름과 암호 ---

static func _mix(key: PackedByteArray, use: String) -> PackedByteArray:
	var out := HashingContext.new()
	out.start(HashingContext.HASH_SHA256)
	out.update(("akasha far light " + use).to_utf8_buffer())
	out.update(key)
	return out.finish()


static func room(key: PackedByteArray) -> String:
	return "akasha-" + _mix(key, "room").hex_encode().left(40)


static func lock(key: PackedByteArray, text: String) -> String:
	var data := text.to_utf8_buffer()
	var pad := 16 - data.size() % 16
	for i in pad:
		data.append(pad)
	var start := Crypto.new().generate_random_bytes(16)
	var box := AESContext.new()
	box.start(AESContext.MODE_CBC_ENCRYPT, _mix(key, "lock"), start)
	var out := start + box.update(data)
	box.finish()
	return Marshalls.raw_to_base64(out + Crypto.new().hmac_digest(HashingContext.HASH_SHA256, _mix(key, "seal"), out))


## 열쇠가 다르거나 누가 고친 것이면 빈 글
static func unlock(key: PackedByteArray, text: String) -> String:
	if text.length() > 2048 or text.length() < 88 or not RegEx.create_from_string("^[A-Za-z0-9+/]+=*$").search(text):
		return ""
	var all := Marshalls.base64_to_raw(text)
	if all.size() < 64 or all.size() % 16 != 0:
		return ""
	var data := all.slice(0, -32)
	var crypto := Crypto.new()
	if not crypto.constant_time_compare(crypto.hmac_digest(HashingContext.HASH_SHA256, _mix(key, "seal"), data), all.slice(-32)):
		return ""
	var box := AESContext.new()
	box.start(AESContext.MODE_CBC_DECRYPT, _mix(key, "lock"), data.slice(0, 16))
	var out := box.update(data.slice(16))
	box.finish()
	var pad := out[-1]
	return out.slice(0, -pad).get_string_from_utf8() if pad > 0 and pad <= 16 else ""
