class_name RunDirector
extends RoomHost
## 한 판의 흐름: 구역 → 전투 → 보상 → 문 → 보스 → 휴식 → 다음 지역.
## 구역(room): {kind, region, index, number, reward, skull, tunnel, step, cost, exits}
## kind: fight, mid, boss, trial, sealed, shop, story, fountain, empty, rest, hub, link

signal run_over(won: bool)

const COIN_TIME := 0.9
const FIGHTS: Array[String] = ["fight", "mid", "boss", "trial", "sealed"]
## 전투 직후에 뜨는 선택 화면이 연타하던 입력을 받지 않는 시간(초)
const PICK_GUARD := 0.35

var state: RunState
## 지금 차례인 사람의 저장. 혼자면 언제나 내 저장이다
var save: Save:
	get:
		return state.kit.save
## 모두 쓰러지거나 이길 때까지 파일에 쓰는 것은 방장의 저장뿐이다
var lead_save: Save
## 선택 화면. ask(request) 하나만 쓴다. request는 scripts/ui/screens.gd 참고
var ui: Object:
	get:
		if game == null or (game.seats.size() == 1 and net == null):
			return _screen
		# 이야기를 넘기는 동안 껍데기가 사라지지 않게 사람마다 하나를 붙들어 둔다
		if not _desks.has(game.seat):
			_desks[game.seat] = Desk.new(self, game.seat, game.seat.ui if game.seat.ui != null else _screen)
		return _desks[game.seat]
var _screen: Object
var _desks: Dictionary = {}
## 인터넷으로 함께하는 탐사. 혼자거나 한 컴퓨터의 시험이면 비어 있다
var net: SharedRun = null
## 사람마다의 상점 물건: [가게, 자리 번호] → 품목
var _stocks: Dictionary = {}
## 이 방에서 시리우스의 상품을 이미 한 번 바꾼 사람
var _restocked: Dictionary = {}
var doors: Array[Prop] = []
## 적이 떨어뜨린 크레딧의 짧은 글자
var coins: Array[Dictionary] = []
var extras: Dictionary = {}
var notice: String = ""
var notice_time: float = 0.0
## 바닥에 놓여 아직 줍지 않은 보상. 함께일 때는 저마다 제 몫을 줍고, 모두 주울 때까지 남는다
var pending_reward: Dictionary = {}
## 제 몫을 이미 주운 자리 번호, 주운 것을 고르는 중인 자리 번호(한 컴퓨터의 시험용. 인터넷에서는 net.asks를 본다)
var _claims: Dictionary = {}
## 봉쇄 구역에서 피해를 받아 보상을 놓친 자리 번호
var _missed: Dictionary = {}
var _picking: Dictionary = {}
## 누군가 처음 주웠을 때 할 일, 모두 줍고 고르기까지 마쳤을 때 할 일과 그것을 기다려 주는 시간
var _on_first: Callable = Callable()
var _on_all: Callable = Callable()
var _claim_left: float = 0.0
const CLAIM_TIME := 60.0
var chest: Dictionary = {}
## 갈림길의 시험에서 겨루는 동료. 이긴 뒤에는 유물을 건네고 다음 구역까지 서 있다
var rival: Rival
## 치명타가 터질 때 뜨는 피해: [{who, at, dealt, left}]
const CRIT_POP := 0.8
## 불타는 기록이 떠 있는 시간
const BLAZE := 2.2
## 방금 넘은 기록 {kind, value, left}
var blaze: Dictionary = {}
var _blaze_rest: float = 0.0
var pops: Array[Dictionary] = []
var hurt_here: bool:
	get:
		return state.kit.hurt_here
	set(value):
		state.kit.hurt_here = value
var over: bool = false
## 돌입 장면을 보여 준 지역
var _shown_region: int = -1
## 이번 전투가 시작된 때의 전투 시간
var _fight_from: float = 0.0
## 상자가 마지막으로 줄어들 때의 waves.spent
var _chest_seen: float = 0.0
const FEATS := {"perfect": {"title": "완벽한 전투!", "note": "한 번도 맞지 않음 · 크레딧 +%d" % RunRules.PERFECT_CREDITS},
	"close": {"title": "아슬아슬한 클리어!", "note": "남은 체력 25%% 이하 · 체력 %d%% 회복, 크레딧 +%d" % [int(RunRules.CLOSE_HEAL * 100), RunRules.CLOSE_CREDITS]}}
## 보라색 공격 안내를 다시 띄우기까지
var _purple_rest: float = 0.0
## 처음 하는 사람과 처음 쓰는 모험가의 조작 안내
var lesson: Lesson = null


func _init(owner_state: RunState, owner_save: Save, owner_ui: Object) -> void:
	state = owner_state
	lead_save = owner_save
	_screen = owner_ui
	state.kits[0].save = owner_save


## 함께일 때 선택 화면에 끼우는 껍데기. 늦게 고르더라도 고른 사람의 차례로 바꿔 준다
class Desk:
	var run: RunDirector
	var who: Seat
	var screen: Object

	func _init(owner_run: RunDirector, owner: Seat, owner_screen: Object) -> void:
		run = owner_run
		who = owner
		screen = owner_screen

	func ask(request: Dictionary) -> void:
		if run.net != null:
			run.net.ask(who, request)
			return
		for key: String in ["on_pick", "on_cancel", "reroll"]:
			if request.has(key):
				var work: Callable = request[key]
				request[key] = (func(i: int) -> void: run.as_seat(who, work.bind(i))) if key == "on_pick" else (func() -> void: run.as_seat(who, work))
		screen.call("ask", request)

	func open(what: Object) -> void:
		if who == run.game.me:
			screen.call("open", what)

	func station(id: String, info: Dictionary = {}) -> void:
		if run.net == null or who == run.game.me:
			screen.call("station", id, info)


# --- 시작과 끝 ---

func attach_to(owner_game: Game) -> void:
	game = owner_game
	game.seats.clear()
	for i in state.kits.size():
		game.seats.append(_seat_for(state.kits[i], i if net == null or net.from.is_empty() else net.from["numbers"][i]))
	game.me = game.seats[0]
	for who in game.seats:
		if net != null and who.index == net.mine:
			game.me = who
	game.seat = game.seats[0]
	game.net = net
	state.kit = state.kits[0]


func _seat_for(kit: Kit, index: int) -> Seat:
	var who := Seat.new()
	who.index = index
	who.kit = kit
	who.name = kit.name
	who.mods = kit.mods
	if kit.save != null and kit.save.rule("easy_timing"):
		who.ease = 1.5
	return who


## 중도 참여: 구역을 옮기기 직전에 자리 하나를 더한다. 모든 컴퓨터에서 같은 틱에 부른다
func admit(kit: Kit, index: int, book: Save) -> void:
	kit.save = book
	state.add(kit)
	var who := _seat_for(kit, index)
	game.seats.append(who)
	game.seat_person(who)
	as_seat(who, func() -> void:
		game.hero.reset()
		game.shield.reset())
	tell("%s 님이 합류했습니다!" % kit.name)


## 일행 모두가 얻는 보상을 적어 둔다. 뒤늦게 합류한 사람이 같은 것을 받는다
func _note_gain(reward: Dictionary) -> void:
	if reward.get("type", "") == "rush_gift":
		for i in int(reward["relics"]):
			_note_gain({"type": "relic", "line": ""})
		for i in int(reward["upgrades"]):
			_note_gain({"type": "upgrade"})
		return
	if not reward.get("type", "") in Rewards.KEPT:
		return
	if reward.get("line", "") == "far" and state.gains.any(func(g: Dictionary) -> bool: return g["at"] == state.visited and g.get("line", "") == "far"):
		return
	var gain := reward.duplicate(true)
	gain["region"] = state.region
	gain["at"] = state.visited
	state.gains.append(gain)


func turn(who: Seat) -> void:
	if who.kit != null:
		state.kit = who.kit


## who의 차례로 하고 나서 되돌린다
func as_seat(who: Seat, work: Callable) -> void:
	var was := game.seat
	game.take(who)
	work.call()
	game.take(was)


## 방의 일은 방장의 차례로 한다
func as_lead(work: Callable) -> void:
	as_seat(game.seats[0], work)


## 지금 함께 있는 사람들. 쓰러진 사람은 들어 있고, 연결이 끊겨 떠난 사람은 빠진다
func people() -> Array[Seat]:
	return game.seats.filter(func(who: Seat) -> bool: return not who.away)


## 한 사람씩 차례로. 쓰러진 사람도 함께 한다
func all_seats(work: Callable) -> void:
	for who in people():
		as_seat(who, work)


## 떠난 사람의 자리를 치운다. 구역을 옮길 때만 부른다
func _clear_away() -> void:
	for who: Seat in game.seats.duplicate():
		if who.away:
			game.seats.erase(who)
			state.kits.erase(who.kit)
			_desks.erase(who)
			who.hero.queue_free()
			who.shield.queue_free()


## 새 판의 첫 구역, 또는 저장된 구역
func begin() -> void:
	if state.room.is_empty():
		as_lead(func() -> void:
			_open_region(0)
			if Rush.on(state):
				state.room = Rush.first(self)
				return
			var first := _spec("fight", 1, {"node": 0})
			first["reward"] = Rewards.draw(state, state.rng, [], true)
			state.room = first)
		all_seats(func() -> void: state.hp = state.mods.stat("max_hp", Balance.HP_MAX))
	enter(state.room)
	if net != null:
		net.entered()
		net.resume()
	as_seat(game.me, func() -> void:
		if save.data["settings"]["lesson"]:
			lesson = Lesson.new(game, save))


func _open_region(region: int) -> void:
	state.region = region
	state.index = 0
	state.map = {}
	state.node = 0
	state.trail = []
	state.goal = -1
	state.tunnels = {}
	state.region_time = 0.0
	if Rush.on(state):
		return
	var rng := state.rng
	if region == Regions.LAST:
		var order: Array = range(RunRules.TUNNELS)
		var mids: Array = []
		for i in 2:
			mids.append(order.pop_at(rng.randi_range(0, order.size() - 1)))
		state.tunnels = {"holder": rng.randi_range(0, RunRules.TUNNELS - 1), "first": -1, "done": [], "mids": mids, "found": false}
		return
	_draw_map(region)


## 지역의 갈림길을 한꺼번에 정한다
func _draw_map(region: int) -> void:
	var rng := state.rng
	# 공사를 하지 않아도 난수는 똑같이 쓴다
	var fountain := rng.randf() < RunRules.FOUNTAIN + state.mods.stat("fountain_chance", 0.0) and Works.owned(save, "fountain_%d" % (region + 1))
	state.map = RunMap.make(region, rng, {"fountain": fountain, "gold_chance": state.mods.stat("gold_chance", 0.0),
		# 브린의 가시 정원: 지역 2에 하나. 지나쳤으면 지역 3에 다시
		"garden": region in [1, 2] and not state.used.has("garden"),
		"sealed": state.heat >= RunRules.SEALED_HEAT[mini(region, Regions.LAST - 1)] and Works.owned(save, "sealed")})
	state.node = 0
	state.trail = []
	state.goal = -1


## 지금 방이 지도의 어디인지 맞춘다. 지도가 없던 예전 저장도 이어할 수 있다
func _locate(room: Dictionary) -> void:
	if Rush.on(state):
		state.map = {"boss": int(room.get("boss", 0))}
		return
	if room["region"] == Regions.LAST or room["kind"] in ["rest", "next_region"]:
		return
	if state.map.is_empty():
		_draw_map(room["region"])
	if room.has("node"):
		state.node = room["node"]
	elif not room.has("exits") or state.trail.is_empty():
		state.node = RunMap.find(state.map, room["index"], room["kind"])
	if state.trail.is_empty() or state.trail[-1] != state.node:
		state.trail.append(state.node)
	if state.goal == state.node or (state.goal >= 0 and not RunMap.reaches(state.map, state.node, state.goal)):
		state.goal = -1


## 지도에서 누른 방을 갈 곳으로 정한다. 다시 누르면 지운다
func set_goal(id: int) -> void:
	if net != null and not net.obeying:
		net.order(["goal", id])
		return
	state.goal = id if id != state.goal and id != state.node and RunMap.reaches(state.map, state.node, id) else -1
	_mark_doors()


func _mark_doors() -> void:
	for door in doors:
		var id: int = door.data["room"].get("node", -1)
		door.data["mark"] = state.goal >= 0 and id >= 0 and RunMap.reaches(state.map, id, state.goal)


## 바로 다음 방으로 가는 문의 정보. 없으면 빈 사전
func door_to(id: int) -> Dictionary:
	for door in doors:
		if is_instance_valid(door) and door.data["room"].get("node", -1) == id:
			return door.data["room"]
	return {}


## 이 지역(보스 러시면 이 방)의 보스들
func boss_kinds() -> Array:
	return Rush.kinds(state.room) if Rush.on(state) else Regions.ALL[state.region]["bosses"][int(state.map.get("boss", 0))]


func boss_name() -> String:
	var names: Array = boss_kinds().map(func(kind: String) -> String: return Bosses.find(kind)["name"])
	return ", ".join(names)


## 탐사 도중에 스스로 탐사선으로 돌아간다. 여기까지 얻은 것을 가지고 판을 마친다. 쓰러진 것이 아니므로 패배로 적지 않는다
var returning: bool = false


func can_go_home() -> bool:
	return not over and not returning and _falling <= 0.0 and game.phase in [Game.Phase.READY, Game.Phase.STARTING, Game.Phase.FIGHT]


func go_home() -> void:
	if not can_go_home():
		return
	returning = true
	for kit in state.kits:
		kit.record["returned"] = true
	game.waves.reset()
	game.clear_hostile()
	for who in game.seats:
		who.input.mute = true
		who.hero.statuses.clear()
	game.sfx.play("launch_hum")
	game.sfx.play("arrive")
	game._finish(false)
	if HomeBeam.wanted():
		game.phase_time = HomeBeam.TIME
		HomeBeam.play(game)


