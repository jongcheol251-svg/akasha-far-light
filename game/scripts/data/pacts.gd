class_name Pacts
extends RefCounted
## 브린의 계약: 지금 얻는 것(GAINS)과 판 끝까지의 대가(COSTS)를 무작위로 짝짓는다. 기획은 studio/design/companions.md
## 계약 이름은 "얻는 것+대가". text는 화면에 보이는 글, now는 맺는 순간 주는 보상, early가 false면 출발 전에는 나오지 않는다
## 어떤 짝이 나와도 공평하도록 얻는 것끼리, 대가끼리 값어치를 비슷하게 맞춘다(studio/tools/pact-check.py)

const GAINS := {
	"dark_berry": {"name": "짙은 열매", "text": "모든 피해 +45%", "stats": [{"stat": "damage", "add": 0.45}]},
	"thorn_husk": {"name": "가시 껍질", "text": "받는 피해 -14%", "stats": [{"stat": "damage_taken", "mul": 0.86}]},
	"quick_blood": {"name": "빠른 피", "text": "공격 속도 +18%, 이동 속도 +12%",
		"stats": [{"stat": "attack_speed", "add": 0.18}, {"stat": "move_speed", "add": 0.12}]},
	"second_vine": {"name": "되살아나는 덩굴", "text": "긴급 회수 보류 +1", "now": {"type": "revive", "amount": 1}},
	"greedy_bunch": {"name": "욕심의 송이", "text": "가진 유물 5개의 등급이 오르고 모든 피해 +25%", "early": false, "stats": [{"stat": "damage", "add": 0.25}], "now": {"type": "rarity_up", "amount": 5}},
	"answering_thorn": {"name": "돌려주는 가시", "text": "막은 피해의 300%를 공격한 적에게 되돌림",
		"on": [{"event": "guard", "do": "thorns", "ratio": 3.0}]},
	"last_grape": {"name": "마지막 한 알", "text": "체력 50% 아래에서 모든 피해 +90%",
		"stats": [{"stat": "damage", "add": 0.9, "when": {"hp_below": 0.5}}]},
	"second_passion": {"name": "두 번째 열정", "text": "무지개 결속(E) 재사용 -60%, 지속 시간 +50%",
		"stats": [{"stat": "e_cooldown", "mul": 0.4}, {"stat": "e_duration", "mul": 1.5}]},
}
const COSTS := {
	"thin_stem": {"name": "여린 줄기", "text": "최대 체력 -15%", "stats": [{"stat": "max_hp", "mul": 0.85}]},
	"dry_root": {"name": "마른 뿌리", "text": "모든 회복량 -30%", "stats": [{"stat": "heal", "mul": 0.7}]},
	"lost_sap": {"name": "새는 수액", "text": "구역에 들어갈 때마다 체력 2 감소", "on": [{"event": "room_start", "do": "pay_hp", "amount": 2}]},
	"dear_soil": {"name": "비싼 흙", "text": "모든 상점 가격 +80%", "stats": [{"stat": "price", "mul": 1.8}]},
	"cut_branch": {"name": "잘린 가지", "text": "앞으로 모든 선택지가 1개 줄어듦", "stats": [{"stat": "choice_less", "flat": 1.0}]},
	"heavy_fruit": {"name": "무거운 열매", "text": "대쉬(SPACE) 재사용 +0.6초", "stats": [{"stat": "dash_cooldown", "flat": 0.6}]},
	"shallow_cup": {"name": "얕은 잔", "text": "과생명을 절반까지만 얻음", "stats": [{"stat": "max_over", "mul": 0.5}]},
	"thirsty_vine": {"name": "목마른 덩굴", "text": "무지개 결속(E)을 쓸 때마다 체력 8 감소", "on": [{"event": "e_start", "do": "pay_hp", "amount": 8}]},
}
## 짝이 고정이던 때 맺은 계약을 이어하기 위한 표
const OLD := {"dark_berry": "thin_stem", "thorn_husk": "dry_root", "quick_blood": "lost_sap", "second_vine": "thin_stem", "greedy_bunch": "cut_branch",
	"answering_thorn": "heavy_fruit", "last_grape": "shallow_cup", "second_passion": "thirsty_vine"}

## 거절한 사람에게 주는 배웅 선물(정원에 들르느라 다른 방을 지나친 값의 일부)
const FAREWELL := {"type": "credits", "amount": 100}


static func make(gain: String, cost: String) -> String:
	return "%s+%s" % [gain, cost]


static func gain_of(id: String) -> Dictionary:
	return GAINS.get(id.get_slice("+", 0), {})


static func cost_of(id: String) -> Dictionary:
	return COSTS.get(id.get_slice("+", 1) if id.contains("+") else OLD.get(id, ""), {})


## 보정 데이터: 얻는 것과 대가를 하나로 합친다. 없는 계약이면 빈 표
static func find(id: String) -> Dictionary:
	var gain := gain_of(id)
	var cost := cost_of(id)
	if gain.is_empty() or cost.is_empty():
		return {}
	var out := {"name": "%s · %s" % [gain["name"], cost["name"]], "gain": gain["text"], "cost": cost["text"],
		"stats": gain.get("stats", []) + cost.get("stats", []), "on": gain.get("on", []) + cost.get("on", [])}
	if gain.has("now"):
		out["now"] = gain["now"]
	return out


## 얻는 것도 대가도 서로 겹치지 않는 계약 count개
static func roll(rng: RandomNumberGenerator, count: int, early: bool = false) -> Array:
	var gains := GAINS.keys().filter(func(id: String) -> bool: return not early or GAINS[id].get("early", true))
	var costs := COSTS.keys()
	var out: Array = []
	for i in count:
		out.append(make(gains.pop_at(rng.randi_range(0, gains.size() - 1)), costs.pop_at(rng.randi_range(0, costs.size() - 1))))
	return out


static func describe(id: String) -> String:
	return "얻는 것: %s\n대가: %s (판 끝까지)" % [gain_of(id)["text"], cost_of(id)["text"]]


## 선택 화면의 카드
static func card(id: String) -> Dictionary:
	return {"title": gain_of(id)["name"], "note": "대가: %s" % cost_of(id)["name"], "color": Color(0.8, 0.5, 1.0), "text": describe(id)}
