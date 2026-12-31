class_name Online
extends Node
## 인터넷으로 함께하는 탐사의 진행. 기획은 studio/design/multiplayer.md
## 방장은 1초에 60번 모두의 입력을 모아 묶음을 만들어 나눠 준다. 모든 컴퓨터가 같은 묶음을 같은 차례로 계산(SharedRun)하므로 같은 판이 된다.
## 묶음은 받은 사람이 받았다고 할 때까지 되풀이해 보내서, 조금 잃어버려도 멈추지 않는다. 상점에서 산 것 같은 '일'은 묶음에 담겨 온다

## WAITING: 탐사 중인 방에 늦게 들어와 보상을 고르며 기다린다(net/catch_up.gd)
enum Step { IDLE, PACKING, LOADING, RUNNING, ENDING, WAITING }

## 아래의 시간은 모두 틱(1/60초)이다
const PACK_TIME := 60 * 12
const LOAD_TIME := 60 * 90
## 소식이 없으면 멈춰 기다리고, 그래도 없으면 빼고 간다
const SILENT := 90
const GIVE_UP := 60 * 30
## 이만큼 뒤처진 사람은 기다려 준다
const BEHIND := 120
const MARK_EVERY := 60
const SLACK_EVERY := 120
const SLACK_MAX := 8
const PACKET := 1100
const SENT_MAX := 60
## 고쳐 보낸 뒤 이만큼은 다시 견주지 않는다(받은 사람이 아직 옛 판을 계산하고 있다). 묶음을 풀 때의 가장 큰 크기
const MEND_REST := 60 * 4
const MEND_MOST := 16 * 1024 * 1024
## 쌓인 것이 이만큼(틱) 내내 남으면 쓸데없이 기다리는 것이니 줄인다. 줄이자마자 모자라면 갑절씩 오래 지켜보고, 오래 괜찮으면 도로 짧게 본다
const CALM := 30
const CALM_MAX := 60 * 30
const CALM_BACK := 60 * 20
## 방장이 손님의 입력이 쌓였는지 지켜보는 틱
const QUEUE_WATCH := 20
## 한 탐사의 명단에 오를 수 있는 수. 나간 사람의 자리 번호는 다시 쓰지 않는다
const ROSTER_MAX := 24

var app: App
var link: Link
var step: Step = Step.IDLE
var shared: SharedRun = null
## [{id, name, hero, save}]. 차례가 자리 번호다
var roster: Array = []
## 화면에 보여 줄 말. 기다리는 까닭
var notice: String = ""
var _seed: int = 0
var _time: int = 0
var _hold: HoldSkip = null
var _hold_key: String = ""
## 장면 → 건너뛰기로 한 사람들
var _skips: Dictionary = {}
## 내 화면에 보여 준 질문의 번호와 그 화면
var _shown: int = 0
var _screen: Screen = null

## 늦게 온 사람들: 방장이 맡는 일, 모두가 받아 둔 짐, 내가 늦게 왔을 때의 화면
var late: LateHost
var arrivals: Dictionary = {}
var catching: CatchUp = null

# 방장
var _saves: Dictionary = {}
var _loaded: Dictionary = {}
var _frames: Array[PackedByteArray] = []
var _orders: Array = []
## 번호 → {ack, got, queue[[보낼 때 보던 틱, 입력]], last, silent, lag, sent, bulk, apart}
var _guests: Dictionary = {}
var _marks: Dictionary = {}

# 손님
var _inbox: Dictionary = {}
var _top: int = 0
var _sent: Array = []
var _seq: int = 1
var _mark: Array = [0, 0]
var _low: int = 1 << 20
var _low_long: int = 1 << 20
var _extra: int = 0
var _still: int = 0
## 지켜본 틱 수, 지켜볼 틱 수, 마지막으로 줄인 뒤와 마지막으로 모자란 뒤 지난 틱 수
var _calm: int = 0
var _calm_need: int = CALM
var _cut_ago: int = CALM_MAX
var _dry_ago: int = 0
## 시험용: 끄면 늘 한 묶음을 남겨 두던 예전처럼 한다
static var lean: bool = true
var _truths: Array = []
var _room: Dictionary = {}

## 시험용: 이 틱에 내 판을 일부러 어긋나게 한다. 내 입력 대신 쓸 것. 방장이 이만큼만 진행한다
static var break_at: int = -1
static var break_again: bool = false
static var pilot: Callable = Callable()
static var stop_at: int = -1


func _init(owner_app: App) -> void:
	app = owner_app
	link = app.link
	late = LateHost.new(self)
	link.heard.connect(_hear)
	link.streamed.connect(_stream)
	link.dropped.connect(_dropped)
	link.back.connect(_back)


func active() -> bool:
	return step != Step.IDLE


func mine() -> int:
	return number(link.me)


## 일행의 번호 → 자리 번호
func number(id: int) -> int:
	for i in roster.size():
		if roster[i]["id"] == id:
			return i
	return -1