func finished(won: bool) -> void:
	if over:
		return
	over = true
	if Rush.on(state):
		Rush.note(self, "left" if returning else "lost")
	all_seats(_close_book.bind(won))
	_keep()
	game.take(game.me)
	run_over.emit(won)


## 파일에 적는다. 함께하는 탐사에서는 저마다 제 컴퓨터의 제 기록만 적고, 이어할 판은 남기지 않는다
func _keep() -> void:
	if net == null:
		lead_save.write()
	else:
		game.me.kit.save.data["run"] = null
		game.me.kit.save.write()


## 한 사람의 저장에 이번 판을 적는다
func _close_book(won: bool) -> void:
	if Rush.on(state):
		Rush.close_book(save, state, won)
		state.record["peak_new"] = Peak.keep(save, state.hero, state.record)
		save.data["run"] = null
		return
	MetaRules.finish_run(save, state, won)
	state.record["peak_new"] = Peak.keep(save, state.hero, state.record)
	save.data["run"] = null
	save.data["stats"]["runs"] += 1
	if won:
		Tales.won(save, state.hero)
	var ending := "wins" if won else ("returns" if returning else "deaths")
	save.data["stats"][ending] = int(save.data["stats"].get(ending, 0)) + 1
	save.data["stats"]["last"] = {"won": won, "returned": returning, "region": state.region, "number": state.number, "bosses": state.record["bosses"].size(),
		"boss": state.room.get("kind", "") == "boss"}


# --- 구역 ---

func _spec(kind: String, index: int, more: Dictionary = {}) -> Dictionary:
	var out := {"kind": kind, "region": state.region, "index": index, "reward": {},
		"number": int(Regions.ALL[state.region]["first"]) + index - 1}
	out.merge(more, true)
	return out


func hero_id() -> String:
	return state.hero


## 방의 일은 어느 컴퓨터에서나 방장의 차례로 한다. 저마다 제 차례로 하면 지은 것과 유물이 다른 만큼 지도와 방이 갈라진다
func enter(room: Dictionary) -> void:
	_clear_away()
	as_lead(_enter.bind(room))


func _enter(room: Dictionary) -> void:
	_locate(room)
	state.room = room
	if net != null:
		net.entering()
	else:
		lead_save.data["run"] = state.to_dict()
	_keep()
	state.region = room["region"]
	if Rush.on(state):
		state.region_time = 0.0  # 계약 '초시계'는 보스마다 잰다
	if room.get("challenge", false):
		state.rush["spare"] = state.kits.map(func(kit: Kit) -> int: return kit.revives)
		state.rush["time"] = 0.0
	state.index = room["index"]
	state.number = room["number"]
	game.fight_rng.seed = state.fight_seed()
	all_seats(func() -> void: state.mods.rng.seed = state.fight_seed() + 1 + game.seat.index * 7919)
	_stocks.clear()
	_restocked.clear()
	doors.clear()
	coins.clear()
	pending_reward = {}
	_claims.clear()
	_missed.clear()
	_picking.clear()
	_on_first = Callable()
	_on_all = Callable()
	chest = {}
	pops.clear()
	_falling = 0.0
	for who in game.seats:
		who.input.mute = false
	_drop_rival()
	all_seats(_settle_in)
	var kind: String = room["kind"]
	var layout := _layout(kind)
	Supplies.enter(state, net == null)
	game.load_room(layout)
	_meet_ground(layout.get("patches", []))
	all_seats(func() -> void: state.record["rooms"] += 1)
	extras = _roll_extras(kind)
	_add_doors(_exits(room))
	_mark_doors()
	for item: Dictionary in layout["traps"]:
		game.cause = [Harm.PLACES.get(item["type"], "함정"), ""]
		game.add_zone(item["at"], TerrainMaker.trap(item))
	game.cause = []
	game.event_all("room_start", func() -> Dictionary: return {"kind": kind})
	all_seats(func() -> void: state.call = maxf(state.call, state.mods.stat("call_start", 0.0)))
	match kind:
		"fight", "sealed":
			_fight(EncounterBuilder.build(state.region, state.index, _scale(room), 1 if room.get("skull", false) else 0, game.fight_rng, game.crowd("group"), game.crowd("elite")))
		"mid":
			_fight(EncounterBuilder.mid(state.region, game.fight_rng))
		"boss":
			var plan := EncounterBuilder.boss(state.region, game.fight_rng, state.map.get("boss", -1))
			if room.get("challenge", false):
				plan = [[{boss_kinds()[0]: 1}]]
			_fight(plan)
			if net == null and BossIntro.wanted() and not save.data["settings"]["skip_vs"]:
				ui.open(BossIntro.meet(save, state.hero, boss_kinds()))
		"trial":
			_setup_trial(room["reward"]["lines"])
		_:
			_furnish(kind)
			if room.get("gift", {}).is_empty():
				_open_doors()
			else:
				_lay_reward(room["gift"], _open_doors)
	if not _announce(kind):
		_pay_tolls()


## 앞 구역의 체력과 대기를 이어받고, 공사와 도움 모드의 보정을 새로 붙인다
func _settle_in() -> void:
	hurt_here = false
	game.hero.hp = state.hp
	game.hero.over = state.over
	game.hero.e_cooldown = state.e_cooldown
	MetaRules.attach_ship_mods(save, state)


func _pay_tolls() -> void:
	all_seats(func() -> void:
		if state.toll:
			_pay_toll())


## 마지막으로 돌입 장면을 보여 준 지역
func shown_region() -> int:
	return _shown_region


func set_shown_region(region: int) -> void:
	_shown_region = region


## 새 지역이면 돌입 장면, 전투 구역이면 돌입 띠. 보스는 대결 장면이 맡는다.
## 돌입 장면을 띄웠으면 true. 그때는 통관 절차도 장면이 끝난 뒤에 한다
func _announce(kind: String) -> bool:
	var fresh := _shown_region != state.region
	_shown_region = state.region
	# 좌표를 찾고 처음 돌아온 신전. 표시는 모든 컴퓨터에서 같은 틱에 지운다
	var opening: bool = kind == "hub" and state.tunnels.get("fresh", false)
	state.tunnels.erase("fresh")
	if net != null:
		_announce_all(kind, kind == "boss" or opening or (fresh and kind != "rest"), fresh, opening)
		return false
	if kind == "boss":
		return false
	var words := _entry_words(kind)
	var scenes := _arrival_scenes() if fresh and kind != "rest" else []
	scenes.append_array(_path_scenes(opening))
	if not scenes.is_empty():
		_show_all(scenes, func() -> void:
			if not words.is_empty() and FightBanner.wanted():
				FightBanner.enter(game, words, _entry_tone(kind), false)
			_pay_tolls())
		return true
	if not words.is_empty() and FightBanner.wanted():
		FightBanner.enter(game, words, _entry_tone(kind), true)
	return false


## 함께할 때: 장면이 있는 구역은 모두가 볼 때까지 싸움이 시작되지 않는다. 장면은 저마다 제 설정대로 본다
func _announce_all(kind: String, scene: bool, fresh: bool, opening: bool) -> void:
	var words := _entry_words(kind)
	if scene:
		net.wait_for_all()
	as_seat(game.me, func() -> void:
		var scenes: Array = []
		if scene and kind != "boss":
			scenes = (_arrival_scenes() if fresh else []) + _path_scenes(opening)
		elif scene and FightBanner.wanted() and not save.data["settings"]["skip_vs"]:
			scenes = [BossIntro.meet(save, state.hero, boss_kinds())]
		var after := func() -> void:
			if not words.is_empty():
				FightBanner.enter(game, words, _entry_tone(kind), scenes.is_empty())
			if scene:
				net.order(["ready"])
		for one: Screen in scenes:
			if one is TaleScreen:
				(one as TaleScreen).limit = SharedRun.TALE_REST
				(one as TaleScreen).moved.connect(func() -> void:
					if net != null:
						net.order(["tale"]))
				net.order(["tale"])
		_show_all(scenes, after))


## 새 지역에 닿았을 때의 장면들: 탐사의 처음이면 도울 여섯 사람, 지역의 이름, 이 모험가로 처음 온 곳이면 그 사람의 이야기.
## 대결 연출을 끈 사람에게도 이야기는 나온다
func _arrival_scenes() -> Array:
	var out: Array = []
	if FightBanner.wanted() and not save.data["settings"]["skip_vs"]:
		if not state.record.get("called", false) and not state.helpers.is_empty() and HelperIntro.wanted():
			state.record["called"] = true
			out.append(HelperIntro.meet(state))
		if not Rush.on(state):
			out.append(RegionIntro.meet(save, state))
	var key := Tales.arrival(save, state.hero, state.region) if TaleScreen.wanted() and not Rush.on(state) else ""
	if key != "":
		out.append(TaleScreen.meet(state.hero, key))
	return out


func _shows_path() -> bool:
	return PathScene.wanted() and not game.me.kit.save.data["settings"]["skip_vs"]


## 신전에서 빛의 근원으로 가는 길이 열리는 장면
func _path_scenes(opening: bool) -> Array:
	if not opening or not _shows_path():
		return []
	return [PathScene.meet(_gate_place({"tunnel": state.tunnels["holder"]})[0], doors[-1])]


## 장면을 차례로 띄우고 모두 끝나면 after. 이야기는 끝까지 가거나 넘겨야 본 것이 된다
func _show_all(scenes: Array, after: Callable) -> void:
	if scenes.is_empty():
		after.call()
		return
	var now: Screen = scenes[0]
	var book := save
	var hero := state.hero
	now.on_close = func() -> void:
		if now is TaleScreen:
			# 바로 적어 둔다. 구역을 도는 중에 그만두면 마지막 저장으로 되돌아가 이야기가 다시 나온다
			Tales.mark(book, hero, (now as TaleScreen).key)
			book.write()
		_show_all(scenes.slice(1), after)
	ui.open(now)


## 돌입 띠의 [큰 글, 작은 글]. 바로 싸우지 않는 구역은 빈 배열
func _entry_words(kind: String) -> Array:
	match kind:
		"fight":
			return ["돌입", "강한 적이 섞여 있습니다" if state.room.get("skull", false) else "%d번 구역" % state.number]
		"mid":
			return ["강적 출현", "쓰러뜨리면 더 좋은 유물을 얻습니다"]
		"sealed":
			return ["봉쇄 구역 돌입", "피해를 받지 않고 이기면 더 좋은 보상을 얻습니다: %s" % Rewards.title(state.room["reward"])]
	return []


func _entry_tone(kind: String) -> Color:
	return Color(1.0, 0.48, 0.42) if kind in ["mid", "sealed"] or state.room.get("skull", false) else RegionIntro.TONES[state.region]


## '전투 종료' 띠의 [큰 글, 작은 글]
func _clear_words() -> Array:
	var time := float(state.record["time"]) - _fight_from
	@warning_ignore("integer_division")
	var spent := "전투 시간 %d:%02d" % [int(time) / 60, int(time) % 60]
	var feat := _feat()
	if feat != "":
		spent += "  ·  " + FEATS[feat]["note"] + (", 지원 게이지 +1칸" if feat == "perfect" and not _call_relic().is_empty() else "")
	if state.room["kind"] == "sealed":
		spent += "  ·  " + ("피해를 받아 봉쇄 구역의 보상을 놓쳤습니다" if hurt_here else "봉쇄 구역의 보상을 얻었습니다")
	if state.room["kind"] == "boss" and chest.is_empty():
		return ["보스 격파", "%s  ·  %s" % [boss_name(), spent]]
	return [FEATS[feat]["title"] if feat != "" else "전투 종료", spent]


## 이번 전투를 어떻게 이겼는가. 쓰러졌다 일어난 사람은 세지 않는다
func _feat() -> String:
	if game.hero.dead or state.room["kind"] in ["rest", "shop", "camp"]:
		return ""
	if not hurt_here:
		return "perfect"
	return "close" if game.hero.hp <= game.hero.max_hp() * RunRules.CLOSE_CALL else ""


## 완벽한 전투는 크레딧과 지원 게이지를, 아슬아슬한 전투는 체력과 크레딧을 준다
func _reward_feat() -> void:
	game.hero.fight_over(_feat(), state.room["kind"] == "boss")
	match _feat():
		"perfect":
			state.record["perfects"] = int(state.record.get("perfects", 0)) + 1
			state.credits += RunRules.PERFECT_CREDITS
			_charge(RunRules.PERFECT_CALL)
		"close":
			state.record["closes"] = int(state.record.get("closes", 0)) + 1
			state.credits += RunRules.CLOSE_CREDITS
			game.hero.heal(game.hero.max_hp() * RunRules.CLOSE_HEAL)


## 계약 '통관 절차': 유물 하나를 내놓는다
func _pay_toll() -> void:
	var owned := state.mods.of_source("relic").filter(func(e: Dictionary) -> bool: return e["data"].get("pickable", true) and e["left"] < 0)
	if owned.is_empty():
		state.toll = false
		return
	ui.ask({"title": "통관 절차", "body": "다음 지역으로 가려면 유물 하나를 내놓아야 합니다.", "options": owned.map(func(e: Dictionary) -> Dictionary:
			return {"title": e["data"]["name"], "note": "내놓기", "text": Mods.describe(e["data"], e), "links": Offers.losses(state, e["id"])}),
		"on_pick": func(i: int) -> void:
			state.toll = false
			change_mods(func() -> void: state.mods.detach("relic", owned[i]["id"]))})


## 지금 재고 있는 제한 시간(초). 없으면 0. 보스 러시에서는 보스와 싸우는 동안만 잰다
func time_limit() -> float:
	var limit := game.world_stat("time_limit", 0.0)
	if limit <= 0.0 or not Rush.on(state):
		return limit
	if state.room.get("kind", "") != "boss" or game.phase != Game.Phase.FIGHT:
		return 0.0
	return limit * (float(Bosses.find(Challengers.OF[state.region]).get("patience", Rush.LONGER)) if state.room.get("challenge", false) else 1.0)


