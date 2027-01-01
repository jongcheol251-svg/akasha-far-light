extends SceneTree
## 함께하기의 연결 시험. 밖으로는 아무것도 보내지 않고 이 컴퓨터 안의 가짜 공유기(net_street.gd)만 쓴다.
## 실행: Godot_v4.8-stable_win64_console.exe --headless --fixed-fps 60 --path game --script res://tests/run_net_tests.gd
## 일부만: -- codes,punch

var checks: int = 0
var failures: int = 0
var street: NetStreet
var links: Array[Link] = []
var board: NetBoard = null


func _initialize() -> void:
	_go()


func _go() -> void:
	await process_frame
	Invite.allow_self = true
	Link.spray_ports = [NetStreet.FROM, NetStreet.TO]
	var only := ",".join(OS.get_cmdline_user_args()).split(",", false)
	for test: Callable in [_n_codes, _n_stun, _n_lock, _n_mail, _n_rooms, _n_ads, _n_punch, _n_home, _n_refuse, _n_four, _n_slow, _n_break, _n_junk, _n_spray, _n_router, _n_app]:
		var title := test.get_method().trim_prefix("_n_")
		if not only.is_empty() and not title in only:
			continue
		street = NetStreet.new()
		Link.servers = [["127.0.0.1", street.port()]]
		await test.call()
		for link in links:
			link.stop()
			link.queue_free()
		links.clear()
		street.close()
		print("[%s] 끝" % title)
	print("검사 %d개, 실패 %d개" % [checks, failures])
	await process_frame
	quit(1 if failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("실패: " + what)


## 연결은 실제 시간으로 흐르므로 화면을 진짜 속도로 넘긴다. 될 때까지, 길어도 seconds초
func _until(seconds: float, done: Callable = func() -> bool: return false) -> bool:
	for i in int(seconds * 60.0):
		if done.call():
			return true
		street.tick(1.0 / 60.0)
		if board != null:
			board.tick()
		await process_frame
		OS.delay_msec(15)
	return done.call()


func _link() -> Link:
	var out := Link.new()
	root.add_child(out)
	links.append(out)
	return out


## 집이 다른 것처럼, 코드에서 공유기 바깥의 주소만 남긴다
func _outside(code: String) -> String:
	var found := Invite.read(code)
	return Invite.make(found["kind"], found["key"], found["build"], found["hard"], found["spots"].filter(func(spot: Array) -> bool: return street.routers.any(func(r: Dictionary) -> bool: return (r["box"] as PacketPeerUDP).get_local_port() == spot[1])))


func _host(title: String = "방장", hero: String = "lisha") -> Link:
	var out := _link()
	out.open_room(title, hero)
	_check(out.mode == Link.Mode.ASKING, "주소를 묻는 중")
	_check(await _until(4.0, func() -> bool: return out.mode == Link.Mode.OPEN), "방이 열림")
	return out


## 초대 코드로 들어가고 답장 코드를 방장에게 준다
func _guest(host: Link, title: String, hero: String) -> Link:
	var out := _link()
	_check(out.join_room("이걸로 들어와! " + _outside(host.code) + "\n빨리", title, hero), "초대 코드를 받음")
	_check(await _until(4.0, func() -> bool: return out.code != ""), "답장 코드가 나옴")
	_check(host.let_in(_outside(out.code)), "답장 코드를 받음")
	return out


# --- 코드 ---

func _n_codes() -> void:
	var key := PackedByteArray([1, 2, 3, 250, 0, 255])
	var spots := [["203.0.113.7", 50123], ["192.168.0.12", 61000]]
	var code := Invite.make(Invite.Kind.ROOM, key, 0xfedcba98, false, spots)
	var want := {"kind": Invite.Kind.ROOM, "hard": false, "key": key, "build": 0xfedcba98, "spots": spots}
	_check(Invite.read(code) == want, "만든 코드를 그대로 읽음")
	_check(Invite.read("친구야 이거야\n\n  %s  \n들어와" % code) == want and Invite.read("[AKASHA] " + code.to_lower() + ".") == want, "앞뒤의 말과 소문자")
	_check(code.length() < 70, "코드의 길이 %d" % code.length())
	var reply := Invite.read(Invite.make(Invite.Kind.REPLY, key, 7, true, spots))
	_check(reply["kind"] == Invite.Kind.REPLY and reply["hard"], "답장 코드")
	var wrong := 0
	for i in range(Invite.HEAD.length(), code.length() - 1):
		var other := Invite.LETTERS[(Invite.LETTERS.find(code[i]) + 1 + i % 30) % 32]
		if other != code[i] and not Invite.read(code.left(i) + other + code.substr(i + 1)).is_empty():
			wrong += 1
	_check(wrong == 0, "한 글자가 틀린 코드는 받지 않음")
	for text: String in ["", "AKASHA", "안녕", code.left(30), "AKASHA0000000000000000000000", "AKASHA".repeat(50)]:
		_check(Invite.read(text).is_empty(), "코드가 아닌 글: %s" % text.left(20))
	for ip: String in ["0.0.0.0", "224.0.0.1", "255.255.255.255", "169.254.1.1", "10.0.0.255"]:
		_check(not Invite.usable(ip), "두드리지 않을 주소")
	Invite.allow_self = false
	_check(not Invite.usable("127.0.0.1"), "이 컴퓨터 자신은 시험에서만")
	Invite.allow_self = true
	_check(Invite.read(Invite.make(Invite.Kind.ROOM, key, 1, false, [["203.0.113.7", 53]])).is_empty(), "낮은 포트는 두드리지 않음")


func _n_stun() -> void:
	var asked := Stun.ask()
	_check(asked.size() == 20 and Stun.read(Stun.answer(asked, "203.0.113.9", 54321), asked) == ["203.0.113.9", 54321], "주소를 읽음")
	_check(Stun.read(Stun.answer(asked, "203.0.113.9", 54321), Stun.ask()).is_empty(), "묻지 않은 답은 버림")
	var full := Stun.answer(asked, "1.2.3.4", 5000)
	for size in full.size():
		_check(Stun.read(full.slice(0, size), asked).is_empty(), "잘린 답")


## 쪽지의 암호
func _n_lock() -> void:
	var key := PackedByteArray([1, 2, 3, 250, 0, 255])
	var other := PackedByteArray([1, 2, 3, 250, 0, 254])
	var code := Invite.make(Invite.Kind.REPLY, key, 7, true, [["203.0.113.7", 50123]])
	for text: String in [code, "가", "0123456789abcdef", "a".repeat(200)]:
		var shut := Mailbox.lock(key, text)
		_check(Mailbox.unlock(key, shut) == text, "잠근 것을 그대로 엶")
		_check(Mailbox.unlock(other, shut) == "" and not text in shut, "열쇠가 다르면 못 엶")
		for i in range(0, shut.length() - 3, 7):
			_check(Mailbox.unlock(key, shut.left(i) + ("A" if shut[i] != "A" else "B") + shut.substr(i + 1)) == "", "고친 쪽지는 버림")
	_check(Mailbox.lock(key, code) != Mailbox.lock(key, code), "같은 글도 늘 다르게 잠김")
	for text: String in ["", "안녕", "A".repeat(88), "A".repeat(2000), "=" .repeat(100)]:
		_check(Mailbox.unlock(key, text) == "", "쪽지가 아닌 것")
	var name := Mailbox.room(key)
	_check(name.length() <= 64 and name != Mailbox.room(other) and RegEx.create_from_string("^[-_A-Za-z0-9]+$").search(name) != null, "쪽지함의 이름")


## 초대 코드만 넣으면 답장 코드 없이 이어진다. 쪽지 서버가 고장 나면 답장 코드로 돌아간다
func _n_mail() -> void:
	board = NetBoard.new()
	var host := await _host()
	_check(await _until(3.0, func() -> bool: return board.people.any(func(p: Dictionary) -> bool: return p["room"].begins_with("/akasha-"))), "방장이 쪽지함에서 기다림")
	var guest := _link()
	_check(guest.join_room(_outside(host.code), "손님", "bryn"), "초대 코드를 받음")
	_check(await _until(8.0, func() -> bool: return guest.mode == Link.Mode.IN), "답장 코드 없이 저절로 이어짐")
	_check(street.dropped > 0 and not guest.by_hand() and not host.by_hand(), "공유기가 막던 길을 쪽지로 엶")
	_check(not board.letters.is_empty() and board.letters.all(func(text: String) -> bool: return not text.contains(Invite.HEAD) and not text.contains("127.0")), "주소는 잠긴 채로만 오감")
	var second := _link()
	second.join_room(_outside(host.code), "둘째", "robin")
	_check(await _until(8.0, func() -> bool: return second.mode == Link.Mode.IN) and host.party.members.size() == 3, "다음 친구도 같은 코드로")
	host.stop()
	board.broken = true
	var poor := await _host()
	_check(await _until(8.0, func() -> bool: return poor.by_hand()), "쪽지함이 안 되면 방장에게도 답장 코드 칸이 보임")
	var last := _link()
	last.join_room(_outside(poor.code), "셋째", "sirius")
	_check(await _until(12.0, func() -> bool: return last.by_hand()), "손님에게 답장 코드가 보임")
	_check(poor.let_in(_outside(last.code)) and await _until(6.0, func() -> bool: return last.mode == Link.Mode.IN), "손으로 주고받아도 이어짐")
	board.close()
	board = null


# --- 방 찾기 ---

func _look(link: Link) -> void:
	link.lobby.look(true)


func _n_rooms() -> void:
	board = NetBoard.new()
	var host := _link()
	host.open_room("방장", "lisha", {"title": "별 보러 갈 사람", "most": 3, "listed": true, "contracts": {Contracts.RUSH: 1}})
	var secret := _link()
	secret.open_room("숨은 이", "robin", {"title": "비밀", "listed": false})
	var guarded := _link()
	guarded.open_room("문지기", "sirius", {"title": "아는 사람만", "listed": true, "word": "별사탕"})
	await _until(6.0, func() -> bool: return host.mode == Link.Mode.OPEN and secret.mode == Link.Mode.OPEN and guarded.mode == Link.Mode.OPEN)
	var guest := _link()
	_look(guest)
	_check(await _until(8.0, func() -> bool: return guest.lobby.rooms.size() == 2), "올린 방만 목록에 보임: %d" % guest.lobby.rooms.size())
	var find := func(from: Link, title: String) -> Dictionary:
		for room: Dictionary in from.lobby.rooms.values():
			if room["title"] == title:
				return room
		return {}
	var open: Dictionary = find.call(guest, "별 보러 갈 사람")
	_check(open.get("host") == "방장" and open.get("count") == 1 and open.get("most") == 3 and open.get("heroes") == ["lisha"] and not open.get("lock") and not open.get("run"), "방의 소개: %s" % open)
	_check(find.call(guest, "아는 사람만").get("lock") == true, "비밀번호가 있는 방")
	_check(open.get("rush") == true and find.call(guest, "아는 사람만").get("rush") == false, "목록에서 방의 모드를 앎")
	var ads := board.letters.map(func(text: String) -> Variant: return JSON.parse_string(Mailbox.unlock(Lobby.key(), text))).filter(func(said: Variant) -> bool: return said is Dictionary and said.get("title") == "별 보러 갈 사람")
	_check(not ads.is_empty() and ads.all(func(said: Dictionary) -> bool: return said["rush"]), "처음 알릴 때부터 보스 러시")
	var seen := board.letters.map(func(text: String) -> String: return Mailbox.unlock(Lobby.key(), text))
	_check(seen.any(func(text: String) -> bool: return text.contains("별 보러")) and seen.all(func(text: String) -> bool: return not text.contains(Invite.HEAD) and not text.contains("127.0") and not text.contains("별사탕")), "소개에는 주소도 비밀번호도 없음")
	guest.enter(open["id"], "", "손님", "bryn")
	_check(guest.lobby.asking == open["id"], "방장에게 알리는 중")
	_check(await _until(10.0, func() -> bool: return guest.mode == Link.Mode.IN), "목록에서 골라 들어감: %s" % guest.problem)
	_check(guest.party.title == "별 보러 갈 사람" and guest.party.most == 3 and guest.party.listed, "들어온 사람도 방의 제목을 앎")
	_check(Contracts.is_rush(guest.party.contracts), "들어온 사람도 보스 러시 방임을 앎")
	host.pledge({Contracts.RUSH: 1, "rush_hand": 2, "rush_stand": 1})
	_check(await _until(8.0, func() -> bool: return guest.party.contracts.get("rush_hand", 0) == 2), "보스 러시의 계약도 일행에게 보임")
	_check(Contracts.heat_of(guest.party.contracts) == 6 and host._about()["heat"] == 6 and Contracts.signed(guest.party.contracts) == ["매서운 손맛 2", "배수진"], "방의 위험도 %s" % [Contracts.signed(guest.party.contracts)])
	host.pledge({})
	_look(secret)
	_check(await _until(8.0, func() -> bool: return find.call(secret, "별 보러 갈 사람").get("rush") == false) and not Contracts.is_rush(guest.party.contracts), "방장이 바꾸면 목록과 손님에게도")
	secret.lobby.look(false)
	# 비밀번호
	var second := _link()
	_look(second)
	await _until(8.0, func() -> bool: return second.lobby.rooms.size() == 2)
	_check(find.call(second, "별 보러 갈 사람").get("count") == 2, "사람 수가 따라 바뀜")
	var shut: Dictionary = find.call(second, "아는 사람만")
	second.enter(shut["id"], "모름", "둘째", "robin")
	_check(await _until(8.0, func() -> bool: return second.problem != "") and second.problem == Link.REASONS["word"] and second.mode == Link.Mode.OFF, "비밀번호가 틀리면 못 들어감: %s" % second.problem)
	second.enter(shut["id"], "별사탕", "둘째", "robin")
	_check(await _until(10.0, func() -> bool: return second.mode == Link.Mode.IN), "맞으면 들어감")
	# 방장이 고치고, 내보낸다
	guarded.set_room({"title": "이제 아무나", "most": 2, "listed": true, "word": ""})
	_check(await _until(2.0, func() -> bool: return second.party.title == "이제 아무나") and second.party.most == 2 and not second.party.locked, "고친 것이 손님에게")
	var third := _link()
	_look(third)
	_check(await _until(8.0, func() -> bool: return not find.call(third, "이제 아무나").is_empty()), "고친 제목이 목록에")
	_check(find.call(third, "이제 아무나").get("count") == 2, "가득 찬 방")
	third.enter(find.call(third, "이제 아무나")["id"], "", "셋째", "robin")
	_check(await _until(8.0, func() -> bool: return third.problem != "") and third.problem == Link.REASONS["full"], "가득 찬 방에는 못 들어감: %s" % third.problem)
	var code := guarded.code
	guarded.kick(second.me)
	_check(await _until(4.0, func() -> bool: return second.mode == Link.Mode.OFF) and second.problem == Link.REASONS["kick"] and guarded.party.members.size() == 1, "내보냄: %s" % second.problem)
	second.join_room(code, "둘째", "robin")
	_check(await _until(10.0, func() -> bool: return second.mode == Link.Mode.OFF) and second.problem == Link.REASONS["kick"] and guarded.party.members.size() == 1, "내보낸 사람은 다시 못 들어옴: %s" % second.problem)
	# 닫으면 목록에서 사라진다
	host.stop()
	_check(await _until(4.0, func() -> bool: return find.call(third, "별 보러 갈 사람").is_empty()), "닫은 방은 목록에서 사라짐")
	var calm := board.letters.size()
	for who: Link in [guest, second, third]:
		who.lobby.look(false)
	await _until(4.0)
	_check(board.letters.size() <= calm + 1, "가만히 있으면 쪽지를 보내지 않음: %s" % [board.letters.slice(calm).map(func(text: String) -> String: return Mailbox.unlock(Lobby.key(), text))])
	guarded.stop()
	third.enter("0123456789ab", "", "셋째", "robin")
	third.lobby._ask_left = 1.0
	_check(await _until(4.0, func() -> bool: return third.problem == Link.REASONS["quiet"]), "답이 없으면 그만둠")
	board.broken = true
	var lost := _link()
	_look(lost)
	_check(await _until(8.0, func() -> bool: return lost.lobby.state() == -1), "목록을 못 가져오면 그것을 앎")
	board.close()
	board = null


## 아무나 쓸 수 있는 목록이라 이상한 소개는 받지 않는다
func _n_ads() -> void:
	var good := {"v": 1, "id": "0123456789ab", "title": "  긴 제목".rpad(60, "가"), "host": "나", "heroes": ["lisha", "없는 사람", 3], "count": 1.0, "most": 4.0, "lock": false, "run": false, "rush": true, "region": 99.0, "spot": 3.0, "build": 5.0}
	var room := Lobby.sound(good)
	_check(room["title"].length() == Lobby.TITLE_LENGTH and room["heroes"] == ["lisha"] and room["region"] == Regions.ALL.size() - 1 and room["count"] is int, "소개를 다듬음: %s" % room)
	_check(room["rush"] == true, "보스 러시 방")
	for odd: Variant in [null, 1.0, "true", []]:
		var said := good.duplicate()
		said["rush"] = odd
		_check(Lobby.sound(said).get("rush") == false, "모르는 모드는 보통 탐사: %s" % [odd])
	for bad: Array in [["id", "zz"], ["id", 3.0], ["title", null], ["host", []], ["heroes", "lisha"], ["count", 0.0], ["count", 5.0], ["most", 9.0], ["most", "4"], ["lock", 1.0], ["run", null]]:
		var said := good.duplicate()
		said[bad[0]] = bad[1]
		_check(Lobby.sound(said).is_empty(), "받지 않음: %s" % [bad])
	var lobby := Lobby.new()
	lobby._look = true
	for junk: Variant in [null, 3, "글", [], {}, {"v": 1.0}, {"v": 2.0, "who": true}, {"v": 1.0, "gone": 4.0}, {"v": 1.0, "ask": "x"}, {"v": 1.0, "ask": "0123456789ab", "back": "zz", "proof": ""}]:
		lobby._hear(junk)
	_check(lobby.rooms.is_empty() and lobby._posts.is_empty(), "이상한 쪽지")
	for i in 80:
		var said := good.duplicate()
		said["id"] = "%012x" % i
		lobby._hear(said)
	_check(lobby.rooms.size() == Lobby.ROOMS_MAX, "목록의 길이에는 끝이 있음")
	lobby._hear({"v": 1.0, "gone": "아무 말"})
	_check(lobby.rooms.size() == Lobby.ROOMS_MAX, "남의 방을 지우지 못함")
	lobby.show({"title": "가", "count": 1, "most": 2}, "", "코드")
	for i in 30:
		lobby._hear({"v": 1.0, "ask": lobby._mine["id"], "back": "%012x" % i, "proof": ""})
	_check(lobby._posts.size() <= 12, "한꺼번에 보내는 답에는 끝이 있음")
	lobby.close()


# --- 연결 ---

func _n_punch() -> void:
	var host := await _host()
	_check(host.party.members.size() == 1 and host.me == 1 and host.together(), "방장은 이미 일행")
	var guest := _link()
	_check(guest.join_room(_outside(host.code), "손님", "bryn"), "초대 코드를 받음")
	await _until(3.0, func() -> bool: return guest.mode == Link.Mode.IN)
	_check(guest.mode == Link.Mode.CALLING and street.dropped > 0, "답장 코드를 넣기 전에는 공유기가 막음")
	_check(host.let_in(_outside(guest.code)), "답장 코드를 받음")
	_check(await _until(6.0, func() -> bool: return guest.mode == Link.Mode.IN), "서로 두드리면 이어짐")
	_check(host.party.to_dict() == guest.party.to_dict() and guest.party.members.size() == 2 and guest.me == 2, "두 사람의 일행이 같음")
	_check(guest.party.find(2)["name"] == "손님" and guest.party.find(2)["hero"] == "bryn", "이름과 모험가")
	host.here("harbor", Vector3(1.5, 0, -2.25), 1.0)
	guest.here("ship", Vector3(-3.0, 0, 4.0), 4.0)
	await _until(0.5)
	var seen := guest.mate_at(1)
	_check(not seen.is_empty() and guest.mates[1]["place"] == "harbor" and (seen[0] as Vector3).distance_to(Vector3(1.5, 0, -2.25)) < 0.02 and absf(seen[1] - 1.0) < 0.03 and not seen[2], "방장의 자리")
	_check(host.mates[2]["place"] == "ship" and (host.mate_at(2)[0] as Vector3).distance_to(Vector3(-3, 0, 4)) < 0.02, "손님의 자리")
	guest.set_ready(true)
	host.set_ready(true)
	_check(await _until(1.0, func() -> bool: return host.party.can_start() and guest.party.can_start()), "둘 다 준비")
	guest.pick("lisha")
	await _until(0.3)
	_check(host.party.find(2)["hero"] == "bryn", "방장이 고른 모험가는 고를 수 없음")
	guest.pick("robin")
	_check(await _until(1.0, func() -> bool: return guest.party.find(2)["hero"] == "robin" and not guest.party.can_start()), "바꾸면 준비가 풀림")
	await _until(1.2)
	_check(guest.delays.has(2) and host.delays.has(2), "반응 속도")
	var said: Array = []
	host.told.connect(func(text: String) -> void: said.append(text))
	guest.stop()
	_check(await _until(2.0, func() -> bool: return host.party.members.size() == 1) and said == ["손님 님이 나갔습니다."], "나가면 바로 앎")
	_check(guest.mode == Link.Mode.OFF and guest.code == "", "나간 쪽은 처음으로")
	var again := await _guest(host, "손님", "robin")
	_check(await _until(6.0, func() -> bool: return again.mode == Link.Mode.IN), "같은 초대 코드로 다시 들어옴")
	host.stop()
	_check(await _until(2.0, func() -> bool: return again.mode == Link.Mode.OFF) and again.problem == "방장이 방을 닫았습니다.", "방이 닫힘")


## 같은 집(바깥 주소가 같다): 답장 코드 없이도 안쪽 주소로 바로 들어간다
func _n_home() -> void:
	var host := await _host()
	_check(Invite.read(host.code)["spots"].size() >= 2, "코드에 안쪽 주소도 있음")
	var guest := _link()
	guest.join_room(host.code, "동생", "florain")
	_check(await _until(8.0, func() -> bool: return guest.mode == Link.Mode.IN), "같은 집에서는 초대 코드만으로 들어감")
	var other := _link()
	other._seen = [["198.51.100.7", 5000]]
	var spots: Array = other._worth([["203.0.113.5", 50000], ["192.168.253.9", 50000], ["10.99.98.4", 50000]])
	_check(spots == [["203.0.113.5", 50000]], "다른 집의 안쪽 주소는 두드리지 않음")
	other._seen = [["203.0.113.5", 5000]]
	_check(other._worth([["203.0.113.5", 50000], ["192.168.253.9", 50000]])[0][0] == "192.168.253.9", "같은 집이면 안쪽 주소부터")


func _n_refuse() -> void:
	var host := await _host()
	var guest := _link()
	_check(not guest.join_room("안녕", "손님", "bryn") and guest.problem != "" and guest.mode == Link.Mode.OFF, "코드가 없는 글")
	var found := Invite.read(_outside(host.code))
	_check(not guest.join_room(Invite.make(Invite.Kind.ROOM, found["key"], found["build"] + 1, false, found["spots"]), "손님", "bryn") and guest.problem == Link.REASONS["build"], "다른 버전의 코드")
	_check(not host.let_in(host.code) and not host.let_in("음") and host.problem != "", "답장 코드가 아닌 것")
	var key: PackedByteArray = found["key"].duplicate()
	key[0] ^= 1
	_check(guest.join_room(Invite.make(Invite.Kind.ROOM, key, found["build"], false, found["spots"]), "손님", "bryn"), "열쇠가 다른 코드")
	await _until(4.0, func() -> bool: return guest.code != "")
	_check(not host.let_in(_outside(guest.code)), "다른 방의 답장")
	# 길이 열려 있어도 열쇠가 다르면 들어오지 못한다
	var reply := Invite.read(_outside(guest.code))
	host.let_in(Invite.make(Invite.Kind.REPLY, found["key"], reply["build"], false, reply["spots"]))
	_check(await _until(6.0, func() -> bool: return guest.mode == Link.Mode.OFF) and guest.problem == Link.REASONS["key"] and host.party.members.size() == 1, "열쇠가 다르면 거절: %s" % guest.problem)
	Link.servers = [["127.0.0.1", 9]]
	var alone := _link()
	alone.open_room("혼자", "lisha")
	_check(await _until(5.0, func() -> bool: return alone.mode == Link.Mode.OPEN) and alone.warning != "" and alone.code != "", "주소를 못 물어도 같은 집에서는 열림")


func _n_four() -> void:
	var host := await _host()
	var guests: Array[Link] = []
	for i in 3:
		guests.append(await _guest(host, "손님%d" % (i + 1), "lisha"))
	_check(await _until(8.0, func() -> bool: return guests.all(func(g: Link) -> bool: return g.mode == Link.Mode.IN and g.party.members.size() == 4)), "네 명이 모임")
	var heroes := {}
	for member in host.party.members:
		heroes[member["hero"]] = true
	_check(heroes.size() == 4, "모험가가 겹치지 않음")
	_check(not host.moved and guests.all(func(g: Link) -> bool: return g.moved and g.hero() != "lisha"), "겹쳐서 바뀐 사람은 그것을 앎")
	guests[2].pick("florain")
	_check(await _until(2.0, func() -> bool: return guests[2].hero() == "florain" and host.party.find(guests[2].me)["hero"] == "florain") and not guests[2].moved, "합류하지 않은 모험가로 바꿀 수 있음")
	guests[2].pick("lisha")
	await _until(0.4)
	_check(guests[2].hero() == "florain", "남이 맡은 모험가로는 바꿀 수 없음")
	for i in 3:
		guests[i].here("harbor", Vector3(i, 0, i * 2), 0.0)
	host.here("harbor", Vector3(9, 0, 9), 0.0)
	await _until(0.5)
	for i in 3:
		for j in 3:
			if i != j:
				var seen := guests[i].mate_at(guests[j].me)
				_check(not seen.is_empty() and (seen[0] as Vector3).distance_to(Vector3(j, 0, j * 2)) < 0.02, "손님끼리도 보임")
	var late := await _guest(host, "다섯째", "robin")
	_check(await _until(8.0, func() -> bool: return late.mode == Link.Mode.OFF) and late.problem == Link.REASONS["full"], "다섯째는 못 들어옴: %s" % late.problem)
	_check(host.party.members.size() == 4, "일행은 그대로")
	guests[0].stop()
	_check(await _until(3.0, func() -> bool: return guests[1].party.members.size() == 3 and not guests[1].mates.has(2)), "나간 사람이 모두에게서 사라짐")


## 한쪽으로 0.08초 늦고 100개에 다섯은 잃어버리는 인터넷
func _n_slow() -> void:
	seed(7)
	street.lag = 0.08
	street.loss = 0.05
	var host := await _host()
	var guest := await _guest(host, "먼곳", "louis")
	_check(await _until(12.0, func() -> bool: return guest.mode == Link.Mode.IN), "느린 인터넷에서도 이어짐")
	var worst := 0.0
	var steps := 0
	var last := Vector3.INF
	for i in 180:
		# 1초에 6m로 걷는다
		host.here("harbor", Vector3(i * 0.1, 0, 0), 0.0)
		await _until(1.0 / 60.0)
		var seen := guest.mate_at(1)
		if i > 60 and not seen.is_empty():
			if last != Vector3.INF:
				worst = maxf(worst, (seen[0] as Vector3).distance_to(last))
				steps += 1
			last = seen[0]
	_check(steps > 100 and worst < 0.7, "걷는 모습이 크게 튀지 않음: 가장 큰 걸음 %.2fm" % worst)
	await _until(1.5)
	print("  느린 인터넷의 반응 속도 %sms, 가장 큰 걸음 %.2fm, 지나간 자료 %d개" % [guest.delays.get(2), worst, street.passed])
	_check(int(guest.delays.get(2, 0)) > 120, "반응 속도를 잼")


func _n_break() -> void:
	var host := await _host()
	var guest := await _guest(host, "손님", "bryn")
	_check(await _until(6.0, func() -> bool: return guest.mode == Link.Mode.IN), "이어짐")
	var told: Array = []
	guest.told.connect(func(text: String) -> void: told.append(text))
	street.cut = true
	_check(await _until(14.0, func() -> bool: return guest.mode == Link.Mode.CALLING), "끊긴 것을 앎")
	_check(told.size() == 1, "끊겼다고 알림")
	await _until(3.0)
	street.cut = false
	_check(await _until(12.0, func() -> bool: return guest.mode == Link.Mode.IN), "인터넷이 돌아오면 코드 없이 다시 이어짐")
	_check(host.party.members.size() == 2, "같은 사람이 두 번 들어오지 않음")
	# 손님의 게임이 갑자기 꺼진 경우
	guest._wire.destroy()
	guest._wire = null
	guest._host_peer = null
	_check(await _until(14.0, func() -> bool: return host.party.members.size() == 1), "꺼진 사람은 빠짐")


func _press(app: App, text: String) -> void:
	for button in app.screens.current.buttons:
		if button.text == text and not button.disabled:
			button.pressed.emit()
			return
	_check(false, "단추가 없음: %s" % text)


func _people(app: App) -> Array:
	return app.game.props.map(func(prop: Prop) -> String: return prop.data.get("who", ""))


## 실제 앱의 모집소에서 방을 열고, 친구가 항구에 나타나고, 떠날 때까지
func _n_app() -> void:
	var file := "user://net_test_%d.json" % OS.get_process_id()
	var app: App = (load("res://scenes/app.tscn") as PackedScene).instantiate()
	app.save_path = file
	root.add_child(app)
	await process_frame
	app.save.wipe()
	app.go_harbor()
	await _until(0.2)
	app.open_station("party")
	var screen := app.screens.current as PartyScreen
	_check(screen != null and screen._title != null, "처음 화면에는 이름 쓰는 자리")
	_press(app, "방 바로 입장")
	PartyScreen.board = "아무 말"
	_press(app, "붙여넣기")
	_check(screen._entry.text == "아무 말", "초대 코드 칸에 붙여 넣음")
	_press(app, "입장")
	_check(app.link.problem != "" and screen._note.text == app.link.problem, "코드가 없으면 까닭을 알림")
	screen._typed = ""
	screen.close()
	_check(app.screens.current == screen and screen._title != null and app.link.problem == "", "안쪽 쪽에서는 한 걸음 뒤로")
	# 닉네임을 치는 동안 숫자나 이동 키가 단추를 누르거나 창을 닫지 않는다
	screen._title.text = ""
	screen._title.grab_focus()
	screen._title.edit()
	for letter: String in ["2", "w", "f"]:
		for down: bool in [true, false]:
			var key := InputEventKey.new()
			key.keycode = OS.find_keycode_from_string(letter.to_upper())
			key.physical_keycode = key.keycode
			key.unicode = letter.unicode_at(0) if down else 0
			key.pressed = down
			root.push_input(key)
	_check(screen._title.text == "2wf" and app.screens.current == screen and app.link.mode == Link.Mode.OFF, "닉네임 칸에 글자가 들어감: %s" % screen._title.text)
	screen._title.text = "별지기"
	_press(app, "방 만들기")
	_check(screen._name_edit != null and screen._word_edit != null and screen._name_edit.placeholder_text == "별지기의 방", "방 만들기 쪽")
	_press(app, "숨기기")
	_check(screen._word_edit == null, "숨긴 방에는 비밀번호 칸이 없음")
	_press(app, "3명")
	_press(app, "보스 러시")
	_check(not app.save.rushing, "방을 열기 전에는 정해지지 않음")
	_press(app, "방 열기")
	_check(await _until(4.0, func() -> bool: return app.link.mode == Link.Mode.OPEN), "방이 열림")
	_check(app.save.data["settings"]["name"] == "별지기" and app.link.party.members[0]["name"] == "별지기", "이름을 기억함")
	_check(app.link.party.title == "별지기의 방" and app.link.party.most == 3 and not app.link.party.listed, "정한 대로 열림")
	_check(Contracts.is_rush(app.link.party.contracts) and app.link._about()["rush"], "보스 러시 방으로 열림")
	_press(app, "방 설정")
	_check(screen._room_rush, "방 설정에도 지금의 모드")
	screen._name_edit.text_changed.emit("밤하늘 산책")
	_press(app, "4명")
	_press(app, "보통 탐사")
	_press(app, "바꾸기")
	_check(not app.save.rushing and not Contracts.is_rush(app.link.party.contracts) and not app.link._about()["rush"], "연 뒤에 보통 탐사로 바꿈")
	_check(app.link.party.title == "밤하늘 산책" and app.link.party.most == 4 and app.save.data["settings"]["room_most"] == 4, "연 뒤에도 바꿈")
	_press(app, "초대 코드 복사")
	_check(Invite.read(PartyScreen.board).get("kind") == Invite.Kind.ROOM, "초대 코드가 복사됨")
	var guest := _link()
	_check(guest.join_room(_outside(PartyScreen.board), "별지기", "bryn"), "친구가 코드로 들어옴")
	await _until(4.0, func() -> bool: return guest.code != "")
	PartyScreen.board = _outside(guest.code)
	_press(app, "복사한 답장 코드 넣기")
	guest.here("harbor", Vector3(2, 0, 3), 0.0)
	_check(await _until(6.0, func() -> bool: return guest.mode == Link.Mode.IN), "이어짐")
	_check(guest.party.find(guest.me)["name"] == "별지기 2" and app.link.party.members[0]["name"] == "별지기", "닉네임이 같으면 숫자를 붙임")
	_check("bryn" in _people(app), "모집소를 연 동안 항구는 그대로")
	var home := app.game.host as Home
	_check(await _until(2.0, func() -> bool: return home.mates.shown.has(guest.me)), "화면을 열어 두어도 친구가 보임")
	app.screens.current.close()
	await _until(0.6)
	_check(app.link.mode == Link.Mode.OPEN and not "bryn" in _people(app), "닫아도 방은 그대로, 친구가 조작하는 사람은 자리를 비움")
	_check((home.mates.shown[guest.me]["node"] as Node3D).position.distance_to(Vector3(2, 0, 3)) < 0.02, "친구의 자리")
	_check(guest.mates[1]["place"] == "harbor" and (guest.mate_at(1)[0] as Vector3).distance_to(app.game.hero.position) < 0.05, "내 자리도 친구에게 감")
	# 방장의 계약은 손님에게 곧바로 보이고, 손님은 고칠 수 없다
	app.save.data["stats"]["wins"] = 1
	MetaRules.set_contract(app.save, "hard_labor", 3)
	_check(await _until(2.0, func() -> bool: return Contracts.heat_of(guest.party.contracts) == 3), "방장의 위험도가 손님에게: %s" % guest.party.contracts)
	MetaRules.set_contract(app.save, "hard_labor", 1)
	_check(await _until(2.0, func() -> bool: return Contracts.heat_of(guest.party.contracts) == 1), "고칠 때마다 따라감")
	# 고정한 조력자도 방장의 것이 손님에게 보인다
	app.save.data["bonds"]["lisha"] = Companions.STEPS[7]
	Companions.pin(app.save, "lisha")
	_check(await _until(2.0, func() -> bool: return guest.party.pinned == "lisha"), "방장이 고정한 조력자가 손님에게")
	# 떠날 때는 방장의 컴퓨터에서나 손님의 컴퓨터에서나 방장이 고정한 사람이 나온다. 손님이 고정한 사람은 듣지 않는다
	var other := Save.new("")
	other.data["bonds"]["lisha"] = 40
	other.data["bonds"]["robin"] = 40
	other.data["crew"]["robin"] = true
	other.data["pinned"] = "robin"
	_check(Companions.pinned(other) == "robin", "손님도 혼자 쓰는 고정은 있음")
	var kept: Save = app.save
	var plan: Array = [{"id": app.link.me, "name": "가", "hero": "lisha", "save": Online.outgoing(app.save)}, {"id": 77, "name": "나", "hero": "bryn", "save": Online.outgoing(other)}]
	app.online.roster.assign(plan)
	app.online._seed = 31
	var at_host := app.online._gather()
	var me := app.link.me
	app.link.me = 77
	app.save = other
	var at_guest := app.online._gather()
	app.link.me = me
	app.save = kept
	app.online.roster.clear()
	_check(at_host.pinned == Companions.line_of("lisha") and at_guest.pinned == at_host.pinned and at_guest.helpers == at_host.helpers and at_host.kits.size() == 2, "모두 같은 조력자: %s" % [at_guest.helpers])
	guest.pledge({"hard_labor": 1}, "robin")
	await _until(0.3)
	_check(app.link.party.pinned == "lisha", "손님은 조력자를 고정하지 못함")
	app.link.hosting = false
	app.open_station("talk", {"who": "louis"})
	_check(app.helper_pinned() == "lisha", "손님의 화면은 방장이 고정한 사람을 따름")
	app.screens.current.close()
	app.link.hosting = true
	Companions.pin(app.save, "lisha")
	guest.pledge({"hard_labor": 5})
	await _until(0.3)
	_check(Contracts.heat_of(app.link.party.contracts) == 1, "손님이 보낸 계약은 듣지 않음")
	app.open_station("contracts")
	_check(app.screens.current.buttons.size() > 20, "방장은 고칠 수 있음")
	app.link.hosting = false
	app.screens.current.rebuild()
	_check(app.screens.current.buttons.size() == 1, "손님에게는 닫기만: %d" % app.screens.current.buttons.size())
	app.link.hosting = true
	app.screens.current.close()
	MetaRules.set_contract(app.save, "hard_labor", 0)
	app.link.pick("sirius")
	_check(await _until(2.0, func() -> bool: return app.game.hero.id == "sirius"), "고른 모험가로 바뀜")
	_check(app.save.data["hero"] == "lisha", "혼자 쓰는 모험가는 그대로")
	# 장비 형태는 방에서 고른 모험가의 것이 나오고, 혼자 쓰는 형태는 그대로다
	app.open_station("forms")
	_check(app.screens.current.who() == "sirius", "장비 형태는 지금 고른 모험가의 것")
	app.save.data["forms"][Heroes.ALL["sirius"]["forms"][1]] = 2
	MetaRules.equip_form(app.save, Heroes.ALL["sirius"]["forms"][1])
	_check(app.save.data["form"] == "lisha_basic" and not Loadout.new_run(app.save, 1, "sirius").mods.find("form", Heroes.ALL["sirius"]["forms"][1]).is_empty(), "고른 형태로 떠나고, 혼자 쓰는 형태는 그대로")
	app.screens.current.close()
	home = app.game.host as Home
	app.go_ship()
	_check(await _until(2.0, func() -> bool: return guest.mates[1]["place"] == "ship"), "탐사선으로 옮긴 것도 앎")
	_check((app.game.host as Home).mates.shown.is_empty(), "다른 곳에 있는 친구는 안 보임")
	guest.here("ship", Vector3(1, 0, 1), 0.0)
	_check(await _until(2.0, func() -> bool: return (app.game.host as Home).mates.shown.size() == 1), "친구가 따라오면 보임")
	app.open_station("party")
	var go := func() -> Array: return app.screens.current.buttons.filter(func(b: Button) -> bool: return b.text.begins_with("함께 출발"))
	_check(go.call().size() == 1 and go.call()[0].disabled, "친구가 준비하기 전에는 출발할 수 없음")
	guest.set_ready(true)
	_check(await _until(2.0, func() -> bool: return not go.call()[0].disabled), "친구가 준비하면 방장이 출발할 수 있음")
	await _until(1.2)
	app.start_run(3)
	_check(await _until(2.0, func() -> bool: return guest.mates[1]["place"] == ""), "혼자 탐사를 떠나도 이어져 있음")
	_check(app.game.hero.id == "lisha", "혼자 하는 탐사는 내 모험가로")
	_check(not app.link.party.can_start() and not app.online.active(), "혼자 떠난 것은 함께 떠난 것이 아님")
	app.run.over = true
	app.go_harbor()
	app.open_station("party")
	_press(app, "방 닫기")
	_check(await _until(2.0, func() -> bool: return guest.mode == Link.Mode.OFF), "방을 닫으면 친구도 앎")
	app.screens.current.close()
	_check(await _until(2.0, func() -> bool: return app.game.hero.id == "lisha" and "bryn" in _people(app)), "방을 닫으면 원래대로")
	root.remove_child(app)
	app.queue_free()
	await process_frame
	for end: String in ["", ".bak"]:
		if FileAccess.file_exists(file + end):
			DirAccess.remove_absolute(file + end)


## 이상한 자료를 보내도 멈추거나 바뀌지 않는다
func _n_junk() -> void:
	var host := await _host()
	var guest := await _guest(host, "손님", "bryn")
	await _until(6.0, func() -> bool: return guest.mode == Link.Mode.IN)
	var before := host.party.to_dict()
	var bad: Array = [["pick", 3], ["pick", "없는사람"], ["ready", "네"], ["hello", {}], ["party", {}], [1, 2], "글", {"a": 1}, null, ["in", 1], ["pick", "lisha"]]
	for what: Variant in bad:
		guest._push(guest._host_peer, 0, var_to_bytes(what), ENetPacketPeer.FLAG_RELIABLE)
		host._push(host._guests[2], 0, var_to_bytes(what), ENetPacketPeer.FLAG_RELIABLE) if not what is Array or what[0] is int or what[0] in ["party", "hello", "pick"] else null
	seed(3)
	for i in 200:
		var data := PackedByteArray()
		for j in randi() % 40 + 1:
			data.append(randi() & 0xff)
		guest._push(guest._host_peer, i % 2, data, ENetPacketPeer.FLAG_RELIABLE)
		host._push(host._guests[2], i % 2, data, ENetPacketPeer.FLAG_RELIABLE)
	var big := PackedByteArray()
	big.resize(20000)
	guest._push(guest._host_peer, 0, big, ENetPacketPeer.FLAG_RELIABLE)
	await _until(1.0)
	_check(host.party.to_dict() == before and guest.mode == Link.Mode.IN and guest.party.to_dict() == before, "이상한 자료는 무시")
	for text: String in ["", "   ", "\n\t", "가나다라마바사아자차카타파하"]:
		_check(Link.clean(text).length() in range(1, Party.NAME_LENGTH + 1), "이름 다듬기")


# --- 까다로운 인터넷 ---

## 이 사람들의 공유기는 상대마다 바깥 포트가 다르다. 문 여러 개를 열어 둔 것도 그 집의 것이다
func _behind_hard(people: Array) -> void:
	Link.servers = [["127.0.0.1", street.port(0)], ["127.0.0.1", street.port(1)]]
	street.hard = func(inside: int) -> bool:
		for link: Link in people:
			if link._port == inside or link._bursts.any(func(burst: Burst) -> bool: return inside in burst.ports()) or link.get_meta("ports", []).has(inside):
				return true
			# 맞은 문은 닫히고 그 자리에 연결이 열린다
			for burst in link._bursts:
				link.set_meta("ports", burst.ports())
		return false


func _n_spray() -> void:
	# 손님 쪽이 까다롭다
	var guest := _link()
	_behind_hard([guest])
	var host := await _host()
	_check(not Invite.read(host.code)["hard"], "방장은 쉬운 인터넷")
	_check(guest.join_room(_outside(host.code), "손님", "bryn"), "초대 코드를 받음")
	_check(await _until(4.0, func() -> bool: return guest.code != ""), "답장 코드가 나옴")
	_check(Invite.read(guest.code)["hard"], "손님은 까다로운 인터넷")
	await _until(1.5)
	_check(guest.mode == Link.Mode.CALLING, "그냥은 이어지지 않음")
	_check(host.let_in(_outside(guest.code)), "답장 코드를 받음")
	var start := Time.get_ticks_msec()
	_check(await _until(25.0, func() -> bool: return guest.mode == Link.Mode.IN), "문을 여러 개 열어 이어짐")
	print("  손님이 까다로울 때 %.1f초" % ((Time.get_ticks_msec() - start) / 1000.0))
	await _until(1.0)
	_check(host._sprays.is_empty() and guest._bursts.is_empty(), "찾은 뒤에는 그만 두드림")
	host.here("harbor", Vector3(1, 0, 1), 0.0)
	_check(await _until(1.0, func() -> bool: return not guest.mate_at(1).is_empty()), "이어진 길로 주고받음")
	for link in links:
		link.stop()
	await _until(0.3)
	# 방장 쪽이 까다롭다. 손님은 저마다 다른 문으로 이어진다
	var far := _link()
	_behind_hard([far])
	far.open_room("방장", "lisha")
	_check(await _until(4.0, func() -> bool: return far.mode == Link.Mode.OPEN), "방이 열림")
	_check(Invite.read(far.code)["hard"], "방장이 까다로운 인터넷")
	for i in 2:
		var mate := _link()
		_check(mate.join_room(_outside(far.code), "친구 %d" % i, ["robin", "louis"][i]), "초대 코드를 받음")
		_check(await _until(4.0, func() -> bool: return mate.code != ""), "답장 코드가 나옴")
		_check(far.let_in(_outside(mate.code)), "답장 코드를 받음")
		start = Time.get_ticks_msec()
		_check(await _until(25.0, func() -> bool: return mate.mode == Link.Mode.IN), "방장이 까다로워도 이어짐")
		print("  방장이 까다로울 때 %.1f초" % ((Time.get_ticks_msec() - start) / 1000.0))
	_check(await _until(2.0, func() -> bool: return far.party.members.size() == 3 and links[-1].party.members.size() == 3), "세 사람이 모임")
	_check(far._more.size() == 2, "손님마다 다른 길 (%d)" % far._more.size())
	var said: Array = []
	far.streamed.connect(func(id: int, data: PackedByteArray) -> void: said.append([id, data[0]]))
	links[-1].stream(1, PackedByteArray([7]))
	links[-2].stream(1, PackedByteArray([8]))
	_check(await _until(1.0, func() -> bool: return said.size() == 2), "두 길 모두로 들음 %s" % [said])


# --- 공유기에 부탁하기 ---

## 이 컴퓨터 안의 가짜 공유기. 진짜 공유기에는 아무것도 보내지 않는다
class FakeRouter extends RefCounted:
	var server := TCPServer.new()
	var opened: Dictionary = {}
	var taken: int = 0
	var forever: bool = false
	var talks: Array = []

	func _init() -> void:
		server.listen(0, "127.0.0.1")

	func find() -> UPNP:
		var out := UPNP.new()
		var gate := UPNPDevice.new()
		gate.igd_control_url = "http://127.0.0.1:%d/ctl" % server.get_local_port()
		gate.igd_service_type = "urn:schemas-upnp-org:service:WANIPConnection:1"
		gate.igd_our_addr = "127.0.0.1"
		gate.igd_status = UPNPDevice.IGD_STATUS_OK
		out.add_device(gate)
		return out

	func tick() -> void:
		while server.is_connection_available():
			talks.append([server.take_connection(), ""])
		for talk: Array in talks:
			var peer: StreamPeerTCP = talk[0]
			peer.poll()
			if peer.get_status() != StreamPeerTCP.STATUS_CONNECTED:
				continue
			if peer.get_available_bytes() > 0:
				talk[1] += peer.get_utf8_string(peer.get_available_bytes())
			if talk[1].contains("</s:Envelope>") or talk[1].contains("</SOAP-ENV:Envelope>"):
				var body := answer(talk[1])
				peer.put_data(("HTTP/1.1 %s\r\nContent-Type: text/xml\r\nContent-Length: %d\r\nConnection: close\r\n\r\n%s" % ["500 Error" if body.contains("errorCode") else "200 OK", body.length(), body]).to_utf8_buffer())
				talk[1] = ""

	func _value(text: String, title: String) -> String:
		return text.get_slice("<%s>" % title, 1).get_slice("</", 0)

	func answer(text: String) -> String:
		var inner := ""
		if text.contains(":AddPortMapping"):
			var port := int(_value(text, "NewExternalPort"))
			var lease := int(_value(text, "NewLeaseDuration"))
			if port == taken:
				inner = "<s:Fault><detail><UPnPError><errorCode>718</errorCode></UPnPError></detail></s:Fault>"
			elif forever and lease != 0:
				inner = "<s:Fault><detail><UPnPError><errorCode>725</errorCode></UPnPError></detail></s:Fault>"
			else:
				opened[port] = [int(_value(text, "NewInternalPort")), _value(text, "NewProtocol")]
				inner = "<u:AddPortMappingResponse xmlns:u=\"urn:schemas-upnp-org:service:WANIPConnection:1\"/>"
		elif text.contains(":GetExternalIPAddress"):
			inner = "<u:GetExternalIPAddressResponse xmlns:u=\"urn:schemas-upnp-org:service:WANIPConnection:1\"><NewExternalIPAddress>127.0.0.1</NewExternalIPAddress></u:GetExternalIPAddressResponse>"
		elif text.contains(":DeletePortMapping"):
			opened.erase(int(_value(text, "NewExternalPort")))
			inner = "<u:DeletePortMappingResponse xmlns:u=\"urn:schemas-upnp-org:service:WANIPConnection:1\"/>"
		return "<?xml version=\"1.0\"?><s:Envelope xmlns:s=\"http://schemas.xmlsoap.org/soap/envelope/\"><s:Body>%s</s:Body></s:Envelope>" % inner


func _n_router() -> void:
	for forever: bool in [false, true]:
		var box := FakeRouter.new()
		box.forever = forever
		Router.finder = box.find
		var host := _link()
		_behind_hard([host])
		host.open_room("방장", "lisha")
		if forever:
			box.taken = host._port
		_check(await _until(8.0, func() -> bool:
			box.tick()
			return host.mode == Link.Mode.OPEN), "방이 열림")
		var got := Invite.read(host.code)
		_check(box.opened.size() == 1 and box.opened.values()[0] == [host._port, "UDP"], "공유기에 문이 하나 열림 %s" % [box.opened])
		_check(not got["hard"] and got["spots"][0] == ["127.0.0.1", box.opened.keys()[0]], "그 문이 코드의 맨 앞에 들어감")
		_check((box.opened.keys()[0] == host._port) != forever, "쓰고 있는 번호면 다른 번호로")
		_check(host.warning == "", "까다로운 인터넷이라는 말이 없음")
		host.stop()
		_check(await _until(5.0, func() -> bool:
			box.tick()
			return box.opened.is_empty()), "방을 닫으면 문도 닫힘")
		box.server.stop()
	# 답이 없는 공유기: 조금만 기다리고 하던 대로 한다
	Router.finder = func() -> UPNP: return null
	var plain := _link()
	Link.servers = [["127.0.0.1", street.port()]]
	street.hard = Callable()
	plain.open_room("방장", "lisha")
	_check(await _until(4.0, func() -> bool: return plain.mode == Link.Mode.OPEN) and Invite.read(plain.code)["spots"].size() >= 1, "공유기가 답하지 않아도 방이 열림")
	Router.finder = Callable()