# --- 떠나기 ---

## 방장이 모두를 데리고 떠난다
func begin() -> void:
	if step != Step.IDLE or not link.hosting or not link.party.can_start():
		return
	_reset()
	step = Step.PACKING
	link.playing = true
	_saves[link.me] = _share()
	link.send("start", 0)
	# 혼자 먼저 떠나면 기다릴 답이 없다
	_pack_ready()


func _reset() -> void:
	shared = null
	roster = []
	notice = ""
	_time = 0
	_hold = null
	_hold_key = ""
	_shown = 0
	_screen = null
	_top = 0
	_seq = 1
	_mark = [0, 0]
	_low = 1 << 20
	_low_long = 1 << 20
	_extra = 0
	_still = 0
	_calm = 0
	_cut_ago = CALM_MAX
	_dry_ago = 0
	_calm_need = CALM
	_room = {}
	catching = null
	for table: Dictionary in [arrivals, late.people, _skips, _saves, _loaded, _guests, _marks, _inbox]:
		table.clear()
	for list: Array in [_orders, _sent, _truths]:
		list.clear()
	_frames.clear()


## 남에게 보내는 내 성장 기록. 이어하던 판, 키, 닉네임, 화면 설정은 보내지 않는다
static func outgoing(save: Save) -> Dictionary:
	var out := save.data.duplicate(true)
	out["run"] = null
	out["contracts"] = save.pledged().duplicate()
	out["pinned"] = Companions.pinned(save)
	out["settings"] = {}
	for key in Save.RULES:
		out["settings"][key] = save.rule(key)
	return out


## 떠날 때의 규칙으로 굳혀서 보낸다
func _share() -> Dictionary:
	app.save.fixed = {}
	for key in Save.RULES:
		app.save.fixed[key] = app.save.data["settings"][key]
	return outgoing(app.save)


## 남이 보낸 성장 기록. 아는 칸에서 모양이 맞는 것만 받고, 파일에는 쓰지 않는다
static func incoming(value: Variant) -> Save:
	var out := Save.new("")
	out.locked = true
	if value is Dictionary:
		for key: String in out.data:
			if key in ["settings", "run"] or typeof(value.get(key)) != typeof(out.data[key]):
				continue
			out.data[key] = Save._fill(value[key], out.data[key]) if out.data[key] is Dictionary else value[key]
		if value.get("settings") is Dictionary:
			for key in Save.RULES:
				if value["settings"].get(key) is bool:
					out.data["settings"][key] = value["settings"][key]
	return out


func _pack_ready() -> void:
	if not link.party.members.all(func(member: Dictionary) -> bool: return _saves.has(member["id"])):
		return
	var out: Array = []
	for member in link.party.members:
		out.append({"id": member["id"], "name": member["name"], "hero": member["hero"], "save": _saves[member["id"]]})
	var plan := {"seed": int(randi()) + 1, "roster": out}
	link.send("go", plan)
	_set_off(plan)


static func _sound(plan: Variant, most: int = Party.MOST) -> bool:
	if not plan is Dictionary or not plan.get("seed") is int or not plan.get("roster") is Array or plan["roster"].size() > most:
		return false
	return plan["roster"].all(func(item: Variant) -> bool:
		return item is Dictionary and item.get("id") is int and item.get("name") is String and item.get("hero") is String and Heroes.ALL.has(item["hero"]) and item.get("save") is Dictionary)


## 출항 장면은 저마다의 화면에서 보고, 끝나면 App.start_run이 open을 부른다
func _set_off(plan: Dictionary) -> void:
	roster = plan["roster"]
	_seed = plan["seed"]
	step = Step.LOADING
	_time = 0
	for item: Dictionary in roster:
		if item["id"] != link.me:
			_guests[item["id"]] = blank_guest()
	link.here("", Vector3.ZERO, 0.0)
	app.screens.close()
	app.depart()


static func blank_guest() -> Dictionary:
	return {"ack": 0, "got": 0, "queue": [], "last": PackedByteArray(), "silent": 0, "lag": 0.0, "sent": 0, "bulk": 0, "apart": false, "away": false, "seq": 0, "least": 99, "trim": false}


func open() -> void:
	_take_over(_gather(), {})
	if link.hosting:
		_loaded[link.me] = true
	else:
		link.send("loaded", 0)
		notice = "다른 사람을 기다리는 중"


## 명단의 모두가 함께하는 탐사 하나. 저마다의 컴퓨터에서 똑같이 만들어진다
func _gather() -> RunState:
	var state: RunState = null
	# 모두 방장의 위험 항로 계약을 따르고, 방장이 고정한 조력자와 함께 간다
	var pledged: Variant = null
	var vow := ""
	if not roster.is_empty():
		pledged = Contracts.sound(app.save.pledged() if roster[0]["id"] == link.me else roster[0]["save"].get("contracts"))
		vow = Companions.sound_pin(roster[0]["save"].get("pinned"))
	for item: Dictionary in roster:
		var save := app.save if item["id"] == link.me else incoming(item["save"])
		var made := Loadout.new_run(save, _seed, item["hero"], pledged, vow)
		made.kit.name = item["name"]
		if state == null:
			state = made
		else:
			state.add(made.kit)
	return state