## 계약 '빠듯한 기한'과 '초시계': 제한 시간을 넘기면 1초마다 피해
func _tick_deadline(delta: float) -> void:
	var limit := time_limit()
	if limit <= 0.0 or game.all_down():
		return
	var before := state.region_time
	state.region_time += delta
	if state.region_time > limit and floorf(state.region_time) > floorf(before):
		game.each(func() -> void:
			var tags: Array[String] = ["status"]
			game.cause = ["보스전의 제한 시간 초과" if Rush.on(state) else "지역의 제한 시간 초과", ""]
			game.combat.apply(game.hero, 5.0, "hurt", game.hero.position, null, tags)
			game.cause = [])


func _scale(room: Dictionary) -> float:
	var out := game.world_stat("enemy_count", 1.0) * game.crowd("count")
	if room.get("skull", false):
		out *= RunRules.SKULL_SCALE
	return out * (RunRules.SEALED_SCALE if room["kind"] == "sealed" else 1.0)


## 방의 크기, 모양, 기둥, 함정
func _layout(kind: String) -> Dictionary:
	var data: Dictionary = Regions.ALL[state.region]
	var rng := game.fight_rng
	var out := {"half": Vector2(14, 10) if kind == "boss" else data["sizes"][rng.randi_range(0, data["sizes"].size() - 1)],
		"cut": data["cuts"][rng.randi_range(0, data["cuts"].size() - 1)], "color": data["color"], "sea": data.get("sea", false), "pillars": [], "traps": [], "patches": []}
	var half: Vector2 = out["half"]
	out["start"] = Vector3(0, 0, half.y - 4.0)
	if kind == "boss" and Rooms.BOSSES.has(data["id"]):
		var shapes: Array = Rooms.BOSSES[data["id"]]
		var floor := RoomFloor.make(shapes[int(state.map.get("boss", 0)) % shapes.size()], rng.randf() < 0.5)
		out.merge({"floor": floor, "half": floor.half, "cut": 0.0, "start": floor.start}, true)
	elif kind == "hub":
		var floor := RoomFloor.make(Rooms.temple())
		# 돌아왔으면 지나온 통로의 문 앞에 선다
		var been: Array = state.tunnels.get("done", [])
		if not been.is_empty():
			var gate := floor.doors[int(been[-1]) % floor.doors.size()] * 0.72
			floor.start = Vector3(gate.x, 0, gate.y)
		out.merge({"floor": floor, "half": floor.half, "cut": 0.0, "start": floor.start}, true)
	# 지역의 모양이 있으면 넓은 방
	elif kind in FIGHTS and Rooms.ALL.has(data["id"]):
		var shapes: Array = Rooms.ALL[data["id"]]
		# 판마다 다른 순서로 돌려 써서 같은 모양이 잇달아 나오지 않는다
		var order := range(shapes.size())
		var shuffle := RandomNumberGenerator.new()
		shuffle.seed = hash([state.seed_value, state.region, "rooms"])
		for i in range(order.size() - 1, 0, -1):
			var j := shuffle.randi_range(0, i)
			var swap: int = order[i]
			order[i] = order[j]
			order[j] = swap
		var floor := RoomFloor.make(shapes[order[state.visited % order.size()]], rng.randf() < 0.5)
		out.merge({"floor": floor, "half": floor.half, "cut": 0.0, "start": floor.start}, true)
	if kind in FIGHTS:
		TerrainMaker.fill(out, data["terrain"], kind == "boss", rng)
	lay_channels(out)
	return out


## 방의 모양에 들어 있는 물길과 갈라진 틈을 지형으로 놓는다
static func lay_channels(out: Dictionary) -> void:
	if not out.has("floor"):
		return
	for item: Array in [["water", (out["floor"] as RoomFloor).shallows], ["gap", (out["floor"] as RoomFloor).rifts]]:
		for loop: PackedVector2Array in item[1]:
			var middle := Vector2.ZERO
			for p in loop:
				middle += p / loop.size()
			out["patches"].append({"type": item[0], "at": Vector3(middle.x, 0, middle.y), "poly": loop})


## 전투 구역에 덧붙는 것. 전투가 끝나면 나타난다
func _roll_extras(kind: String) -> Dictionary:
	var out := {}
	if not kind in ["fight", "mid", "trial"]:
		return out
	var rng := state.rng
	var rolls := {"vending": rng.randf(), "link": rng.randf(), "chest": rng.randf(), "purge": rng.randf(), "sealed": rng.randf()}
	var outer := state.region == Regions.LAST
	out["vending"] = rolls["vending"] < RunRules.VENDING
	out["link"] = not outer and Offers.has_offer(state, "far") and state.visited - state.last_link >= RunRules.LINK_GAP and rolls["link"] < RunRules.LINK
	out["chest"] = kind == "fight" and rolls["chest"] < state.mods.stat("chest_chance", RunRules.CHEST) and Works.owned(save, "chest_1")
	out["purge"] = rolls["purge"] < RunRules.PURGE and not state.mods.of_source("relic").is_empty()
	out["sealed"] = not outer and state.heat >= RunRules.SEALED_HEAT[mini(state.region, Regions.LAST - 1)] and rolls["sealed"] < RunRules.SEALED and Works.owned(save, "sealed")
	for what: String in state.promises:
		if what != "link" or not outer:
			out[what] = true
	if kind == "fight":
		state.promises = []
	return out


# --- 전투 ---

func _fight(plan: Array) -> void:
	game.phase = Game.Phase.FIGHT
	_fight_from = state.record["time"]
	if Rush.on(state):
		Rush.mark(self)
	game.waves.begin(plan, RunRules.WAVE_BREAK, game.fight_rng.randi())


func tick(delta: float) -> void:
	notice_time = maxf(notice_time - delta, 0.0)
	if lesson != null:
		as_seat(game.me, lesson.tick.bind(delta))
	for coin in coins.duplicate():
		coin["left"] -= delta
		if coin["left"] <= 0.0:
			coins.erase(coin)
	for pop in pops.duplicate():
		pop["left"] -= delta
		if pop["left"] <= 0.0:
			pops.erase(pop)
	_blaze_rest = maxf(_blaze_rest - delta, 0.0)
	if not blaze.is_empty():
		blaze["left"] -= delta
		if blaze["left"] <= 0.0:
			blaze = {}
	for who in game.seats:
		if not who.mods.fresh.is_empty():
			_light(who)
	_tick_claims(delta)
	_tick_deadline(delta)
	_tick_fall(delta)
	if game.phase == Game.Phase.FIGHT:
		game.stats["time"] += delta
		_purple_rest = maxf(_purple_rest - delta, 0.0)
		for kit in state.kits:
			kit.record["time"] += delta
		# 적이 눈앞에 있을 때만 상자가 닫힌다
		if not chest.is_empty() and game.waves.spent > _chest_seen:
			_chest_seen = game.waves.spent
			chest["left"] = maxf(chest["left"] - delta, 0.0)
		if rival != null:
			rival.tick(delta)
		game.waves.tick(delta)
		if game.waves.is_cleared() and not game.all_down():
			_cleared()
	for who in game.seats:
		game.take(who)
		if game.input.was_pressed(&"support"):
			_support()
	game.take(game.seats[0])
	if game.seats.size() > 1:
		_tick_raise(delta)


## 이번 판에 일으킨 기록 [누구, 건넨 체력]
var raise_log: Array = []


## 쓰러진 사람 곁에서 F를 누르고 있으면 일으킨다. 손을 떼면 같은 빠르기로 되돌아간다.
## 일으키는 사람은 제 체력의 절반을 건네고, 쓰러진 사람은 그만큼을 받아 일어선다
func _tick_raise(delta: float) -> void:
	for who in game.seats:
		if not who.is_down():
			who.raised = 0.0
			continue
		var helped := game.seats.any(func(mate: Seat) -> bool: return helps(mate, who))
		who.raised = maxf(who.raised + (delta if helped else -delta), 0.0)
		if who.raised >= RunRules.RAISE_TIME - Balance.EPS:
			who.raised = 0.0
			# 여럿이 함께 일으키면 체력이 가장 많은 사람이 건넨다
			var giver: Seat = null
			for mate in game.seats:
				if helps(mate, who) and (giver == null or mate.hero.hp > giver.hero.hp):
					giver = mate
			var back := raise_gift(giver, who)
			giver.hero.hp -= back
			game.take(giver)
			# 체력이 건너간 것이 보이게 둘을 빛줄기로 잇는다
			game.feedback.line(giver.hero.position, who.hero.position, Color(0.6, 1.0, 0.75), "cord")
			raise_log.append([who.index, back])
			game.take(who)
			game.hero.stand_up(back)
			game.feedback.heal(game.hero, back)
			game.feedback.area(game.hero.position, 1.8, Color(0.6, 1.0, 0.75, 0.8))
			game.sfx.play("reward")
	game.take(game.seats[0])


## mate가 who를 일으키면 건네는 체력. 건네다가 쓰러지는 일은 없다
static func raise_gift(mate: Seat, who: Seat) -> float:
	return minf(mate.hero.hp * RunRules.RAISE_SHARE, who.hero.max_hp())


## mate가 쓰러진 who를 일으키는 중인가
func helps(mate: Seat, who: Seat) -> bool:
	return not mate.is_down() and mate.input.is_held(&"interact") and Shapes.flat_distance(mate.hero.position, who.hero.position) <= RunRules.RAISE_REACH


func tally(kind: String, key: String, amount: float) -> void:
	Ledger.add(Ledger.of(state.record), kind, key, amount)


func share(base: String, dealt: float, lifts: Dictionary) -> void:
	Ledger.split(Ledger.of(state.record), base, dealt, lifts)


## 내 치명타의 숫자를 금빛으로 바꾼다
func pop_crit(target: Enemy, _dealt: float) -> void:
	if game.seat == game.me:
		game.numbers.mark(target)


## 한 방, 5초, 이은 타격의 기록을 재고, 내 기록이 크게 바뀌면 숫자를 불태운다
func _peak(ctx: Dictionary) -> void:
	var by: Array = []
	if ctx.has("hit"):
		by = (ctx["hit"] as Combat.Hit).lifts.keys().filter(func(key: String) -> bool: return Ledger.is_own(key))
		var base := game.combat.ledger_key(ctx["hit"])
		if not base in by:
			by.push_front(base)
	var fresh := Peak.note(state.record, ctx["dealt"], by)
	# 첫 구역의 기록은 모두 새것이라 알리지 않는다
	if fresh.is_empty() or game.seat != game.me or int(state.record["rooms"]) < 2:
		return
	for kind in fresh:
		if kind == "hit" and ctx.get("target") is Enemy:
			var foe: Enemy = ctx["target"]
			pops = pops.filter(func(pop: Dictionary) -> bool: return pop["who"] != foe.get_instance_id())
			game.numbers.leave(foe)
			pops.append({"who": foe.get_instance_id(), "at": foe.position + Vector3(0, 2.1, 0), "dealt": ctx["dealt"], "left": CRIT_POP * 1.9, "hot": true})
		elif kind != "hit":
			blaze = {"kind": kind, "value": Peak.of(state.record)[kind], "left": BLAZE}
	if _blaze_rest <= 0.0:
		_blaze_rest = 3.0
		game.sfx.play("blaze")


## 새로 켜진 공명과 각성을 기록하고 알린다
func _light(who: Seat) -> void:
	var items: Array = who.mods.fresh.duplicate()
	who.mods.fresh.clear()
	var shown: Array = []
	for item: Array in items:
		# 바꾸는 사이에 이미 꺼진 것은 알리지 않는다
		if who.mods.find(item[0], item[1]).is_empty():
			who.mods.lit.erase("%s:%s" % item)
			continue
		# 작은 단계는 한 줄로만 알린다. 큰 알림은 공명과 각성과 초월의 것이다
		if item[0] == "step":
			if who == game.me:
				tell("%s가 열렸습니다" % Links.find(item[0], item[1])["name"])
			continue
		var links: Array = who.kit.record.get_or_add("links", [])
		if not "%s:%s" % item in links:
			links.append("%s:%s" % item)
			Album.light(who.kit.save, "%s:%s" % item)
		if who == game.me:
			shown.append(LinkBanner.item_of(who.mods, who.kit.hero, item[0], item[1]))
		else:
			MateCard.show_in(game, who, item[0], item[1])
	if not shown.is_empty():
		LinkBanner.show_in(game, shown)


func notify(event: String, ctx: Dictionary) -> void:
	match event:
		"hit", "effect_hit":
			state.record["dealt"] += ctx["dealt"]
			_peak(ctx)
			# 지원이 준 피해로 다음 지원이 차지는 않는다
			if not (ctx.has("hit") and ((ctx["hit"] as Combat.Hit).tags.has("call") or (ctx["hit"] as Combat.Hit).tags.has("called"))):
				_charge(ctx["dealt"] / RunRules.CALL_DEALT)
		"relic":
			var line: String = Relics.ALL[ctx["id"]]["line"]
			Album.take(save, ctx["id"])
			var found: Array = Ledger.of(state.record)["found"]
			if not ctx["id"] in found:
				found.append(ctx["id"])
			state.record["picked"] = int(state.record.get("picked", 0)) + 1
			var lines: Array = state.record.get_or_add("lines", [])
			if not lines.has(line) and not Relics.LINES[line].get("special", false):
				lines.append(line)
		"hurt":
			if not hurt_here and game.phase == Game.Phase.FIGHT and state.room["kind"] == "sealed":
				say("피해를 받아 봉쇄 구역의 보상을 놓쳤습니다.")
			hurt_here = true
			Peak.broken(state.record)
			state.record["taken"] += ctx["dealt"]
			if ctx.get("attacker") is Enemy:
				var foe := ctx["attacker"] as Enemy
				state.record["foe"] = String((foe as Boss).data["name"]) if foe is Boss else String(BodenLines.NAMES.get(foe.kind, state.record.get("foe", "")))
			_charge(ctx["dealt"] / RunRules.CALL_TAKEN)
		"unguarded":
			# 막다가 보라색 공격에 맞으면 까닭을 알려 준다
			if _purple_rest <= 0.0:
				_purple_rest = 12.0
				say("보라색 공격은 막을 수 없습니다. SPACE로 피하세요.")
		"kill":
			var foe: Enemy = ctx["target"]
			if ctx.has("hit") and (ctx["hit"] as Combat.Hit).tags.has("trap"):
				Companions.count(save, "robin", 1)
			all_seats(func() -> void:
				state.record["kills"] += 1
				Album.defeat(save, foe.kind)
				if foe.elite:
					Companions.count(save, "iskazena", 1)
				_pay_for(foe))
			if foe.is_boss and not game.enemies.any(func(e: Enemy) -> bool: return e.is_boss and not e.dead):
				_fallen = BossFall.note(game, foe) if BossFall.wanted() else {}
				# 마지막 보스가 쓰러지면 부른 적도 멈춘다
				for enemy in game.enemies:
					if not enemy.dead:
						enemy.dead = true
						enemy.visible = false


