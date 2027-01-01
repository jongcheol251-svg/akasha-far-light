class_name Link
extends Node
## 함께하기의 연결. 방장이 방을 열고 손님이 초대 코드로 들어온다. 규칙과 순서는 studio/design/multiplayer.md
## 1. 공개 서버에 바깥 주소를 묻고, 그 포트를 그대로 물려받아 연결을 연다(그래야 공유기가 같은 길을 쓴다)
## 2. 방장의 초대 코드를 받은 손님이 두드리고, 제 주소(답장 코드)를 쪽지함(mailbox.gd)으로 방장에게 보낸다. 방장은 그 주소로 신호를 보내 길을 연다
## 3. 이어지면 열쇠와 게임 파일의 확인 번호를 맞춰 보고 일행(Party)에 넣는다

signal changed
## 화면에 잠깐 띄울 말
signal told(text: String)
## 함께하는 탐사(net/online.gd)가 듣는 것: 보낸 사람의 번호와 말, 틱마다 오가는 묶음, 끊기거나 다시 이어진 사람
signal heard(id: int, what: String, value: Variant)
signal streamed(id: int, data: PackedByteArray)
signal dropped(id: int)
signal back(id: int)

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
## 손님이 이만큼 기다려도 안 이어지면 답장 코드를 보여 준다
const HAND_AFTER := 25.0
const HERE_EVERY := 0.05
## 까다로운 인터넷의 친구를 찾아 1초에 두드리는 수(처음과, 한참 지난 뒤)와 고르는 포트
const SPRAY_FAST := 120.0
const SPRAY_SLOW := 25.0
const SPRAY_TIME := 150.0
const SIZE_MAX := 4096
## 탐사를 시작할 때는 저마다의 성장 기록이 오간다. 방에 들어온 사람에게서만 이만큼 받는다
const SIZE_BIG := 1 << 20
const CHANNELS := 3
## 끊을 때 함께 보내는 까닭
const CLOSED := 1
const REFUSED := 2
const REASONS := {"key": "다른 방의 코드입니다. 방장에게 새 초대 코드를 받아 주세요.", "build": "방장과 게임 파일이 다릅니다. 같은 파일(AKASHA.pck)로 맞춰 주세요.", "full": "방에 자리가 없습니다.", "away": "방장이 지금 막 출발했거나 마지막 싸움을 하고 있습니다. 잠시 뒤에 다시 들어가 주세요.",
	"kick": "방장이 이 방에서 내보냈습니다.", "word": "비밀번호가 맞지 않습니다.", "quiet": "방장이 답하지 않습니다. 방이 이미 닫혔을 수 있으니 목록을 새로 고쳐 주세요."}

## 주소를 묻는 공개 서버. 시험에서 바꾼다
static var servers: Array = [["stun.cloudflare.com", 3478], ["stun.l.google.com", 19302], ["stun1.l.google.com", 19302]]
## 시험용: 보내는 것을 늦추고(초) 잃어버린다(0~1)
static var lag: float = 0.0
static var loss: float = 0.0
## 시험용: 늦는 시간이 들쭉날쭉한 폭(초)
static var shake: float = 0.0
static var spray_ports: Array = [1024, 65535]