func _take_over(state: RunState, from: Dictionary) -> void:
	if shared != null:
		shared.run.net = null
	var director := RunDirector.new(state, state.kits[0].save, app.screens)
	shared = SharedRun.new(director, mine(), from)
	shared.wanted.connect(_order)
	shared.moving.connect(_moving)
	shared.arrived.connect(_arrived)
	shared.arrivals = arrivals
	shared.joining.connect(_seat_late)
	shared.parted.connect(late.keep)
	shared.skipped.connect(func(index: int) -> void: _vote(_hold_key, roster[index]["id"]))
	app.open_shared(director)


## 그만두고 나간다. 방도 함께 떠난다
func leave() -> void:
	if step == Step.IDLE:
		return
	step = Step.IDLE
	notice = ""
	catching = null
	_part()
	link.stop()


func _part() -> void:
	if shared != null and shared.run != null:
		shared.run.net = null
	shared = null


## 떠나지 못했다
func _call_off(why: String) -> void:
	var was := step
	step = Step.IDLE
	notice = ""
	catching = null
	link.told.emit(why)
	if link.hosting:
		link.send("stop", 0)
	link.rest()
	if was != Step.PACKING:
		_part()
		app.go_ship()


# --- 중도 참여 ---

## 탐사 중인 방에 들어와 [합류하기]를 눌렀다
func join_late() -> void:
	if step != Step.IDLE or link.hosting or not link.together() or not link.party.running or app.game == null or not app.game.host is Home:
		return
	_reset()
	step = Step.WAITING
	link.playing = true
	notice = "일행의 소식을 기다리는 중"
	link.send("late", _share())


## 늦게 온 사람의 짐을 받아 둔다. 모두 같은 저장의 사본을 쓴다
func meet(item: Dictionary) -> void:
	var known := item.duplicate(true)
	known["book"] = incoming(item["save"])
	known["seat"] = number(item["id"])
	arrivals[[item["id"], item["count"]]] = known


## 모든 컴퓨터에서 같은 틱에 명단에 오르므로 자리 번호도 같다
func _seat_late(item: Dictionary) -> void:
	if number(item["id"]) < 0:
		roster.append({"id": item["id"], "name": item["name"], "hero": item["hero"], "save": item["save"]})
	item["seat"] = number(item["id"])


static func _sound_item(item: Variant) -> bool:
	return item is Dictionary and item.get("id") is int and item.get("name") is String and Heroes.ALL.has(item.get("hero")) and item.get("save") is Dictionary and item.get("kit") is Dictionary and item.get("count") is int


## 늦게 온 나에게 새 구역의 처음이 왔다. 거기서부터 함께 계산한다
func _board(value: Variant) -> void:
	if step != Step.WAITING or not value is Dictionary or not _sound(value, ROSTER_MAX) or not value.get("room") is Dictionary or not value["room"].get("tick") is int:
		return
	roster = value["roster"]
	_seed = value["seed"]
	var from: Dictionary = value["room"]
	var state := RunState.from_dict(from["state"])
	for i in state.kits.size():
		var item: Dictionary = roster[from["numbers"][i]]
		state.kits[i].save = app.save if item["id"] == link.me else incoming(item["save"])
		state.kits[i].name = item["name"]
	_top = from["tick"]
	_mark = [0, 0]
	_shown = 0
	catching = null
	notice = ""
	step = Step.RUNNING
	link.here("", Vector3.ZERO, 0.0)
	_take_over(state, from)
	# 카페와 정비대에서 준비한 것은 이 탐사에 썼다
	app.save.data["cafe"] = {"brew": "", "kit": ""}
	app.save.data["bench"].erase(link.hero())


# --- 장면 건너뛰기 ---

## 모두의 표가 모여야 넘어가는 장면
func watch(hold: HoldSkip, key: String = "") -> void:
	_hold = hold
	_hold_key = key if key != "" else "room%d" % app.run.state.visited
	hold.voted.connect(func(_who: int) -> void: link_vote(_hold_key))
	for id: int in _skips.get(_hold_key, {}):
		hold.vote(id)


func link_vote(key: String) -> void:
	_vote(key, link.me)
	link.send("skip", [key, link.me])


func _vote(key: String, id: int) -> void:
	_skips.get_or_add(key, {})[id] = true
	if is_instance_valid(_hold) and _hold_key == key:
		_hold.vote(id)


# --- 듣기 ---

