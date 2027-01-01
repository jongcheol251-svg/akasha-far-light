class_name Pacts
extends RefCounted
## 브린의 계약: 지금 얻는 것(GAINS)과 판 끝까지의 대가(COSTS)를 무작위로 짝짓는다. 기획은 studio/design/companions.md
## 계약 이름은 "얻는 것+대가". text는 화면에 보이는 글, now는 맺는 순간 주는 보상, early가 false면 출발 전에는 나오지 않는다
## 어떤 짝이 나와도 공평하도록 얻는 것끼리, 대가끼리 값어치를 비슷하게 맞춘다(studio/tools/pact-check.py)

const GAINS := {
	"dark_berry": {"name": "짙은 열매", "text": "모든 피해가 45% 늘어납니다.", "stats": [{"stat": "damage", "add": 0.45}]},
	"thorn_husk": {"name": "가시 껍질", "text": "받는 피해가 14% 줄어듭니다.", "stats": [{"stat": "damage_taken", "mul": 0.86}]},
	"quick_blood": {"name": "끓는 피", "text": "공격이 18%, 이동 속도가 12% 빨라집니다.",
		"stats": [{"stat": "attack_speed", "add": 0.18}, {"stat": "move_speed", "add": 0.12}]},
	"second_vine": {"name": "되살아나는 덩굴", "text": "긴급 소생을 1번 더 쓸 수 있습니다.", "now": {"type": "revive", "amount": 1}},
	"greedy_bunch": {"name": "욕심쟁이 포도송이", "text": "가진 유물 5개의 등급이 오르고, 모든 피해가 25% 늘어납니다.", "early": false, "stats": [{"stat": "damage", "add": 0.25}], "now": {"type": "rarity_up", "amount": 5}},
	"answering_thorn": {"name": "돌려주는 가시", "text": "공격을 막아 내면, 막은 피해의 3배를 그 적에게 돌려줍니다.",
		"on": [{"event": "guard", "do": "thorns", "ratio": 3.0}]},
	"last_grape": {"name": "마지막 한 알", "text": "체력이 절반 아래일 때 모든 피해가 60% 늘어납니다.",
		"stats": [{"stat": "damage", "add": 0.6, "when": {"hp_below": 0.5}}]},
	"second_passion": {"name": "두 번째 열정", "text": "{E}의 재사용 대기시간이 60% 짧아{E연장}",
		"stats": [{"stat": "e_cooldown", "mul": 0.4}, {"stat": "e_duration", "mul": 1.5}]},
}
const COSTS := {
	"thin_stem": {"name": "여린 줄기", "text": "최대 체력이 15% 줄어듭니다.", "stats": [{"stat": "max_hp", "mul": 0.85}]},
	"dry_root": {"name": "마른 뿌리", "text": "모든 회복량이 30% 줄어듭니다.", "stats": [{"stat": "heal", "mul": 0.7}]},
	"lost_sap": {"name": "새는 수액", "text": "새 구역에 들어설 때마다 체력을 2 잃습니다.", "on": [{"event": "room_start", "do": "pay_hp", "amount": 2}]},
	"dear_soil": {"name": "비싼 흙", "text": "모든 상점의 가격이 80% 비싸집니다.", "stats": [{"stat": "price", "mul": 1.8}]},
	"cut_branch": {"name": "잘린 가지", "text": "앞으로 나오는 모든 선택지가 하나씩 줄어듭니다.", "stats": [{"stat": "choice_less", "flat": 1.0}]},
	"heavy_fruit": {"name": "무거운 열매", "text": "대쉬의 재사용 대기시간이 0.6초 길어집니다.", "stats": [{"stat": "dash_cooldown", "flat": 0.6}]},
	"shallow_cup": {"name": "얕은 잔", "text": "보호막을 절반까지만 얻을 수 있습니다.", "skip": "counter", "stats": [{"stat": "max_over", "mul": 0.5}]},
	"thirsty_vine": {"name": "목마른 덩굴", "text": "{E}을(를) 쓸 때마다 체력을 8 잃습니다.", "on": [{"event": "e_start", "do": "pay_hp", "amount": 8}]},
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
	var out := {"name": "%s · %s" % [gain["name"], cost["name"]], "gain": Mods.fill(gain["text"]), "cost": Mods.fill(cost["text"]),
		"stats": gain.get("stats", []) + cost.get("stats", []), "on": gain.get("on", []) + cost.get("on", [])}
	if gain.has("now"):
		out["now"] = gain["now"]
	return out


## 그 모험가에게 뜻이 있는 대가인가. 공격을 흘리는 사람은 보호막을 거의 얻지 않으므로 보호막의 대가는 대가가 아니다(스스로 보호막을 치는 브린은 빼고)
static func fits(cost: String, hero: String) -> bool:
	return hero == "" or COSTS.get(cost, {}).get("skip", "") != "counter" or not Heroes.ALL[hero].get("counter", false) or Heroes.ALL[hero].get("wards", false)


## 얻는 것도 대가도 서로 겹치지 않는 계약 count개
static func roll(rng: RandomNumberGenerator, count: int, early: bool = false, hero: String = "") -> Array:
	var gains := GAINS.keys().filter(func(id: String) -> bool: return not early or GAINS[id].get("early", true))
	var costs := COSTS.keys().filter(func(id: String) -> bool: return fits(id, hero))
	var out: Array = []
	for i in count:
		out.append(make(gains.pop_at(rng.randi_range(0, gains.size() - 1)), costs.pop_at(rng.randi_range(0, costs.size() - 1))))
	return out


static func describe(id: String) -> String:
	return Mods.fill("%s\n\n대가: %s" % [gain_of(id)["text"], cost_of(id)["text"]])


## 선택 화면의 카드
static func card(id: String) -> Dictionary:
	return {"title": gain_of(id)["name"], "note": "대가: %s" % cost_of(id)["name"], "color": Color(0.8, 0.5, 1.0), "text": describe(id)}
