class_name Link
extends Node
## 함께하기의 연결. 방장이 방을 열고 손님이 초대 코드로 들어온다. 규칙과 순서는 studio/design/multiplayer.md
## 1. 공개 서버에 바깥 주소를 묻고, 그 포트를 그대로 물려받아 연결을 연다(그래야 공유기가 같은 길을 쓴다)
## 2. 방장의 초대 코드를 받은 손님이 두드린다. 방장은 손님의 답장 코드에 적힌 주소로 신호를 보내 길을 열어 둔다
## 3. 이어지면 열쇠와 게임 파일의 확인 번호를 맞춰 보고 일행(Party)에 넣는다

signal changed
## 화면에 잠깐 띄울 말
signal told(text: String)

enum Mode { OFF, ASKING, OPEN, CALLING, IN }

const PLACES: Array[String] = ["", "harbor", "ship"]
const ASK_TIME := 2.5
## 한 주소를 두드려 보는 시간. 이 연결 기능은 한 번에 한 주소만 두드릴 수 있어 차례로 돌아간다
const CALL_FAR := 2.5
const CALL_NEAR := 1.0
## 답장 코드를 받은 뒤 한동안은 자주, 그 뒤에는 길이 닫히지 않을 만큼만 두드린다
const KNOCK_FAST := 0.25
const KNOCK_SLOW := 5.0
const KNOCK_TIME := 120.0
const KEEP_EVERY := 10.0
const HELLO_TIME := 6.0
const HERE_EVERY := 0.05
const SIZE_MAX := 4096
## 끊을 때 함께 보내는 까닭
const CLOSED := 1
const REFUSED := 2
const REASONS := {"key": "다른 방의 코드입니다. 방장에게 새 초대 코드를 받아 주세요.", "build": "방장과 게임 파일이 다릅니다. 같은 파일(AKASHA.pck)로 맞춰 주세요.", "full": "방에 자리가 없습니다."}

## 주소를 묻는 공개 서버. 시험에서 바꾼다
static var servers: Array = [["stun.cloudflare.com", 3478], ["stun.l.google.com", 19302], ["stun1.l.google.com", 19302]]
## 시험용: 보내는 것을 늦추고(초) 잃어버린다(0~1)
static var lag: float = 0.0
static var loss: float = 0.0

var mode: Mode = Mode.OFF
var hosting: bool = false
var party := Party.new()
## 일행 안의 내 번호. 방장은 1
var me: int = 0
## 친구에게 보낼 코드. 방장은 초대 코드, 손님은 답장 코드
var code: String = ""
## 마지막에 안 된 까닭과, 되긴 하지만 알아 둘 것
var problem: String = ""
var warning: String = ""
## 번호 → {place, at, yaw, trail[[때, 자리, 방향]]}
var mates: Dictionary = {}
## 번호 → 방장까지의 왕복 시간(ms)
var delays: Dictionary = {}

var _name: String = ""
var _hero: String = "lisha"
var _token: int = 0
var _key: PackedByteArray
var _target: Dictionary = {}
var _wire: ENetConnection = null
var _udp: PacketPeerUDP = null
var _asks: Array = []
var _seen: Array = []
var _port: int = 0
var _left: float = 0.0
var _call_left: float = 0.0
var _knocks: Array = []
var _keep_left: float = 0.0
var _here_left: float = 0.0
var _net_left: float = 0.0
## 손님이 두드리는 중인 것과 두드릴 주소의 차례, 이어진 방장
var _call: ENetPacketPeer = null
var _call_at: int = 0
var _host_peer: ENetPacketPeer = null
## 방장: 번호 → 이어진 손님, 아직 인사하지 않은 손님 → 남은 시간, 번호 → 손님의 표
var _guests: Dictionary = {}
var _new: Dictionary = {}
var _tokens: Dictionary = {}
var _next: int = 2
var _place: int = 0
var _at: Vector3 = Vector3.ZERO
var _yaw: float = 0.0
var _late: Array = []
static var _build: int = -1


# --- 바깥에서 쓰는 것 ---

func open_room(title: String, hero: String) -> void:
	stop()
	hosting = true
	_key = Crypto.new().generate_random_bytes(Invite.KEY_SIZE)
	_begin(title, hero)