## 처음 보는 지형은 한 번 알려 준다
func _meet_ground(patches: Array) -> void:
	if patches.any(func(patch: Dictionary) -> bool: return patch["type"] == "gap" and patch.has("travel")):
		all_seats(func() -> void:
			if not save.data["seen"].has("moving_gap"):
				save.data["seen"]["moving_gap"] = true
				say("보랏빛으로 찢어진 틈이 점선을 따라 오갑니다. 빠지면 다치니, 비켜서거나 대쉬로 건너세요."))


## 처음 보는 정예의 특성은 한 번 알려 준다
func meet_affix(id: String) -> void:
	all_seats(func() -> void:
		if not save.data["seen"].has("affix_" + id):
			save.data["seen"]["affix_" + id] = true
			say("정예의 특성 '%s': %s" % [Affixes.ALL[id]["name"], Affixes.ALL[id]["say"]]))


## 쓰러뜨린 적이 크레딧을 준다. 불러낸 적은 끝없이 나올 수 있으므로 주지 않는다
func _pay_for(foe: Enemy) -> void:
	if foe.caller != null:
		return
	var amount := 0.0
	if foe.is_boss:
		var bosses: int = boss_kinds().size()
		amount = RunRules.KILL_BOSS / float(bosses)
	elif foe is Foe and (foe as Foe).data.get("mid_boss", false):
		amount = RunRules.KILL_MID * (0.5 if foe is PackMate else 1.0)
	else:
		amount = float(Foes.ALL.get(foe.kind, {}).get("cost", 0.0)) * RunRules.KILL_CREDITS * (RunRules.KILL_ELITE if foe.elite else 1.0)
	if amount <= 0.0:
		return
	amount = state.mods.stat("bounty", amount)
	if amount <= 0.0:
		return
	var got := maxi(roundi(state.mods.stat("credit_gain", amount)), 1)
	state.credits += got
	state.record["bounty"] = int(state.record.get("bounty", 0)) + got
	if game.seat == game.me:
		coins.append({"pos": foe.position, "amount": got, "left": COIN_TIME})


## 지원 요청을 주는 것: 부름 유물, 없으면 지원 요청을 켜는 물건
func _call_relic() -> Dictionary:
	var relic := Offers.in_slot(state, "call")
	if relic.is_empty() and state.mods.has_flag("own_call"):
		return state.mods.of_source("keepsake")[0]
	return relic


func can_call() -> bool:
	return not _call_relic().is_empty()


func _charge(amount: float) -> void:
	if not _call_relic().is_empty():
		state.call = clampf(state.call + state.mods.stat("call_gain", amount), 0.0, RunRules.CALL_MAX)


## R: 게이지가 가득이면 모두, 아니면 1칸을 쓴다
func _support() -> void:
	if _call_relic().is_empty() or state.call < 1.0 - Balance.EPS or game.hero.dead:
		return
	var charge := 4 if state.call >= RunRules.CALL_MAX - Balance.EPS else 1
	state.call = maxf(state.call - charge, 0.0)
	game.feedback.shake(0.2, 0.2)
	# 부르는 순간에는 잠깐 다치지 않는다
	game.hero.invuln = maxf(game.hero.invuln, RunRules.CALL_SAFE)
	var data: Dictionary = _call_relic()["data"]
	var line: Dictionary = Relics.LINES.get(data.get("line", ""), {})
	if line.has("who"):
		CallCut.play(game.hud, line["who"], data["name"], line["color"], charge >= 4)
	game.event("call", {"charge": charge, "pos": game.hero.position})


## 쓰러졌다가 그 자리에서 되살아났다
func saved(cause: Array) -> void:
	say("쓰러뜨린 공격: %s" % Harm.words(cause))


func try_revive() -> float:
	var ctx := {"revive": 0.0, "pos": game.hero.position}
	game.event("death", ctx)
	if ctx["revive"] > 0.0:
		return ctx["revive"]
	if state.revives <= 0:
		return 0.0
	state.revives -= 1
	state.record["revived"] = true
	say("긴급 소생! 다시 일어섰습니다. (남은 횟수 %d번)" % state.revives)
	return game.hero.max_hp() * state.mods.stat("revive_ratio", RunRules.REVIVE_HEAL)


## 보스가 쓰러지는 장면의 길이(초). 음수면 화면이 있을 때만 보여 준다. 시험은 0이나 길이를 넣는다
static var fall_time: float = -1.0
var _falling: float = 0.0
var _fallen: Dictionary = {}


func _fall_length() -> float:
	return fall_time if fall_time >= 0.0 else (BossFall.LONG if BossFall.wanted() else 0.0)


## 보스의 마지막 순간: 남은 공격을 모두 지우고, 모두가 다치지 않은 채 지켜본다. 끝나면 _cleared가 이어진다
func _watch_fall() -> void:
	game.phase = Game.Phase.READY
	game.waves.reset()
	game.clear_hostile()
	for zone in game.zones:
		zone.queue_free()
	game.zones.clear()
	_falling = _fall_length()
	for who in game.seats:
		who.input.mute = true
		who.hero.statuses.clear()
		who.hero.invuln = maxf(who.hero.invuln, _falling + 0.5)
		who.hero.fall_safe = maxf(who.hero.fall_safe, _falling + 0.5)
	if BossFall.wanted() and not _fallen.is_empty():
		BossFall.play(game, _fallen, _falling)
	_fallen = {}


func _tick_fall(delta: float) -> void:
	if _falling <= 0.0:
		return
	_falling -= delta
	if _falling <= 0.0:
		for who in game.seats:
			who.input.mute = false
		_cleared(true)


func _cleared(watched: bool = false) -> void:
	if state.room["kind"] == "boss" and not watched and _fall_length() > 0.0:
		_watch_fall()
		return
	game.phase = Game.Phase.READY
	as_seat(game.me, func() -> void: FightBanner.clear(game, _clear_words(), state.room["kind"] == "boss" and chest.is_empty(), not watched))
	game.waves.reset()
	for shot in game.projectiles:
		shot.queue_free()
	game.projectiles.clear()
	for ring in game.rings:
		ring.queue_free()
	game.rings.clear()
	for zone in game.zones:
		zone.queue_free()
	game.zones.clear()
	all_seats(_won_here)
	if not chest.is_empty():
		var ratio := clampf(float(chest["left"]) / float(chest["full"]), 0.2, 1.0)
		var prize: Dictionary = chest["prize"].duplicate()
		if prize.get("amount", 1) > 4:
			prize["amount"] = ceili(prize["amount"] * ratio)
		var quick := ratio >= RunRules.CHEST_QUICK
		chest = {}
		var alone := game.seats.size() == 1
		tell(("%s보급 상자에서 %s을(를) 얻었습니다." if alone else "%s보급 상자에서 %s이(가) 나왔습니다.") % ["빠르게 해치웠습니다! 덤 %d 크레딧, " % RunRules.CHEST_EXTRA["amount"] if quick else "", Rewards.title(prize)])
		if quick:
			all_seats(func() -> void: give(RunRules.CHEST_EXTRA.duplicate(), Callable()))
		if alone:
			give(prize, _open_doors)
		else:
			_open_doors()
			_lay_reward(prize)
		return
	game.event_all("room_end", func() -> Dictionary: return {"kind": state.room["kind"], "hurt": hurt_here})
	var reward: Dictionary = state.room["reward"]
	match state.room["kind"]:
		"boss":
			_boss_down()
			return
		"trial":
			reward = {"type": "relic", "line": rival.line}
			_end_trial()
		"sealed":
			# 피해를 받은 사람만 보상을 놓치고, 대신 체력 1을 회복한다
			var hurt := people().filter(func(who: Seat) -> bool: return who.kit.hurt_here)
			if hurt.size() == people().size():
				reward = {"type": "heal", "amount": 1}
			else:
				for who: Seat in hurt:
					_missed[who.index] = true
	_check_tunnel()
	if reward.is_empty():
		_after_reward()
		return
	# 화면이 있으면 '전투 종료' 소리가 보상 소리를 대신한다
	if not FightBanner.wanted():
		game.sfx.play("reward")
	_lay_reward(reward, _after_reward)
	for who in people():
		if _missed.has(who.index):
			as_seat(who, func() -> void:
				_remove("reward")
				game.hero.heal(1.0))


## 한 사람이 전투를 이긴 뒤. 쓰러져 있었으면 먼저 일어난다
func _won_here() -> void:
	var hero := game.hero
	if hero.dead:
		hero.stand_up(hero.max_hp() * RunRules.RAISE_HEAL)
	if hero.hp < hero.max_hp() * 0.3:
		Companions.count(save, "boden", 1)
	if not hurt_here:
		Companions.count(save, "baekha", 1)
	_reward_feat()
	hero.heal(state.mods.stat("room_heal", 0.0))
	state.mods.encounter_done()
	_note_blessings()
	if chest.is_empty():
		MetaRules.encounter(save, state)


## 보상이 놓이는 자리
func _center() -> Vector3:
	return Arena.floor.center if Arena.floor != null else Vector3.ZERO


func _lay_reward(reward: Dictionary, first: Callable = Callable(), all: Callable = Callable()) -> void:
	pending_reward = reward
	_note_gain(reward)
	_claims.clear()
	_picking.clear()
	_on_first = first
	_on_all = all
	_claim_left = CLAIM_TIME
	game.add_prop(_center(), {"label": Rewards.title(reward), "color": Rewards.color(reward), "shape": "orb", "data": {"role": "reward", "model": Trinket.kind_of(reward)},
		"action": _take_reward})


func _take_reward() -> void:
	if game.seats.size() > 1:
		claim(game.seat)
		return
	var reward := pending_reward
	pending_reward = {}
	_remove("reward")
	give(reward, _on_first)


## 바닥의 보상에 제 몫이 남아 있는가
func owes(who: Seat) -> bool:
	return game.seats.size() > 1 and not pending_reward.is_empty() and not _claims.has(who.index) and not _missed.has(who.index)


func owing() -> Array[Seat]:
	return people().filter(owes)


## 한 사람이 제 몫을 줍는다. 다른 사람의 몫은 그대로 남는다
func claim(who: Seat) -> void:
	if not owes(who):
		return
	var first := _claims.is_empty()
	var reward := pending_reward.duplicate(true)
	_claims[who.index] = true
	_picking[who.index] = true
	as_seat(who, func() -> void:
		_remove("reward")
		give(reward, func() -> void: _picking.erase(who.index)))
	if first and _on_first.is_valid():
		as_lead(_on_first)


func _choosing(who: Seat) -> bool:
	return net.asks.has(who.index) if net != null else _picking.has(who.index)


## 모두 받아야 이어지는 보상(갈림길의 시험)을 기다린다. 자리를 비운 사람의 몫은 시간이 지나면 대신 줍는다
func _tick_claims(delta: float) -> void:
	if not _missed.is_empty() and _claims.is_empty() and not pending_reward.is_empty() and owing().is_empty():
		# 보상을 받을 사람이 모두 떠났다. 남은 사람이 갇히지 않게 문을 연다
		pending_reward = {}
		all_seats(_remove.bind("reward"))
		as_lead(_on_first)
	if not _on_all.is_valid():
		return
	_claim_left -= delta
	if _claim_left <= 0.0 and net != null:
		for who in owing():
			claim(who)
	if not owing().is_empty() or people().any(_choosing):
		return
	var work := _on_all
	_on_all = Callable()
	pending_reward = {}
	as_lead(work)


## 각자 쓰는 것은 그 사람에게만 없어지고, 모두 쓰면 치운다
const OWN: Array[String] = ["reward", "purge", "fountain", "garden", "story", "far"]


func _remove(role: String) -> void:
	if role in OWN and game.seats.size() > 1:
		for prop in game.props:
			if prop.data.get("role", "") == role:
				prop.done_by[game.seat.index] = true
				if game.seat == game.me:
					prop.visible = false
				if people().any(func(who: Seat) -> bool: return not prop.done_by.has(who.index)):
					return
	for prop: Prop in game.props.duplicate():
		if prop.data.get("role", "") == role:
			game.props.erase(prop)
			prop.queue_free()


## 보상을 받은 뒤: 덧붙는 장치가 나타나고 문이 열린다
func _after_reward() -> void:
	var half := Arena.half
	# 판매기, 분해기, 상자, 연결 지대, 봉쇄 구역
	var spots: Array[Vector3] = [Vector3(-half.x + 2.0, 0, 1.5), Vector3(half.x - 2.0, 0, 1.5), Vector3(half.x - 2.5, 0, half.y - 2.5),
		Vector3(-half.x + 2.5, 0, half.y - 2.5), Vector3(0, 0, half.y - 2.0)]
	if Arena.floor != null:
		var taken: Array[Vector3] = [_center()]
		for door in doors:
			taken.append(door.position)
		spots = Arena.floor.nooks(5, taken)
	if extras.get("vending", false):
		_add_vending(spots[0])
	if extras.get("purge", false):
		game.add_prop(spots[1], {"label": "유물 분해기", "color": Color(0.8, 0.4, 0.4), "action": _purge, "data": {"role": "purge"}})
	if extras.get("chest", false):
		game.add_prop(spots[2], {"label": "시간제 보급 상자", "sub": "열면 전투가 시작됩니다", "color": Color(0.9, 0.7, 0.2),
			"action": _open_chest, "data": {"role": "chest"}})
	if extras.get("link", false):
		var cost := RunRules.LINK_COST + ceili(state.number / 10.0)
		if state.mods.has_flag("free_link"):
			cost = 0
		var side := _spec("link", state.index, {"cost": cost, "exits": _door_specs()})
		game.add_prop(spots[3], {"label": "공간의 균열", "sub": "너머에 먼 빛의 유물" + (" · 들어가려면 체력 %d" % cost if cost > 0 else ""), "color": Relics.LINES["far"]["color"],
			"action": _leave.bind(side), "data": {"role": "link"}})
	if extras.get("sealed", false):
		var prize := Rewards.draw(state, state.rng, [], true)
		prize["boost"] = true
		var side := _spec("sealed", state.index, {"reward": prize, "exits": _door_specs()})
		game.add_prop(spots[4], {"label": "봉쇄 구역", "sub": "피해를 받지 않고 이기면 얻는 보상: " + Rewards.title(prize), "color": Color(0.9, 0.2, 0.3),
			"action": _leave.bind(side), "data": {"role": "sealed"}})
	extras = {}
	_open_doors()


