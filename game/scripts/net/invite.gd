class_name Invite
extends RefCounted
## 초대 코드와 답장 코드. 메신저로 주고받으므로 대문자와 숫자만 쓰고, 앞뒤에 다른 말이 붙어 있어도 찾아낸다.
## 담는 것: 종류, 방의 열쇠, 게임 파일의 확인 번호, 두드려 볼 주소들. 인터넷 주소가 들어 있어 친구에게만 보내야 한다

enum Kind { ROOM, REPLY }

const HEAD := "AKASHA"
const LETTERS := "0123456789ABCDEFGHJKMNPQRSTVWXYZ"
const VERSION := 1
const KEY_SIZE := 6
const SPOTS_MAX := 5
## 시험에서만 켠다: 이 컴퓨터 안의 주소(127.*)도 받는다
static var allow_self: bool = false


## spots: [[주소, 포트]…]. hard: 바로 연결하기 어려운 인터넷
static func make(kind: Kind, key: PackedByteArray, build: int, hard: bool, spots: Array) -> String:
	var out := PackedByteArray([VERSION, kind | int(hard) << 1])
	out.append_array(key)
	for i in 4:
		out.append(build >> (i * 8) & 0xff)
	var sent := spots.slice(0, SPOTS_MAX)
	out.append(sent.size())
	for spot: Array in sent:
		for part: String in (spot[0] as String).split("."):
			out.append(int(part))
		out.append(int(spot[1]) >> 8)
		out.append(int(spot[1]) & 0xff)
	var mark := _mark(out)
	out.append(mark >> 8)
	out.append(mark & 0xff)
	return HEAD + _write(out)


## 글에서 코드를 찾아 푼다: {kind, key, build, hard, spots}. 없거나 깨졌으면 비어 있다
static func read(text: String) -> Dictionary:
	var up := text.to_upper()
	var at := up.find(HEAD)
	while at >= 0:
		var found := _open(up.substr(at + HEAD.length(), 200))
		if not found.is_empty():
			return found
		at = up.find(HEAD, at + 1)
	return {}


static func _open(text: String) -> Dictionary:
	var data := _bytes(text)
	if data.size() < 15 or data[0] != VERSION:
		return {}
	var count := data[12]
	var end := 13 + count * 6
	if count < 1 or count > SPOTS_MAX or data.size() < end + 2 or _mark(data.slice(0, end)) != (data[end] << 8 | data[end + 1]):
		return {}
	var spots: Array = []
	for i in count:
		var from := 13 + i * 6
		var ip := "%d.%d.%d.%d" % [data[from], data[from + 1], data[from + 2], data[from + 3]]
		var port := data[from + 4] << 8 | data[from + 5]
		if usable(ip) and port >= 1024:
			spots.append([ip, port])
	if spots.is_empty():
		return {}
	return {"kind": data[1] & 1, "hard": data[1] & 2 != 0, "key": data.slice(2, 8), "build": data.decode_u32(8), "spots": spots}


## 사람 한 명의 컴퓨터를 가리키는 주소인가
static func usable(ip: String) -> bool:
	var parts := ip.split(".")
	if parts.size() != 4:
		return false
	var first := int(parts[0])
	if first == 127:
		return allow_self
	return first > 0 and first < 224 and not (first == 169 and int(parts[1]) == 254) and int(parts[3]) != 255


static func _mark(data: PackedByteArray) -> int:
	var out := 0xffff
	for value in data:
		out ^= value << 8
		for i in 8:
			out = (out << 1 ^ 0x1021 if out & 0x8000 else out << 1) & 0xffff
	return out


static func _write(data: PackedByteArray) -> String:
	var out := ""
	var held := 0
	var bits := 0
	for value in data:
		held = held << 8 | value
		bits += 8
		while bits >= 5:
			bits -= 5
			out += LETTERS[held >> bits & 31]
		held &= (1 << bits) - 1
	if bits > 0:
		out += LETTERS[held << (5 - bits) & 31]
	return out


## 코드가 아닌 글자가 나오면 거기까지만 읽는다
static func _bytes(text: String) -> PackedByteArray:
	var out := PackedByteArray()
	var held := 0
	var bits := 0
	for letter in text:
		var value := LETTERS.find(letter)
		if value < 0:
			break
		held = held << 5 | value
		bits += 5
		if bits >= 8:
			bits -= 8
			out.append(held >> bits & 0xff)
			held &= (1 << bits) - 1
	return out
