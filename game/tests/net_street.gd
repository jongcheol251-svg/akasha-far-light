class_name NetStreet
extends RefCounted
## 시험용 인터넷: 주소를 묻는 서버 하나와 공유기들. 모두 이 컴퓨터 안(127.0.0.1)에서만 오간다.
## 공유기는 안에서 먼저 보낸 상대의 것만 들여보낸다. 그래서 두 사람이 서로 두드려야만 길이 열린다

var server := PacketPeerUDP.new()
## [{box: 바깥에서 보이는 소켓, inside: 안쪽 포트, open: {상대 공유기 번호: true}}]
var routers: Array[Dictionary] = []
var late: Array = []
var lag: float = 0.0
var loss: float = 0.0
## 길을 막는다(인터넷이 끊긴 것)
var cut: bool = false
var dropped: int = 0
var passed: int = 0


func _init() -> void:
	server.bind(0, "127.0.0.1")


func port() -> int:
	return server.get_local_port()


func close() -> void:
	server.close()
	for router in routers:
		(router["box"] as PacketPeerUDP).close()


func router_of(inside: int) -> int:
	for i in routers.size():
		if routers[i]["inside"] == inside:
			return i
	return -1


func tick(delta: float) -> void:
	while server.get_available_packet_count() > 0:
		var asked := server.get_packet()
		var from := server.get_packet_port()
		var at := router_of(from)
		if at < 0:
			var box := PacketPeerUDP.new()
			box.bind(0, "127.0.0.1")
			routers.append({"box": box, "inside": from, "open": {}})
			at = routers.size() - 1
		server.set_dest_address("127.0.0.1", from)
		if asked.size() == 20:
			server.put_packet(Stun.answer(asked, "127.0.0.1", (routers[at]["box"] as PacketPeerUDP).get_local_port()))
	for i in routers.size():
		var box: PacketPeerUDP = routers[i]["box"]
		while box.get_available_packet_count() > 0:
			var data := box.get_packet()
			var from := router_of(box.get_packet_port())
			if from < 0 or cut or randf() < loss:
				continue
			# 보낸 쪽 공유기가 이 상대를 기억한다. 이쪽이 먼저 보낸 적이 없으면 버린다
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
