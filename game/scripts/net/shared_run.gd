class_name SharedRun
extends RefCounted
## 함께하는 탐사의 계산. 모든 컴퓨터가 같은 판을 저마다 처음부터 끝까지 계산하고, 주고받는 것은 입력뿐이다.
## 한 틱에 필요한 것은 묶음(frame) 하나: {inputs: 자리마다의 입력, orders: [[자리, 일, 값…]…]}. 같은 묶음을 같은 차례로 넣으면 어디서나 같은 판이 된다.
## 묶음을 만들어 나르는 일은 net/online.gd가 한다. 여기서 화면이나 시계, 설정, 아무 난수나 읽으면 두 컴퓨터의 판이 갈라진다

## 이 사람이 한 일을 모두에게 알려야 한다(값: 일과 값들)
signal wanted(what: Array)
## 구역을 옮기기 직전. 떠 있던 화면을 닫는다
signal moving
## 구역에 다 들어섰다. snapshot을 나눠 줄 수 있다
signal arrived
## 장면을 건너뛰자는 한 표(자리 번호)
signal skipped(index: int)
## 늦게 온 사람이 다음 구역에서 합류한다(그 사람의 짐)
signal joining(item: Dictionary)
## 한 사람이 떠났다. 돌아오면 이어받을 짐(자리 번호, 짐, 여기까지 얻은 보상의 수)
signal parted(index: int, kit: Dictionary, count: int)

const DELTA := 1.0 / 60.0
## 장면이 끝나기를 기다려 주는 시간, 꼭 골라야 하는 것을 기다려 주는 시간, 한 사람이 갈 곳을 고른 뒤 기다려 주는 시간
const SCENE_TIME := 45.0
## 누군가 제 모험가의 이야기를 보고 있으면 다 볼 때까지 기다린다. 쪽을 넘길 때마다 TALE_TIME부터 다시 센다.
## 자리를 비워 TALE_REST 동안 넘기지 않으면 이야기가 저절로 닫히므로, 이야기가 떠 있는 채로 싸움이 시작되는 일은 없다
const TALE_TIME := 150.0
const TALE_REST := 90.0
const PICK_TIME := 90.0
const DOOR_TIME := 45.0
## 늦게 온 사람이 이만큼까지는 덜 고른 채로 합류하고, 나머지는 들어와서 고른다. 일행의 걸음이 빨라도 엇갈리지 않는다
const OWED_MOST := 2
## 쓰러진 채로 끊겼어도 돌아올 때는 체력이 이만큼은 있다
const BACK_LEAST := 0.3

var run: RunDirector
var game: Game:
	get:
		return run.game
## 이 컴퓨터의 자리 번호
var mine: int = 0
## 내 손의 입력. 묶음이 되어 돌아와야 모험가가 움직인다
var keys := PlayerInput.new()
## 지금까지 계산한 틱
var count: int = 0
var over: bool = false
## 내 조작을 먼저 보여 주기. 방장은 쓰지 않는다
var sight: Foresight
## 남이 시킨 일을 하는 중. 이때 부른 것은 다시 알리지 않는다
var obeying: bool = false
## 자리 번호 → 고르는 중인 것 {id, request, left}
var asks: Dictionary = {}
## 자리 번호 → 고른 문
var votes: Dictionary = {}
var door_left: float = 0.0
## 탐사선으로 귀환하는 데 동의한 자리 번호. 구역을 옮기면 비운다
var homes: Dictionary = {}
## 모두의 뜻이 모여 떠나는 중
var leaving: bool = false
## 아직 장면을 보는 사람의 자리 번호 → {tale: 이야기인가, left: 더 기다려 줄 시간}
var waiting: Dictionary = {}
## 늦게 온 사람들의 짐([번호, 고른 수] → {id, name, kit, book, count, seat}). Online이 채운다
## 새 짐이 닿는 때는 컴퓨터마다 다르므로, 합류할 때는 묶음에 적힌 것만 쓴다
var arrivals: Dictionary = {}
## 다음 구역에서 합류할 사람의 짐(번호 →), 이번에 합류한 번호
var joins: Dictionary = {}
var admitted: Array[int] = []
var _asked: int = 0
## 이 틱을 마치고 옮겨 갈 구역
var next_room: Dictionary = {}
## 이 구역에 막 들어왔을 때의 판. 어긋난 사람은 이것으로 판을 다시 만든다(App.rebuild)
var snapshot: Dictionary = {}
## 이 판에서 이어서 시작한다(다른 사람의 snapshot). 처음부터면 비어 있다
var from: Dictionary = {}