var mode: Mode = Mode.OFF
var hosting: bool = false
## 탐사 중. 연결이 끊긴 사람의 자리를 지우지 않고 다시 이어지기를 기다린다
var playing: bool = false
## 탐사 중에도 새 사람을 받는가(Online이 정한다)
var open_late: bool = false
var party := Party.new()
## 열려 있는 방의 목록과, 내가 연 방의 비밀번호, 탐사 중인 곳 [지역, 구역]
var lobby := Lobby.new()
var word: String = ""
var stage: Array = [0, 0]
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
## 고른 모험가가 먼저 온 사람과 겹쳐 다른 모험가를 받았는가. 직접 고르면 풀린다
var moved: bool = false
var _token: int = 0
var token_path: String = ""
## 방장이 내보낸 사람들의 표
var _banned: Array = []
var _setup: Dictionary = {}
var _key: PackedByteArray
var _target: Dictionary = {}
var _wire: ENetConnection = null
## 까다로운 길로 이어진 친구마다 하나씩 더 있는 연결
var _more: Array[ENetConnection] = []
var _router: Router = null
## 답장 코드를 저절로 주고받는 쪽지함과, 이미 받은 답장 → 그것으로 두드리는 중인 것
var _mail: Mailbox = null
var _mailed: Dictionary = {}
var _call_time: float = 0.0
var _closing: Array[Router] = []
## 문 여러 개로 기다리는 중인 것, 두드리는 중인 것 [{ip, left, owed}]
var _bursts: Array[Burst] = []
var _sprays: Array = []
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
## 번호 → 이 방에 들어왔던 사람의 표. 나간 뒤에도 남는다
var _seen_tokens: Dictionary = {}
## 이 탐사에 있다가 끊긴 사람: 표 → 하던 모험가. 돌아오면 배에 세워 둔 모험가가 아니라 이것으로 앉는다
var past: Dictionary = {}
var _next: int = 2
var _place: int = 0
var _at: Vector3 = Vector3.ZERO
var _yaw: float = 0.0
var _late: Array = []
static var _build: int = -1


func _init() -> void:
	lobby.answered.connect(_answered)


# --- 바깥에서 쓰는 것 ---

## setup: {title, most, listed, word, contracts(열 때만. 보스 러시인지도 여기 들어 있다)}. 비워 두면 목록에 올리지 않는 네 명 방이다
func open_room(title: String, hero: String, setup: Dictionary = {}) -> void:
	stop()
	_setup = setup
	_banned.clear()
	hosting = true
	_key = Crypto.new().generate_random_bytes(Invite.KEY_SIZE)
	_begin(title, hero)


## 초대 코드가 든 글로 들어간다. 코드가 없으면 false
func join_room(text: String, title: String, hero: String) -> bool:
	var found := Invite.read(text)
	if found.is_empty() or found["kind"] != Invite.Kind.ROOM:
		problem = "답장 코드가 아니라 방장의 초대 코드가 필요합니다." if not found.is_empty() else "초대 코드를 찾지 못했습니다. 친구가 보낸 코드를 빠짐없이 붙여 넣어 주세요."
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
	if _token == 0 and token_path != "":
		# 게임을 껐다 켜도 같은 사람임을 알아볼 수 있게 이 컴퓨터에만 적어 둔다. 아무 뜻이 없는 숫자다
		_token = maxi(int(FileAccess.get_file_as_string(token_path)), 0) if FileAccess.file_exists(token_path) else 0
		if _token == 0:
			_token = randi_range(1, 1 << 30)
			var file := FileAccess.open(token_path, FileAccess.WRITE)
			if file != null:
				file.store_string(str(_token))
	if _token == 0:
		_token = randi_range(1, 1 << 30)
	_begin(title, hero)
	return true


## 목록에서 고른 방에 들어간다. 방장이 초대 코드를 보내 주면 그다음은 코드로 들어가는 것과 같다
func enter(id: String, secret: String, title: String, hero_id: String) -> void:
	problem = ""
	_name = title
	_hero = hero_id
	lobby.ask(id, secret)
	changed.emit()


func _answered(sent: String, why: String) -> void:
	if mode != Mode.OFF:
		return
	if sent == "":
		problem = REASONS.get(why, REASONS["quiet"])
		changed.emit()
	else:
		join_room(sent, _name, _hero)


## 방장이 방의 제목, 인원, 공개 여부, 비밀번호를 정한다
func set_room(setup: Dictionary) -> void:
	if not hosting or party.members.is_empty():
		return
	_setup = setup
	_furnish()
	_share()


