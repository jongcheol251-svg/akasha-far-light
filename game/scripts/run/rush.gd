class_name Rush
extends RefCounted
## 보스 러시: 보스만 차례로 만나는 도전. 대기 구역(camp)과 보스 구역만 오간다. 위험 항로 계약은 쓰지 않는다.
## 시작할 때와 행성 하나의 보스를 모두 이길 때마다 유물 5개와 개조 부품 1개를 고른다.
## 행성마다 챌린지 보스가 하나 있다(Challengers.OF). 이기면 유물 2개를 더 고르고, 져도 러시는 이어진다.
## 상태는 RunState.rush에 있다: beaten(이긴 보스의 이름들), won과 lost(챌린지 보스의 지역 번호), spare(도전 전의 긴급 소생 수), time(챌린지에서 쓰러진 뒤 흐른 시간)

const GIFT := {"type": "rush_gift", "relics": 5, "upgrades": 1}
const PRIZE := {"type": "rush_gift", "relics": 2, "upgrades": 0}
## 같은 행성의 다음 보스로 가기 전의 회복, 챌린지에서 지고 일어날 때의 체력
const BREATH := 0.3
const AFTER_LOSS := 0.6
## 쓰러진 뒤 다시 일어나기까지
const DOWN := 1.8
## 유물이 여느 탐사보다 훨씬 빨리 쌓이므로 보스도 그만큼 세다: 지역마다의 보스, 지역마다의 챌린지 보스. 자동 플레이로 맞췄다(balance.md)
const HARD := {"boss_hp": [1.15, 1.15, 1.2, 1.25, 1.3], "enemy_damage": [1.0, 1.0, 1.05, 1.1, 1.15]}
const HARDER := {"boss_hp": [1.85, 1.9, 2.0, 2.0, 2.0], "enemy_damage": [2.2, 2.3, 2.5, 2.6, 2.6]}
## 탐사선에 가져가는 것: 보스마다, 챌린지 보스마다, 처음 이긴 챌린지 보스, 모험가마다의 첫 완주
const PAY_BOSS := {"shard": 20, "part": 4}
const PAY_CHALLENGE := {"shard": 120, "part": 25}
const PAY_FIRST := {"antimatter": 3}
const PAY_CLEAR := {"antimatter": 2, "shard": 300}


static func fresh() -> Dictionary:
	return {"beaten": [], "won": [], "lost": [], "spare": [], "time": 0.0}


static func on(state: RunState) -> bool:
	return not state.rush.is_empty()


## 이 방의 적에게 더 곱하는 값
static func hard(state: RunState, title: String) -> float:
	var table := HARDER if state.room.get("challenge", false) else HARD
	return table[title][state.region] if on(state) and table.has(title) else 1.0


static func total() -> int:
	var out := 0
	for data in Regions.ALL:
		out += data["bosses"].size()
	return out


static func tried(state: RunState, region: int) -> bool:
	return state.rush["won"].has(region) or state.rush["lost"].has(region)


## 첫 구역
static func first(run: RunDirector) -> Dictionary:
	return camp(run, -1, GIFT)


## 대기 구역. after까지의 행성을 마쳤다
static func camp(run: RunDirector, after: int, gift: Dictionary) -> Dictionary:
	return _spec(run, "camp", maxi(after, 0), {"after": after, "gift": gift.duplicate(), "node": 0})


static func _spec(run: RunDirector, kind: String, region: int, more: Dictionary) -> Dictionary:
	var out := {"kind": kind, "region": region, "index": 1, "number": run.state.rush["beaten"].size() + 1, "reward": {}}
	out.merge(more, true)
	return out


static func fight(run: RunDirector, region: int, which: int) -> Dictionary:
	return _spec(run, "boss", region, {"boss": which, "node": 0})


static func challenge(run: RunDirector, region: int) -> Dictionary:
	return _spec(run, "boss", region, {"boss": 0, "challenge": true, "node": 0})


static func exits(run: RunDirector, room: Dictionary) -> Array:
	var region: int = room["region"]
	match room["kind"]:
		"camp":
			var after: int = room["after"]
			var out: Array = [fight(run, after + 1, 0) if after < Regions.LAST else _spec(run, "rush_end", region, {})]
			if after >= 0 and not tried(run.state, after):
				out.append(challenge(run, after))
			return out
		"boss":
			if room.get("challenge", false):
				return [camp(run, region, PRIZE)]
			if int(room["boss"]) + 1 < Regions.ALL[region]["bosses"].size():
				return [fight(run, region, int(room["boss"]) + 1)]
			return [camp(run, region, GIFT)]
	return []


## 이 방에서 나올 보스들
static func kinds(room: Dictionary) -> Array:
	if room.get("challenge", false):
		return [Challengers.OF[room["region"]]]
	return Regions.ALL[room["region"]]["bosses"][room.get("boss", 0)]