func _boss_down() -> void:
	if Rush.on(state):
		Rush.beaten(self)
		return
	tell("%s을(를) 돌파했습니다" % Regions.ALL[state.region]["name"])
	all_seats(_boss_pay.bind(state.region))
	if state.region == Regions.LAST:
		all_seats(func() -> void: state.hp = game.hero.hp)
		game._finish(true)
		return
	_open_doors()


## 보스를 이긴 한 사람의 몫
func _boss_pay(region: int) -> void:
	state.record["bosses"].append(region)
	if not hurt_here and not game.hero.dead:
		state.record.get_or_add("clean", []).append(region)
	var shards: int = save.data["money"]["shard"]
	_settle_debt()
	if state.used.has("early_pact"):
		state.used.erase("early_pact")
		Companions.count(save, "bryn", 1)
	if not state.mods.of_source("pact").is_empty() and Companions.deed(save, state, "bryn"):
		say("브린의 호감도가 올랐습니다.")
	for line: String in BossRewards.grant(save, state, region):
		say(line)
	_gained("shard", save.data["money"]["shard"] - shards)
	state.credits += int(state.credits * state.mods.stat("region_interest", 0.0))


## 갚기로 한 지역의 보스를 이기면 외상을 갚는다. 모자라면 가장 최근 유물을 담보로 내준다
func _settle_debt() -> void:
	if state.debt <= 0 or state.region < state.debt_due:
		return
	var loans: Array = state.record.get("loans", [])
	if not loans.is_empty():
		loans[-1]["earned"] = int(state.record.get("earned", 0)) - int(loans[-1]["from"])
		loans[-1]["paid"] = state.credits >= state.debt
	if state.credits >= state.debt:
		state.credits -= state.debt
		Companions.count(save, "sirius", state.debt)
		say("외상 %d 크레딧을 갚았습니다." % state.debt)
		if Companions.deed(save, state, "sirius"):
			say("시리우스의 호감도가 올랐습니다.")
	else:
		var pledge := collateral()
		if pledge.is_empty():
			state.credits = 0
			say("외상을 다 갚지 못해 크레딧을 모두 냈습니다.")
		else:
			change_mods(func() -> void: state.mods.detach("relic", pledge["id"]))
			say("외상을 갚지 못해 '%s'을(를) 담보로 내주었습니다." % pledge["data"]["name"])
	state.debt = 0


## 갚지 못하면 내줄 유물: 가장 최근에 얻은 것
func collateral() -> Dictionary:
	var owned := state.mods.of_source("relic").filter(func(e: Dictionary) -> bool: return e["data"].get("pickable", true) and e["left"] < 0)
	return owned[-1] if not owned.is_empty() else {}


# --- 문 ---

func _exits(room: Dictionary) -> Array:
	if room.has("exits"):
		return room["exits"]
	if Rush.on(state):
		return Rush.exits(self, room)
	if room["region"] == Regions.LAST:
		return _outer_exits(room)
	var data: Dictionary = Regions.ALL[state.region]
	if room["kind"] == "boss":
		return [_spec("rest", state.index)]
	if room["kind"] == "rest":
		return [{"kind": "next_region", "reward": {}}]
	var out: Array = []
	var taken: Array = []
	for id: int in state.map["nodes"][state.node]["next"]:
		out.append(_node_spec(state.map["nodes"][id], taken))
	return out


## 지도의 방 하나를 문의 정보로. 보상은 바로 앞에 와서야 정해진다
func _node_spec(node: Dictionary, taken: Array) -> Dictionary:
	var kind: String = node["kind"]
	var out := _spec(kind, node["row"], {"node": node["id"]})
	if node["mystery"]:
		out["mystery"] = true
	match kind:
		"fight":
			var reward := Rewards.draw(state, state.rng, taken, not node["blue"], node["blue"])
			taken.append(reward)
			return _fight_door(out, reward, node["skull"])
		"mid":
			var lines := Offers.lines(state)
			out["reward"] = {"type": "relic", "boost": true, "line": lines[state.rng.randi_range(0, lines.size() - 1)]}
		"sealed":
			out["reward"] = Rewards.draw(state, state.rng, [], true)
			out["reward"]["boost"] = true
	return out


func _fight_door(spec: Dictionary, reward: Dictionary, skull: bool) -> Dictionary:
	if skull and reward["type"] != "trial":
		reward["skull"] = true
	return spec.merged({"kind": "trial" if reward["type"] == "trial" else "fight", "reward": reward, "skull": skull and reward["type"] != "trial"}, true)


## 외우주: 중앙 ↔ 통로(구역 3개). 좌표를 찾으면 빛의 근원으로 가는 문이 열린다
func _outer_exits(room: Dictionary) -> Array:
	var next := state.index + 1
	if room["kind"] == "hub":
		var out: Array = []
		for t in RunRules.TUNNELS:
			if not state.tunnels["done"].has(t):
				out.append(_spec("fight", next, {"tunnel": t, "step": 1}))
		if state.tunnels["found"]:
			out.append(_spec("boss", next))
		return out
	var step: int = room.get("step", 0)
	if step > 0 and step < RunRules.TUNNEL_ROOMS - 1:
		# 가운데 구역은 탐사선에 가져갈 재화를 준다. 판의 세기는 통로마다 그대로다
		return [_spec("fight", next, {"tunnel": room["tunnel"], "step": step + 1, "reward": Rewards.draw(state, state.rng, [], false, true)})]
	if step == RunRules.TUNNEL_ROOMS - 1:
		var mid: bool = state.tunnels["mids"].has(room["tunnel"])
		var reward := Rewards.draw(state, state.rng, [], true)
		if reward["type"] == "trial":
			reward = {"type": "relic", "line": reward["lines"][0]}
		if mid:
			reward["boost"] = true
		return [_spec("mid" if mid else "fight", next, {"tunnel": room["tunnel"], "step": step + 1, "reward": reward})]
	return [_spec("hub", state.index)]


func _check_tunnel() -> void:
	var room := state.room
	if state.region != Regions.LAST or room.get("step", 0) != RunRules.TUNNEL_ROOMS:
		return
	state.tunnels["done"].append(room["tunnel"])
	if room["tunnel"] == state.tunnels["holder"]:
		state.tunnels["found"] = true
		# 신전으로 돌아가면 길이 열리는 장면이 한 번 나온다
		state.tunnels["fresh"] = true
		if LightRoad.wanted() and not doors.is_empty():
			LightRoad.make(game, game.me.hero.position, doors[0].position)
			game.sfx.play("spirit")
		tell("항로 좌표를 찾았습니다! 중앙 구역에서 빛의 근원으로 갈 수 있습니다.")


## 신전에서 보스의 문이 서는 자리: 상점 바로 위쪽
const LIGHT_GATE := Vector3(0, 0, -7.4)

## 신전의 문: 통로마다 제자리가 있고, 빛의 근원으로 가는 문은 상점 위쪽에 따로 선다
func _gate_place(spec: Dictionary) -> Array:
	if not spec.has("tunnel"):
		return [LIGHT_GATE, 0.0]
	var place := Arena.floor.doors[int(spec["tunnel"]) % Arena.floor.doors.size()]
	var inward := Arena.floor.inward(place)
	return [Vector3(place.x + inward.x * 0.4, 0, place.y + inward.y * 0.4), atan2(inward.x, inward.y)]


## 이미 지나온 통로에는 닫힌 문만 남는다
func _close_tunnels() -> void:
	for t: int in state.tunnels.get("done", []):
		var place := _gate_place({"tunnel": t})
		var gate := game.add_prop(place[0], {"label": "지나온 통로", "shape": "door", "enabled": false, "color": Color(0.3, 0.32, 0.4), "reach": 0.0, "data": {"role": "spent"}})
		gate.rotation.y = place[1]


func _add_doors(specs: Array) -> void:
	var half := Arena.half
	# 보스 러시의 문은 글이 길어 넓게 세운다
	var gap := minf(13.0 if Rush.on(state) else 5.5, (half.x * 2.0 - 5.0) / maxf(specs.size() - 1, 1))
	for i in specs.size():
		var at := Vector3((i - (specs.size() - 1) * 0.5) * gap, 0, -half.y + 0.4)
		var turn := 0.0
		if Arena.floor != null and Arena.floor.temple:
			var spot := _gate_place(specs[i])
			at = spot[0]
			turn = spot[1]
		elif Arena.floor != null:
			# 문이 하나면 가운데, 둘이면 양 끝 자리
			var places := Arena.floor.doors
			var place := places[1 if specs.size() == 1 else i * (places.size() - 1) / (specs.size() - 1)]
			var inward := Arena.floor.inward(place)
			at = Vector3(place.x + inward.x * 0.4, 0, place.y + inward.y * 0.4)
			turn = atan2(inward.x, inward.y)
		var door := game.add_prop(at, {"shape": "door", "enabled": false, "color": Color(0.5, 0.55, 0.6), "reach": 2.0, "data": {"role": "door"}})
		door.rotation.y = turn
		if Arena.floor != null and Arena.floor.temple and not specs[i].has("tunnel"):
			door.scale = Vector3.ONE * 1.25
			# 길이 열리는 장면이 나올 때는 장면이 이 일을 한다
			if not state.tunnels.get("fresh", false) or not _shows_path():
				game.feedback.plainly(game.feedback.shockwave.bind(at, 5.0, Color(1.0, 0.85, 0.5)))
		doors.append(door)
		_dress(door, specs[i])
		if _late_door():
			# 바다에서 머리를 내미는 해룡과 겹치지 않게, 이긴 뒤에 방의 위쪽 가운데로 나타난다
			door.position = Vector3(at.x * 0.6, 0, -half.y * 0.42)
			door.rotation.y = 0.0
			door.visible = false


## 모두 쓰러졌을 때: 판을 끝내지 않고 이어 가면 true
func spares(delta: float) -> bool:
	return Rush.spares(self, delta)


## 문이 보스를 이긴 뒤에야 나타나는 방인가
func _late_door() -> bool:
	return state.room.get("kind", "") == "boss" and Regions.ALL[state.region]["id"] == "ohsone"


## 시리우스로 플레이하면 흑령회 상인이 가게를 본다
func _shop_name() -> String:
	return "시리우스 상점"


## 시리우스가 일행에 있으면 상점은 비어 있고 구조물만 있다
func _keeper_away() -> bool:
	return game.seats.any(func(who: Seat) -> bool: return who.kit != null and who.kit.hero == "sirius")


func _dress(door: Prop, spec: Dictionary) -> void:
	door.data["room"] = spec
	var reward: Dictionary = spec["reward"]
	if Rush.on(state):
		_dress_rush(door, spec)
		return
	var kinds := {"boss": "보스", "shop": _shop_name(), "mid": "중간 보스", "story": "이야기 구역", "garden": "가시 정원", "fountain": "치료 장치", "rest": "휴식 구역",
		"hub": "중앙 구역", "next_region": "다음 지역으로"}
	var kind: String = spec["kind"]
	door.label = kinds.get(kind, "")
	# 어떤 방인지 한 줄. 보상이 있는 방은 아래에서 보상의 설명으로 바뀐다
	door.sub = MapIcons.ABOUT.get(kind, "")
	door.data.erase("about")
	if not reward.is_empty():
		door.label = Rewards.title(reward)
		door.sub = MapIcons.WITH.get(kind, "")
		# 처음 보는 계열도 무엇인지 알 수 있게 한 줄 적는다
		var about := Rewards.about(reward)
		if about != "":
			door.data["about"] = [about, Rewards.color(reward)]
	elif spec.has("tunnel") and spec["step"] == 1:
		door.label = "통로 %d" % (spec["tunnel"] + 1)
		door.sub = "중간 보스가 지킵니다. 쓰러뜨리면 더 좋은 유물을 얻습니다." if state.tunnels["mids"].has(spec["tunnel"]) else "끝까지 가면 항로 좌표를 찾을 수도 있습니다."
	if spec.get("skull", false):
		door.sub = "적이 더 강한 대신, 탐사선에 가져갈 보상이 많습니다."
	door.data["icon"] = "skull" if spec.get("skull", false) else kind
	if spec.get("mystery", false):
		door.label = MapIcons.NAMES["mystery"]
		door.sub = MapIcons.ABOUT["mystery"]
		door.data["icon"] = "mystery"
		door.data.erase("about")
	door.action = _leave.bind(spec)
	if kind in ["fight", "trial", "mid"] and not reward.is_empty():
		door.alt = _reroll.bind(door)
		if state.dice > 0:
			door.sub += ("  " if door.sub != "" else "") + "T: 다시 뽑기"