func _hear(id: int, what: String, value: Variant) -> void:
	if link.hosting and what in ["late", "kit", "knows"]:
		late.hear(id, what, value)
		return
	if what == "skip" and value is Array and value.size() == 2 and value[0] is String and value[1] is int:
		if link.hosting:
			value[1] = id
			link.send("skip", value)
		if value[1] != link.me:
			_vote(value[0], value[1])
		return
	if link.hosting:
		match what:
			"save":
				if step == Step.PACKING and value is Dictionary:
					_saves[id] = value
					_pack_ready()
			"busy":
				if step == Step.PACKING:
					_call_off("%s 님이 아직 항구나 탐사선에 있지 않습니다." % link.party.find(id).get("name", ""))
			"loaded":
				_loaded[id] = true
				# 벌써 도착한 사람은 출항 장면을 더 보지 않는다
				link.send("skip", ["launch", id])
				_vote("launch", id)
			"do":
				if step in [Step.LOADING, Step.RUNNING] and _allowed(value) and number(id) >= 0:
					_orders.append([number(id)] + value)
		return
	match what:
		"start":
			if step == Step.ENDING:
				_finish()
			if step != Step.IDLE:
				return
			if app.game == null or not app.game.host is Home:
				link.send("busy", 0)
				return
			_reset()
			step = Step.PACKING
			link.playing = true
			link.send("save", _share())
		"go":
			if step == Step.PACKING and _sound(value):
				_set_off(value)
		"stop":
			if step in [Step.PACKING, Step.LOADING]:
				_call_off("방장이 출발을 멈췄습니다.")
		"catch":
			if step == Step.WAITING and catching == null and CatchUp.sound(value):
				notice = ""
				catching = CatchUp.new(self)
				catching.start(value)
		"more":
			if catching != null and value is Dictionary:
				catching.more(value)
		"board":
			_board(value)
		"late_off":
			if step == Step.WAITING:
				_finish()
				app.go_ship()
				link.told.emit("탐사가 끝났습니다. 다음 탐사에 함께 떠날 수 있습니다.")
		"newcomer":
			if step == Step.RUNNING and _sound_item(value):
				meet(value)
				link.send("knows", [value["id"], value["count"]])
		"truth":
			if value is Dictionary and value.get("tick") is int:
				_truths.append(value)
		"room":
			if value is Dictionary and value.get("tick") is int:
				_room = value


## 손님이 시킬 수 있는 일
static func _allowed(value: Variant) -> bool:
	if not value is Array or value.is_empty():
		return false
	match value[0]:
		"answer":
			return value.size() == 4 and value[1] is int and value[2] is String and value[3] is int
		"ready", "tale":
			return value.size() == 1
		"goal":
			return value.size() == 2 and value[1] is int
		"home":
			return value.size() == 2 and value[1] is bool
		"keepsake":
			return value.size() == 2 and value[1] is String
	return false


func _order(what: Array) -> void:
	if step == Step.IDLE:
		return
	if link.hosting:
		_orders.append([mine()] + what)
	else:
		link.send("do", what)


func _dropped(id: int) -> void:
	if step == Step.IDLE:
		return
	if not link.hosting:
		# 방장이 방을 닫았다
		_cut()
	elif step == Step.PACKING:
		_call_off("함께 떠나려던 사람이 나가서 출발을 멈췄습니다.")
	elif link.party.find(id).is_empty():
		late.people.erase(id)
		_gone(id)


func _back(id: int) -> void:
	if _guests.has(id):
		_guests[id]["silent"] = 0
		_guests[id]["sent"] = _guests[id]["ack"]


## 연결은 그대로 두고 판의 자리만 치운다. 게임을 다시 켜고 돌아온 사람이다
func vacate(id: int) -> void:
	_guests[id]["away"] = true
	link.past[link._seen_tokens.get(id, 0)] = roster[number(id)]["hero"]
	link.party.find(id)["back"] = true
	_orders.append([number(id), "gone"])


## 이제 기다리지 않는다
func _gone(id: int) -> void:
	if not _guests.has(id) or _guests[id]["away"]:
		return
	_guests[id]["away"] = true
	link.past[link._seen_tokens.get(id, 0)] = roster[number(id)]["hero"]
	_orders.append([number(id), "gone"])
	if not link.party.find(id).is_empty():
		link.drop(id)


## 방장이 사라졌다. 받아 둔 데까지 계산하고, 거기까지 얻은 것을 가지고 돌아온다
func _cut() -> void:
	if step == Step.RUNNING and shared != null:
		shared.sight.rest()
		while _inbox.has(shared.count) and not shared.over and not shared.run.over:
			_apply()
		if not shared.run.over:
			shared.run.finished(false)
		_finish()
	else:
		var was := step
		_finish()
		if was in [Step.LOADING, Step.WAITING]:
			app.go_ship()


func _finish() -> void:
	if link.hosting:
		late.finish()
	step = Step.IDLE
	app.save.fixed = {}
	catching = null
	notice = ""
	_part()
	link.rest()


# --- 한 틱 ---