func _init(owner_run: RunDirector, my_index: int, start: Dictionary = {}) -> void:
	run = owner_run
	run.net = self
	sight = Foresight.new(run)
	mine = my_index
	from = start
	if not from.is_empty():
		count = from["tick"]
		_asked = from["asked"]
		run.set_shown_region(from["shown"])


func seat_at(index: int) -> Seat:
	for who in game.seats:
		if who.index == index:
			return who
	return null


## 화면이나 일시정지 창이 열리고 닫힐 때 손을 뗐다가 다시 잡는다
func rest_keys(live: bool) -> void:
	keys.release_all()
	if live:
		keys.sync_held()


func order(what: Array) -> void:
	wanted.emit(what)


# --- 한 틱 ---

func advance(frame: Dictionary) -> void:
	sight.rest()
	if over:
		return
	var inputs: Array = frame["inputs"]
	for who in game.seats:
		if who.away or who.index >= inputs.size() or not who.input.unpack(inputs[who.index]):
			who.input.release_all()
	obeying = true
	for what: Array in frame["orders"]:
		_obey(what)
	obeying = false
	game.tick_count += 1
	count += 1
	if held():
		_tick_wait()
	else:
		game._tick(DELTA)
	_tick_owed()
	_tick_asks()
	_tick_doors()
	_tick_homes()
	for who in game.seats:
		who.input.end_tick()
	if not next_room.is_empty() and not over:
		var room := next_room
		next_room = {}
		_admit()
		run.enter(room)
		entered()
	# 화면은 언제나 내 것을 보여 준다
	game.take(game.me)


## 그사이에 일행이 보상을 많이 얻었으면 합류를 다음으로 미룬다
func _admit() -> void:
	for id: int in joins:
		var item: Dictionary = joins[id]
		var gains := run.state.gains
		if gains.size() - int(item["count"]) > OWED_MOST or run.people().size() >= Party.MOST:
			continue
		var kit := Kit.from_dict(item["kit"])
		kit.owed = gains.slice(item["count"]).duplicate(true)
		run.admit(kit, item["seat"], item["book"])
		admitted.append(id)
	joins.clear()


## 싸움을 멈추고 기다리는 중인가: 장면을 보는 사람이 있거나, 싸움을 앞두고 꼭 골라야 할 것이 남았다
func held() -> bool:
	return not waiting.is_empty() or (game.phase == Game.Phase.FIGHT and asks.values().any(func(a: Dictionary) -> bool: return not a["request"].has("cancel")))


func _tick_wait() -> void:
	game.take(game.me)
	for index: int in waiting.keys():
		waiting[index]["left"] -= DELTA
		if waiting[index]["left"] <= 0.0:
			waiting.erase(index)


# --- 시킨 일 ---

func _obey(what: Array) -> void:
	if what[1] == "join":
		var item: Dictionary = arrivals.get([what[2], what[3]], {})
		if not item.is_empty():
			joins[what[2]] = item
			joining.emit(item)
		return
	var who := seat_at(what[0])
	if who == null or who.away:
		return
	match what[1]:
		"answer":
			_answer(who, what[2], what[3], what[4])
		"ready":
			waiting.erase(who.index)
			skipped.emit(who.index)
		"tale":
			if waiting.has(who.index):
				waiting[who.index] = {"tale": true, "left": TALE_TIME}
		"skip":
			skipped.emit(who.index)
		"goal":
			run.set_goal(what[2])
		"home":
			if what[2]:
				homes[who.index] = true
			else:
				homes.erase(who.index)
		"keepsake":
			run.as_seat(who, func() -> void:
				if run.state.room["kind"] == "rest" and not Loadout.left_behind(run.state, what[2]) and MetaRules.equip_keepsake(run.save, what[2]):
					run.change_mods(func() -> void: Loadout.put_keepsake(run.save, run.state)))
		"slack":
			who.slack = clampi(what[2], 0, 8) * DELTA
		"gone":
			_go_away(who)
	game.take(game.seats[0])