func _dress_rush(door: Prop, spec: Dictionary) -> void:
	door.data["icon"] = "boss" if spec["kind"] == "boss" else "rest"
	match spec["kind"]:
		"boss":
			var about: Dictionary = Bosses.find(Rush.kinds(spec)[0])
			door.label = ("챌린지 보스  " if spec.get("challenge", false) else "") + Rush.names(spec)
			door.sub = ("이기면 유물 2개를 더 고릅니다. 지면 끝납니다." if Rush.cornered(state) else "이기면 유물 2개를 더 고릅니다. 져도 이어집니다.") if spec.get("challenge", false) else "%s  ·  %s" % [Regions.ALL[spec["region"]]["name"], about.get("title", "")]
			if spec.get("challenge", false):
				door.data["icon"] = "skull"
				door.data["about"] = [about.get("title", ""), Color(1.0, 0.55, 0.45)]
		"rush_end":
			door.label = "보스 러시 마치기"
			door.sub = "모든 행성의 보스를 쓰러뜨렸습니다."
		_:
			door.label = "대기 구역"
			door.sub = "보상을 고르고 다음 행성으로 갈 채비를 합니다."
	door.action = _dare.bind(door, spec) if spec.get("challenge", false) else _leave.bind(spec)


## 챌린지 보스의 문: 어렵고 꼭 가지 않아도 되는 싸움임을 한 번 알리고 들어간다. 함께할 때는 고르는 사람마다 본다
func _dare(door: Prop, spec: Dictionary) -> void:
	if owes(game.seat) or net != null and (net.leaving or net.votes.get(game.seat.index) == door):
		_leave(spec)
		return
	ui.ask({"title": "챌린지 보스", "body": "이 컨텐츠는 어려운 컨텐츠입니다.\n'배수진' 계약을 맺어 건너뛸 수 없고, 지면 보스 러시가 끝납니다." if Rush.cornered(state) else "이 컨텐츠는 어려운 컨텐츠이며, 필수가 아닙니다.\n들어가지 않아도, 도전했다가 져도 보스 러시는 이어집니다.", "options": [{"title": "도전하기"}], "cancel": "돌아가기",
		"on_pick": func(_i: int) -> void:
			if not is_instance_valid(door) or not door.enabled:
				return
			if net != null:
				net.choose_door(game.seat, door)
			else:
				_leave(spec)})


func _reroll(door: Prop) -> void:
	if state.dice <= 0 or not door.enabled:
		return
	state.dice -= 1
	Companions.count(save, "cheshire", 1)
	var spec: Dictionary = door.data["room"]
	var others: Array = []
	for item in doors:
		if not item.data["room"]["reward"].is_empty():
			others.append(item.data["room"]["reward"])
	# 외우주 통로의 가운데 구역은 다시 뽑아도 탐사선의 재화다
	var reward := Rewards.draw(state, state.rng, others, spec["kind"] == "mid", spec.has("tunnel") and spec["kind"] == "fight" and spec["step"] < RunRules.TUNNEL_ROOMS)
	# 강화된 보상은 다시 뽑아도 강화된 채다
	if spec["reward"].get("boost", false):
		reward["boost"] = true
	if spec["kind"] == "mid":
		if reward["type"] == "trial":
			reward = {"type": "relic", "line": reward["lines"][0], "boost": true}
		spec = spec.merged({"reward": reward}, true)
	else:
		spec = _fight_door(spec, reward, state.map["nodes"][spec["node"]]["skull"] if spec.has("node") and state.region < Regions.LAST else false)
	if spec.has("node") and state.region < Regions.LAST:
		state.map["nodes"][spec["node"]]["blue"] = not Rewards.is_gold(reward)
	for item in doors:
		_dress(item, spec if item == door else item.data["room"])


func _door_specs() -> Array:
	return doors.map(func(d: Prop) -> Dictionary: return d.data["room"])


func _open_doors() -> void:
	for door in doors:
		door.enabled = true
		if not door.visible:
			door.visible = true
			door.position = game.terrain.push_out(door.position, 1.3)
			game.feedback.plainly(game.feedback.shockwave.bind(door.position, 3.2, Color(0.55, 0.9, 1.0)))
			game.feedback.plainly(game.feedback.fall.bind(door.position, Color(0.7, 0.95, 1.0)))


func _leave(next: Dictionary) -> void:
	if next.get("cost", 0) > 0 and game.hero.hp <= next["cost"]:
		say("체력이 부족합니다.")
		return
	if owes(game.seat):
		say("먼저 %s을(를) 받아 주세요." % Rewards.title(pending_reward))
		return
	# 함께할 때는 저마다 갈 곳에 서서 고르고, 모두 고르면 떠난다
	if net != null and not net.leaving:
		net.choose_door(game.seat, game.focus_prop)
		return
	if next.get("cost", 0) > 0:
		game.hero.hp -= next["cost"]
		for who in game.seats:
			if who != game.seat:
				who.hero.hp = maxf(who.hero.hp - next["cost"], minf(who.hero.hp, 1.0))
	as_lead(_go_on.bind(next))


## 일행 모두 다음 구역으로
func _go_on(next: Dictionary) -> void:
	if next["kind"] == "rush_end":
		all_seats(func() -> void: state.hp = game.hero.hp)
		game._finish(true)
		return
	game.event_all("room_exit", func() -> Dictionary: return {"kind": state.room["kind"]})
	all_seats(func() -> void:
		state.hp = game.hero.hp
		state.over = game.hero.over
		state.e_cooldown = game.hero.e_cooldown)
	state.visited += 1
	if next["kind"] == "link":
		state.last_link = state.visited
	if next["kind"] == "next_region":
		all_seats(func() -> void: state.toll = state.mods.has_flag("region_toll"))
		_open_region(state.region + 1)
		next = _spec("hub", 1) if state.region == Regions.LAST else _spec("empty" if Regions.ALL[state.region]["first_empty"] else "fight", 1, {"node": 0})
		if next["kind"] == "fight":
			next["reward"] = Rewards.draw(state, state.rng)
	elif next.has("tunnel") and state.tunnels["first"] < 0:
		# 처음 고른 통로에는 좌표가 없다
		state.tunnels["first"] = next["tunnel"]
		if state.tunnels["holder"] == next["tunnel"]:
			state.tunnels["holder"] = (int(next["tunnel"]) + state.rng.randi_range(1, RunRules.TUNNELS - 1)) % RunRules.TUNNELS
	if not next["reward"].is_empty():
		state.blue_streak = 0 if Rewards.is_gold(next["reward"]) else state.blue_streak + 1
	if net != null:
		# 한 틱의 계산을 모두 마친 뒤에 옮긴다. 그래야 옮긴 순간의 판을 그대로 다시 만들 수 있다
		net.next_room = next
	else:
		enter(next)


# --- 전투가 없는 구역 ---

func _furnish(kind: String) -> void:
	match kind:
		"shop":
			_add_merchant(Vector3.ZERO, false)
		"hub":
			_add_merchant(Vector3.ZERO, true)
			_close_tunnels()
		"fountain":
			_add_fountain(Vector3.ZERO)
		"camp":
			if int(state.room["after"]) >= 0:
				# 문의 글과 겹치지 않게 아래쪽 옆에 둔다
				_add_fountain(Vector3(-7, 0, 2.5))
		"rest":
			_add_fountain(Vector3(-5, 0, 0))
			_add_merchant(Vector3(0, 0, 0), false)
			if Works.owned(save, "keepsake_rest"):
				game.add_prop(Vector3(5, 0, 0), {"label": "소지품 바꾸기", "color": Color(0.7, 0.6, 0.9), "action": func() -> void: ui.station("keepsakes"),
					"data": {"role": "keepsakes"}})
		"garden":
			state.used["garden"] = true
			save.data["seen"]["bryn"] = true
			# 브린으로 플레이하면 자신이 예전에 심어 둔 덩굴과 계약한다
			var alone := hero_id() == "bryn"
			game.add_prop(Vector3.ZERO, {"label": "브린이 두고 간 덩굴" if alone else "브린", "sub": "계약은 거절해도 됩니다", "shape": "box" if alone else "person", "color": Color(0.35, 0.15, 0.45), "data": {"role": "garden"},
				"action": _offer_pact.bind(_roll_pacts(), Companions.level(save, "bryn") >= 2)})
		"story":
			var story := Stories.pick(Regions.ALL[state.region]["id"], int(save.data["stats"]["runs"]))
			game.add_prop(Vector3.ZERO, {"label": story["who"], "shape": story.get("shape", "person"), "color": Color(0.8, 0.75, 0.6), "action": _tell.bind(story),
				"data": {"role": "story"}})
		"link":
			game.add_prop(Vector3.ZERO, {"label": "먼 빛", "sub": "저주를 견디면 축복이 되는 유물", "shape": "orb", "color": Relics.LINES["far"]["color"], "data": {"role": "far"},
				"action": func() -> void:
					_remove("far")
					_note_gain({"type": "relic", "line": "far"})
					give({"type": "relic", "line": "far"}, Callable())})


func _roll_pacts() -> Array:
	return Pacts.roll(state.rng, 3 if Companions.level(save, "bryn") >= 1 else 2, false, state.hero)


func _offer_pact(ids: Array, again: bool) -> void:
	var alone := hero_id() == "bryn"
	var request := {"title": "브린이 두고 간 덩굴" if alone else "브린", "who": "" if alone else "bryn", "mood": "offer", "kind": "pact", "ids": ids, "body": ("예전에 심어 둔 덩굴에 열매가 맺혔습니다. 손을 대면 계약이 맺어집니다." if alone else "\"선택은 당신 몫입니다. 댓가도 마찬가지일 뿐\"") + "\n계약은 하나만 맺을 수 있으며, 탐사가 끝날 때까지 이어집니다.",
		"options": ids.map(Pacts.card)
				+ [{"title": "거절하기", "note": "대가 없음", "text": ("덩굴 밑에 묻어 둔 %d 크레딧을 꺼냅니다." if alone else "브린이 배웅 선물로 %d 크레딧을 줍니다.") % Pacts.FAREWELL["amount"]}],
		"cancel": "조금 더 생각하기", "on_pick": func(i: int) -> void:
			_remove("garden")
			if i == ids.size():
				give(Pacts.FAREWELL, Callable())
				return
			Companions.count(save, "bryn", 1)
			sign_pact(ids[i])}
	if again:
		request["reroll"] = func() -> void:
			var next := _roll_pacts()
			for prop in game.props:
				if prop.data.get("role", "") == "garden":
					prop.action = _offer_pact.bind(next, false)
			_offer_pact(next, false)
		request["reroll_text"] = "다른 열매 보기 (1번)"
	ui.ask(request)


func sign_pact(id: String) -> void:
	change_mods(func() -> void: state.mods.attach("pact", id), false)
	var pact := Pacts.find(id)
	say("계약을 맺었습니다: %s" % pact["name"])
	if pact.has("now"):
		give(pact["now"], Callable())


const NOTHING := {"resonance": "레벨을 올릴 유물이 없습니다", "rarity_up": "등급을 올릴 유물이 없습니다", "upgrade": "더 붙일 개조 부품이 없습니다"}


func _tell(story: Dictionary) -> void:
	# 끝에 지금 모험가만 할 수 있는 일을 붙인다
	var list: Array = story["choices"] + [Stories.own_choice(story, hero_id(), int(state.mods.find("own", hero_id()).get("stacks", 0)))]
	var options := list.map(func(c: Dictionary) -> Dictionary:
		var cost: Dictionary = c.get("cost", {})
		var card := {"title": c["title"], "text": c["text"], "note": "%s만 할 수 있는 일%s" % [Heroes.ALL[c["hero"]]["name"], c["tail"]] if c.has("hero") else Stories.price(c),
			"enabled": state.credits >= int(cost.get("credits", 0)) and game.hero.hp > float(cost.get("hp", 0))
				and not (c["give"] is Dictionary and c["give"].get("fill", false) and state.revives >= state.revives_max)}
		# 받을 수 없는 것은 값을 치르기 전에 알린다
		var gifts: Array = c["give"] if c["give"] is Array else [c["give"]]
		if not gifts.any(_sellable):
			card["enabled"] = false
			card["note"] = NOTHING.get(gifts[0]["type"], "지금은 받을 것이 없습니다")
		if c.has("hero"):
			card["color"] = Portraits.color(c["hero"]).lightened(0.3)
		return card)
	ui.ask({"title": story["who"], "guard": PICK_GUARD, "body": story["text"], "options": options, "cancel": "조금 더 생각하기", "on_pick": func(at: int) -> void:
		var choice: Dictionary = list[at]
		var i := at
		_remove("story")
		state.credits -= int(choice.get("cost", {}).get("credits", 0))
		game.hero.hp -= float(choice.get("cost", {}).get("hp", 0))
		var before: int = save.data["choices"].get(story["who"], i)
		save.data["choices"][story["who"]] = i
		if before != i:
			Companions.count(save, "rubelia", 1)
		var gifts: Array = choice["give"] if choice["give"] is Array else [choice["give"]]
		if game.seat == game.seats[0]:
			gifts.map(_note_gain)
		give_all(gifts)})


func _add_fountain(at: Vector3) -> void:
	game.add_prop(at, {"label": "치료 장치", "color": Color(0.4, 0.95, 0.6), "data": {"role": "fountain"}, "action": func() -> void:
		game.hero.heal(game.hero.max_hp() * state.mods.stat("fountain_heal", RunRules.FOUNTAIN_HEAL))
		say("체력을 회복했습니다.")
		_remove("fountain")})


func _add_merchant(at: Vector3, last: bool) -> void:
	var stock := _new_stock([])
	if last:
		stock.append_array(Shop.MERCHANT.filter(func(item: Dictionary) -> bool: return item.get("last", false)).duplicate(true))
	var away := _keeper_away()
	game.add_prop(at, {"label": _shop_name(), "sub": "주인은 지금 탐사 중" if away else "", "shape": "box" if away else "person", "color": Color(0.85, 0.85, 0.9), "data": {"role": "shop", "stock": stock, "away": away},
		"action": _visit_sirius.bind(stock)})