func _furnish() -> void:
	party.title = Lobby.clean(_setup.get("title", ""))
	party.most = clampi(_setup.get("most", Party.MOST), maxi(Party.LEAST, party.members.size()), Party.MOST)
	party.listed = _setup.get("listed", false)
	word = (_setup.get("word", "") as String).strip_edges().left(Lobby.WORD_LENGTH)
	party.locked = word != ""
	# 목록에 처음 올라갈 때부터 방의 모드가 맞게 보이도록 여는 순간에 함께 정한다
	party.contracts = Contracts.sound(_setup.get("contracts", party.contracts))


## 방장이 한 사람을 내보낸다. 이 방에는 다시 들어오지 못한다
func kick(id: int) -> void:
	if not hosting or playing or not _guests.has(id):
		return
	_banned.append(_tokens.get(id, 0))
	var peer: ENetPacketPeer = _guests[id]
	_say(peer, ["no", "kick"])
	peer.peer_disconnect_later(REFUSED)
	_forget(id, "내보냈습니다.")


## 목록에 올릴 소개. 인터넷 주소는 넣지 않는다
func _about() -> Dictionary:
	return {"title": party.title, "host": party.members[0]["name"], "heroes": party.members.map(func(m: Dictionary) -> String: return m["hero"]), "count": party.members.size(), "most": party.most,
		"lock": party.locked, "run": playing, "rush": Contracts.is_rush(party.contracts), "region": stage[0] if playing else 0, "spot": stage[1] if playing else 0, "heat": Contracts.heat_of(party.contracts), "build": build()}


func _tick_lobby(delta: float) -> void:
	if hosting and mode == Mode.OPEN and party.listed and not party.members.is_empty():
		lobby.show(_about(), word, code)
	else:
		lobby.hide()
	lobby.tick(delta)


## 방장이 손님의 답장 코드를 넣는다. 그 주소로 길을 연다
func let_in(text: String) -> bool:
	var found := Invite.read(text)
	if found.is_empty() or found["kind"] != Invite.Kind.REPLY:
		problem = "그것은 초대 코드입니다. 친구 화면에 나온 답장 코드가 필요합니다." if not found.is_empty() else "복사한 글에서 답장 코드를 찾지 못했습니다."
	elif found["key"] != _key:
		problem = "다른 방의 답장 코드입니다. 친구에게 지금의 초대 코드를 다시 보내 주세요."
	else:
		_admit(found)
	changed.emit()
	return problem == ""


## 손님의 주소로 길을 연다
func _admit(found: Dictionary) -> Dictionary:
	problem = ""
	warning = "두 사람 모두 바로 연결하기 어려운 인터넷입니다. 잠시 기다려도 안 되면 한 사람만 다른 인터넷(집 와이파이나 휴대전화)으로 바꿔 보세요." if found["hard"] and _hard() else ""
	var spots := _worth(found["spots"])
	var knock := {"spots": spots, "left": KNOCK_TIME, "wait": 0.0}
	_knocks.append(knock)
	var far := _far(spots)
	if not far.is_empty() and found["hard"] and not _hard():
		_sprays.append({"ip": far[0], "left": SPRAY_TIME, "owed": 0.0})
	elif not far.is_empty() and _hard() and not found["hard"]:
		# 이쪽의 포트를 친구가 알 수 없으니 이쪽에서 건다
		_bursts.append(Burst.new(far))
	return knock


## 쪽지함으로 온 답장. 같은 것이 또 오면 두드리는 시간만 늘린다
func _tick_mail(delta: float) -> void:
	if mode == Mode.IN:
		if _mail != null:
			_mail.close()
			_mail = null
		return
	if _mail == null:
		# 이어졌다가 끊긴 손님이 다시 찾는다
		_mail = Mailbox.new(_key, "" if hosting else code)
	_mail.tick(delta)
	for text in _mail.got:
		if _mailed.has(text):
			_mailed[text]["left"] = KNOCK_TIME
			continue
		var found := Invite.read(text)
		if found.is_empty() or found["kind"] != Invite.Kind.REPLY or found["key"] != _key or _mailed.size() >= 32:
			continue
		_mailed[text] = _admit(found)
		told.emit("친구가 들어오고 있습니다…")
		changed.emit()
	_mail.got.clear()


