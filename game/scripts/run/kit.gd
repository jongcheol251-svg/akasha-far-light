class_name Kit
extends RefCounted
## 한 판에서 한 사람의 것: 모험가, 체력, 유물, 크레딧, 소생, 지원 게이지, 기록. 혼자면 하나, 함께면 사람 수만큼 있다.
## RunState가 지금 차례인 사람의 것을 같은 이름으로 내어 준다(state.credits는 state.kit.credits)

const FIELDS: Array[String] = ["hero", "hp", "over", "e_cooldown", "credits", "revives", "revives_max", "dice", "pick_dice", "call",
	"record", "used", "toll", "debt", "debt_due", "deeds", "locked", "owed"]
## 적과 방을 바꾸는 수치. 방장의 계약은 모두에게 한 번만 걸린다
const WORLD: Array[String] = ["enemy_hp", "boss_hp", "enemy_damage", "enemy_speed", "enemy_pace", "enemy_count", "time_limit", "trap_damage", "rage_early", "escort", "breath_less", "gift_less"]

var hero: String = "lisha":
	set(value):
		hero = value
		mods.scale = Heroes.scaled(value, RunRules.scale)
var hp: float = Balance.HP_MAX
var over: float = 0.0
var e_cooldown: float = 0.0
var credits: int = 0:
	set(value):
		# 얻은 합계. 외상을 갚을 만큼 버는지 재는 데 쓴다
		if value > credits:
			record["earned"] = int(record.get("earned", 0)) + value - credits
		credits = value
var revives: int = 0:  # 보스 러시의 계약 '구조 불가'면 어디서 얻어도 생기지 않는다
	set(value):
		revives = 0 if mods != null and mods.has_flag("no_rescue") else value
var revives_max: int = 0
## 문 보상 다시 뽑기 / 선택지 다시 뽑기
var dice: int = 0
var pick_dice: int = 0
## 지원 요청 게이지(0~4)
var call: float = 0.0
var record: Dictionary = {"time": 0.0, "kills": 0, "dealt": 0.0, "taken": 0.0, "rooms": 0, "bosses": []}
## 판에서 한 번만 쓰는 것을 적어 둔다(물건 id 등)
var used: Dictionary = {}
## 지역을 넘어 유물 하나를 내놓아야 한다
var toll: bool = false
## 시리우스에게 갚을 크레딧과, 어느 지역의 보스를 이기면 갚는지
var debt: int = 0
var debt_due: int = 0
## 이번 판에 호감도가 오른 횟수(인물 → 수)
var deeds: Dictionary = {}
## 호감도가 모자라 아직 나오지 않는 유물(Companions.locked)
var locked: Array = []
## 중도 참여한 사람이 합류한 뒤에 마저 고를 보상
var owed: Array = []
var mods := Mods.new()
## 이 사람의 저장. 방장이 아니면 파일에 쓰지 않는다
var save: Save = null
var name: String = ""
## 이 구역에서 다쳤는가
var hurt_here: bool = false


func _init() -> void:
	mods.scale = Heroes.scaled(hero, RunRules.scale)


func to_dict() -> Dictionary:
	var out := {"mods": mods.to_list(), "name": name}
	for field in FIELDS:
		out[field] = get(field)
	return out


static func from_dict(data: Dictionary) -> Kit:
	var out := Kit.new()
	for field in FIELDS:
		if data.has(field):
			out.set(field, data[field])
	out.name = data.get("name", "")
	out.mods.from_list(data["mods"])
	return out


## 방장의 계약을 나도 따른다. 적과 방을 바꾸는 것은 방장의 것만 듣는다
func follow(leader: Kit) -> void:
	mods.detach_source("contract")
	for entry in leader.mods.of_source("contract"):
		var data: Dictionary = entry["data"].duplicate()
		data["stats"] = data.get("stats", []).filter(func(s: Dictionary) -> bool: return not s["stat"] in WORLD)
		mods.attach_data("contract", entry["id"], data, {"level": entry["level"]})