# --- 고르기 ---

func ask(who: Seat, request: Dictionary) -> void:
	_asked += 1
	asks[who.index] = {"id": _asked, "request": request, "left": PICK_TIME}


## 다른 사람이 아직 고르는 중인가
func busy() -> bool:
	return asks.keys().any(func(index: int) -> bool: return index != game.seat.index)


func _answer(who: Seat, id: int, how: String, index: int) -> void:
	var asked: Dictionary = asks.get(who.index, {})
	if asked.is_empty() or asked["id"] != id:
		return
	var request: Dictionary = asked["request"]
	var options: Array = request.get("options", [])
	var work := Callable()
	match how:
		"pick":
			if index < 0 or index >= options.size() or not options[index].get("enabled", true):
				return
			work = (request.get("on_pick", Callable()) as Callable).bind(index)
		"cancel":
			if not request.has("cancel"):
				return
			work = request.get("on_cancel", Callable())
		"reroll":
			if not request.has("reroll"):
				return
			work = request["reroll"]
		"second":
			if not request.has("second") or request.get("second_off", false):
				return
			work = request["second"]
		_:
			return
	asks.erase(who.index)
	if work.is_valid():
		run.as_seat(who, work)


## 자리를 비운 사람 때문에 모두가 멈추지 않게, 오래 고르지 않으면 대신 골라 준다
func _settle(who: Seat) -> void:
	for i in 12:
		var asked: Dictionary = asks.get(who.index, {})
		if asked.is_empty():
			return
		var request: Dictionary = asked["request"]
		if request.has("cancel"):
			asks.erase(who.index)
			return
		var options: Array = request.get("options", [])
		var at := 0
		while at < options.size() - 1 and not options[at].get("enabled", true):
			at += 1
		asks.erase(who.index)
		run.as_seat(who, (request["on_pick"] as Callable).bind(at))


func _tick_owed() -> void:
	for who in run.people():
		if not who.kit.owed.is_empty() and not asks.has(who.index):
			var gain: Dictionary = who.kit.owed.pop_front()
			run.as_seat(who, func() -> void: run.give(gain, Callable()))


func _tick_asks() -> void:
	for index: int in asks.keys():
		var asked: Dictionary = asks.get(index, {})
		# '유물을 바꿀까요?'는 되돌아갈 수 있어도 보상을 고르는 중이므로 끝없이 기다리지 않는다
		if asked.is_empty() or (asked["request"].has("cancel") and asked["request"].get("kind", "") != "swap"):
			continue
		asked["left"] -= DELTA
		if asked["left"] <= 0.0:
			_settle(seat_at(index))


# --- 갈 곳 고르기 ---

## 같은 문을 다시 고르면 무른다
func choose_door(who: Seat, prop: Prop) -> void:
	if prop == null:
		return
	if votes.get(who.index) == prop:
		votes.erase(who.index)
	else:
		if votes.is_empty():
			door_left = DOOR_TIME
		votes[who.index] = prop


## 이 문을 고른 사람들
func voters(prop: Prop) -> Array[Seat]:
	return run.people().filter(func(who: Seat) -> bool: return votes.get(who.index) == prop)


func _tick_doors() -> void:
	if votes.is_empty() or over:
		return
	door_left -= DELTA
	var people := run.people()
	var ready := people.all(func(who: Seat) -> bool: return votes.has(who.index) and not asks.has(who.index) and not run.owes(who))
	if not ready and door_left > 0.0:
		return
	for who in people:
		# 아직 줍지 않은 보상은 잃지 않게 대신 주워 준다
		run.claim(who)
		_settle(who)
	# 많이 고른 곳으로, 같으면 먼저 온 자리(방장부터)가 고른 곳으로
	var best: Prop = null
	var most := 0
	for who in people:
		var prop: Prop = votes.get(who.index)
		if prop == null or not is_instance_valid(prop) or not prop.enabled:
			continue
		var much := voters(prop).size()
		if much > most:
			most = much
			best = prop
	if best == null:
		votes.clear()
		return
	var first := voters(best)[0]
	votes.clear()
	leaving = true
	run.as_seat(first, best.use)
	leaving = false
	game.take(game.me)