func _physics_process(_delta: float) -> void:
	if step == Step.IDLE:
		# 방장이 위험 항로 계약이나 고정한 조력자를 고치면 일행의 화면에도 곧바로 보인다
		if link.hosting and Engine.get_physics_frames() % 10 == 0:
			link.pledge(Contracts.sound(app.save.pledged()), Companions.pinned(app.save))
		return
	link.pump()
	_time += 1
	if link.hosting:
		link.open_late = late.open()
		if shared != null:
			link.stage = [shared.run.state.region, shared.run.state.number]
	match step:
		Step.WAITING:
			if catching != null:
				catching.tick()
		Step.PACKING:
			if _time > PACK_TIME:
				_call_off("답이 없는 사람이 있어 출발하지 못했습니다.")
		Step.LOADING:
			if link.hosting and _loaded.has(link.me):
				_wait_load()
			elif not link.hosting and _time > LOAD_TIME + GIVE_UP:
				_cut()
			elif not link.hosting and shared != null and (_inbox.has(0) or not _room.is_empty()):
				step = Step.RUNNING
				notice = ""
		Step.RUNNING, Step.ENDING:
			if link.hosting:
				_host_tick()
			else:
				_guest_tick()
	link.flush()


func _wait_load() -> void:
	var late: PackedStringArray = []
	for id: int in _guests:
		if not _loaded.has(id) and not _guests[id]["away"]:
			if _time > LOAD_TIME:
				_gone(id)
			else:
				late.append(roster[number(id)]["name"])
	notice = "%s 님을 기다리는 중" % ", ".join(late) if not late.is_empty() else ""
	if late.is_empty():
		step = Step.RUNNING


func _my_input() -> PackedByteArray:
	if pilot.is_valid():
		return pilot.call()
	var keys := shared.keys
	if app.game != null and app.run == shared.run:
		app.game.aim(keys)
	var out := keys.pack()
	keys.end_tick()
	return out


func _host_tick() -> void:
	if step == Step.RUNNING:
		var bytes := _make() if _may_go() else PackedByteArray()
		# 계산은 몇 ms가 걸린다. 손님이 기다리지 않게 묶음부터 보낸다
		_feed_all()
		if not bytes.is_empty():
			_step_run(bytes)
		late.tick()
		_present()
		if shared.over or shared.run.over:
			step = Step.ENDING
			_time = 0
			notice = ""
	else:
		_feed_all()
	if step == Step.ENDING:
		var all := true
		for id: int in _guests:
			all = all and (_guests[id]["away"] or _guests[id]["ack"] >= _frames.size())
		if all or _time > 60 * 15:
			_finish()


func _feed_all() -> void:
	for id: int in _guests:
		if not _guests[id]["away"]:
			_guests[id]["silent"] += 1
			_feed(id)
	link.flush()


## 모두가 따라오고 있는가. 끊겼거나 많이 뒤처진 사람은 기다린다
func _may_go() -> bool:
	notice = ""
	for id: int in _guests:
		var guest: Dictionary = _guests[id]
		if guest["away"]:
			continue
		var silent: int = guest["silent"]
		if silent > GIVE_UP:
			_gone(id)
		elif silent > SILENT:
			@warning_ignore("integer_division")
			notice = "%s 님과 다시 이어지기를 기다리는 중  %d초" % [roster[number(id)]["name"], maxi(GIVE_UP - silent, 0) / 60 + 1]
		elif _frames.size() - guest["ack"] > BEHIND:
			notice = "%s 님을 기다리는 중" % roster[number(id)]["name"]
	return notice == "" and (stop_at < 0 or _frames.size() < stop_at)


func _make() -> PackedByteArray:
	var inputs: Array = []
	var seqs := PackedByteArray()
	for i in roster.size():
		var id: int = roster[i]["id"]
		# 명단에는 올랐지만 아직 들어서지 않은 사람은 가만히 있는 것으로 친다
		var guest: Dictionary = _guests.get(id, {})
		inputs.append(_my_input() if id == link.me else (_next_input(guest) if not guest.is_empty() else _still_input()))
		seqs.append(0 if id == link.me else int(guest.get("seq", 0)) & 255)
	if _frames.size() % SLACK_EVERY == 0:
		for id: int in _guests:
			var guest: Dictionary = _guests[id]
			var who := shared.seat_at(number(id))
			var want := clampi(roundi(guest["lag"]), 0, SLACK_MAX)
			if who != null and not guest["away"] and absi(want - roundi(who.slack / SharedRun.DELTA)) >= 2:
				_orders.append([number(id), "slack", want])
	var bytes := encode(inputs, _orders, seqs)
	_orders.clear()
	_frames.append(bytes)
	return bytes


static func _still_input() -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(PlayerInput.PACKED)
	return out


