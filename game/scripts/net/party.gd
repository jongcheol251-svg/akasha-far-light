class_name Party
extends RefCounted
## 함께 모인 일행(2~4명)의 자료. 연결(net/link.gd)이 주고받고 파티 모집소가 보여 준다.
## 방장이 규칙을 계산하고 나머지는 입력만 보낸다. 기획과 남은 일은 studio/design/multiplayer.md

const LEAST := 2
const MOST := 4
const NAME_LENGTH := 12
## 인원에 따라 달라지는 싸움. 왜 이렇게 했는지와 잰 값은 studio/design/balance.md, Game.crowd가 읽는다
## hp, boss: 적과 보스의 체력. 한 방을 끝내는 데 걸리는 시간을 혼자일 때와 비슷하거나 조금 짧게 맞춘다
## count: 적의 총량, group: 한꺼번에 나와 있는 적, left: 이만큼 남으면 다음 조가 온다. 사람마다 상대할 적이 있어야 한다
## elite: 정예가 나올 확률에 더하는 값, tempo: 공격 사이의 쉬는 시간이 짧아지는 배율
## poise: 맞아서 멈칫하고 기절하는 시간이 짧아지는 배율. 여럿이 번갈아 때려 꼼짝 못 하게 하지 못한다
## hurt: 적이 주는 피해. 사용자가 정한 값이라 바꾸기 전에 묻는다
## help: 보스가 이만큼(초)마다 부하를 부른다. 0이면 부르지 않는다. 누군가는 부하를 맡아야 한다
const SCALE := {
	1: {"hp": 1.0, "boss": 1.0, "hurt": 1.0, "count": 1.0, "group": 1.0, "left": 1.0, "elite": 0.0, "tempo": 1.0, "poise": 1.0, "help": 0.0},
	2: {"hp": 1.35, "boss": 2.2, "hurt": 1.2, "count": 1.6, "group": 1.9, "left": 2.0, "elite": 0.05, "tempo": 1.4, "poise": 1.4, "help": 0.0},
	3: {"hp": 1.5, "boss": 3.55, "hurt": 1.2, "count": 2.2, "group": 2.6, "left": 3.0, "elite": 0.1, "tempo": 1.7, "poise": 1.8, "help": 12.0},
	4: {"hp": 1.55, "boss": 4.6, "hurt": 1.2, "count": 2.9, "group": 3.5, "left": 4.0, "elite": 0.15, "tempo": 2.0, "poise": 2.2, "help": 9.0}}
## 쓰는 값. 재 볼 때만 바꾼다(tests/run_sim.gd의 crowd=)
static var scales: Dictionary = SCALE.duplicate(true)

## [{id, name, hero, ready, back}]. 첫 사람이 방장이다. back: 탐사 도중에 끊겼다가 돌아온 사람
var members: Array[Dictionary] = []
## 방장이 고른 위험 항로 계약 {id: 단계}. 모두가 따르고, 손님은 보기만 한다
var contracts: Dictionary = {}
## 방장이 고정한 조력자. 없으면 빈 글자
var pinned: String = ""
## 방의 제목과 받을 인원, 목록에 올렸는가, 비밀번호가 있는가. 방장이 정한다
var title: String = ""
var most: int = MOST
var listed: bool = false
var locked: bool = false
## 탐사 중인 방인가
var running: bool = false


func find(id: int) -> Dictionary:
	for member in members:
		if member["id"] == id:
			return member
	return {}


func is_host(id: int) -> bool:
	return not members.is_empty() and members[0]["id"] == id


## 빈자리가 없거나 이미 있으면 false. 고른 모험가가 겹치면 남은 사람 가운데 하나를 준다
func join(id: int, called: String, hero: String) -> bool:
	if members.size() >= most or not find(id).is_empty():
		return false
	members.append({"id": id, "name": called.strip_edges().left(NAME_LENGTH).strip_edges(), "hero": hero if is_free(hero) else free_heroes()[0], "ready": false, "back": false})
	return true


func leave(id: int) -> void:
	members = members.filter(func(member: Dictionary) -> bool: return member["id"] != id)


func is_free(hero: String) -> bool:
	return Heroes.ALL.has(hero) and members.all(func(member: Dictionary) -> bool: return member["hero"] != hero)


func free_heroes() -> Array:
	return Heroes.ALL.keys().filter(is_free)


## 한 모험가는 한 사람만 고른다. 바꾸면 준비가 풀린다
func pick(id: int, hero: String) -> bool:
	var member := find(id)
	if member.is_empty() or not is_free(hero):
		return false
	member["hero"] = hero
	member["ready"] = false
	return true


func set_ready(id: int, value: bool) -> void:
	var member := find(id)
	if not member.is_empty():
		member["ready"] = value


## 방장 혼자서도 먼저 떠날 수 있다. 친구는 탐사 도중에 합류한다
func can_start() -> bool:
	return not members.is_empty() and members.size() <= MOST and members.all(func(member: Dictionary) -> bool: return member["ready"])


func scale() -> Dictionary:
	return scales[clampi(members.size(), 1, MOST)]


func to_dict() -> Dictionary:
	return {"members": members.duplicate(true), "contracts": contracts.duplicate(), "pinned": pinned, "title": title, "most": most, "listed": listed, "locked": locked, "running": running}


## 남이 보낸 자료이므로 모양이 다르면 받지 않는다
static func from_dict(data: Variant) -> Party:
	if not data is Dictionary or not data.get("members") is Array or data["members"].size() > MOST:
		return null
	var out := Party.new()
	out.contracts = Contracts.sound(data.get("contracts"))
	out.pinned = Companions.sound_pin(data.get("pinned"))
	out.title = Lobby.clean(data["title"]) if data.get("title") is String else ""
	out.most = clampi(data["most"], LEAST, MOST) if data.get("most") is int else MOST
	out.listed = data.get("listed") == true
	out.locked = data.get("locked") == true
	out.running = data.get("running") == true
	for item: Variant in data["members"]:
		if not item is Dictionary or not item.get("id") is int or not item.get("name") is String or not item.get("hero") is String or not item.get("ready") is bool:
			return null
		if not out.is_free(item["hero"]) or not out.join(item["id"], item["name"], item["hero"]):
			return null
		out.set_ready(item["id"], item["ready"])
		out.find(item["id"])["back"] = item.get("back") == true
	return out
