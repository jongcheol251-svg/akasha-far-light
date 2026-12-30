class_name Training
extends RoomHost
## 훈련장: 허수아비 셋을 치며 모험가, 장비 형태, 유물, 개조 부품을 시험하는 곳. 고르는 화면은 ui/meta/drill.gd.
## 탐사의 규칙과 배율을 그대로 쓰므로 여기서 본 피해가 탐사에서도 나온다. 얻는 것도 잃는 것도 없고, 쓰러지지 않는다

const HALF := Vector2(14.0, 9.5)
const CUT := 3.0
const SPOTS: Array[Vector3] = [Vector3(-5.0, 0, -3.6), Vector3(0, 0, -5.2), Vector3(5.0, 0, -3.6)]
const START := Vector3(0, 0, 3.6)
## 버티는 허수아비와 쓰러지는 허수아비의 체력. 쓰러지는 쪽은 첫 지역의 보통 적만큼이다
const STURDY := 1500.0
const FRAIL := 110.0
const STAND_AGAIN := 1.4
## 이만큼 쉬었다가 다시 때리면 새로 잰다
const NEW_COUNT := 4.0
const SPAN := 5.0
const HEAL_AFTER := 3.0

var app: App
var drill: Drill
## 탐사와 같은 자리에 유물과 지원 게이지를 두면 유물의 효과가 그대로 듣는다
var state := RunState.new()
var total: float = 0.0
var best: float = 0.0
var falls: int = 0
var _lately: Array = []
var _since: float = 99.0
var _spent: float = 0.0
var _unhurt: float = 99.0
var _again: Array[float] = [0.0, 0.0, 0.0]
var _stands: Array = [null, null, null]
var _note: String = ""
var _note_left: float = 0.0
var _switch: Prop


func _init(owner_app: App, choice: Drill) -> void:
	app = owner_app
	drill = choice
	state.hero = drill.hero
	state.kit.save = app.save


func hero_id() -> String:
	return drill.hero


## Game이 만들어지기 전에
func attach_to(owner_game: Game) -> void:
	game = owner_game
	game.me.kit = state.kit
	game.me.mods = state.mods
	if app.save.data["settings"]["easy_timing"]:
		game.me.ease = 1.5
	drill.dress(app.save, state.mods)


static func shape() -> Dictionary:
	var h := HALF
	return {"outer": [Vector2(-h.x + CUT, -h.y), Vector2(h.x - CUT, -h.y), Vector2(h.x, -h.y + CUT), Vector2(h.x, h.y - CUT), Vector2(h.x - CUT, h.y), Vector2(-h.x + CUT, h.y), Vector2(-h.x, h.y - CUT), Vector2(-h.x, -h.y + CUT)],
		"doors": [], "center": Vector2.ZERO, "start": Vector2(START.x, START.z)}


func enter(at: Variant = null) -> void:
	var floor := RoomFloor.make(shape())
	game.load_room({"half": floor.half, "cut": 0.0, "floor": floor, "color": Color(0.34, 0.3, 0.22), "start": at if at != null else START})
	game.phase = Game.Phase.FIGHT
	game.hero.ready_for_fight()
	game.add_prop(Vector3(-8.6, 0, 0.6), {"label": "훈련 준비", "sub": "모험가 · 장비 · 유물 · 부품", "color": Color(0.95, 0.8, 0.45), "data": {"id": "drill"}, "action": app.open_drill})
	_switch = game.add_prop(Vector3(8.6, 0, 0.6), {"label": "", "color": Color(0.95, 0.45, 0.4), "data": {"id": "strike"}, "action": flip})
	for i in SPOTS.size():
		_stand(i)
	refresh()


func flip() -> void:
	drill.strikes = not drill.strikes
	refresh()


## 고른 것을 붙인다. 모험가가 바뀌면 앱이 훈련장을 새로 연다
func equip() -> void:
	drill.dress(app.save, state.mods)
	for zone: Zone in game.zones.duplicate():
		game.zones.erase(zone)
		zone.queue_free()
	state.call = RunRules.CALL_MAX if can_call() else 0.0
	game.hero.hp = game.hero.max_hp()
	game.hero.over = 0.0
	game.hero.ready_for_fight()
	clear_count()
	refresh()
	game.event("room_start", {"kind": "fight"})


