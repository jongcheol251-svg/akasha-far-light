class_name Contracts
extends RefCounted
## 위험 항로 계약. level이 단계, heat는 단계마다 오르는 위험도. ALL은 보통 탐사의 것으로 모두 올리면 63,
## RUSH_ALL은 보스 러시만의 것으로 모두 올리면 41이다. 둘은 저장도 기록도 훈장도 따로다
## work가 있으면 마지막 단계는 그 공사를 해야 열린다. disable_rows: 단계마다 끄는 기록기 줄 수(아래부터)

const ALL := {
	"hard_labor": {"name": "거친 손님", "desc": "적이 주는 피해가 {a} 늘어납니다.", "heat": [1, 1, 1, 1, 1],
		"show": {"a": {"each": 0.2, "percent": true}}, "stats": [{"stat": "enemy_damage", "add": {"each": 0.2}}]},
	"lasting": {"name": "더딘 회복", "desc": "회복량이 {a} 줄어듭니다.", "heat": [1, 1, 1, 1],
		"show": {"a": {"each": 0.25, "percent": true}}, "stats": [{"stat": "heal", "add": {"each": -0.25}}]},
	"surcharge": {"name": "할증 요금", "desc": "상점의 가격이 {a} 비싸집니다.", "heat": [1, 1],
		"show": {"a": {"each": 0.4, "percent": true}}, "stats": [{"stat": "price", "add": {"each": 0.4}}]},
	"crowded": {"name": "붐비는 항로", "desc": "일반 전투에 적이 {a} 더 많이 나타납니다.", "heat": [1, 1, 1],
		"show": {"a": {"each": 0.2, "percent": true}}, "stats": [{"stat": "enemy_count", "add": {"each": 0.2}}]},
	"extreme": {"name": "난폭한 강적", "desc": "첫 지역부터 차례로 {a}곳의 보스가 강해집니다. 체력이 20%, 속도와 피해가 15% 늘어납니다.", "heat": [1, 2, 3, 4], "work": "extreme",
		"show": {"a": {"rank": [1, 2, 4, 5]}}, "on": [{"event": "spawn", "do": "toughen", "what": "boss"}, {"event": "boss_phase", "do": "toughen", "what": "boss"}]},
	"conditioning": {"name": "단련된 적", "desc": "적의 체력이 {a} 늘어납니다.", "heat": [1, 1],
		"show": {"a": {"each": 0.15, "percent": true}},
		"stats": [{"stat": "enemy_hp", "add": {"each": 0.15}}, {"stat": "boss_hp", "add": {"each": 0.15}}]},
	"perks": {"name": "정예 수당", "desc": "방어구를 두른 적이 특별한 능력을 {a}개 얻습니다.", "heat": [2, 3],
		"show": {"a": {"each": 1}}, "on": [{"event": "spawn", "do": "toughen", "what": "elite"}]},
	"managers": {"name": "중간 관리자", "desc": "중간 보스가 방어구를 두르고, 체력과 속도, 피해도 늘어납니다.", "heat": [2],
		"on": [{"event": "spawn", "do": "toughen", "what": "mid"}]},
	"customs": {"name": "통관 절차", "desc": "다음 지역으로 넘어갈 때마다 유물 하나를 내놓아야 합니다.", "heat": [2], "flags": ["region_toll"]},
	"overtime": {"name": "연장 근무", "desc": "적이 {a} 더 빠르게 움직이고 공격합니다.", "heat": [3, 3],
		"show": {"a": {"each": 0.2, "percent": true}}, "stats": [{"stat": "enemy_speed", "add": {"each": 0.2}}, {"stat": "enemy_pace", "add": {"each": 0.2}}]},
	"security": {"name": "삼엄한 경계", "desc": "함정에서 받는 피해가 5배가 됩니다.", "heat": [1],
		"stats": [{"stat": "damage_taken", "add": 4.0, "when": {"tag": "trap"}}]},
	"inspection": {"name": "정기 점검", "desc": "항해 기록기의 아래쪽 {a}줄이 꺼집니다.", "heat": [2, 2, 2, 2], "disable_rows": 3,
		"show": {"a": {"each": 3}}},
	"barriers": {"name": "피해 방지 대책", "desc": "모든 적이 처음 {a}번의 공격에 다치지 않습니다.", "heat": [1, 1],
		"show": {"a": {"each": 1}},
		"on": [{"event": "spawn", "do": "negate"}, {"event": "hit", "do": "negate"}, {"event": "effect_hit", "do": "negate"}]},
	"approval": {"name": "결재 절차", "desc": "유물과 개조 부품, 상점의 선택지가 {a}개 줄어듭니다.", "heat": [2, 3],
		"show": {"a": {"each": 1}}, "stats": [{"stat": "choice_less", "flat": {"each": 1}}]},
	"deadline": {"name": "빠듯한 기한", "desc": "지역마다 {a}분 안에 끝내야 합니다. 시간을 넘기면 1초마다 피해를 5 받습니다.", "heat": [1, 2, 3],  # 초과 피해 # 자체
		"show": {"a": {"rank": [9, 7, 5]}}, "stats": [{"stat": "time_limit", "flat": {"rank": [540, 420, 300]}}]},
}