## 시리우스가 내놓는 물건. shown은 방금까지 진열했던 것의 이름. 다른 물건이 모자랄 때만 다시 나온다
func _new_stock(shown: Array) -> Array:
	var pool: Array = Shop.MERCHANT.filter(func(item: Dictionary) -> bool: return not item.get("last", false) and _sellable(item["give"]))
	var stock: Array = []
	var fresh := pool.filter(func(item: Dictionary) -> bool: return not item["id"] in shown)
	var again := pool.filter(func(item: Dictionary) -> bool: return item["id"] in shown)
	for i in _choices() + (1 if Companions.level(save, "sirius") >= 2 else 0):
		var from: Array = fresh if not fresh.is_empty() else again
		if from.is_empty():
			break
		var item: Dictionary = from.pop_at(state.rng.randi_range(0, from.size() - 1)).duplicate(true)
		if item["give"].get("line", "") == "?":
			var lines := Offers.lines(state)
			item["give"]["line"] = lines[state.rng.randi_range(0, lines.size() - 1)]
			item["name"] = Rewards.title(item["give"])
		stock.append(item)
	return stock


## 호감도 RESTOCK부터 시리우스가 진열을 새로 바꿔 준다. 상점마다 첫 번은 무료다. 팔린 자리도 새로 채우고, 판 밖의 재화는 그대로 둔다
func can_restock() -> bool:
	return Companions.level(save, "sirius") >= Companions.RESTOCK


func restock_price() -> int:
	return price_of({"price": Shop.RESTOCK}) if _restocked.get(game.seat.index, false) else 0


func _restock(title: String, stock: Array) -> void:
	var cost := restock_price()
	if state.credits < cost:
		return
	state.credits -= cost
	if cost > 0 and hero_id() != "sirius":
		Companions.count(save, "sirius", cost)
	_restocked[game.seat.index] = true
	var kept := stock.filter(func(item: Dictionary) -> bool: return item.get("last", false))
	stock.assign(_new_stock(stock.map(func(item: Dictionary) -> String: return item.get("id", ""))) + kept)
	game.sfx.play("swish")
	_sell(title, stock, "restock" if cost == 0 else "restock_paid")


## 저주가 끝나고 남은 축복은 고르는 유물이 아니므로 여기서 도감에 적는다
func _note_blessings() -> void:
	for entry in state.mods.of_source("relic"):
		if not entry["data"].get("pickable", true) and not save.data["album"]["relics"].has(entry["id"]):
			Album.take(save, entry["id"])


func _sellable(reward: Dictionary) -> bool:
	match reward["type"]:
		"swift":
			return Offers.has_offer(state, "swift") and Offers.helping(state, "swift")
		"resonance":
			return not Offers.levelable(state).is_empty()
		"upgrade":
			return state.mods.of_source("upgrade").size() < RunRules.UPGRADE_MAX[state.region] and not Rewards._upgrades_left(state).is_empty()
		"rarity_up":
			return not Offers.raisable(state).is_empty() or not Offers.levelable(state).is_empty()
		"reforge":
			return not state.mods.of_source("upgrade").is_empty() and not Rewards._upgrades_left(state).is_empty()
	return true


func _add_vending(at: Vector3) -> void:
	var ids: Array = Shop.VENDING.keys()
	var stock: Array = []
	for i in _choices():
		stock.append(_vending_item(ids.pop_at(state.rng.randi_range(0, ids.size() - 1))))
	game.add_prop(at, {"label": "자동 판매기", "color": Color(0.3, 0.6, 0.9), "data": {"role": "vending", "stock": stock},
		"action": func() -> void: _sell("자동 판매기", stock)})


func _vending_item(id: String) -> Dictionary:
	var item: Dictionary = Shop.VENDING[id]
	return {"id": id, "name": item["name"], "price": item["price"], "desc": item["desc"], "give": item.get("give", {"type": "mod", "id": id})}


func price_of(item: Dictionary) -> int:
	return roundi(state.mods.stat("price", item["price"]))


## 상점도 각자 산다: 같은 물건이 사람마다 한 벌씩 있다
func _own_stock(title: String, stock: Array) -> Array:
	return stock if game.seats.size() == 1 else _stocks.get_or_add([title, game.seat.index], stock.duplicate(true))


## 상인과 판매기의 같은 화면. 살 때마다 다시 열린다
func _sell(title: String, stock: Array, mood: String = "hello") -> void:
	stock = _own_stock(title, stock)
	var options: Array = []
	var lender := title == _shop_name() and can_borrow()
	var body := "가진 크레딧  %d" % state.credits
	if state.debt > 0:
		body += "     갚을 외상  %d (%s의 보스를 쓰러뜨리면 갚습니다)" % [state.debt, due_name(state.debt_due)]
	for item: Dictionary in stock:
		var sold: bool = item.get("sold", false)
		options.append({"title": item["name"], "note": "품절" if sold else "%d 크레딧" % price_of(item), "text": Mods.fill(item.get("desc", "")),
			"enabled": not sold and state.credits >= price_of(item) and _sellable(item["give"])})
		if lender and not sold and state.credits < price_of(item) and _on_credit(item):
			options[-1]["note"] = "외상 %d 크레딧" % loan_of(item)
			options[-1]["color"] = Color(1.0, 0.55, 0.45)
			options[-1]["enabled"] = _sellable(item["give"])
	var request := {"title": title, "body": body, "options": options, "cancel": "나가기", "on_pick": func(i: int) -> void:
		var item: Dictionary = stock[i]
		if item.get("sold", false):
			return
		if state.credits >= price_of(item):
			state.credits -= price_of(item)
			state.record["bought"] = true
			if title == _shop_name() and hero_id() != "sirius":  # 자기 상점에서 쓴 돈은 세지 않는다
				Companions.count(save, "sirius", price_of(item))
		elif lender and _on_credit(item):
			state.record["bought"] = true
			state.debt = loan_of(item)
			state.debt_due = _due_region()
			state.record.get_or_add("loans", []).append({"debt": state.debt, "from": int(state.record.get("earned", 0)), "held": state.credits})
			say("외상으로 샀습니다. %s의 보스를 쓰러뜨리면 %d 크레딧을 갚습니다." % [due_name(state.debt_due), state.debt])
		else:
			return
		var bought := "debt" if lender and state.debt > 0 else "thanks"
		item["sold"] = true
		give(item["give"], func() -> void: _sell(title, stock, bought))}
	if title == _shop_name():
		_keeper_talks(request, stock, mood)
	if lender:
		request["reroll"] = _explain_loan.bind(_sell.bind(title, stock))
		request["reroll_text"] = "외상 설명 듣기"
	if title == _shop_name() and can_restock():
		var cost := restock_price()
		request["second"] = _restock.bind(title, stock)
		request["second_text"] = "품목 재입고 (무료)" if cost == 0 else "품목 재입고 (%d 크레딧)" % cost
		request["second_off"] = state.credits < cost
	ui.ask(request)


## 상점에서는 시리우스가 창에 나와 말을 건다. 시리우스로 플레이하면 자기 상점 앞의 혼잣말
func _keeper_talks(request: Dictionary, stock: Array, mood: String) -> void:
	var own := hero_id() == "sirius"
	var broke := mood == "hello" and not stock.any(func(item: Dictionary) -> bool: return not item.get("sold", false) and state.credits >= price_of(item))
	var pools := {"hello": ShopLines.OWN_HELLO if own else ShopLines.HELLO, "thanks": ShopLines.OWN_THANKS if own else ShopLines.THANKS,
		"debt": ShopLines.OWN_DEBT if own else ShopLines.DEBT, "poor": ShopLines.OWN_POOR if own else ShopLines.POOR,
		"restock": ShopLines.OWN_RESTOCK if own else ShopLines.RESTOCK, "restock_paid": ShopLines.OWN_RESTOCK_PAID if own else ShopLines.RESTOCK_PAID}
	var line := ShopLines.pick(pools["poor" if broke else mood])
	request.merge({"who": "sirius", "mood": line[0], "note": request["body"], "note_color": Chart.GOLD, "chatter": ShopLines.chatter(own, can_borrow())})
	request["body"] = line[1]


## 시리우스에게 말을 건다. 외상을 쓸 수 있는 상점을 처음 만나면 설명부터 한다
func _visit_sirius(stock: Array) -> void:
	var shop := _sell.bind(_shop_name(), stock)
	if can_borrow() and not save.data["seen"].has("loan"):
		_explain_loan(shop)
	else:
		shop.call()


func _explain_loan(then: Callable) -> void:
	save.data["seen"]["loan"] = true
	var rate := roundi(float(Companions.LOAN_RATES[Companions.perk(save, "sirius")]) * 100.0)
	var own := hero_id() == "sirius"
	var pages: Array = (Texts.LOAN_OWN if own else Texts.LOAN).duplicate()
	pages[1] = pages[1] % rate
	pages[2] = pages[2] % due_name(_due_region())
	Texts.pages("sirius", pages, Texts.LOAN_MOODS, then, ui.ask, "알겠다", true)


## 외상은 한 번에 하나. 갚을 보스가 남아 있지 않으면 빌려주지 않는다
func can_borrow() -> bool:
	return state.debt <= 0 and state.region < Regions.LAST and not (state.region == Regions.LAST - 1 and state.room["kind"] == "rest")


## 외상을 갚는 때: 빌린 지역의 보스를 이겼을 때. 보스를 이미 이긴 휴식 구역에서 빌리면 다음 지역의 보스
func _due_region() -> int:
	return mini(state.region + (1 if state.room["kind"] == "rest" else 0), Regions.LAST - 1)


## 갚는 지역을 지금 있는 곳에서 본 이름. 지역 이름만 적으면 지금 이곳인지 다음 곳인지 헷갈린다
func due_name(region: int) -> String:
	return "이 지역" if region == state.region else "다음 지역"


## 판이 끝나도 남는 재화는 외상으로 팔지 않는다
func _on_credit(item: Dictionary) -> bool:
	return not Save.CURRENCIES.has(item["give"]["type"])


func loan_of(item: Dictionary) -> int:
	return roundi(price_of(item) * float(Companions.LOAN_RATES[Companions.perk(save, "sirius")]))


func _purge() -> void:
	var owned := state.mods.of_source("relic").filter(func(e: Dictionary) -> bool: return e["data"].get("pickable", true) and e["left"] < 0)
	var options: Array = []
	for entry: Dictionary in owned:
		options.append({"title": entry["data"]["name"], "note": "+%d 크레딧" % RunRules.SELL[entry["data"].get("tier", 1) - 1], "text": Mods.describe(entry["data"], entry), "links": Offers.losses(state, entry["id"])})
	ui.ask({"title": "유물 분해기", "body": "유물 하나를 크레딧으로 바꿀 수 있습니다. 분해하면 꺼지는 공명과 각성이 카드에 적혀 있습니다.", "options": options, "cancel": "그만두기", "on_pick": func(i: int) -> void:
		state.credits += RunRules.SELL[owned[i]["data"].get("tier", 1) - 1]
		state.mods.detach("relic", owned[i]["id"])
		_remove("purge")})


## 상자에 든 것을 비중대로 뽑는다. 모두에게 줄 수 없는 것은 뺀다
func _chest_prize() -> Dictionary:
	var pool: Array = []
	var poor := [false]
	all_seats(func() -> void: poor[0] = poor[0] or Offers.levelable(state).is_empty())
	for item: Dictionary in RunRules.CHEST_REWARDS:
		if item["type"] == "resonance" and poor[0]:
			continue
		for i in int(item["weight"]):
			pool.append(item)
	var out: Dictionary = pool[game.fight_rng.randi_range(0, pool.size() - 1)].duplicate()
	out.erase("weight")
	return out


func _open_chest() -> void:
	if net != null and net.busy():
		say("다른 사람이 고르는 중입니다.")
		return
	if not owing().is_empty():
		say("아직 보상을 받지 않은 사람이 있습니다.")
		return
	_remove("chest")
	for door in doors:
		door.enabled = false
	chest = {"left": RunRules.CHEST_TIME, "full": RunRules.CHEST_TIME, "prize": _chest_prize()}
	_chest_seen = 0.0
	if chest["prize"].get("amount", 1) > 4:
		chest["prize"]["amount"] = state.mods.stat("chest_reward", chest["prize"]["amount"])
	_fight(EncounterBuilder.build(state.region, state.index, 0.6, 0, game.fight_rng, game.crowd("group"), game.crowd("elite")))
	chest["full"] = maxf(RunRules.CHEST_TIME, game.waves.par() * RunRules.CHEST_PAR)
	chest["left"] = chest["full"]
	FightBanner.enter(game, ["적 출현", "빨리 이길수록 상자에 많이 남습니다"], Color(1.0, 0.8, 0.4), false)


func _setup_trial(lines: Array) -> void:
	for i in 2:
		game.add_prop(_center() + Vector3(-3.0 + 6.0 * i, 0, 0), {"label": Relics.LINES[lines[i]]["name"], "sub": "겨룰 상대: %s" % Relics.short(lines[1 - i]), "shape": "orb",
			"color": Relics.LINES[lines[i]]["color"], "data": {"role": "trial", "model": lines[i]}, "action": _pick_trial.bind(lines[i], lines[1 - i])})


func _pick_trial(line: String, other: String) -> void:
	_remove("trial")
	var start := func() -> void:
		rival = Rival.new()
		game.add_child(rival)
		rival.setup(game, other)
		_fight(EncounterBuilder.build(state.region, state.index, _scale(state.room), 0, game.fight_rng, game.crowd("group"), game.crowd("elite")))
		FightBanner.enter(game, [Words.josa("%s과(와) 겨루기" % rival.title()), "이기면 %s의 유물도 받습니다" % Relics.short(other)], Relics.LINES[other]["color"], false)
	if game.seats.size() == 1:
		give({"type": "relic", "line": line}, start)
		return
	# 고른 사람은 곧바로 받고, 다른 사람은 제 몫을 줍는다. 모두 고르면 겨루기가 시작된다
	_lay_reward({"type": "relic", "line": line}, Callable(), start)
	claim(game.seat)


## 시험이 끝났다. 한 번도 맞지 않은 사람에게는 덤을 준다
func _end_trial() -> void:
	rival.finish()
	all_seats(func() -> void:
		if rival.clean(game.seat):
			state.credits += RunRules.TRIAL_CLEAN
			say("%s의 공격에 한 번도 맞지 않았습니다. 덤 %d 크레딧" % [rival.title(), RunRules.TRIAL_CLEAN]))