static func names(room: Dictionary) -> String:
	return ", ".join(kinds(room).map(func(kind: String) -> String: return Bosses.find(kind)["name"]))


# --- 정산에 쓸 기록. 사람마다 record["rush_fights"]에 쌓는다. 규칙에는 영향이 없다 ---

## 저장에 남기는 지난 도전의 수, 보스마다 적는 유물의 수, 도전 전체에서 적는 유물의 수
const RECENT := 5
const TOP := 5
const TOP_ALL := 10


## 보스와 맞서기 직전의 장부를 적어 둔다
static func mark(run: RunDirector) -> void:
	for kit in run.state.kits:
		kit.record["rush_from"] = {"time": float(kit.record["time"]), "taken": float(kit.record["taken"]), "dealt": Ledger.of(kit.record)["dealt"].duplicate()}


## 그 보스와의 싸움이 끝났다. how: won, lost, left(싸우다 돌아옴)
static func note(run: RunDirector, how: String) -> void:
	for kit in run.state.kits:
		var from: Dictionary = kit.record.get("rush_from", {})
		if from.is_empty():
			continue
		kit.record.erase("rush_from")
		var dealt: Dictionary = Ledger.of(kit.record)["dealt"]
		var all := 0.0
		var list: Array = []
		for key: String in dealt:
			var gain: float = dealt[key] - float(from["dealt"].get(key, 0.0))
			all += gain
			if key.begins_with("relic:") and gain >= 1.0 and Relics.ALL.has(key.get_slice(":", 1)):
				list.append([key.get_slice(":", 1), gain])
		list.sort_custom(func(a: Array, b: Array) -> bool: return a[1] > b[1] if a[1] != b[1] else a[0] < b[0])
		(kit.record.get_or_add("rush_fights", []) as Array).append({"kinds": kinds(run.state.room).duplicate(), "region": run.state.region, "challenge": bool(run.state.room.get("challenge", false)), "how": how,
			"time": float(kit.record["time"]) - float(from["time"]), "taken": float(kit.record["taken"]) - float(from["taken"]), "dealt": all, "relics": list.slice(0, TOP)})


## 정산 화면이 읽는 것. 저장에도 이대로 남아, 판이 사라진 뒤에도 다시 볼 수 있다
static func summary(kit: Kit, won: bool) -> Dictionary:
	var relics: Array = []
	for item in Ledger.relics(kit).slice(0, TOP_ALL):
		relics.append([item["id"], item["dealt"], item["mend"], item["uses"], item["rarity"], item["level"]])
	return {"hero": kit.hero, "won": won, "returned": bool(kit.record.get("returned", false)), "time": float(kit.record["time"]), "kills": int(kit.record["kills"]), "taken": float(kit.record["taken"]),
		"dealt": Ledger.total(Ledger.of(kit.record)), "fights": kit.record.get("rush_fights", []).duplicate(true), "relics": relics, "pay": kit.record.get("rush_pay", {}).duplicate()}


# --- 이기고 짐 ---

static func beaten(run: RunDirector) -> void:
	var state := run.state
	var room := state.room
	note(run, "won")
	if room.get("challenge", false):
		state.rush["won"].append(room["region"])
		run.tell("챌린지 보스를 쓰러뜨렸습니다! 유물 2개를 더 고를 수 있습니다.")
	else:
		for kind: String in kinds(room):
			state.rush["beaten"].append(kind)
		var left: int = Regions.ALL[room["region"]]["bosses"].size() - int(room["boss"]) - 1
		run.tell("%s의 보스를 모두 쓰러뜨렸습니다" % Regions.ALL[room["region"]]["name"] if left == 0 else "다음 보스까지 숨을 고르며 체력을 조금 회복했습니다")
	run.all_seats(func() -> void: run.game.hero.heal(run.game.hero.max_hp() * BREATH))
	run._open_doors()


## 챌린지 보스에게 모두 쓰러졌다. true면 판을 끝내지 않는다. 잠시 뒤 일어나 다음 행성으로 갈 채비를 한다
static func spares(run: RunDirector, delta: float) -> bool:
	var state := run.state
	if not on(state) or not state.room.get("challenge", false) or state.rush["won"].has(state.region):
		return false
	if state.rush["time"] <= 0.0:
		run.game.phase = Game.Phase.READY
		run.game.waves.reset()
		run.game.clear_hostile()
		for who in run.game.seats:
			who.input.mute = true
		run.as_seat(run.game.me, func() -> void: FightBanner.clear(run.game, ["도전 실패", "보스 러시는 이어집니다. 다음 행성으로 갈 채비를 하세요"], false) if FightBanner.wanted() else null)
	state.rush["time"] += delta
	if state.rush["time"] < DOWN:
		return true
	state.rush["time"] = 0.0
	state.rush["lost"].append(state.region)
	note(run, "lost")
	var spare: Array = state.rush["spare"]
	for i in run.game.seats.size():
		run.as_seat(run.game.seats[i], func() -> void:
			run.game.hero.stand_up(run.game.hero.max_hp() * AFTER_LOSS)
			if i < spare.size():
				state.revives = maxi(state.revives, int(spare[i])))
	run.as_lead(run._go_on.bind(camp(run, state.region, {})))
	return true