## 보스 러시의 계약. 보스와 일대일로 맞서는 싸움, 보스 사이의 숨 고르기, 행성마다의 유물을 건드린다. 구역이나 상점, 정예처럼 보스 러시에 없는 것은 쓰지 않는다
const RUSH_ALL := {
	"rush_armor": {"name": "두꺼운 장갑", "desc": "보스의 체력이 {a} 늘어납니다.", "heat": [1, 1, 2],
		"show": {"a": {"each": 0.15, "percent": true}}, "stats": [{"stat": "boss_hp", "add": {"each": 0.15}}]},
	"rush_hand": {"name": "매서운 손맛", "desc": "보스와 부하가 주는 피해가 {a} 늘어납니다.", "heat": [1, 1, 2, 2],
		"show": {"a": {"each": 0.15, "percent": true}}, "stats": [{"stat": "enemy_damage", "add": {"each": 0.15}}]},
	"rush_tempo": {"name": "빨라진 박자", "desc": "보스와 부하가 {a} 더 빠르게 움직이고 공격합니다.", "heat": [2, 3],
		"show": {"a": {"each": 0.12, "percent": true}}, "stats": [{"stat": "enemy_speed", "add": {"each": 0.12}}, {"stat": "enemy_pace", "add": {"each": 0.12}}]},
	"rush_temper": {"name": "때 이른 분노", "desc": "광폭화하는 보스가 체력이 절반이 아니라 65% 남았을 때부터 광폭화합니다.", "heat": [2],
		"stats": [{"stat": "rage_early", "flat": 0.15}]},
	"rush_escort": {"name": "호위 부대", "desc": "보스가 {a}초마다 부하 둘을 부릅니다. 앞서 부른 부하가 남아 있으면 부르지 않습니다.", "heat": [1, 2],
		"show": {"a": {"rank": [24, 14]}}, "stats": [{"stat": "escort", "flat": {"rank": [24, 14]}}]},
	"rush_breath": {"name": "짧은 숨", "desc": "보스를 쓰러뜨린 뒤의 회복이 최대 체력의 30%에서 {a}로 줄어듭니다.", "heat": [1, 2],
		"show": {"a": {"rank": [0.15, 0.0], "percent": true}}, "stats": [{"stat": "breath_less", "flat": {"each": 0.15}}]},
	"rush_bag": {"name": "가벼운 짐", "desc": "출발할 때와 행성마다 고르는 유물이 {a}개 줄어듭니다.", "heat": [2, 3],
		"show": {"a": {"each": 1}}, "stats": [{"stat": "gift_less", "flat": {"each": 1}}]},
	"rush_clock": {"name": "초시계", "desc": "보스마다 {a}초 안에 쓰러뜨려야 합니다. 챌린지 보스는 더 오래 기다려 줍니다. 시간을 넘기면 1초마다 피해를 5 받습니다.", "heat": [1, 2, 3],
		"show": {"a": {"rank": [150, 110, 80]}}, "stats": [{"stat": "time_limit", "flat": {"rank": [150, 110, 80]}}]},
	"rush_alone": {"name": "구조 불가", "desc": "긴급 소생을 쓸 수 없습니다.", "heat": [3], "flags": ["no_rescue"]},
	"rush_stand": {"name": "배수진", "desc": "챌린지 보스를 건너뛸 수 없고, 챌린지 보스에게 지면 보스 러시가 끝납니다.", "heat": [4], "flags": ["no_retreat"]},
}

static var _every: Dictionary = {}


## 두 갈래를 합친 표. 저장된 판의 계약을 이름으로 찾을 때 쓴다
static func every() -> Dictionary:
	if _every.is_empty():
		_every = ALL.merged(RUSH_ALL)
	return _every


static func table(rush: bool) -> Dictionary:
	return RUSH_ALL if rush else ALL


static func max_heat(rush: bool = false) -> int:
	var total := 0
	for data: Dictionary in table(rush).values():
		for amount: int in data["heat"]:
			total += amount
	return total


## 이것이 들어 있으면 보스 러시다. 나머지는 RUSH_ALL의 계약이다. 함께할 때 방장의 계약이 가는 길로 함께 간다
const RUSH := "boss_rush"


static func is_rush(picked: Variant) -> bool:
	return picked is Dictionary and picked.has(RUSH)


## 고른 계약 {id: 단계}의 위험도
static func heat_of(picked: Dictionary) -> int:
	var sum := 0
	for id: String in picked:
		if every().has(id):
			for i in mini(int(picked[id]), every()[id]["heat"].size()):
				sum += int(every()[id]["heat"][i])
	return sum


## 맺은 계약을 "이름 단계"로
static func signed(picked: Dictionary) -> Array:
	return picked.keys().filter(func(id: String) -> bool: return every().has(id) and int(picked[id]) > 0).map(func(id: String) -> String:
		return "%s %d" % [every()[id]["name"], picked[id]] if every()[id]["heat"].size() > 1 else String(every()[id]["name"]))


## 남이 보낸 계약에서 아는 것만
static func sound(value: Variant) -> Dictionary:
	var out := {}
	var known := table(is_rush(value))
	if is_rush(value):
		out[RUSH] = 1
	if value is Dictionary:
		for id: Variant in value:
			if id is String and known.has(id) and (value[id] is int or value[id] is float):
				out[id] = clampi(int(value[id]), 0, known[id]["heat"].size())
	return out