## 쪽지가 안 되는 것 같은가. 그러면 화면이 답장 코드를 손으로 주고받게 한다
func by_hand() -> bool:
	if mode == Mode.CALLING:
		return _call_time > HAND_AFTER or not Mailbox.on() or (_mail != null and not _mail.works and _mail.failed >= 2)
	return mode == Mode.OPEN and (not Mailbox.on() or (_mail != null and not _mail.works and _mail.failed >= 2))


func pick(hero: String) -> void:
	_hero = hero
	moved = false
	if hosting:
		if party.pick(me, hero):
			_share()
	else:
		_say(_host_peer, ["pick", hero])


## 방장의 위험 항로 계약과 고정한 조력자를 일행에게 알린다. 바뀌면 준비는 풀린다
func pledge(contracts: Dictionary, pinned: String = "") -> void:
	if not hosting or party.contracts == contracts and party.pinned == pinned:
		return
	party.contracts = contracts.duplicate()
	party.pinned = pinned
	if not playing:
		for member in party.members:
			member["ready"] = false
	_share()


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
		for wire in [_wire] + _more:
			wire.flush()
			wire.destroy()
	for burst in _bursts:
		burst.close()
	if _router != null:
		_router.close()
		_closing.append(_router)
		_router = null
	if _udp != null:
		_udp.close()
	if _mail != null:
		_mail.close()
		_mail = null
	_mailed.clear()
	_call_time = 0.0
	_wire = null
	_udp = null
	_host_peer = null
	_call = null
	_call_at = 0
	for list: Array in [_asks, _seen, _knocks, _late, _more, _bursts, _sprays]:
		list.clear()
	for table: Dictionary in [_guests, _new, _tokens, _seen_tokens, past, mates, delays]:
		table.clear()
	party = Party.new()
	word = ""
	stage = [0, 0]
	_next = 2
	_port = 0
	me = 0
	code = ""
	problem = ""
	warning = ""
	var was := mode
	mode = Mode.OFF
	playing = false
	open_late = false
	if was != Mode.OFF:
		changed.emit()


func _exit_tree() -> void:
	stop()
	lobby.close()
	for router in _closing:
		router.finish()
	_closing.clear()


## 게임 파일의 확인 번호. 다른 버전끼리 만나지 않게 한다
static func build() -> int:
	if _build < 0:
		var pack := OS.get_executable_path().get_basename() + ".pck"
		# 제작 중에는 묶음이 없어 프로젝트의 버전만 본다
		_build = (FileAccess.get_sha256(pack) if FileAccess.file_exists(pack) else str(ProjectSettings.get_setting("application/config/version", ""))).left(16).insert(0, "debug" if Companions.all_joined else "").hash() & 0xffffffff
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
	_router = Router.new()
	_router.ask(_port)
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
	# 공유기의 답은 조금 더 기다린다
	if (_left <= 0.0 or _asks.all(func(ask: Dictionary) -> bool: return not ask["got"].is_empty())) and (_router.done() or _left <= -2.0):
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
	_wire = _bind(_port)
	if _wire == null:
		_fail("이 컴퓨터에서 연결을 열지 못했습니다. 다시 해 보세요.")
		return
	var spots := _seen.duplicate()
	# 공유기가 열어 준 문이 있으면 그것이 가장 확실하다
	if _opened():
		spots.erase(_router.spot)
		spots.push_front(_router.spot)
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
		_mail = Mailbox.new(_key)
		me = 1
		party.join(me, _name, _hero)
		_furnish()
	else:
		mode = Mode.CALLING
		_mail = Mailbox.new(_key, code)
		_call_left = 0.0
		_target["spots"] = _worth(_target["spots"])
		var far := _far(_target["spots"])
		if not far.is_empty() and _hard() and not _target["hard"]:
			_bursts.append(Burst.new(far))
		elif not far.is_empty() and _target["hard"] and not _hard():
			_sprays.append({"ip": far[0], "left": SPRAY_TIME, "owed": 0.0})
	changed.emit()


