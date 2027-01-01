class_name Honors
extends RefCounted
## 항로 훈장: 위험도를 올린 채 빛의 근원에 도달하면 한 번 얻고 언제까지나 남는다. 기준은 지금까지 도달한 가장 높은 위험도(totals.heat)
## kind: perk(언제나 듣는 강화), trail(대쉬한 자리에 남는 빛), ring(발밑의 문양), ship(탐사선에 놓이는 전시물)
## 보스 러시의 훈장(RUSH)은 기준도 기록(rush.heat)도 따로다. 보스 러시를 그 위험도로 완주해야 받고, 강화는 보스 러시에서만 듣는다. 꾸미기를 고르는 자리는 함께 쓴다
## 강화는 모두 합쳐도 한 판이 조금 편해지는 만큼만 준다. 꾸미기는 고를 수 있고 싸움에는 영향이 없다

const ALL := {
	"trail_blue": {"need": 1, "kind": "trail", "name": "푸른 항적", "desc": "대쉬한 자리에 푸른 별빛이 남습니다.", "tones": [Color(0.4, 0.75, 1.0), Color(0.75, 0.95, 1.0)]},
	"purse": {"need": 3, "kind": "perk", "name": "개척자의 지갑", "desc": "30 크레딧을 지닌 채 탐사를 시작합니다.", "stats": [{"stat": "start_credits", "flat": 30.0}]},
	"lantern": {"need": 5, "kind": "ship", "name": "별 등대", "desc": "함교에 꺼지지 않는 등대가 놓입니다."},
	"ring_compass": {"need": 7, "kind": "ring", "name": "나침반 문양", "desc": "발밑에 나침반이 천천히 돕니다.", "look": 0, "tones": [Color(0.55, 0.8, 1.0), Color(1.0, 0.85, 0.45)]},
	"spare_look": {"need": 9, "kind": "perk", "name": "한 번 더 고르기", "desc": "유물과 개조 부품의 선택지를 다시 뽑을 기회를 1번 더 가지고 시작합니다.", "stats": [{"stat": "start_pick_dice", "flat": 1.0}]},
	"trail_gold": {"need": 12, "kind": "trail", "name": "금빛 항적", "desc": "대쉬한 자리에 금빛 별가루가 남습니다.", "tones": [Color(1.0, 0.78, 0.3), Color(1.0, 0.95, 0.7)]},
	"keen_eye": {"need": 14, "kind": "perk", "name": "눈썰미", "desc": "희귀 등급 유물이 나올 확률이 5% 늘어납니다.", "stats": [{"stat": "rare_chance", "flat": 0.05}]},
	"sphere": {"need": 16, "kind": "ship", "name": "은빛 천구의", "desc": "함교에 스스로 도는 천구의가 놓입니다."},
	"stout": {"need": 18, "kind": "perk", "name": "단단한 채비", "desc": "최대 체력이 10 늘어납니다.", "stats": [{"stat": "max_hp", "flat": 10.0}]},
	"ring_stars": {"need": 20, "kind": "ring", "name": "별자리 문양", "desc": "발밑에 별자리가 이어집니다.", "look": 1, "tones": [Color(0.8, 0.65, 1.0), Color(1.0, 1.0, 1.0)]},
	"last_chart": {"need": 24, "kind": "perk", "name": "낡은 해도", "desc": "문 너머의 보상을 다시 뽑을 기회를 1번 더 가지고 시작합니다.", "stats": [{"stat": "start_dice", "flat": 1.0}]},
	"trail_rainbow": {"need": 28, "kind": "trail", "name": "무지개 항적", "desc": "대쉬한 자리에 무지개가 남습니다.", "tones": [Color(1.0, 0.4, 0.45), Color(1.0, 0.85, 0.35), Color(0.45, 0.95, 0.6), Color(0.45, 0.7, 1.0), Color(0.8, 0.5, 1.0)]},
	"ring_origin": {"need": 32, "kind": "ring", "name": "먼 빛의 문양", "desc": "발밑에 빛의 근원을 닮은 고리가 떠오르고, 함교에 황금 별이 걸립니다.", "look": 2, "tones": [Color(1.0, 0.86, 0.45), Color(1.0, 1.0, 0.9)]},
}
const RUSH := {
	"trail_ember": {"need": 1, "kind": "trail", "name": "불씨 항적", "desc": "대쉬한 자리에 붉은 불씨가 튑니다.", "tones": [Color(1.0, 0.42, 0.2), Color(1.0, 0.72, 0.35)]},
	"rush_look": {"need": 3, "kind": "perk", "name": "골라 담기", "desc": "보스 러시에서 유물과 개조 부품의 선택지를 다시 뽑을 기회를 2번 더 가지고 시작합니다.", "stats": [{"stat": "start_pick_dice", "flat": 2.0}]},
	"banner": {"need": 5, "kind": "ship", "name": "정복의 깃발", "desc": "함교의 보스 선반 옆에 붉은 깃발이 섭니다."},
	"ring_hunt": {"need": 8, "kind": "ring", "name": "사냥꾼의 문양", "desc": "발밑에 네 개의 화살촉이 과녁을 겨눕니다.", "look": 3, "tones": [Color(1.0, 0.4, 0.32), Color(1.0, 0.8, 0.5)]},
	"rush_body": {"need": 11, "kind": "perk", "name": "보스전 체질", "desc": "보스 러시에서 최대 체력이 10 늘어납니다.", "stats": [{"stat": "max_hp", "flat": 10.0}]},
	"trail_violet": {"need": 14, "kind": "trail", "name": "보랏빛 항적", "desc": "대쉬한 자리에 보랏빛 번개가 남습니다.", "tones": [Color(0.66, 0.36, 1.0), Color(0.95, 0.75, 1.0)]},
	"rush_eye": {"need": 17, "kind": "perk", "name": "전리품 감정", "desc": "보스 러시에서 희귀 등급 유물이 나올 확률이 5% 늘어납니다.", "stats": [{"stat": "rare_chance", "flat": 0.05}]},
	"crown": {"need": 20, "kind": "ship", "name": "빛나는 왕관", "desc": "함교의 보스 선반 위에 황금 왕관이 떠오릅니다."},
	"ring_crown": {"need": 24, "kind": "ring", "name": "정복자의 문양", "desc": "발밑에 왕관을 닮은 빛살이 돌아갑니다.", "look": 4, "tones": [Color(1.0, 0.55, 0.25), Color(1.0, 0.92, 0.6)]},
}
const KINDS := {"perk": "강화", "trail": "꾸미기 · 항적", "ring": "꾸미기 · 문양", "ship": "꾸미기 · 탐사선"}


