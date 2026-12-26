class_name Burst
extends RefCounted
## 상대마다 바깥 포트가 달라지는 까다로운 인터넷에서 길을 찾는 방법.
## 이쪽은 문을 256개 열어 상대에게 하나씩 신호를 보내 두고, 상대는 이쪽 주소의 아무 포트나 빠르게 두드린다.
## 열어 둔 문 가운데 하나가 맞으면 그 문으로 이어진다. 천 번쯤 두드리면 100번 가운데 98번은 맞는다

const DOORS := 256
const AGAIN := 4.0
## 아직 열지 않은 문을 한 번에 여는 수. 한꺼번에 열면 공유기가 놓칠 수 있다
const EACH := 8

## 이 주소로 이어 보려는 것
var spot: Array
var _doors: Array[PacketPeerUDP] = []
var _wait: float = 0.0


func _init(to: Array) -> void:
	spot = to


func ports() -> Array:
	return _doors.map(func(door: PacketPeerUDP) -> int: return door.get_local_port())


## 맞은 문의 포트. 아직이면 0. 맞으면 모두 닫는다
func tick(delta: float) -> int:
	for i in EACH:
		if _doors.size() >= DOORS:
			break
		var door := PacketPeerUDP.new()
		if door.bind(0, "0.0.0.0") != OK:
			break
		door.set_dest_address(spot[0], spot[1])
		door.put_packet(PackedByteArray([0]))
		_doors.append(door)
	_wait += delta
	var again := _wait > AGAIN
	if again:
		_wait = 0.0
	for door in _doors:
		if door.get_available_packet_count() > 0:
			var out := door.get_local_port()
			close()
			return out
		if again:
			door.put_packet(PackedByteArray([0]))
	return 0


func close() -> void:
	for door in _doors:
		door.close()
	_doors.clear()