func _drop_rival() -> void:
	if rival != null:
		rival.queue_free()
		rival = null


# --- 보상 주기 ---

## 여러 보상을 차례로 준다. 고르는 화면이 있으면 고른 뒤에 다음 것을 준다
func give_all(list: Array, done: Callable = Callable()) -> void:
	if not list.is_empty():
		give(list[0], give_all.bind(list.slice(1), done))
	elif done.is_valid():
		done.call()


func give(reward: Dictionary, done: Callable) -> void:
	var amount := Rewards.amount(reward)
	match reward["type"]:
		"relic", "swift":
			var line: String = "swift" if reward["type"] == "swift" else reward.get("line", "")
			if line == "":
				var lines := Offers.lines(state)
				line = lines[state.rng.randi_range(0, lines.size() - 1)]
			_pick_relic(line, reward.get("boost", false), done)
			return
		"upgrade":
			_pick_upgrade(done)
			return
		"rush_gift":
			# 뒤늦게 합류한 사람도 같은 수만큼 고른다
			var list: Array = []
			for i in int(reward["relics"]):
				list.append({"type": "relic", "line": ""})
			for i in int(reward["upgrades"]):
				list.append({"type": "upgrade"})
			give_all(list, done)
			return
		"reforge":
			_reforge(done)
			return
		"resonance":
			if not reward.get("random", false):
				_pick_level(amount, done)
				return
			var owned := Offers.levelable(state)
			var held := deck()
			var risen: Array = []
			for i in mini(amount, owned.size()):
				var entry: Dictionary = owned.pop_at(state.rng.randi_range(0, owned.size() - 1))
				entry["level"] += 1
				risen.append([entry, "level", entry["level"] - 1, entry["level"]])
			show_rise(held, risen)
			if owned.is_empty() and amount > 0 and Offers.levelable(state).is_empty():
				say("레벨을 올릴 유물이 없습니다.")
		"rarity_up":
			var owned := Offers.raisable(state)
			if owned.is_empty() and not Offers.levelable(state).is_empty():
				# 전설과 이중, 먼 빛의 유물은 등급이 없다. 그것만 가졌으면 그만큼 레벨을 올린다
				say("등급이 오르는 유물이 없어 레벨이 오릅니다.")
				give({"type": "resonance", "amount": amount, "random": true}, done)
				return
			if owned.is_empty():
				say("등급을 올릴 유물이 없습니다.")
			var held := deck()
			var risen: Array = []
			for i in mini(amount, owned.size()):
				var entry: Dictionary = owned.pop_at(state.rng.randi_range(0, owned.size() - 1))
				entry["rarity"] += 1
				risen.append([entry, "rarity", entry["rarity"] - 1, entry["rarity"]])
			show_rise(held, risen)
		"life":
			for i in amount:
				change_mods(func() -> void: state.mods.attach("item", "life"))
		"credits":
			state.credits += roundi(state.mods.stat("credit_gain", amount))
		"heal":
			game.hero.heal(float(reward.get("ratio", 0.0)) * game.hero.max_hp() + float(reward.get("amount", 0)))
		"mod":
			var id: String = reward["id"]
			change_mods(func() -> void:
				var entry := state.mods.attach(reward.get("source", "vending"), id)
				if entry["left"] > 0:
					entry["left"] += int(state.mods.stat("vending_time", 0.0)), not Shop.VENDING.get(id, {}).get("no_heal", false))
		"vending":
			var ids: Array = Shop.VENDING.keys().filter(func(id: String) -> bool: return Shop.VENDING[id].get("give", {}).get("type", "") != "vending")
			var item := _vending_item(ids[state.rng.randi_range(0, ids.size() - 1)])
			say(item["name"])
			give(item["give"], done)
			return
		"promise":
			if game.seats.size() == 1 or not state.promises.has(reward["what"]):
				state.promises.append(reward["what"])
		"revive":
			if reward.get("fill", false):
				state.revives = maxi(state.revives, state.revives_max)
			else:
				state.revives += amount
		"call":
			state.call = minf(state.call + amount, RunRules.CALL_MAX)
		"own":
			game.hero.own_gift(amount)
		"blood":
			if game.hero.hp > reward["hp"]:
				game.hero.hp -= reward["hp"]
				state.credits += amount
			else:
				say("체력이 부족합니다.")
		_:
			var got := roundi(state.mods.stat(reward["type"] + "_gain", amount))
			save.gain(reward["type"], got)
			if reward["type"] == "beans":
				state.record["beans"] = int(state.record.get("beans", 0)) + got
			_gained(reward["type"], got)
	if done.is_valid():
		done.call()


## 영구 재화를 얻었다
func _gained(currency: String, amount: int) -> void:
	if amount > 0:
		game.event("gain", {"currency": currency, "amount": amount, "pos": game.hero.position})


## 선택지 수. 계약 '결재 절차'가 줄인다
func _choices() -> int:
	return maxi(RunRules.SHOP_COUNT - int(state.mods.stat("choice_less", 0.0)), 1)


## 최대 체력이 오르면 오른 만큼 회복하고, 줄면 맞춰 줄인다
func change_mods(change: Callable, heal: bool = true) -> void:
	var before := game.hero.max_hp()
	change.call()
	var after := game.hero.max_hp()
	if heal and after > before:
		game.hero.hp += after - before
	game.hero.hp = minf(game.hero.hp, after)


func _pick_relic(line: String, boost: bool, done: Callable) -> void:
	var offers := Offers.roll(state, line, boost, state.rng).slice(0, _choices())
	if offers.is_empty():
		give({"type": "credits"}, done)
		return
	_show_offers(line, boost, done, offers)


func _show_offers(line: String, boost: bool, done: Callable, offers: Array) -> void:
	var take := func(i: int) -> void:
		change_mods(func() -> void: Offers.apply(state, offers[i]))
		game.event("relic", {"id": offers[i]["id"]})
		_befriend(line)
		if done.is_valid():
			done.call()
	var request := {"title": Relics.LINES[line]["name"], "body": Relics.LINES[line]["about"], "guard": PICK_GUARD, "options": offers.map(func(o: Dictionary) -> Dictionary:
			# 누구의 유물인지는 창의 제목에 이미 있다
			var card := Offers.card(state, o)
			card["note"] = String(card["note"]).trim_prefix(Relics.LINES[line]["name"] + " · ")
			return card),
		"on_pick": func(i: int) -> void:
			var old: String = offers[i]["replace"]
			if old == "" or old == offers[i]["id"]:
				take.call(i)
			else:
				_compare(offers[i], take.bind(i), _show_offers.bind(line, boost, done, offers))}
	# 유물의 주인이 말을 걸어 온다. 자기 유물이면 혼잣말
	var who: String = Relics.LINES[line].get("who", "")
	if who != "":
		var said := AidLines.pick(who, state.hero, Companions.level(save, who))
		request.merge({"who": who, "mood": said["mood"], "body": said["text"], "note": Relics.LINES[line]["about"], "bond": [state, line]}, true)
	if state.pick_dice > 0:
		request["reroll"] = func() -> void:
			state.pick_dice -= 1
			Companions.count(save, "cheshire", 1)
			_pick_relic(line, boost, done)
		request["reroll_text"] = "다시 뽑기 (%d번 남음)" % state.pick_dice
	ui.ask(request)


## 유물을 받아 준 사람과 조금 가까워진다
func _befriend(line: String) -> void:
	var who: String = Relics.LINES[line].get("who", "")
	if who == "" or not Companions.help(save, who):
		return
	var level := Companions.level(save, who)
	state.locked = Companions.locked(save)
	MetaRules.attach_ship_mods(save, state)
	say("%s의 호감도가 %d이(가) 되었습니다! %s" % [Texts.NAMES[who], level, Companions.opened(who, level)])


## 이미 찬 칸의 유물을 골랐을 때: 지금 것과 나란히 놓고 한 번 더 묻는다
func _compare(offer: Dictionary, take: Callable, back: Callable) -> void:
	var held := state.mods.find("relic", offer["replace"])
	var now := Offers.card(state, {"id": held["id"], "rarity": held["rarity"], "level": held["level"], "replace": ""})
	var new := Offers.card(state, offer.merged({"replace": ""}, true))
	now["note"] = "지금 쓰는 유물\n" + String(now["note"])
	new["note"] = "새 유물\n" + String(new["note"])
	var slot: String = held["data"].get("slot", "")
	ui.ask({"title": "유물을 바꿀까요?", "kind": "swap", "guard": PICK_GUARD, "focus": 1, "options": [now, new],
		"body": "%s에는 유물을 하나만 붙일 수 있습니다. 새 유물을 고르면 지금 쓰는 유물은 사라집니다." % Words.turned(Relics.SLOTS.get(slot, "이 칸")),
		"cancel": "다른 유물 보기", "on_cancel": back,
		"on_pick": func(i: int) -> void:
			if i == 1:
				take.call()
			else:
				back.call()})


## seen: 다시 뽑기 전에 나왔던 것. 남은 것이 넉넉하면 이번에는 나오지 않는다
func _pick_upgrade(done: Callable, seen: Array = []) -> void:
	var ids := Offers.upgrades(state, state.rng, "", seen).slice(0, _choices())
	if ids.is_empty():
		give({"type": "credits"}, done)
		return
	var request := {"title": "개조 부품", "guard": PICK_GUARD, "options": ids.map(func(id: String) -> Dictionary:
			return {"title": Upgrades.ALL[id]["name"], "note": "개조 · 함께할 때만" if Upgrades.ALL[id].get("party", false) else "개조", "line": Portraits.color("louis"), "kind": "part", "text": Mods.describe(Upgrades.ALL[id])}),
		"on_pick": func(i: int) -> void:
			Companions.count(save, "louis", 1)
			change_mods(func() -> void: state.mods.attach("upgrade", ids[i]))
			if done.is_valid():
				done.call()}
	if state.pick_dice > 0 and Rewards._upgrades_left(state).size() > ids.size():
		request["reroll"] = func() -> void:
			state.pick_dice -= 1
			Companions.count(save, "cheshire", 1)
			_pick_upgrade(done, ids)
		request["reroll_text"] = "다시 뽑기 (%d번 남음)" % state.pick_dice
	ui.ask(request)


## 재조립: 부품 하나가 빠지고 둘이 붙는다. 무엇이 바뀌었는지 보여 준 뒤 이어 간다
func _reforge(done: Callable) -> void:
	var owned := state.mods.of_source("upgrade")
	var lost: String = owned[state.rng.randi_range(0, owned.size() - 1)]["id"]
	var fresh: Array[String] = []
	change_mods(func() -> void:
		state.mods.detach("upgrade", lost)
		for i in 2:
			var left := Offers.upgrades(state, state.rng, lost)
			if not left.is_empty():
				state.mods.attach("upgrade", left[0])
				fresh.append(left[0])
				Companions.count(save, "louis", 1))
	var line := func(id: String) -> String: return "%s: %s" % [Upgrades.ALL[id]["name"], Mods.describe(Upgrades.ALL[id])]
	ui.ask({"title": "재조립 결과", "body": "빠진 부품\n%s\n\n얻은 부품\n%s" % [line.call(lost), "\n".join(fresh.map(line))], "guard": PICK_GUARD,
		"options": [{"title": "확인"}], "on_pick": func(_i: int) -> void:
			if done.is_valid():
				done.call()})


## 지금 가진 유물의 모습. 오르기 전의 레벨을 붙들어 둔다
func deck() -> Array:
	return state.mods.of_source("relic").map(func(e: Dictionary) -> Dictionary: return {"id": e["id"], "data": e["data"], "level": e["level"], "rarity": e["rarity"]})


## 무작위로 오른 유물을 카드로 보여 준다. 화면이 없으면 글로 알린다
func show_rise(held: Array, risen: Array) -> void:
	if game != null and game.seat != game.me:
		return
	if game != null and RiseCards.play(game, state.hero, held, risen) != null:
		return
	for item: Array in risen:
		var names: Array = [item[2], item[3]] if item[1] == "level" else [Offers.RARITY_NAMES[item[2]], Offers.RARITY_NAMES[item[3]]]
		say("'%s'의 %s %s → %s" % [item[0]["data"]["name"], "레벨" if item[1] == "level" else "등급", names[0], names[1]])


func _pick_level(amount: int, done: Callable) -> void:
	var pool := Offers.levelable(state)
	if pool.is_empty():
		give({"type": "credits"}, done)
		return
	var owned: Array[Dictionary] = []
	while owned.size() < _choices() and not pool.is_empty():
		owned.append(pool.pop_at(state.rng.randi_range(0, pool.size() - 1)))
	ui.ask({"title": "연마석: 레벨을 %d 올릴 유물을 고르세요" % amount, "guard": PICK_GUARD, "options": owned.map(func(e: Dictionary) -> Dictionary:
			var next := e.merged({"level": e["level"] + amount}, true)
			return {"title": e["data"]["name"], "note": "레벨 %d → %d" % [e["level"], next["level"]], "line": Relics.LINES[e["data"]["line"]]["color"], "kind": e["data"]["line"], "icon": Offers.icon(state.hero, e["data"]), "text": Mods.describe(e["data"], e, next)}),
		"on_pick": func(i: int) -> void:
			change_mods(func() -> void: owned[i]["level"] += amount)
			if done.is_valid():
				done.call()})


# --- 화면 ---

## 모두에게 알리는 소식
func tell(text: String) -> void:
	if game == null:
		say(text)
	else:
		as_seat(game.me, say.bind(text))


func say(text: String) -> void:
	# 내 화면에는 내 소식만 뜬다
	if game != null and game.seat != game.me:
		return
	text = Words.josa(text)
	notice = text if notice_time <= 0.0 else notice + "\n" + text
	notice_time = 3.0
	if game != null:
		HazardCry.news(game, text)


func draw(hud: Hud, size: Vector2) -> void:
	RunHud.draw(hud, self, size)
	if lesson != null:
		lesson.draw(hud)