## 초대 코드가 든 글로 들어간다. 코드가 없으면 false
func join_room(text: String, title: String, hero: String) -> bool:
	var found := Invite.read(text)
	if found.is_empty() or found["kind"] != Invite.Kind.ROOM:
		problem = "답장 코드가 아니라 방장의 초대 코드가 필요합니다." if not found.is_empty() else "복사한 글에서 초대 코드를 찾지 못했습니다. 친구가 보낸 코드를 다시 복사해 주세요."
		changed.emit()
		return false
	if found["build"] != build():
		problem = REASONS["build"]
		changed.emit()
		return false
	stop()
	hosting = false
	_key = found["key"]
	_target = found
	_token = randi()
	_begin(title, hero)
	return true


## 방장이 손님의 답장 코드를 넣는다. 그 주소로 길을 연다
func let_in(text: String) -> bool:
	var found := Invite.read(text)
	if found.is_empty() or found["kind"] != Invite.Kind.REPLY:
		problem = "그것은 초대 코드입니다. 친구 화면에 나온 답장 코드가 필요합니다." if not found.is_empty() else "복사한 글에서 답장 코드를 찾지 못했습니다."
	elif found["key"] != _key:
		problem = "다른 방의 답장 코드입니다. 친구에게 지금의 초대 코드를 다시 보내 주세요."
	else:
		problem = ""
		warning = "두 사람 모두 바로 연결하기 어려운 인터넷입니다. 잠시 기다려도 안 되면 다른 인터넷에서 해 보세요." if found["hard"] and _hard() else ""
		_knocks.append({"spots": _worth(found["spots"]), "left": KNOCK_TIME, "wait": 0.0})
	changed.emit()
	return problem == ""


func pick(hero: String) -> void:
	if hosting:
		if party.pick(me, hero):
			_share()
	else:
		_say(_host_peer, ["pick", hero])


func set_ready(value: bool) -> void:
	if hosting:
		party.set_ready(me, value)
		_share()
	else:
		_say(_host_peer, ["ready", value])


## 함께 있는가. 방을 열었거나 들어간 상태
func together() -> bool:
	return mode in [Mode.OPEN, Mode.IN] and not party.find(me).is_empty()


func hero() -> String:
	return party.find(me).get("hero", _hero)


## 지금 내가 있는 곳("harbor", "ship", 나머지는 "")과 자리. 0.05초마다 알린다
func here(place: String, at: Vector3, yaw: float) -> void:
	_place = maxi(PLACES.find(place), 0)
	_at = at
	_yaw = yaw


func stop() -> void:
	if _wire != null:
		for peer: Variant in _guests.values() + _new.keys() + [_host_peer, _call]:
			if peer != null:
				(peer as ENetPacketPeer).peer_disconnect_now(CLOSED)
		_wire.flush()
		_wire.destroy()
	if _udp != null:
		_udp.close()
	_wire = null
	_udp = null
	_host_peer = null
	_call = null
	_call_at = 0
	for list: Array in [_asks, _seen, _knocks, _late]:
		list.clear()
	for table: Dictionary in [_guests, _new, _tokens, mates, delays]:
		table.clear()
	party = Party.new()
	_next = 2
	_port = 0
	me = 0
	code = ""
	problem = ""
	warning = ""
	var was := mode
	mode = Mode.OFF
	if was != Mode.OFF:
		changed.emit()


func _exit_tree() -> void:
	stop()


## 게임 파일의 확인 번호. 다른 버전끼리 만나지 않게 한다
static func build() -> int:
	if _build < 0:
		var pack := OS.get_executable_path().get_basename() + ".pck"
		# 제작 중에는 묶음이 없어 프로젝트의 버전만 본다
		_build = (FileAccess.get_sha256(pack) if FileAccess.file_exists(pack) else str(ProjectSettings.get_setting("application/config/version", ""))).left(16).hash() & 0xffffffff
	return _build


# --- 주소 묻기 ---

func _begin(title: String, hero_id: String) -> void:
	_name = clean(title)
	_hero = hero_id
	mode = Mode.ASKING
	_left = ASK_TIME
	_udp = PacketPeerUDP.new()
	if _udp.bind(0, "0.0.0.0") != OK:
		_fail("이 컴퓨터에서 연결을 열지 못했습니다.")
		return
	_port = _udp.get_local_port()
	for server: Array in servers:
		_asks.append({"id": IP.resolve_hostname_queue_item(server[0], IP.TYPE_IPV4), "ip": "", "port": server[1], "data": Stun.ask(), "wait": 0.0, "got": []})
	changed.emit()


static func clean(title: String) -> String:
	var out := ""
	for letter in title:
		if letter.unicode_at(0) >= 32 and letter.unicode_at(0) != 127:
			out += letter
	out = out.strip_edges().left(Party.NAME_LENGTH).strip_edges()
	return out if out != "" else "모험가"


