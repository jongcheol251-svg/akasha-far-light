class_name NetStreet
extends RefCounted
## 시험용 인터넷: 주소를 묻는 서버 둘과 공유기들. 모두 이 컴퓨터 안(127.0.0.1)에서만 오간다.
## 공유기는 안에서 먼저 보낸 상대의 것만 들여보낸다. 그래서 두 사람이 서로 두드려야만 길이 열린다.
## 까다로운 공유기(hard)는 상대마다 바깥 포트가 다르다

## 공유기의 바깥 포트. 좁게 잡아 두드리는 시험이 이 컴퓨터의 다른 프로그램에 닿지 않게 한다
const FROM := 41000
const TO := 45095

var servers: Array[PacketPeerUDP] = []
## [{box: 바깥에서 보이는 소켓, inside: 안쪽 포트, to: 까다로운 공유기면 이 문의 상대, open: {상대 문 번호: true}}]
var routers: Array[Dictionary] = []
var late: Array = []
var lag: float = 0.0
var loss: float = 0.0
## 길을 막는다(인터넷이 끊긴 것)
var cut: bool = false
var dropped: int = 0
var passed: int = 0
## 안쪽 포트가 까다로운 공유기 뒤에 있는가
var hard: Callable = Callable()
var _by: Dictionary = {}


func _init() -> void:
	for i in 2:
		var server := PacketPeerUDP.new()
		server.bind(0, "127.0.0.1")
		servers.append(server)


func port(which: int = 0) -> int:
	return servers[which].get_local_port()


func close() -> void:
	for server in servers:
		server.close()
	for router in routers:
		(router["box"] as PacketPeerUDP).close()


func router_of(inside: int) -> int:
	for i in routers.size():
		if routers[i]["inside"] == inside:
			return i
	return -1


## 안쪽의 이 포트가 to에게 보낼 때 쓰는 문. 없으면 만든다
func _door(inside: int, to: String) -> int:
	var key := "%d>%s" % [inside, to if hard.is_valid() and hard.call(inside) else ""]
	if not _by.has(key):
		var box := PacketPeerUDP.new()
		while box.bind(randi_range(FROM, TO), "127.0.0.1") != OK:
			pass
		_by[key] = routers.size()
		routers.append({"box": box, "inside": inside, "to": key.get_slice(">", 1), "open": {}})
	return _by[key]


func tick(delta: float) -> void:
	for which in servers.size():
		var server := servers[which]
		while server.get_available_packet_count() > 0:
			var asked := server.get_packet()
			var from := server.get_packet_port()
			var at := _door(from, "server%d" % which)
			server.set_dest_address("127.0.0.1", from)
			if asked.size() == 20:
				server.put_packet(Stun.answer(asked, "127.0.0.1", (routers[at]["box"] as PacketPeerUDP).get_local_port()))
	for i in routers.size():
		var box: PacketPeerUDP = routers[i]["box"]
		while box.get_available_packet_count() > 0:
			var data := box.get_packet()
			var inside := box.get_packet_port()
			if cut or randf() < loss:
				continue
			# 보낸 쪽 공유기가 이 상대를 기억한다. 이쪽이 먼저 보낸 적이 없으면 버린다
			var from := _door(inside, "box%d" % i)
			routers[from]["open"][i] = true
			if not routers[i]["open"].has(from):
				dropped += 1
				continue
			passed += 1
			late.append([lag, i, from, data])
	for item: Array in late:
		item[0] -= delta
	while not late.is_empty() and late[0][0] <= 0.0:
		var item: Array = late.pop_front()
		var out: PacketPeerUDP = routers[item[2]]["box"]
		out.set_dest_address("127.0.0.1", routers[item[1]]["inside"])
		out.put_packet(item[3])
