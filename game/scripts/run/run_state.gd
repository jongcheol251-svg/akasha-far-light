class_name RunState
extends RefCounted
## 한 판의 상태. 구역에 들어갈 때마다 저장되고, 이어하면 그 구역의 처음부터 다시 한다.

const FIELDS: Array[String] = ["hero", "seed_value", "heat", "region", "number", "index", "hp", "over", "e_cooldown", "credits", "revives",
	"revives_max", "dice", "pick_dice", "call", "visited", "last_link", "blue_streak", "bag_gold", "bag_blue", "map", "node", "trail", "goal", "tunnels",
	"promises", "room", "record", "used", "toll", "region_time", "debt", "debt_due", "deeds", "locked", "helpers", "pinned", "gains", "rush"]
## 한 탐사를 돕는 사람의 수
const HELPERS := 6

## 일행의 것. 혼자면 하나다
var kits: Array[Kit] = [Kit.new()]
## 지금 차례인 사람의 것. 전투에서는 Game.seat를 따라 바뀐다
var kit: Kit = kits[0]
var seed_value: int = 0
var heat: int = 0
## 0~3
var region: int = 0
## 화면에 보이는 구역 번호
var number: int = 0
## 지역 안 순번(1부터)
var index: int = 0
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
## 이번 탐사를 돕는 사람들의 유물 계열. 이 사람들의 유물만 나온다. 비어 있으면(예전 기록) 모두
var helpers: Array = []
## 그 가운데 탐사선에서 미리 고정해 둔 사람의 계열. 없으면 빈 글자
var pinned: String = ""
## 일행이 지금까지 얻은 보상(Rewards.KEPT)의 차례. 중도 참여한 사람이 이대로 고른다
var gains: Array = []
## 보스 러시의 진행(run/rush.gd). 보통 탐사면 비어 있다
var rush: Dictionary = {}
## 지금(또는 이어할) 구역
var room: Dictionary = {}
## 이 지역에서 흐른 시간(계약 '빠듯한 기한')
var region_time: float = 0.0
## 지도와 보상의 난수. 전투 안의 난수는 따로 쓰므로 싸우는 방식이 지도를 바꾸지 않는다
var rng := RandomNumberGenerator.new()


# --- 지금 차례인 사람의 것(Kit) ---

var hero: String:
	get:
		return kit.hero
	set(value):
		kit.hero = value
var hp: float:
	get:
		return kit.hp
	set(value):
		kit.hp = value
var over: float:
	get:
		return kit.over
	set(value):
		kit.over = value
var e_cooldown: float:
	get:
		return kit.e_cooldown
	set(value):
		kit.e_cooldown = value
var credits: int:
	get:
		return kit.credits
	set(value):
		kit.credits = value
var locked: Array:
	get:
		return kit.locked
	set(value):
		kit.locked = value
var revives: int:
	get:
		return kit.revives
	set(value):
		kit.revives = value
var revives_max: int:
	get:
		return kit.revives_max
	set(value):
		kit.revives_max = value
var dice: int:
	get:
		return kit.dice
	set(value):
		kit.dice = value
var pick_dice: int:
	get:
		return kit.pick_dice
	set(value):
		kit.pick_dice = value
var call: float:
	get:
		return kit.call
	set(value):
		kit.call = value
var record: Dictionary:
	get:
		return kit.record
	set(value):
		kit.record = value
var used: Dictionary:
	get:
		return kit.used
	set(value):
		kit.used = value
var toll: bool:
	get:
		return kit.toll
	set(value):
		kit.toll = value
var debt: int:
	get:
		return kit.debt
	set(value):
		kit.debt = value
var debt_due: int:
	get:
		return kit.debt_due
	set(value):
		kit.debt_due = value
var deeds: Dictionary:
	get:
		return kit.deeds
	set(value):
		kit.deeds = value
var mods: Mods:
	get:
		return kit.mods
	set(value):
		kit.mods = value


## vow: 반드시 함께 갈 사람(Companions.pinned). 여섯 명에 없으면 마지막 사람 대신 들어가고, 맨 앞에 선다
func start(new_seed: int, vow: String = "") -> void:
	seed_value = new_seed
	rng.seed = new_seed
	# 지도와 보상의 난수를 건드리지 않게 따로 뽑는다. 함께할 때도 씨앗이 같으므로 모두 같은 여섯 명이다
	var draw := RandomNumberGenerator.new()
	draw.seed = hash([new_seed, "helpers"])
	var pool: Array = Relics.LINES.keys().filter(func(line: String) -> bool: return Relics.LINES[line].has("who"))
	helpers.clear()
	while helpers.size() < HELPERS and not pool.is_empty():
		helpers.append(pool.pop_at(draw.randi_range(0, pool.size() - 1)))
	pinned = Companions.line_of(vow) if vow != "" else ""
	if pinned != "":
		if not pinned in helpers:
			helpers.pop_back()
		helpers.erase(pinned)
		helpers.push_front(pinned)


func fight_seed() -> int:
	return hash([seed_value, visited])


## 함께할 사람을 더한다. 그 사람의 저장으로 만든 Kit를 준다(Loadout.new_run(...).kit)
func add(mate: Kit) -> void:
	if mate.save == null:
		mate.save = Save.new("")
	mate.follow(kits[0])
	kits.append(mate)


func to_dict() -> Dictionary:
	var now := kit
	kit = kits[0]
	var out := {"rng": rng.state, "mods": mods.to_list()}
	for field in FIELDS:
		out[field] = get(field)
	kit = now
	if kits.size() > 1:
		out["others"] = kits.slice(1).map(func(k: Kit) -> Dictionary: return k.to_dict())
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
	for other: Dictionary in data.get("others", []):
		out.add(Kit.from_dict(other))
	return out