# --- 끝 ---

## 한 사람의 저장에 이번 러시를 적고, 탐사선에 가져갈 것을 준다
static func close_book(save: Save, state: RunState, won: bool) -> void:
	var book: Dictionary = save.data["rush"]
	book["runs"] = int(book["runs"]) + 1
	var count: int = state.rush["beaten"].size()
	book["best"][state.hero] = maxi(int(book["best"].get(state.hero, 0)), count)
	var got := {}
	for i in Regions.ALL.size():
		if state.rush["won"].has(i):
			_add(got, PAY_CHALLENGE)
			var kind: String = Challengers.OF[i]
			if not book["won"].has(kind):
				_add(got, PAY_FIRST)
			book["won"][kind] = int(book["won"].get(kind, 0)) + 1
	for i in count:
		_add(got, PAY_BOSS)
	if won:
		if not book["clears"].has(state.hero):
			_add(got, PAY_CLEAR)
		var time := float(state.record["time"])
		book["clears"][state.hero] = minf(float(book["clears"].get(state.hero, INF)), time)
	for money: String in got:
		save.gain(money, got[money])
	state.record["rush_pay"] = got
	if not state.record.get("rush_fights", []).is_empty():
		var recent: Array = book.get_or_add("recent", [])
		recent.push_front(summary(state.kit, won))
		recent.resize(mini(recent.size(), RECENT))
	var totals: Dictionary = save.data["totals"]
	totals["kills"] = int(totals.get("kills", 0)) + int(state.record.get("kills", 0))
	totals["relics"] = int(totals.get("relics", 0)) + int(state.record.get("picked", 0))


static func _add(to: Dictionary, what: Dictionary) -> void:
	for key: String in what:
		to[key] = int(to.get(key, 0)) + int(what[key])


static func pay_text(got: Dictionary) -> String:
	return "  ·  ".join(got.keys().map(func(key: String) -> String: return "%s %d" % [Save.CURRENCIES[key], got[key]]))


static func clock(seconds: float) -> String:
	@warning_ignore("integer_division")
	return "%d:%02d" % [int(seconds) / 60, int(seconds) % 60]


# --- 화면 왼쪽 위 ---

## 보스마다 점 하나, 챌린지 보스는 행성 끝의 별. 이긴 것은 차오른다
static func draw_route(hud: Hud, state: RunState) -> void:
	hud._text(Vector2(28, 42), "보스 러시", 23, Chart.TITLE, Chart.serif(), -1)
	var on_canvas := hud._canvas
	var x := 36.0
	var count: int = state.rush["beaten"].size()
	var here: bool = state.room.get("kind", "") == "boss"
	var passed := 0
	for region in Regions.ALL.size():
		var sets: Array = Regions.ALL[region]["bosses"]
		var tone: Color = RegionIntro.TONES[region]
		for i in sets.size():
			passed += sets[i].size()
			var at := Vector2(x, 70)
			var done := count >= passed
			var now: bool = here and not state.room.get("challenge", false) and state.region == region and int(state.room.get("boss", 0)) == i
			on_canvas.draw_circle(at, 4.6, tone if done else Chart.DUSK)
			on_canvas.draw_arc(at, 4.6, 0.0, TAU, 18, Color.WHITE if now else Color(tone, 0.8), 2.0 if now else 1.2, true)
			x += 15.0
		var spot := Vector2(x + 1.0, 70)
		var facing: bool = here and state.room.get("challenge", false) and state.region == region
		Chart.star(on_canvas, spot, 9.0 if facing else 7.0, Color.WHITE if facing else (Chart.GOLD if state.rush["won"].has(region) else Color(0.45, 0.3, 0.4) if state.rush["lost"].has(region) else Color(Chart.GOLD, 0.28)))
		x += 22.0
	hud._text(Vector2(28, 98), "%s  ·  보스 %d / %d" % [Regions.ALL[state.region]["name"], count, _people()], 15, Chart.SOFT, null, -1)


static func _people() -> int:
	var out := 0
	for data in Regions.ALL:
		for set_now: Array in data["bosses"]:
			out += set_now.size()
	return out
