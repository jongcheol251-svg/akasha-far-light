class_name Contracts
extends RefCounted
## 위험 항로 계약. level이 단계, heat는 단계마다 오르는 위험도. 모두 올리면 63
## work가 있으면 마지막 단계는 그 공사를 해야 열린다. disable_rows: 단계마다 끄는 기록기 줄 수(아래부터)

const ALL := {
	"hard_labor": {"name": "거친 손님", "desc": "적이 주는 피해 +{a}", "heat": [1, 1, 1, 1, 1],
		"show": {"a": {"each": 0.2, "percent": true}}, "stats": [{"stat": "enemy_damage", "add": {"each": 0.2}}]},
	"lasting": {"name": "더딘 회복", "desc": "회복량 -{a}", "heat": [1, 1, 1, 1],
		"show": {"a": {"each": 0.25, "percent": true}}, "stats": [{"stat": "heal", "add": {"each": -0.25}}]},
	"surcharge": {"name": "할증 요금", "desc": "상점 가격 +{a}", "heat": [1, 1],
		"show": {"a": {"each": 0.4, "percent": true}}, "stats": [{"stat": "price", "add": {"each": 0.4}}]},
	"crowded": {"name": "붐비는 항로", "desc": "일반 전투의 적 +{a}", "heat": [1, 1, 1],
		"show": {"a": {"each": 0.2, "percent": true}}, "stats": [{"stat": "enemy_count", "add": {"each": 0.2}}]},
	"extreme": {"name": "강화된 강적", "desc": "첫 지역부터 {a}곳의 보스가 강해짐(체력 +20%, 속도와 피해 +15%)", "heat": [1, 2, 3, 4], "work": "extreme",
		"show": {"a": {"each": 1}}, "on": [{"event": "spawn", "do": "toughen", "what": "boss"}, {"event": "boss_phase", "do": "toughen", "what": "boss"}]},
	"conditioning": {"name": "단련된 적", "desc": "적 체력 +{a}", "heat": [1, 1],
		"show": {"a": {"each": 0.15, "percent": true}},
		"stats": [{"stat": "enemy_hp", "add": {"each": 0.15}}, {"stat": "boss_hp", "add": {"each": 0.15}}]},
	"perks": {"name": "정예 수당", "desc": "방어구를 두른 적이 특성 {a}개를 얻음", "heat": [2, 3],
		"show": {"a": {"each": 1}}, "on": [{"event": "spawn", "do": "toughen", "what": "elite"}]},
	"managers": {"name": "중간 관리자", "desc": "중간 보스 강화(방어구, 체력, 행동 속도, 피해)", "heat": [2],
		"on": [{"event": "spawn", "do": "toughen", "what": "mid"}]},
	"customs": {"name": "통관 절차", "desc": "다음 지역에 들어갈 때 유물 1개를 내놓음", "heat": [2], "flags": ["region_toll"]},
	"overtime": {"name": "연장 근무", "desc": "적의 이동과 행동 속도 +{a}", "heat": [3, 3],
		"show": {"a": {"each": 0.2, "percent": true}}, "stats": [{"stat": "enemy_speed", "add": {"each": 0.2}}, {"stat": "enemy_pace", "add": {"each": 0.2}}]},
	"security": {"name": "삼엄한 경계", "desc": "함정에 받는 피해 +400%", "heat": [1],
		"stats": [{"stat": "damage_taken", "add": 4.0, "when": {"tag": "trap"}}]},
	"inspection": {"name": "정기 점검", "desc": "항해 기록기의 아래쪽 {a}줄이 꺼짐", "heat": [2, 2, 2, 2], "disable_rows": 3,
		"show": {"a": {"each": 3}}},
	"barriers": {"name": "피해 대책", "desc": "모든 적이 처음 {a}번의 공격을 막음", "heat": [1, 1],
		"show": {"a": {"each": 1}},
		"on": [{"event": "spawn", "do": "negate"}, {"event": "hit", "do": "negate"}, {"event": "effect_hit", "do": "negate"}]},
	"approval": {"name": "결재 절차", "desc": "유물·개조·상점의 선택지 -{a}", "heat": [2, 3],
		"show": {"a": {"each": 1}}, "stats": [{"stat": "choice_less", "flat": {"each": 1}}]},
	"deadline": {"name": "빠듯한 기한", "desc": "지역마다 제한 {a}분, 넘기면 초당 피해 5", "heat": [1, 2, 3],  # 초과 피해 # 자체
		"show": {"a": {"rank": [9, 7, 5]}}, "stats": [{"stat": "time_limit", "flat": {"rank": [540, 420, 300]}}]},
}


static func max_heat() -> int:
	var total := 0
	for id: String in ALL:
		for amount: int in ALL[id]["heat"]:
			total += amount
	return total