## 손님의 다음 입력. 아직 안 왔으면 누르고 있던 대로 두고, 밀렸으면 둘을 하나로 합친다
func _next_input(guest: Dictionary) -> PackedByteArray:
	var queue: Array = guest["queue"]
	if queue.is_empty():
		var held: PackedByteArray = guest["last"].duplicate()
		if held.is_empty():
			held.resize(PlayerInput.PACKED)
		held.encode_u16(2, 0)
		return held
	var item: Array = queue.pop_front()
	# 늘 남아 있는 만큼은 쓸데없이 늦는 것이다. 지켜보다가 하나씩 줄인다
	guest["least"] = mini(guest["least"], queue.size())
	if _frames.size() % (QUEUE_WATCH if lean else 60) == 0:
		guest["trim"] = guest["least"] > 0
		guest["least"] = 99
	if queue.size() > 5 or (guest["trim"] and not queue.is_empty()):
		guest["trim"] = false
		var more: Array = queue.pop_front()
		var both: PackedByteArray = more[1].duplicate()
		both.encode_u16(2, both.decode_u16(2) | (item[1] as PackedByteArray).decode_u16(2))
		item = [more[0], both, more[2]]
	guest["lag"] = lerpf(guest["lag"], _frames.size() - item[0], 0.05)
	guest["last"] = item[1]
	guest["seq"] = item[2]
	return item[1]


func _step_run(bytes: PackedByteArray) -> void:
	var frame := decode(bytes)
	if not link.hosting:
		shared.sight.taken(frame["seqs"][shared.mine])
	shared.advance(frame)
	if shared.count == break_at:
		break_at = break_at if break_again else -1
		shared.game.fight_rng.randi()
		shared.game.me.hero.position += Vector3(0.4, 0, 0)
	if shared.count % MARK_EVERY == 0:
		_marks[shared.count] = shared.mark()
		_mark = [shared.count, _marks[shared.count]]


## 아직 받지 못한 묶음을 이어 보낸다. 많이 밀렸으면 앞에서부터 나눠 보낸다
func _feed(id: int) -> void:
	if not link.has(id):
		return
	var guest: Dictionary = _guests[id]
	var ack: int = guest["ack"]
	if _frames.size() - ack <= 40:
		_send_from(id, ack)
		guest["sent"] = _frames.size()
		return
	guest["bulk"] += 1
	if guest["sent"] < ack or guest["sent"] >= _frames.size() or guest["bulk"] > 40:
		guest["sent"] = ack
		guest["bulk"] = 0
	for i in 3:
		guest["sent"] = _send_from(id, guest["sent"])


func _send_from(id: int, from: int) -> int:
	var out := PackedByteArray()
	out.resize(9)
	out.encode_u32(0, from)
	out.encode_u32(5, _guests[id]["got"])
	var count := 0
	while from + count < _frames.size() and count < 255 and (count == 0 or out.size() + _frames[from + count].size() + 2 <= PACKET):
		var bytes := _frames[from + count]
		var size := PackedByteArray([0, 0])
		size.encode_u16(0, bytes.size())
		out.append_array(size)
		out.append_array(bytes)
		count += 1
	out[4] = count
	link.stream(id, out)
	return from + count


func _stream(id: int, data: PackedByteArray) -> void:
	if step not in [Step.LOADING, Step.RUNNING, Step.ENDING]:
		return
	if link.hosting:
		if _guests.has(id):
			_hear_input(id, data)
	else:
		_hear_frames(data)


func _hear_input(id: int, data: PackedByteArray) -> void:
	if data.size() < 17 or data.size() != 17 + data[8] * PlayerInput.PACKED:
		return
	var guest: Dictionary = _guests[id]
	var ack := data.decode_u32(0)
	if ack > _frames.size():
		return
	guest["silent"] = 0
	guest["ack"] = maxi(guest["ack"], ack)
	var first := data.decode_u32(4)
	for i in data[8]:
		if first + i > guest["got"]:
			guest["got"] = first + i
			guest["queue"].append([ack, data.slice(9 + i * PlayerInput.PACKED, 9 + (i + 1) * PlayerInput.PACKED), first + i])
	while guest["queue"].size() > SENT_MAX:
		guest["queue"].pop_front()
	var at := 9 + data[8] * PlayerInput.PACKED
	var tick := data.decode_u32(at)
	if _marks.has(tick) and _marks[tick] != data.decode_u32(at + 4) and shared != null and tick >= guest.get("fixed", 0):
		if not guest["apart"]:
			print("판이 어긋남: %s, %d틱" % [roster[number(id)]["name"], tick])
			_mend(id)
	if guest["apart"] and tick > guest.get("told", 0) and step == Step.RUNNING:
		guest["told"] = tick
		link.send("truth", shared.truth(), id)


## 어긋난 사람에게 이 구역의 처음과 그 뒤의 묶음을 모두 보낸다. 받은 사람은 빠르게 따라 계산해 몇 초 만에 같은 판이 된다.
## 같은 구역에서 또 어긋나면 다시 계산해도 마찬가지이므로, 다음 구역까지 1초마다 값만 맞춘다
func _mend(id: int) -> void:
	var guest: Dictionary = _guests[id]
	var room: Dictionary = shared.snapshot
	if step != Step.RUNNING or not room.has("carried") or guest.get("mended", -1) == room["tick"]:
		guest["apart"] = true
		return
	guest["mended"] = room["tick"]
	guest["fixed"] = _frames.size() + MEND_REST
	link.send("room", room.merged({"frames": var_to_bytes(_frames.slice(room["tick"])).compress(FileAccess.COMPRESSION_DEFLATE)}), id)