func _bind(port: int) -> ENetConnection:
	var out := ENetConnection.new()
	if out.create_host_bound("0.0.0.0", port, 32, CHANNELS) != OK:
		return null
	out.compress(ENetConnection.COMPRESS_RANGE_CODER)
	return out


## 물은 서버마다 바깥 포트가 다르면, 친구에게 보이는 포트도 달라서 길을 열기 어렵다. 공유기가 문을 열어 주었으면 괜찮다
func _hard() -> bool:
	return _seen.size() > 1 and not _opened()


## 공유기가 열어 준 문이 정말 바깥에서 보이는가. 공유기 바깥에 공유기가 또 있으면 소용없다
func _opened() -> bool:
	if _router == null:
		return false
	var spot := _router.take()
	return not spot.is_empty() and Invite.usable(spot[0]) and _rank(spot[0]) == 4 and (_seen.is_empty() or _seen.any(func(seen: Array) -> bool: return seen[0] == spot[0]))


## 상대의 바깥 주소
static func _far(spots: Array) -> Array:
	for spot: Array in spots:
		if _rank(spot[0]) == 4:
			return spot
	return []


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
	for router: Router in _closing.duplicate():
		if router.done():
			router.finish()
			_closing.erase(router)
	_tick_lobby(delta)
	if mode == Mode.OFF:
		return
	if mode == Mode.ASKING:
		_tick_ask(delta)
		return
	_tick_late(delta)
	_tick_mail(delta)
	_call_time = _call_time + delta if mode == Mode.CALLING else 0.0
	pump()
	if _wire == null:
		return
	_tick_knock(delta)
	_tick_search(delta)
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


## 도착한 것을 모두 읽는다. 탐사 중에는 틱마다도 부른다
func pump() -> void:
	if _wire == null:
		return
	for wire in [_wire] + _more:
		for i in 256:
			# 읽다가 끊으면 연결이 사라진다
			if wire != _wire and not wire in _more:
				break
			var event: Array = wire.service(0)
			if event[0] == ENetConnection.EVENT_NONE or event[0] == ENetConnection.EVENT_ERROR:
				break
			_event(event[0], event[1], event[2], event[3])


## 까다로운 인터넷끼리 길을 찾는다. 한쪽은 문을 여러 개 열고, 다른 쪽은 아무 포트나 두드린다
func _tick_search(delta: float) -> void:
	if not hosting and mode != Mode.CALLING:
		for burst in _bursts:
			burst.close()
		_bursts.clear()
		_sprays.clear()
		return
	for spray: Dictionary in _sprays:
		spray["left"] -= delta
		spray["owed"] += delta * (SPRAY_FAST if spray["left"] > 0.0 else (SPRAY_SLOW if not hosting else 0.0))
		while spray["owed"] >= 1.0:
			spray["owed"] -= 1.0
			_wire.socket_send(spray["ip"], randi_range(spray_ports[0], spray_ports[1]), PackedByteArray([0]))
	for burst: Burst in _bursts.duplicate():
		var port := burst.tick(delta)
		if port == 0:
			continue
		_bursts.erase(burst)
		var wire := _bind(port)
		if wire == null:
			continue
		if hosting:
			_more.append(wire)
			wire.connect_to_host(burst.spot[0], burst.spot[1], CHANNELS)
		else:
			# 이 문으로만 갈 수 있다
			if _call != null:
				_call.reset()
				_call = null
			_wire.destroy()
			_wire = wire
			_port = port
			_target["spots"] = [burst.spot]
			_call_left = 0.0
			return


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
	_call = _wire.connect_to_host(spot[0], spot[1], CHANNELS)


