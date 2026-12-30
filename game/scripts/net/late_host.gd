class_name LateHost
extends RefCounted
## 방장이 중도 참여를 맡는 곳. 규칙과 순서는 studio/design/multiplayer.md
## 1. 늦게 온 사람이 성장 기록을 보내면, 일행이 지금까지 얻은 보상의 목록(RunState.gains)을 준다
## 2. 그 사람은 제 화면에서 보상을 모두 고르고(net/catch_up.gd) 완성된 짐(Kit)을 보낸다. 그동안 일행은 멈추지 않는다
## 3. 짐을 일행 모두에게 나눠 주고, 받았다는 답이 모이면 'join'을 묶음에 싣는다. 그러면 모두 같은 틱에 알고, 다음 구역에 들어설 때 자리가 생긴다
## 4. 들어선 순간의 판을 늦게 온 사람에게 보낸다. 어긋난 판을 다시 맞출 때와 같은 길이다

const EVERY := 15
## 이어지지 않은 채 이만큼(확인한 횟수) 지나면 자리를 치운다
const LOST := 80
const AGAIN := 20

var online: Online
## 번호 → {item: 나눠 줄 짐, sent, acks: 번호 → 짐의 count, told, wait, ordered, gone}
var people: Dictionary = {}


func _init(owner_online: Online) -> void:
	online = owner_online


## 지금 새로 들어올 수 있는가
func open() -> bool:
	if online.step != Online.Step.RUNNING or online.shared == null or online.shared.over or online.shared.run.over:
		return false
	var state := online.shared.run.state
	return not (state.region == Regions.LAST and state.room.get("kind", "") == "boss")


func hear(id: int, what: String, value: Variant) -> void:
	match what:
		"late":
			if not open() or online.number(id) >= 0 and online._guests.has(id) or online.link.party.find(id).is_empty() or not value is Dictionary:
				online.link.send("late_off", 0, id)
				return
			people[id] = {"save": value, "item": {}, "sent": {}, "acks": {}, "told": -1, "wait": 0, "ordered": false, "gone": 0}
			online.link.send("catch", _news(id), id)
		"kit":
			if not people.has(id) or not value is Dictionary or not value.get("count") is int or not _sound_kit(value.get("kit")):
				return
			var member := online.link.party.find(id)
			var one: Dictionary = people[id]
			if member.is_empty() or value["kit"]["hero"] != member["hero"] or value["count"] > _gains().size() or one["item"].get("count", -1) >= value["count"]:
				return
			var kit: Dictionary = value["kit"]
			kit["name"] = member["name"]
			one["item"] = {"id": id, "name": member["name"], "hero": member["hero"], "save": one["save"], "kit": kit, "count": value["count"]}
			one["ordered"] = false
			online.meet(one["item"])
		"knows":
			if value is Array and value.size() == 2 and value[0] is int and value[1] is int and people.has(value[0]):
				people[value[0]]["acks"][id] = value[1]


func _gains() -> Array:
	return online.shared.run.state.gains


## 늦게 온 사람이 고를 준비를 하는 데 필요한 것
func _news(id: int) -> Dictionary:
	var state := online.shared.run.state
	return {"seed": hash([online._seed, id]), "hero": online.link.party.find(id)["hero"], "name": online.link.party.find(id)["name"], "helpers": state.helpers.duplicate(), "pinned": state.pinned,
		"contracts": online.link.party.contracts.duplicate(), "region": state.region, "index": state.index, "number": state.number, "visited": state.visited,
		"gains": _gains().duplicate(true), "credits": _earned()}


## 일행이 지금까지 번 크레딧의 평균
func _earned() -> int:
	var all := online.shared.run.people()
	var sum := 0
	for who in all:
		sum += int(who.kit.record.get("earned", 0))
	return roundi(float(sum) / maxi(all.size(), 1))


func tick() -> void:
	if people.is_empty() or Engine.get_physics_frames() % EVERY != 0 or not open():
		return
	var shared := online.shared
	for id: int in people.keys():
		var one: Dictionary = people[id]
		if online.link.party.find(id).is_empty():
			people.erase(id)
			continue
		one["gone"] = 0 if online.link.has(id) else one["gone"] + 1
		if one["gone"] > 0:
			if one["gone"] > LOST:
				people.erase(id)
				online.link.drop(id)
			continue
		var item: Dictionary = one["item"]
		if item.is_empty():
			continue
		one["wait"] += 1
		if item["count"] < _gains().size():
			# 고르는 동안 일행이 또 얻었다
			if one["told"] != _gains().size() or one["wait"] > AGAIN:
				one["told"] = _gains().size()
				one["wait"] = 0
				online.link.send("more", {"from": item["count"], "gains": _gains().slice(item["count"]), "credits": _earned()}, id)
			if _gains().size() - item["count"] > SharedRun.OWED_MOST:
				continue
		var known := true
		for guest: int in online._guests:
			if online._guests[guest]["away"]:
				continue
			if one["sent"].get(guest) != item["count"]:
				one["sent"][guest] = item["count"]
				online.link.send("newcomer", item, guest)
			known = known and one["acks"].get(guest) == item["count"]
		if known and not one["ordered"] and shared.next_room.is_empty():
			one["ordered"] = true
			online._orders.append([-1, "join", id, item["count"]])


## 모두가 새 구역에 들어섰다. 자리가 생긴 사람에게 판을 보낸다
func boarded() -> void:
	var shared := online.shared
	for id: int in shared.admitted:
		people.erase(id)
		var guest := Online.blank_guest()
		guest["ack"] = shared.count
		guest["sent"] = shared.count
		# 처음 들어올 때는 전투 화면을 새로 여느라 오래 걸린다
		guest["silent"] = -60 * 15
		online._guests[id] = guest
		online.link.send("board", {"seed": online._seed, "roster": online.roster, "room": shared.snapshot}, id)
		if online.link.party.find(id).is_empty():
			online._gone(id)
	shared.admitted.clear()
	for one: Dictionary in people.values():
		one["ordered"] = false


func finish() -> void:
	for id: int in people:
		online.link.send("late_off", 0, id)
	people.clear()


## 남이 보낸 짐이므로 모양이 다르면 받지 않는다
static func _sound_kit(value: Variant) -> bool:
	if not value is Dictionary or not value.get("mods") is Array or not value.get("name") is String or not Heroes.ALL.has(value.get("hero")):
		return false
	var plain := Kit.new()
	for field in Kit.FIELDS:
		var usual: Variant = plain.get(field)
		if typeof(value.get(field)) != typeof(usual) and not (usual is float and value.get(field) is int):
			return false
	return value["hp"] > 0.0 and value["hp"] < 10000.0 and value["mods"].size() < 400 and value["mods"].all(func(item: Variant) -> bool: return item is Dictionary and item.get("source") is String and item.get("id") is String)