func _tick_ask(delta: float) -> void:
	_left -= delta
	for ask: Dictionary in _asks:
		if ask["id"] >= 0 and IP.get_resolve_item_status(ask["id"]) != IP.RESOLVER_STATUS_WAITING:
			ask["ip"] = IP.get_resolve_item_address(ask["id"])
			IP.erase_resolve_item(ask["id"])
			ask["id"] = -1
		ask["wait"] -= delta
		if ask["ip"] != "" and ask["got"].is_empty() and ask["wait"] <= 0.0:
			ask["wait"] = 0.5
			_udp.set_dest_address(ask["ip"], ask["port"])
			_udp.put_packet(ask["data"])
	while _udp.get_available_packet_count() > 0:
		var data := _udp.get_packet()
		for ask: Dictionary in _asks:
			var got := Stun.read(data, ask["data"])
			if not got.is_empty():
				ask["got"] = got
	if _left <= 0.0 or _asks.all(func(ask: Dictionary) -> bool: return not ask["got"].is_empty()):
		_asked()


## 묻던 포트를 그대로 물려받아 연결을 연다
func _asked() -> void:
	_udp.close()
	_udp = null
	for ask: Dictionary in _asks:
		if ask["id"] >= 0:
			IP.erase_resolve_item(ask["id"])
			ask["id"] = -1
		if not ask["got"].is_empty() and not ask["got"] in _seen:
			_seen.append(ask["got"])
	_wire = ENetConnection.new()
	if _wire.create_host_bound("0.0.0.0", _port, 32, 2) != OK:
		_wire = null
		_fail("이 컴퓨터에서 연결을 열지 못했습니다. 다시 해 보세요.")
		return
	_wire.compress(ENetConnection.COMPRESS_RANGE_CODER)
	var spots := _seen.duplicate()
	for ip in _own():
		if spots.size() < Invite.SPOTS_MAX and not [ip, _port] in spots:
			spots.append([ip, _port])
	if spots.is_empty():
		_fail("인터넷에 연결되어 있지 않습니다.")
		return
	code = Invite.make(Invite.Kind.ROOM if hosting else Invite.Kind.REPLY, _key, build(), _hard(), spots)
	if _seen.is_empty():
		warning = "바깥 주소를 알아내지 못했습니다. 같은 집이나 같은 PC방에 있는 친구만 들어올 수 있습니다."
	elif _hard():
		warning = "바로 연결하기 어려운 인터넷입니다. 친구의 인터넷에 따라 안 될 수 있습니다."
	_keep_left = KEEP_EVERY
	if hosting:
		mode = Mode.OPEN
		me = 1
		party.join(me, _name, _hero)
	else:
		mode = Mode.CALLING
		_call_left = 0.0
		_target["spots"] = _worth(_target["spots"])
	changed.emit()


## 물은 서버마다 바깥 포트가 다르면, 친구에게 보이는 포트도 달라서 길을 열기 어렵다
func _hard() -> bool:
	return _seen.size() > 1


## 상대의 주소 가운데 두드려 볼 만한 것. 집 안의 주소는 같은 집에서만 뜻이 있고, 그때는 그것이 먼저다.
## 다른 집의 안쪽 주소를 두드리면 우리 집의 엉뚱한 기기에 닿으므로 뺀다
func _worth(spots: Array) -> Array:
	var outside := _seen.map(func(spot: Array) -> String: return spot[0])
	var same: bool = spots.any(func(spot: Array) -> bool: return spot[0] in outside)
	var mine := _own().map(_net)
	var near := spots.filter(func(spot: Array) -> bool: return _rank(spot[0]) < 4 and (same or _net(spot[0]) in mine))
	var far := spots.filter(func(spot: Array) -> bool: return _rank(spot[0]) == 4)
	return near + far


static func _net(ip: String) -> String:
	return "100" if _rank(ip) == 1 else ip.get_slice(".", 0) + "." + ip.get_slice(".", 1) + "." + ip.get_slice(".", 2)


## 이 컴퓨터가 쓰는 주소. 같은 집이나 가상 사설망(100.*)의 친구가 쓴다
static func _own() -> Array[String]:
	var out: Array[String] = []
	for ip in IP.get_local_addresses():
		if ip.contains(".") and Invite.usable(ip) and not ip in out:
			out.append(ip)
	out.sort_custom(func(a: String, b: String) -> bool: return _rank(a) < _rank(b))
	return out