# --- 사건 ---

func _event(kind: int, peer: ENetPacketPeer, data: int, channel: int) -> void:
	match kind:
		ENetConnection.EVENT_CONNECT:
			if hosting:
				_new[peer] = HELLO_TIME
			elif mode == Mode.CALLING and _host_peer == null:
				peer.set_timeout(32, 4000, 10000)
				_host_peer = peer
				# 방장이 걸어온 길로 이어졌으면 이쪽에서 걸던 것은 거둔다
				if _call != null and _call != peer:
					_call.reset()
				_call = null
				_say(peer, ["hello", {"key": _key, "build": build(), "name": _name, "hero": _hero, "token": _token}])
			else:
				peer.peer_disconnect_now(CLOSED)
		ENetConnection.EVENT_DISCONNECT:
			_lost(peer, data)
		ENetConnection.EVENT_RECEIVE:
			var packet := peer.get_packet()
			if packet.size() > (SIZE_MAX if _new.has(peer) else SIZE_BIG):
				return
			if channel == 2:
				var from: Variant = _guests.find_key(peer) if hosting else (1 if peer == _host_peer else null)
				if from != null:
					streamed.emit(from, packet)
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
		if id != null and playing and data != CLOSED:
			_guests.erase(id)
			dropped.emit(id)
		elif id != null:
			_forget(id, "나갔습니다." if data == CLOSED else "연결이 끊겼습니다.")
			dropped.emit(id)
		return
	if peer != _host_peer:
		return
	_host_peer = null
	if data == CLOSED:
		told.emit("방장이 방을 닫았습니다.")
		_fail("방장이 방을 닫았습니다.")
		dropped.emit(1)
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


## 탐사가 끝났다. 끝내 돌아오지 않은 사람의 자리를 치우고 다시 준비부터 한다
func rest() -> void:
	playing = false
	past.clear()
	for member in party.members:
		member["back"] = false
	open_late = false
	if not hosting:
		return
	for member: Dictionary in party.members.duplicate():
		if member["id"] != me and not _guests.has(member["id"]):
			_forget(member["id"], "연결이 끊겼습니다.")
	for member in party.members:
		member["ready"] = false
	_share()


## 기다리지 않기로 한 사람의 자리를 치운다
func drop(id: int) -> void:
	if _guests.has(id):
		(_guests[id] as ENetPacketPeer).peer_disconnect_now(REFUSED)
	_forget(id, "연결이 끊겼습니다.")


func _forget(id: int, why: String) -> void:
	var title: String = party.find(id).get("name", "")
	_guests.erase(id)
	_tokens.erase(id)
	mates.erase(id)
	party.leave(id)
	told.emit(("%s 님이 %s" if why == "나갔습니다." else ("%s 님을 %s" if why == "내보냈습니다." else "%s 님의 %s")) % [title, why])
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
			# 돌아온 사람은 하던 모험가 그대로이고, 끊긴 사람의 모험가는 비워 둔다
			if value is String and not (playing and (party.find(id).get("back", false) or value in past.values())) and party.pick(id, value):
				_share()
		"ready":
			if value is bool:
				party.set_ready(id, value)
				_share()
		_:
			heard.emit(id, what, value)