# --- 손님의 한 틱 ---

func _guest_tick() -> void:
	if step == Step.RUNNING:
		_seq += 1
		var input := _my_input()
		_sent.append([_seq - 1, input])
		shared.sight.push(_seq - 1, input)
		while _sent.size() > SENT_MAX:
			_sent.pop_front()
		if not _room.is_empty():
			_rebuild()
		while _inbox.has(_top):
			_top += 1
		var ahead := _top - shared.count
		var turns := _pace(ahead)
		# 누른 것부터 보낸다. 계산을 마칠 때까지 기다리면 그만큼 늦는다
		_tell(turns)
		link.flush()
		for i in turns:
			if step != Step.RUNNING or shared.over or shared.run.over:
				break
			_apply()
		_still = 0 if turns > 0 else _still + 1
		_say_still()
		if step != Step.RUNNING:
			return
		_present()
		if shared.over or shared.run.over:
			step = Step.ENDING
			_time = 0
			notice = ""
		else:
			shared.sight.show()
	else:
		_tell()
	if step == Step.ENDING and _time > 60 * 2:
		_finish()


## 이번에 몇 틱을 계산할까. 도착이 들쭉날쭉한 만큼만 묶음을 쌓아 두고, 남아돌면 조금씩 앞당긴다
func _pace(ahead: int) -> int:
	_cut_ago += 1
	_dry_ago += 1
	if ahead <= 0:
		if _cut_ago < 60:
			_calm_need = mini(_calm_need * 2, CALM_MAX)
		_cut_ago = CALM_MAX
		_dry_ago = 0
		_extra = 0
		_calm = 0
		_low = 1 << 20
		_low_long = 1 << 20
		return 0
	if ahead > 30:
		return mini(ahead - 4, 12)
	if _dry_ago >= CALM_BACK:
		_dry_ago = 0
		_calm_need = maxi(_calm_need >> 1, CALM)
	_low = mini(_low, ahead - 1)
	_low_long = mini(_low_long, ahead - 1)
	_calm += 1
	# 하나만 남기고 넘치는 것은 곧바로, 마지막 하나는 이 연결에서 없어도 되는지 더 지켜보고 줄인다
	if _time % (CALM if lean else 90) == 0:
		if _extra == 0:
			_extra = maxi(_low - 1, 0)
		_low = 1 << 20
	if _calm >= _calm_need:
		if lean and _extra == 0 and _low_long == 1:
			_extra = 1
			_cut_ago = 0
		_low_long = 1 << 20
		_calm = 0
	if _extra > 0 and ahead > 1 and _time % (3 if _extra > 4 else 6) == 0:
		_extra -= 1
		_low = 1 << 20
		_low_long = 1 << 20
		_calm = 0
		return 2
	return 1


func _say_still() -> void:
	notice = ""
	if not link.has(1):
		@warning_ignore("integer_division")
		notice = "방장과 다시 연결하는 중  %d초" % (maxi(GIVE_UP - _still, 0) / 60 + 1)
		if _still > GIVE_UP + 60 * 5:
			link.stop()
			_cut()
	elif _still > SILENT:
		notice = "다른 사람을 기다리는 중"


func _apply() -> void:
	var at := shared.count
	var bytes: PackedByteArray = _inbox[at]
	_inbox.erase(at)
	_step_run(bytes)
	while not _truths.is_empty() and _truths[0]["tick"] <= shared.count:
		var real: Dictionary = _truths.pop_front()
		if real["tick"] == shared.count:
			shared.adopt(real)


func _hear_frames(data: PackedByteArray) -> void:
	if data.size() < 9:
		return
	var tick := data.decode_u32(0)
	var got := data.decode_u32(5)
	while not _sent.is_empty() and _sent[0][0] <= got:
		_sent.pop_front()
	var at := 9
	for i in data[4]:
		if at + 2 > data.size():
			return
		var size := data.decode_u16(at)
		if at + 2 + size > data.size():
			return
		if tick + i >= _top and not _inbox.has(tick + i):
			_inbox[tick + i] = data.slice(at + 2, at + 2 + size)
		at += 2 + size


## soon: 이번 틱에 곧 계산할 묶음 수
func _tell(soon: int = 0) -> void:
	var out := PackedByteArray()
	out.resize(9)
	while _inbox.has(_top):
		_top += 1
	out.encode_u32(0, _top if shared == null else shared.count + soon)
	out.encode_u32(4, _sent[0][0] if not _sent.is_empty() else _seq)
	out[8] = _sent.size()
	for item: Array in _sent:
		out.append_array(item[1])
	var tail := PackedByteArray()
	tail.resize(8)
	tail.encode_u32(0, _mark[0])
	tail.encode_u32(4, _mark[1])
	out.append_array(tail)
	link.stream(1, out)