static func table(rush: bool) -> Dictionary:
	return RUSH if rush else ALL


static func find(id: String) -> Dictionary:
	return RUSH[id] if RUSH.has(id) else ALL.get(id, {})


static func best(save: Save, rush: bool = false) -> int:
	return int(save.data["rush"]["heat"]) if rush else int(save.data["totals"].get("heat", 0))


static func has(save: Save, id: String) -> bool:
	return best(save, RUSH.has(id)) >= int(find(id)["need"])


## 다음에 받을 것. 모두 받았으면 ""
static func next(save: Save, rush: bool = false) -> String:
	for id: String in table(rush):
		if not has(save, id):
			return id
	return ""


## before에서 after로 기록이 오르며 새로 얻은 것
static func gained(before: int, after: int, rush: bool = false) -> Array:
	return table(rush).keys().filter(func(id: String) -> bool: return find(id)["need"] > before and find(id)["need"] <= after)


## 가진 것 가운데 이 갈래(trail, ring, perk…). 두 표를 함께 본다
static func own(save: Save, kind: String) -> Array:
	return (ALL.keys() + RUSH.keys()).filter(func(id: String) -> bool: return find(id)["kind"] == kind and has(save, id))


## 가진 강화를 모두 붙인다. 보스 러시 훈장의 강화는 보스 러시에서만
static func attach(save: Save, mods: Mods, rush: bool = false) -> void:
	mods.detach_source("honor")
	for id: String in own(save, "perk"):
		if rush or not RUSH.has(id):
			mods.attach_data("honor", id, {"name": find(id)["name"], "stats": find(id)["stats"]})


## 고른 꾸미기(kind는 trail이나 ring). 없거나 아직 얻지 못한 것이면 빈 Dictionary
static func worn(save: Save, kind: String) -> Dictionary:
	var id: String = save.data["looks"].get(kind, "")
	return find(id) if id in own(save, kind) else {}


static func wear(save: Save, kind: String, id: String) -> bool:
	if id != "" and not id in own(save, kind):
		return false
	save.data["looks"][kind] = id
	return true
