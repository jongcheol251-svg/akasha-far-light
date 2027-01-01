class_name Contracts
extends RefCounted
## 위험 항로 계약. level이 단계, heat는 단계마다 오르는 위험도. 모두 올리면 63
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


static func max_heat() -> int:
	var total := 0
	for id: String in ALL:
		for amount: int in ALL[id]["heat"]:
			total += amount
	return total


## 고른 계약 {id: 단계}의 위험도
## 계약 대신 이것이 들어 있으면 보스 러시다. 함께할 때 방장의 계약이 가는 길로 함께 간다
const RUSH := "boss_rush"


static func is_rush(picked: Variant) -> bool:
	return picked is Dictionary and picked.has(RUSH)


static func heat_of(picked: Dictionary) -> int:
	var sum := 0
	for id: String in picked:
		if ALL.has(id):
			for i in mini(int(picked[id]), ALL[id]["heat"].size()):
				sum += int(ALL[id]["heat"][i])
	return sum


## 남이 보낸 계약에서 아는 것만
static func sound(value: Variant) -> Dictionary:
	var out := {}
	if is_rush(value):
		return {RUSH: 1}
	if value is Dictionary:
		for id: Variant in value:
			if id is String and ALL.has(id) and (value[id] is int or value[id] is float):
				out[id] = clampi(int(value[id]), 0, ALL[id]["heat"].size())
	return out