# --- 어긋난 판 다시 맞추기 ---

## 구역을 옮기면 떠 있던 화면을 닫는다
func _moving() -> void:
	if app.screens.current != null:
		app.screens.close()
	_screen = null


## 방장: 새 구역에 들어선 순간의 판을 어긋난 사람에게 보낸다
func _arrived() -> void:
	if not link.hosting:
		return
	for id: int in _guests:
		var guest: Dictionary = _guests[id]
		if guest["apart"] and not guest["away"]:
			guest["apart"] = false
			guest["fixed"] = shared.count + 1
			link.send("room", shared.snapshot, id)
	late.boarded()


## 손님: 그 구역의 처음부터 다시 계산한다
func _rebuild() -> void:
	var from := _room
	_room = {}
	var since: Array = []
	if from.has("frames"):
		var plain := (from["frames"] as PackedByteArray).decompress_dynamic(MEND_MOST, FileAccess.COMPRESSION_DEFLATE) if from["frames"] is PackedByteArray else PackedByteArray()
		var got: Variant = bytes_to_var(plain) if plain.size() > 4 else null
		if not got is Array:
			# 묶음이 온전하지 않으면 하던 판을 그대로 둔다. 다음 구역에서 다시 받는다
			return
		since = got
		from.erase("frames")
	shared.sight.rest()
	var saves := {}
	for i in shared.run.state.kits.size():
		saves[shared.game.seats[i].index] = shared.run.state.kits[i].save
	var state := RunState.from_dict(from["state"])
	for i in state.kits.size():
		state.kits[i].save = saves.get(from["numbers"][i], state.kits[i].save)
		state.kits[i].name = roster[from["numbers"][i]]["name"]
	for tick: int in _inbox.keys():
		if tick < from["tick"]:
			_inbox.erase(tick)
	for i in since.size():
		if since[i] is PackedByteArray:
			_inbox[from["tick"] + i] = since[i]
	_truths.clear()
	_top = from["tick"]
	_mark = [0, 0]
	_shown = 0
	link.told.emit("판이 어긋나 방장의 판에 다시 맞췄습니다.")
	_take_over(state, from)


# --- 고르는 화면 ---

## 내가 고를 것이 있으면 화면을 띄우고, 때를 놓쳤으면 닫는다
func _present() -> void:
	if shared == null or shared.run.over:
		return
	var asked: Dictionary = shared.asks.get(shared.mine, {})
	if _screen != null and (not is_instance_valid(_screen) or app.screens.current != _screen):
		_screen = null
	if _screen != null and (asked.is_empty() or asked["id"] != _shown):
		app.screens.close()
		_screen = null
	if asked.is_empty() or asked["id"] == _shown:
		return
	# 장면이나 내가 연 화면이 닫히기를 기다린다
	if app.screens.current != null and (app.screens.current is BossIntro or app.screens.current is RegionIntro or app.screens.current is HelperIntro or app.screens.current is TaleScreen):
		return
	_shown = asked["id"]
	var id := _shown
	var request: Dictionary = (asked["request"] as Dictionary).duplicate()
	request["on_pick"] = func(i: int) -> void: _order(["answer", id, "pick", i])
	request["on_cancel"] = func() -> void: _order(["answer", id, "cancel", 0])
	if request.has("second"):
		request["second"] = func() -> void: _order(["answer", id, "second", 0])
	if request.has("reroll"):
		request["reroll"] = func() -> void: _order(["answer", id, "reroll", 0])
	shared.game.take(shared.game.me)
	app.screens.ask(request)
	_screen = app.screens.current


# --- 묶음의 모양 ---
# [사람 수][일이 있으면 1][사람마다의 입력 10바이트][사람마다 그 입력의 번호 1바이트][일]. 놓친 묶음이 있어도 저마다 풀 수 있게 앞 묶음에 기대지 않는다

static func encode(inputs: Array, orders: Array, seqs: PackedByteArray = PackedByteArray()) -> PackedByteArray:
	var out := PackedByteArray([inputs.size(), 0])
	for i in inputs.size():
		out.append_array(inputs[i])
	for i in inputs.size():
		out.append(seqs[i] if i < seqs.size() else 0)
	if not orders.is_empty():
		out[1] = 1
		out.append_array(var_to_bytes(orders))
	return out


static func decode(bytes: PackedByteArray) -> Dictionary:
	var inputs: Array = []
	var at := 2
	for i in bytes[0]:
		inputs.append(bytes.slice(at, at + PlayerInput.PACKED))
		at += PlayerInput.PACKED
	var seqs := bytes.slice(at, at + bytes[0])
	at += bytes[0]
	var orders: Variant = bytes_to_var(bytes.slice(at)) if bytes[1] == 1 else []
	return {"inputs": inputs, "seqs": seqs, "orders": orders if orders is Array else []}