## 집 안에서만 쓰는 주소는 0~3, 바깥 주소는 4
static func _rank(ip: String) -> int:
	var second := int(ip.get_slice(".", 1))
	if ip.begins_with("192.168."):
		return 0
	if ip.begins_with("100.") and second >= 64 and second < 128:
		return 1
	if ip.begins_with("10."):
		return 2
	return 3 if ip.begins_with("172.") and second >= 16 and second < 32 else 4


func _fail(text: String) -> void:
	stop()
	problem = text
	changed.emit()


# --- 매 화면마다 ---

func _process(delta: float) -> void:
	if mode == Mode.OFF:
		return
	if mode == Mode.ASKING:
		_tick_ask(delta)
		return
	_tick_late(delta)
	for i in 64:
		if _wire == null:
			return
		var event: Array = _wire.service(0)
		if event[0] == ENetConnection.EVENT_NONE or event[0] == ENetConnection.EVENT_ERROR:
			break
		_event(event[0], event[1], event[2], event[3])
	if _wire == null:
		return
	_tick_knock(delta)
	if mode == Mode.CALLING:
		_tick_call(delta)
	for peer: ENetPacketPeer in _new.keys():
		_new[peer] -= delta
		if _new[peer] <= 0.0:
			_new.erase(peer)
			peer.peer_disconnect_now(REFUSED)
	_here_left -= delta
	if _here_left <= 0.0 and together():
		_here_left = HERE_EVERY
		_tell_here(me, _place, _at, _yaw)
	_net_left -= delta
	if _net_left <= 0.0 and mode == Mode.OPEN:
		_net_left = 1.0
		delays = {me: 0}
		for id: int in _guests:
			delays[id] = int((_guests[id] as ENetPacketPeer).get_statistic(ENetPacketPeer.PEER_ROUND_TRIP_TIME))
		_say_all(["net", delays])


## 공유기의 길이 닫히지 않게 하고, 답장 코드에 적힌 주소를 두드린다. 한 글자짜리는 연결 기능이 못 본 척한다
func _tick_knock(delta: float) -> void:
	_keep_left -= delta
	if _keep_left <= 0.0:
		_keep_left = KEEP_EVERY
		for ask: Dictionary in _asks:
			if ask["ip"] != "":
				_wire.socket_send(ask["ip"], ask["port"], Stun.ask())
	for knock: Dictionary in _knocks:
		knock["left"] -= delta
		knock["wait"] -= delta
		if knock["wait"] <= 0.0:
			knock["wait"] = KNOCK_FAST if knock["left"] > 0.0 else KNOCK_SLOW
			for spot: Array in knock["spots"]:
				_wire.socket_send(spot[0], spot[1], PackedByteArray([0]))


## 손님은 코드에 적힌 주소를 차례로 두드린다
func _tick_call(delta: float) -> void:
	_call_left -= delta
	if _call_left > 0.0 or _host_peer != null:
		return
	if _call != null:
		_call.reset()
		_call = null
	# 앞의 것이 정리될 때까지 한 번 쉰다
	if not _wire.get_peers().is_empty():
		return
	var spots: Array = _target["spots"]
	if spots.is_empty():
		_fail("이 코드로는 갈 수 있는 길이 없습니다. 방장에게 새 초대 코드를 받아 주세요.")
		return
	var spot: Array = spots[_call_at % spots.size()]
	_call_at += 1
	_call_left = CALL_FAR if _rank(spot[0]) == 4 else CALL_NEAR
	_call = _wire.connect_to_host(spot[0], spot[1], 2)


# --- 사건 ---

func _event(kind: int, peer: ENetPacketPeer, data: int, channel: int) -> void:
	match kind:
		ENetConnection.EVENT_CONNECT:
			if hosting:
				_new[peer] = HELLO_TIME
			elif mode == Mode.CALLING and _host_peer == null:
				peer.set_timeout(32, 4000, 10000)
				_host_peer = peer
				_call = null
				_say(peer, ["hello", {"key": _key, "build": build(), "name": _name, "hero": _hero, "token": _token}])
			else:
				peer.peer_disconnect_now(CLOSED)
		ENetConnection.EVENT_DISCONNECT:
			_lost(peer, data)
		ENetConnection.EVENT_RECEIVE:
			var packet := peer.get_packet()
			if packet.size() > SIZE_MAX:
				return
			if channel == 1:
				_hear_here(peer, packet)
				return
			# 언제나 [이름, 값]의 묶음으로 보낸다. 아니면 풀어 보지도 않는다
			if packet.size() < 8 or packet.decode_u32(0) != TYPE_ARRAY or packet.decode_u32(4) != 2:
				return
			var said: Variant = bytes_to_var(packet)
			if said is Array and said.size() == 2 and said[0] is String:
				if hosting:
					_hear_guest(peer, said[0], said[1])
				elif peer == _host_peer:
					_hear_host(said[0], said[1])