func _welcome(peer: ENetPacketPeer, value: Variant) -> void:
	if not value is Dictionary or not value.get("key") is PackedByteArray or not value.get("build") is int or not value.get("name") is String \
			or not value.get("hero") is String or not value.get("token") is int:
		peer.peer_disconnect_now(REFUSED)
		return
	var no := "key" if value["key"] != _key else ("build" if value["build"] != build() else "")
	# 끊긴 줄 모르고 남아 있던 같은 사람은 새 연결로 바꾼다
	var id: int = _tokens.find_key(value["token"]) if value["token"] in _tokens.values() else 0
	if no == "" and id == 0 and party.members.size() >= party.most:
		no = "full"
	if value["token"] in _banned:
		no = "kick"
	if no == "" and id == 0 and playing and not open_late:
		no = "away"
	if no != "":
		_say(peer, ["no", no])
		peer.peer_disconnect_later(REFUSED)
		return
	var again := id != 0
	if again:
		if _guests.has(id):
			(_guests[id] as ENetPacketPeer).reset()
	else:
		id = _next
		_next += 1
		# 이 사람의 길을 찾던 것은 그만둔다. 다른 사람을 찾는 중이면 그대로 둔다
		_sprays = _sprays.filter(func(spray: Dictionary) -> bool: return spray["ip"] != peer.get_remote_address())
		var hero: String = value["hero"]
		var back: bool = playing and party.is_free(past.get(value["token"], ""))
		if back:
			hero = past[value["token"]]
		elif playing and hero in past.values():
			hero = party.free_heroes().filter(func(one: String) -> bool: return not one in past.values())[0]
		party.join(id, _unused(clean(value["name"])), hero)
		party.find(id)["back"] = back
	peer.set_timeout(32, 4000, 10000)
	_guests[id] = peer
	_tokens[id] = value["token"]
	_seen_tokens[id] = value["token"]
	problem = ""
	warning = ""
	_say(peer, ["in", id])
	told.emit("%s 님이 %s" % [party.find(id)["name"], "다시 이어졌습니다." if again else "들어왔습니다."])
	_share()
	if again:
		back.emit(id)


## 같은 닉네임이 있으면 뒤에 숫자를 붙여 알아볼 수 있게 한다
func _unused(title: String) -> String:
	var out := title
	var number := 2
	while party.members.any(func(member: Dictionary) -> bool: return member["name"] == out):
		out = "%s %d" % [title.left(Party.NAME_LENGTH - 2).strip_edges(), number]
		number += 1
	return out


func _share() -> void:
	party.running = playing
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
				moved = hero() != _hero
				problem = ""
				warning = ""
				told.emit("%s 님의 방에 들어왔습니다." % got.members[0]["name"])
			changed.emit()
		"net":
			if value is Dictionary and value.size() <= Party.MOST and value.values().all(func(ms: Variant) -> bool: return ms is int):
				delays = value
		_:
			heard.emit(1, what, value)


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


## 방장이면 그 손님에게(0이면 모두에게), 손님이면 방장에게
func send(what: String, value: Variant, id: int = 0) -> void:
	if not hosting:
		_say(_host_peer, [what, value])
	elif id == 0:
		_say_all([what, value])
	else:
		_say(_guests.get(id), [what, value])


## 틱마다의 묶음. 놓쳐도 다음 것에 다시 담긴다
func stream(id: int, data: PackedByteArray) -> void:
	_push(_guests.get(id) if hosting else _host_peer, 2, data, ENetPacketPeer.FLAG_UNSEQUENCED)


func flush() -> void:
	if _wire != null:
		for wire in [_wire] + _more:
			wire.flush()


## 지금 이어져 있는가
func has(id: int) -> bool:
	return _guests.has(id) if hosting else _host_peer != null


func _push(peer: ENetPacketPeer, channel: int, data: PackedByteArray, flags: int) -> void:
	if peer == null:
		return
	if lag > 0.0 or loss > 0.0:
		if flags != ENetPacketPeer.FLAG_RELIABLE and randf() < loss:
			return
		_late.append([lag + (randf() * shake if flags != ENetPacketPeer.FLAG_RELIABLE else 0.0), peer, channel, data, flags])
	elif peer.is_active():
		peer.send(channel, data, flags)


func _tick_late(delta: float) -> void:
	for item: Array in _late:
		item[0] -= delta
	while not _late.is_empty() and _late[0][0] <= 0.0:
		var item: Array = _late.pop_front()
		if (item[1] as ENetPacketPeer).is_active():
			(item[1] as ENetPacketPeer).send(item[2], item[3], item[4])
