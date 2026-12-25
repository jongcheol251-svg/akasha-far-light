class_name RunState
extends RefCounted
## 한 판의 상태. 구역에 들어갈 때마다 저장되고, 이어하면 그 구역의 처음부터 다시 한다.

const FIELDS: Array[String] = ["hero", "seed_value", "heat", "region", "number", "index", "hp", "over", "e_cooldown", "credits", "revives",
	"revives_max", "dice", "pick_dice", "call", "visited", "last_link", "blue_streak", "bag_gold", "bag_blue", "map", "node", "trail", "goal", "tunnels",
	"promises", "room", "record", "used", "toll", "region_time", "debt", "debt_due", "deeds"]

var hero: String = "lisha":
	set(value):
		hero = value
		mods.scale = Heroes.scaled(value, RunRules.scale)
var seed_value: int = 0
var heat: int = 0
## 0~3
var region: int = 0
## 화면에 보이는 구역 번호
var number: int = 0
## 지역 안 순번(1부터)
var index: int = 0
var hp: float = Balance.HP_MAX
var over: float = 0.0
var e_cooldown: float = 0.0
var credits: int = 0:
	set(value):
		# 얻은 합계. 외상을 갚을 만큼 버는지 재는 데 쓴다
		if value > credits:
			record["earned"] = int(record.get("earned", 0)) + value - credits
		credits = value
var revives: int = 0
var revives_max: int = 0
## 문 보상 다시 뽑기 / 선택지 다시 뽑기
var dice: int = 0
var pick_dice: int = 0
## 지원 요청 게이지(0~4)
var call: float = 0.0
var visited: int = 0
var last_link: int = -99
var blue_streak: int = 0
var bag_gold: Array = []
var bag_blue: Array = []
## 지역의 갈림길 지도(RunMap). 외우주에서는 비어 있다
var map: Dictionary = {}
## 지금 있는 방의 id, 지나온 id, 지도에서 정한 갈 곳(-1이면 없음)
var node: int = 0
var trail: Array = []
var goal: int = -1
## 외우주: {holder, first, done[], mids[], found}
var tunnels: Dictionary = {}
## 다음 전투 구역에 반드시 생길 것
var promises: Array = []
## 지금(또는 이어할) 구역
var room: Dictionary = {}
var record: Dictionary = {"time": 0.0, "kills": 0, "dealt": 0.0, "taken": 0.0, "rooms": 0, "bosses": []}
## 판에서 한 번만 쓰는 것을 적어 둔다(물건 id 등)
var used: Dictionary = {}
## 지역을 넘어 유물 하나를 내놓아야 한다
var toll: bool = false
## 이 지역에서 흐른 시간(계약 '빠듯한 기한')
var region_time: float = 0.0
## 시리우스에게 갚을 크레딧과, 어느 지역의 보스를 이기면 갚는지
var debt: int = 0
var debt_due: int = 0
## 이번 판에 호감도가 오른 횟수(인물 → 수)
var deeds: Dictionary = {}
var mods := Mods.new()
## 지도와 보상의 난수. 전투 안의 난수는 따로 쓰므로 싸우는 방식이 지도를 바꾸지 않는다
var rng := RandomNumberGenerator.new()


func _init() -> void:
	mods.scale = Heroes.scaled(hero, RunRules.scale)


func start(new_seed: int) -> void:
	seed_value = new_seed
	rng.seed = new_seed


func fight_seed() -> int:
	return hash([seed_value, visited])


func to_dict() -> Dictionary:
	var out := {"rng": rng.state, "mods": mods.to_list()}
	for field in FIELDS:
		out[field] = get(field)
	return out.duplicate(true)


static func from_dict(saved: Dictionary) -> RunState:
	var out := RunState.new()
	var data := saved.duplicate(true)
	for field in FIELDS:
		if data.has(field):
			out.set(field, data[field])
	out.rng.seed = out.seed_value
	out.rng.state = data["rng"]
	out.mods.from_list(data["mods"])
	return out