func _lost(peer: ENetPacketPeer, data: int) -> void:
	_new.erase(peer)
	if peer == _call:
		_call = null
	if hosting:
		var id: Variant = _guests.find_key(peer)
		if id != null:
			_forget(id, "나갔습니다." if data == CLOSED else "연결이 끊겼습니다.")
		return
	if peer != _host_peer:
		return
	_host_peer = null
	if data == CLOSED:
		told.emit("방장이 방을 닫았습니다.")
		_fail("방장이 방을 닫았습니다.")
	elif data == REFUSED:
		_fail(problem if problem != "" else "방장이 연결을 받지 않았습니다.")
	else:
		# 같은 포트로 다시 두드린다. 방장도 이쪽의 주소를 기억하고 있다
		var was_in := mode == Mode.IN
		mode = Mode.CALLING
		_call_left = 0.0
		mates.clear()
		if was_in:
			told.emit("방장과 연결이 끊겨 다시 연결하고 있습니다.")
		changed.emit()


func _forget(id: int, why: String) -> void:
	var title: String = party.find(id).get("name", "")
	_guests.erase(id)
	_tokens.erase(id)
	mates.erase(id)
	party.leave(id)
	told.emit("%s 님이 %s" % [title, why] if why == "나갔습니다." else "%s 님의 %s" % [title, why])
	_share()


# --- 방장이 듣는 것 ---

func _hear_guest(peer: ENetPacketPeer, what: String, value: Variant) -> void:
	if what == "hello" and _new.has(peer):
		_new.erase(peer)
		_welcome(peer, value)
		return
	var id: Variant = _guests.find_key(peer)
	if id == null:
		return
	match what:
		"pick":
			if value is String and party.pick(id, value):
				_share()
		"ready":
			if value is bool:
				party.set_ready(id, value)
				_share()


func _welcome(peer: ENetPacketPeer, value: Variant) -> void:
	if not value is Dictionary or not value.get("key") is PackedByteArray or not value.get("build") is int or not value.get("name") is String \
			or not value.get("hero") is String or not value.get("token") is int:
		peer.peer_disconnect_now(REFUSED)
		return
	var no := "key" if value["key"] != _key else ("build" if value["build"] != build() else "")
	# 끊긴 줄 모르고 남아 있던 같은 사람은 새 연결로 바꾼다
	var id: int = _tokens.find_key(value["token"]) if value["token"] in _tokens.values() else 0
	if no == "" and id == 0 and party.members.size() >= Party.MOST:
		no = "full"
	if no != "":
		_say(peer, ["no", no])
		peer.peer_disconnect_later(REFUSED)
		return
	if id != 0:
		(_guests[id] as ENetPacketPeer).reset()
	else:
		id = _next
		_next += 1
		party.join(id, _unused(clean(value["name"])), value["hero"])
	peer.set_timeout(32, 4000, 10000)
	_guests[id] = peer
	_tokens[id] = value["token"]
	problem = ""
	warning = ""
	_say(peer, ["in", id])
	told.emit("%s 님이 들어왔습니다." % party.find(id)["name"])
	_share()


## 같은 닉네임이 있으면 뒤에 숫자를 붙여 알아볼 수 있게 한다
func _unused(title: String) -> String:
	var out := title
	var number := 2
	while party.members.any(func(member: Dictionary) -> bool: return member["name"] == out):
		out = "%s %d" % [title.left(Party.NAME_LENGTH - 2).strip_edges(), number]
		number += 1
	return out


func _share() -> void:
	_say_all(["party", party.to_dict()])
	changed.emit()


# --- 손님이 듣는 것 ---

