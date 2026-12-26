class_name Party
extends RefCounted
## 함께 모인 일행(2~4명)의 자료. 연결(net/link.gd)이 주고받고 파티 모집소가 보여 준다.
## 방장이 규칙을 계산하고 나머지는 입력만 보낸다. 기획과 남은 일은 studio/design/multiplayer.md

const LEAST := 2
const MOST := 4
const NAME_LENGTH := 12
## 인원에 따라 곱하는 적의 체력(boss는 보스)과 수. 주는 피해는 혼자일 때와 같다. 한 방을 끝내는 데 걸리는 시간이
## 혼자일 때와 비슷하거나 조금 짧도록 맞춘다. 적의 눈길이 여럿에게 나뉘므로 tempo만큼 공격 사이의 쉬는 시간이 짧다. Game.crowd가 읽는다
const SCALE := {1: {"hp": 1.0, "boss": 1.0, "count": 1.0, "tempo": 1.0}, 2: {"hp": 1.75, "boss": 2.1, "count": 1.2, "tempo": 1.4}, 3: {"hp": 2.15, "boss": 3.0, "count": 1.4, "tempo": 1.7}, 4: {"hp": 2.35, "boss": 4.2, "count": 1.6, "tempo": 2.0}}

## [{id, name, hero, ready}]. 첫 사람이 방장이다
var members: Array[Dictionary] = []


func find(id: int) -> Dictionary:
	for member in members:
		if member["id"] == id:
			return member
	return {}


func is_host(id: int) -> bool:
	return not members.is_empty() and members[0]["id"] == id


## 빈자리가 없거나 이미 있으면 false. 고른 모험가가 겹치면 남은 사람 가운데 하나를 준다
func join(id: int, title: String, hero: String) -> bool:
	if members.size() >= MOST or not find(id).is_empty():
		return false
	members.append({"id": id, "name": title.strip_edges().left(NAME_LENGTH).strip_edges(), "hero": hero if is_free(hero) else free_heroes()[0], "ready": false})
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


func can_start() -> bool:
	return members.size() >= LEAST and members.size() <= MOST and members.all(func(member: Dictionary) -> bool: return member["ready"])


func scale() -> Dictionary:
	return SCALE[clampi(members.size(), 1, MOST)]


func to_dict() -> Dictionary:
	return {"members": members.duplicate(true)}


## 남이 보낸 자료이므로 모양이 다르면 받지 않는다
static func from_dict(data: Variant) -> Party:
	if not data is Dictionary or not data.get("members") is Array or data["members"].size() > MOST:
		return null
	var out := Party.new()
	for item: Variant in data["members"]:
		if not item is Dictionary or not item.get("id") is int or not item.get("name") is String or not item.get("hero") is String or not item.get("ready") is bool:
			return null
		if not out.is_free(item["hero"]) or not out.join(item["id"], item["name"], item["hero"]):
			return null
		out.set_ready(item["id"], item["ready"])
	return out