## 남은 일행이 모두 동의했으면 돌아간다. 고르던 것과 보던 장면은 접는다
func _tick_homes() -> void:
	if homes.is_empty() or over or not next_room.is_empty() or not run.can_go_home():
		return
	if not run.people().all(func(who: Seat) -> bool: return homes.has(who.index)):
		return
	homes.clear()
	asks.clear()
	votes.clear()
	waiting.clear()
	moving.emit()
	run.go_home()


# --- 구역을 옮길 때 ---

## 새 구역의 처음(RunDirector.enter). 앞 구역에서 열려 있던 것은 모두 닫힌다
func entering() -> void:
	asks.clear()
	votes.clear()
	homes.clear()
	waiting.clear()
	snapshot = {"tick": count, "asked": _asked, "shown": run.shown_region(), "state": run.state.to_dict(), "numbers": game.seats.map(func(who: Seat) -> int: return who.index),
		"slack": game.seats.map(func(who: Seat) -> float: return who.slack)}
	moving.emit()


## 구역에 다 들어선 뒤. 이때의 판을 적어 둔다
func entered() -> void:
	if from.is_empty():
		snapshot["carried"] = _carried()
		arrived.emit()


## 구역을 옮겨도 남는 것까지 담는다: 모험가의 게이지나 문양처럼 판의 저장에는 없는 값들
func _carried() -> Dictionary:
	return {"ticks": game.tick_count, "stats": game.stats.duplicate(true), "seats": game.seats.map(func(who: Seat) -> Dictionary:
		return {"hero": _plain(who.hero), "dash": _plain(who.hero.dash), "shield": _plain(who.shield), "clock": who.mods.clock, "mods": who.mods.entries.map(_plain_entry)})}