func _hear_host(what: String, value: Variant) -> void:
	match what:
		"in":
			if value is int:
				me = value
		"no":
			problem = REASONS.get(value, "방장이 연결을 받지 않았습니다.") if value is String else ""
		"party":
			var got := Party.from_dict(value)
			if got == null or got.find(me).is_empty():
				return
			var before := party
			party = got
			for member in got.members:
				if member["id"] != me and mode == Mode.IN and before.find(member["id"]).is_empty():
					told.emit("%s 님이 들어왔습니다." % member["name"])
			for id: int in mates.keys():
				if got.find(id).is_empty():
					mates.erase(id)
			if mode != Mode.IN:
				mode = Mode.IN
				problem = ""
				warning = ""
				told.emit("%s 님의 방에 들어왔습니다." % got.members[0]["name"])
			changed.emit()
		"net":
			if value is Dictionary and value.size() <= Party.MOST and value.values().all(func(ms: Variant) -> bool: return ms is int):
				delays = value


# --- 자리 알리기: 놓쳐도 다음 것이 온다 ---

func _tell_here(id: int, place: int, at: Vector3, yaw: float, but: ENetPacketPeer = null) -> void:
	var out := PackedByteArray()
	out.resize(8)
	out[0] = id
	out[1] = place
	out.encode_s16(2, clampi(roundi(at.x * 100.0), -32000, 32000))
	out.encode_s16(4, clampi(roundi(at.z * 100.0), -32000, 32000))
	out[6] = roundi(fposmod(yaw, TAU) / TAU * 255.0)
	out[7] = _count & 0xff
	_count += 1
	for peer: ENetPacketPeer in (_guests.values() if hosting else [_host_peer]):
		if peer != but:
			_push(peer, 1, out, 0)


var _count: int = 0


func _hear_here(peer: ENetPacketPeer, data: PackedByteArray) -> void:
	if data.size() != 8 or data[1] >= PLACES.size():
		return
	var id := int(data[0])
	if hosting:
		# 누구의 것인지는 보낸 사람이 아니라 연결이 정한다
		var from: Variant = _guests.find_key(peer)
		if from == null:
			return
		id = from
	elif peer != _host_peer:
		return
	if id == me or party.find(id).is_empty():
		return
	var at := Vector3(data.decode_s16(2) / 100.0, 0, data.decode_s16(4) / 100.0)
	var yaw := data[6] / 255.0 * TAU
	if hosting:
		_tell_here(id, data[1], at, yaw, peer)
	var mate: Dictionary = mates.get_or_add(id, {"place": "", "trail": []})
	if mate["place"] != PLACES[data[1]]:
		mate["trail"] = []
	mate["place"] = PLACES[data[1]]
	mate["trail"].append([Time.get_ticks_msec(), at, yaw])
	if mate["trail"].size() > 12:
		mate["trail"].pop_front()


## 0.1초 전의 자리를 이어 그린다: [자리, 방향, 걷는 중]. 아직 모르면 비어 있다
func mate_at(id: int) -> Array:
	var trail: Array = mates.get(id, {}).get("trail", [])
	if trail.is_empty():
		return []
	var when := Time.get_ticks_msec() - 100
	for i in range(trail.size() - 1, 0, -1):
		var a: Array = trail[i - 1]
		var b: Array = trail[i]
		if when >= a[0]:
			var share := clampf(float(when - a[0]) / maxf(b[0] - a[0], 1.0), 0.0, 1.0)
			var step := Shapes.flat_distance(a[1], b[1])
			# 멀리 뛴 것은 장소를 옮긴 것이다
			return [b[1] if step > 4.0 else (a[1] as Vector3).lerp(b[1], share), lerp_angle(a[2], b[2], share), step > 0.03 and share < 1.0]
	return [trail[0][1], trail[0][2], false]


# --- 보내기 ---

func _say(peer: ENetPacketPeer, what: Array) -> void:
	if peer != null:
		_push(peer, 0, var_to_bytes(what), ENetPacketPeer.FLAG_RELIABLE)


func _say_all(what: Array) -> void:
	for peer: ENetPacketPeer in _guests.values():
		_say(peer, what)


func _push(peer: ENetPacketPeer, channel: int, data: PackedByteArray, flags: int) -> void:
	if peer == null:
		return
	if lag > 0.0 or loss > 0.0:
		if flags != ENetPacketPeer.FLAG_RELIABLE and randf() < loss:
			return
		_late.append([lag, peer, channel, data, flags])
	elif peer.is_active():
		peer.send(channel, data, flags)


func _tick_late(delta: float) -> void:
	for item: Array in _late:
		item[0] -= delta
	while not _late.is_empty() and _late[0][0] <= 0.0:
		var item: Array = _late.pop_front()
		if (item[1] as ENetPacketPeer).is_active():
			(item[1] as ENetPacketPeer).send(item[2], item[3], item[4])
