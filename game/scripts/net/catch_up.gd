class_name CatchUp
extends RefCounted
## 탐사 중인 방에 늦게 들어온 사람의 화면. 적이 없는 작은 구역에서, 일행이 지금까지 얻은 보상을 차례로 고른다.
## 다 고르면 완성된 짐을 방장에게 보내고 기다린다. 다음 구역에서 합류하면 이 구역은 사라진다(Online._board)
## 여기서는 저장의 사본만 쓴다. 호감도나 영구 재화는 오르지 않는다

const AGAIN := 60 * 5

var online: Online
var run: RunDirector
## 고른 수와 남은 것, 이미 받은 크레딧
var count: int = 0
var left: Array = []
var _credits: int = 0
var _region: int = 0
var _picking: bool = false
var _wait: int = 0
var ready: bool = false
## 끊겼다가 돌아온 사람인가, 그때까지 받은 보상의 수
var _back: bool = false
var _first: int = 0


func _init(owner_online: Online) -> void:
	online = owner_online


static func sound(info: Variant) -> bool:
	if not info is Dictionary:
		return false
	for key: String in ["seed", "region", "index", "number", "visited", "credits"]:
		if not info.get(key) is int:
			return false
	if not info.get("kit") is Dictionary or not info.get("count") is int or not info.get("had") is int or not (info["kit"].is_empty() or LateHost._sound_kit(info["kit"])):
		return false
	return Heroes.ALL.has(info.get("hero")) and info.get("name") is String and info.get("helpers") is Array and info.get("pinned") is String and _sound_gains(info.get("gains")) \
		and info["region"] >= 0 and info["region"] < Regions.ALL.size()


static func _sound_gains(value: Variant) -> bool:
	return value is Array and value.size() < 300 and value.all(func(gain: Variant) -> bool: return gain is Dictionary and gain.get("type") in Rewards.KEPT and gain.get("region") is int)


func start(info: Dictionary) -> void:
	var app := online.app
	var copy := Online.incoming(Online.outgoing(app.save))
	copy.data["settings"]["lesson"] = false
	copy.data["settings"]["skip_vs"] = true
	var state := Loadout.new_run(copy, info["seed"], info["hero"], Contracts.sound(info.get("contracts")), "")
	_back = not info["kit"].is_empty()
	if _back:
		# 끊겼다가 돌아왔다. 마지막에 지녔던 것을 그대로 이어받고, 그 뒤에 일행이 얻은 것만 고른다
		var kit := Kit.from_dict(info["kit"])
		kit.save = copy
		state.kits[0] = kit
		state.kit = kit
		count = info["count"]
		_first = count
	state.kit.name = info["name"]
	state.helpers = info["helpers"].duplicate()
	state.pinned = info["pinned"]
	for key: String in ["region", "index", "number", "visited"]:
		state.set(key, info[key])
	state.room = {"kind": "empty", "region": state.region, "index": state.index, "number": state.number, "reward": {}, "exits": []}
	state.record["called"] = true
	if not _back:
		state.record["late"] = true
		state.hp = state.mods.stat("max_hp", Balance.HP_MAX)
	_region = state.region
	run = RunDirector.new(state, copy, self)
	run.set_shown_region(state.region)
	app.open_waiting(run)
	left = info["gains"].duplicate(true)
	_credits = info["had"] if _back else state.credits
	_earn(info["credits"])


## 일행이 번 만큼 받는다. 이미 받은 것과 처음부터 지닌 것은 뺀다
func _earn(total: int) -> void:
	run.state.credits += maxi(total - _credits, 0)
	_credits = maxi(total, _credits)


func more(value: Dictionary) -> void:
	if not ready or not value.get("from") is int or value["from"] != count or not value.get("credits") is int or not _sound_gains(value.get("gains")) or value["gains"].is_empty():
		return
	ready = false
	left = value["gains"].duplicate(true)
	_earn(value["credits"])


func tick() -> void:
	if run == null or run.game == null or not is_instance_valid(run.game):
		return
	if ready:
		online.notice = "일행이 다음 구역으로 갈 때 합류합니다"
		_wait += 1
		if _wait % AGAIN == 0:
			_send()
		return
	online.notice = ""
	if _picking or Loading.busy():
		return
	if left.is_empty():
		_wait = 0
		ready = true
		_send()
		return
	_picking = true
	count += 1
	var gain: Dictionary = left.pop_front()
	# 그 보상을 얻은 지역의 규칙대로 고른다
	run.state.region = clampi(gain["region"], 0, Regions.LAST)
	run.give(gain, func() -> void:
		run.state.region = _region
		_picking = false)


func _send() -> void:
	var state := run.state
	var kit := state.kit.to_dict()
	if not _back:
		kit["hp"] = run.game.hero.max_hp()
		kit["over"] = 0.0
	kit["e_cooldown"] = 0.0
	kit["record"] = Kit.new().record.merged({"called": true, "earned": state.credits})
	kit["deeds"] = {}
	online.link.send("kit", {"kit": kit.duplicate(true), "count": count})


# --- 선택 화면: 몇 번째 보상인지 제목에 붙인다 ---

func ask(request: Dictionary) -> void:
	request["title"] = "%s   (밀린 보상 %d / %d)" % [request["title"], count - _first, count - _first + left.size()]
	online.app.screens.ask(request)


func open(what: Object) -> void:
	online.app.screens.call("open", what)


func station(id: String, info: Dictionary = {}) -> void:
	online.app.screens.call("station", id, info)