## 그 물건의 값 가운데 숫자와 글처럼 그대로 보낼 수 있는 것
static func _plain(what: Object) -> Dictionary:
	var out := {}
	for item in what.get_property_list():
		if item["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE and not item["name"] in ["id"]:
			var value: Variant = what.get(item["name"])
			if _sendable(value):
				out[item["name"]] = value.duplicate(true) if value is Array or value is Dictionary else value
	return out


static func _plain_entry(entry: Dictionary) -> Dictionary:
	var out := {}
	for key: Variant in entry:
		if _sendable(entry[key]):
			out[key] = entry[key].duplicate(true) if entry[key] is Array or entry[key] is Dictionary else entry[key]
		elif entry[key] is Dictionary:
			out[key] = _plain_entry(entry[key])
	return out


static func _sendable(value: Variant) -> bool:
	if value is Array:
		return value.all(_sendable)
	if value is Dictionary:
		return value.keys().all(_sendable) and value.values().all(_sendable)
	return not typeof(value) in [TYPE_OBJECT, TYPE_CALLABLE, TYPE_SIGNAL, TYPE_RID, TYPE_NIL]


static func _give(what: Object, values: Dictionary) -> void:
	for key: String in values:
		what.set(key, values[key])


## 남이 보낸 판에서 이어서 계산한다. RunDirector.begin이 구역에 들어선 바로 뒤에 부른다
func resume() -> void:
	if from.is_empty():
		return
	game.tick_count = from["carried"]["ticks"]
	game.stats = from["carried"]["stats"].duplicate(true)
	for i in game.seats.size():
		var who := game.seats[i]
		var got: Dictionary = from["carried"]["seats"][i]
		who.slack = from["slack"][i]
		_give(who.hero, got["hero"])
		_give(who.hero.dash, got["dash"])
		_give(who.shield, got["shield"])
		who.mods.clock = got["clock"]
		who.mods.restore(got["mods"].duplicate(true))
	snapshot = from
	from = {}


func wait_for_all() -> void:
	for who in run.people():
		waiting[who.index] = {"tale": false, "left": SCENE_TIME}


func _go_away(who: Seat) -> void:
	var before := [game.crowd("hp"), game.crowd("boss")]
	var health := [who.hero.hp, who.hero.max_hp(), who.hero.over]
	who.away = true
	# 남은 사람 수에 맞게 적의 체력을 줄인다
	for enemy in game.enemies:
		var less: float = game.crowd("boss" if enemy.is_boss else "hp") / before[1 if enemy.is_boss else 0]
		enemy.hp *= less
		enemy.max_hp *= less
		enemy.armor *= less
		enemy.max_armor *= less
	who.hero.dead = true
	who.hero.visible = false
	who.shield.visible = false
	# 아직 줍지 않은 몫까지 챙겨서 적어 둔다
	run.claim(who)
	_settle(who)
	who.kit.hp = maxf(health[0], health[1] * BACK_LEAST)
	who.kit.over = health[2]
	who.kit.e_cooldown = 0.0
	parted.emit(who.index, who.kit.to_dict().duplicate(true), run.state.gains.size())
	waiting.erase(who.index)
	votes.erase(who.index)
	skipped.emit(who.index)
	run.tell("%s 님이 떠났습니다. 남은 사람끼리 이어 갑니다." % who.name)


# --- 서로 같은지 맞춰 보기 ---

## 싸움의 중요한 값. 어긋난 사람에게 1초마다 보내, 다음 구역까지 되도록 비슷하게 맞춘다
func truth() -> Dictionary:
	return {"tick": count, "rng": game.fight_rng.state, "run_rng": run.state.rng.state,
		"heroes": game.seats.map(func(who: Seat) -> Array: return [who.index, who.hero.position, who.hero.hp, who.hero.over, who.mods.rng.state, who.kit.credits, who.kit.call]),
		"foes": game.enemies.map(func(foe: Enemy) -> Array: return [foe.serial, foe.position, foe.hp, foe.armor, foe.barrier])}


func adopt(real: Dictionary) -> void:
	game.fight_rng.state = real["rng"]
	run.state.rng.state = real["run_rng"]
	for item: Array in real["heroes"]:
		var who := seat_at(item[0])
		if who == null or who.away:
			continue
		who.hero.position = item[1]
		if item[2] > 0.0 and who.hero.hp > 0.0:
			who.hero.hp = item[2]
			who.hero.over = item[3]
		who.mods.rng.state = item[4]
		who.kit.credits = item[5]
		who.kit.call = item[6]
	var alive := {}
	for item: Array in real["foes"]:
		alive[item[0]] = item
	for foe in game.enemies:
		if alive.has(foe.serial):
			var item: Array = alive[foe.serial]
			foe.position = item[1]
			foe.hp = maxf(item[2], 0.01)
			foe.armor = item[3]
			foe.barrier = item[4]
		elif foe.targetable and not foe.dead:
			# 방장의 판에서는 이미 쓰러졌다
			foe.hp = minf(foe.hp, 0.01)
			foe.armor = 0.0
			foe.barrier = 0.0


## 지금 판의 모습을 숫자 하나로. 한 틱이라도 다르게 계산했으면 달라진다
func mark() -> int:
	var out: Array = [game.phase, run.state.rng.state, game.fight_rng.state, run.state.visited, game.projectiles.size(), game.zones.size(), game.rings.size()]
	for who in game.seats:
		out.append_array([who.hero.position, who.hero.hp, who.hero.over, who.hero.state, who.kit.credits, who.kit.call, who.mods.rng.state, who.mods.entries.size(), who.late.size()])
	for enemy in game.enemies:
		out.append_array([enemy.kind, enemy.position, enemy.hp, enemy.attack])
	# 방에 놓인 것과 지도가 다르면 싸움이 같아 보여도 이미 갈라진 것이다
	for prop in game.props:
		out.append_array([prop.data.get("role", ""), prop.position, prop.enabled])
	out.append(hash(run.state.map))
	return hash(out)