func refresh() -> void:
	_switch.label = "허수아비의 공격 %s" % ("끄기" if drill.strikes else "켜기")
	_switch.sub = "지금은 공격합니다" if drill.strikes else "지금은 가만히 있습니다"
	for i in SPOTS.size():
		if _stands[i] != null:
			_tune(_stands[i])


func _stand(i: int) -> void:
	var foe := game.spawn_enemy("straw", SPOTS[i]) as Dummy
	foe.position = SPOTS[i]
	foe.cooldown = 1.0
	_stands[i] = foe
	_tune(foe)


func _tune(foe: Dummy) -> void:
	var full := FRAIL if drill.falls else STURDY
	if not is_equal_approx(foe.max_hp, full):
		foe.max_hp = full
		foe.hp = full
	foe.falls = drill.falls
	foe.strikes = drill.strikes
	if not drill.strikes:
		foe.cancel_attack(0.6)


func tick(delta: float) -> void:
	_note_left -= delta
	_since += delta
	_unhurt += delta
	state.record["time"] += delta
	if _since < NEW_COUNT:
		_spent += delta
	for i in SPOTS.size():
		var foe: Variant = _stands[i]
		if foe != null and (not is_instance_valid(foe) or foe.dead):
			_stands[i] = null
			_again[i] = STAND_AGAIN
		elif foe == null:
			_again[i] -= delta
			if _again[i] <= 0.0:
				_stand(i)
	if drill.mend and _unhurt >= HEAL_AFTER:
		game.hero.hp = game.hero.max_hp()
	if game.input.was_pressed(&"support"):
		_support()
	# 탐사의 큰 알림은 허수아비를 오래 가리므로 한 줄로만 알린다
	if not state.mods.fresh.is_empty():
		var lit := {}
		for item: Array in state.mods.fresh:
			lit[item[0]] = int(lit.get(item[0], 0)) + 1
		say("새로 켜진 것: " + ", ".join(Links.SOURCES.filter(func(source: String) -> bool: return lit.has(source)).map(func(source: String) -> String: return "%s %d개" % [Links.kind_of(source), lit[source]])))
	state.mods.fresh.clear()


## 유물이 하나도 바뀌지 않아도 쓰러짐은 없다
func try_revive() -> float:
	var ctx := {"revive": 0.0, "pos": game.hero.position}
	game.event("death", ctx)
	if ctx["revive"] > 0.0:
		say("유물의 힘으로 다시 일어섰습니다.")
		return ctx["revive"]
	falls += 1
	say("쓰러졌습니다. 체력을 모두 채우고 다시 시작합니다.")
	return game.hero.max_hp()


func say(words: String) -> void:
	_note = words
	_note_left = 3.5


# --- 지원 요청 ---

func can_call() -> bool:
	return not Offers.in_slot(state, "call").is_empty()


func _charge(amount: float) -> void:
	if can_call():
		state.call = clampf(state.call + state.mods.stat("call_gain", amount), 0.0, RunRules.CALL_MAX)


func _support() -> void:
	if not can_call() or state.call < 1.0 - Balance.EPS or game.hero.dead:
		return
	var charge := 4 if state.call >= RunRules.CALL_MAX - Balance.EPS else 1
	state.call = maxf(state.call - charge, 0.0)
	game.feedback.shake(0.2, 0.2)
	game.hero.invuln = maxf(game.hero.invuln, RunRules.CALL_SAFE)
	var data: Dictionary = Offers.in_slot(state, "call")["data"]
	var line: Dictionary = Relics.LINES[data["line"]]
	if line.has("who"):
		CallCut.play(game.hud, line["who"], data["name"], line["color"], charge >= 4)
	game.event("call", {"charge": charge, "pos": game.hero.position})


# --- 재기 ---

