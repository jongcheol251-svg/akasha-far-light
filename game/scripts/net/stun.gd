class_name Stun
extends RefCounted
## 바깥에서 보이는 내 주소를 공개 서버에 묻는 짧은 자료(STUN, RFC 5389). 게임의 내용이나 이름은 담지 않는다

const COOKIE := 0x2112A442


static func ask() -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(8)
	out[1] = 1
	for i in 4:
		out[4 + i] = COOKIE >> (24 - i * 8) & 0xff
	out.append_array(Crypto.new().generate_random_bytes(12))
	return out


## 답에서 [주소, 포트]. 내가 물은 것의 답이 아니거나 모양이 틀리면 비어 있다
static func read(data: PackedByteArray, asked: PackedByteArray) -> Array:
	if data.size() < 20 or data[0] != 1 or data[1] != 1 or data.slice(4, 20) != asked.slice(4, 20):
		return []
	var at := 20
	while at + 4 <= data.size():
		var kind := data[at] << 8 | data[at + 1]
		var length := data[at + 2] << 8 | data[at + 3]
		# 0x20은 주소를 뒤섞어 담은 것, 뒤의 1은 IPv4
		if kind == 0x20 and length >= 8 and at + 12 <= data.size() and data[at + 5] == 1:
			var ip: PackedStringArray = []
			for i in 4:
				ip.append(str(data[at + 8 + i] ^ (COOKIE >> (24 - i * 8) & 0xff)))
			return [".".join(ip), (data[at + 6] << 8 | data[at + 7]) ^ (COOKIE >> 16)]
		at += 4 + length + (4 - length % 4) % 4
	return []


## 시험용 서버가 돌려줄 답
static func answer(asked: PackedByteArray, ip: String, port: int) -> PackedByteArray:
	var out := PackedByteArray([1, 1, 0, 12])
	out.append_array(asked.slice(4, 20))
	var hidden := port ^ (COOKIE >> 16)
	out.append_array([0, 0x20, 0, 8, 0, 1, hidden >> 8, hidden & 0xff])
	var parts := ip.split(".")
	for i in 4:
		out.append(int(parts[i]) ^ (COOKIE >> (24 - i * 8) & 0xff))
	return out