func notify(event: String, ctx: Dictionary) -> void:
	match event:
		"hit", "effect_hit":
			if not (ctx.has("hit") and ((ctx["hit"] as Combat.Hit).tags.has("call") or (ctx["hit"] as Combat.Hit).tags.has("called"))):
				_charge(ctx["dealt"] / RunRules.CALL_DEALT)
		"hurt":
			_unhurt = 0.0
			_charge(ctx["dealt"] / RunRules.CALL_TAKEN)


func tally(kind: String, key: String, amount: float) -> void:
	Ledger.add(Ledger.of(state.record), kind, key, amount)


func share(base: String, dealt: float, lifts: Dictionary) -> void:
	if _since >= NEW_COUNT:
		clear_count()
	_since = 0.0
	total += dealt
	best = maxf(best, dealt)
	_lately.append([state.record["time"], dealt])
	Ledger.split(Ledger.of(state.record), base, dealt, lifts)


func clear_count() -> void:
	total = 0.0
	best = 0.0
	_spent = 0.0
	_lately.clear()
	state.record["book"] = Ledger.blank()


## 최근 5초 동안 1초마다 준 피해
func pace() -> float:
	var now: float = state.record["time"]
	while not _lately.is_empty() and now - float(_lately[0][0]) > SPAN:
		_lately.pop_front()
	var sum := 0.0
	for item: Array in _lately:
		sum += item[1]
	return sum / clampf(_spent, 1.0, SPAN)


func pop_crit(target: Enemy, _dealt: float) -> void:
	game.numbers.mark(target)


# --- 화면 ---

func draw(hud: Hud, size: Vector2) -> void:
	hud._text(Vector2(size.x * 0.5, 30), "훈련장", 23, Chart.TITLE, Chart.serif())
	hud._text(Vector2(size.x * 0.5, 52), Keys.say("%s 또는 '훈련 준비' 앞에서 F  고르기      %s  능력치" % [Keys.label("relic_list"), Keys.label("stats")]), 15, Chart.SOFT)
	_draw_count(hud, size)
	busy = [Rect2(size.x - 268, 0, 268, 260)]
	draw_props(hud)
	if can_call():
		var at := Vector2(size.x * 0.5 + 232, size.y - 112)
		hud.draw_slot(at, "common", {"key": "R", "name": "지원 요청", "icon": "call", "left": 0.0, "full": 1.0, "off": state.call < 1.0, "bright": state.call >= 4.0})
		for i in 4:
			hud._bar(Rect2(at + Vector2(1 + i * 16.5, -13), Vector2(14, 5)), state.call - i, Color(1.0, 0.85, 0.3))
	if _note_left > 0.0:
		hud._text(Vector2(size.x * 0.5, size.y * 0.27), _note, 20, Color(1.0, 0.9, 0.55))


## 오른쪽 위: 준 피해. 쉬었다가 다시 때리면 새로 잰다
func _draw_count(hud: Hud, size: Vector2) -> void:
	var book: Dictionary = Ledger.of(state.record)["dealt"]
	var keys := book.keys().filter(func(key: String) -> bool: return book[key] > 0.5)
	keys.sort_custom(func(a: String, b: String) -> bool: return book[a] > book[b])
	keys = keys.slice(0, 5)
	var left := size.x - 256.0
	hud.plate(Rect2(left, 14, 242, 92 + keys.size() * 22))
	for i in 3:
		var line: Array = [["준 피해", "%d" % roundi(total)], ["1초마다 (최근 5초)", "%d" % roundi(pace())], ["가장 큰 한 방", "%d" % roundi(best)]][i]
		hud._text(Vector2(left + 12, 38 + i * 24), line[0], 15, Chart.SOFT, null, -1)
		hud._text(Vector2(left + 230, 38 + i * 24), line[1], 18, Chart.TITLE, null, 1)
	var sum := maxf(Ledger.total(Ledger.of(state.record)), 1.0)
	for i in keys.size():
		var about := Ledger.about(keys[i], drill.hero)
		hud._text(Vector2(left + 12, 114 + i * 22), about["name"], 14, (about["color"] as Color).lightened(0.4), null, -1)
		hud._text(Vector2(left + 230, 114 + i * 22), "%d%%" % roundi(book[keys[i]] / sum * 100.0), 14, Chart.SOFT, null, 1)
