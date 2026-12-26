class_name Cafe
extends RefCounted
## 탐사선 카페: 다 키운 뒤에도 원두와 부품이 계속 쓰이는 곳. 다음 탐사 한 번에만 듣는 커피(BREWS)와 보급품(KITS)을 하나씩, 그리고 재화 맞바꾸기(TRADES)
## 한 잔의 힘은 유물 한 개보다 약하다. 탐사 한 번에 들어오는 원두(1~3개)로 거의 매번 마실 수 있는 값이다

const BREWS := {
	"morning": {"name": "진한 아침", "desc": "기본 공격의 피해가 8% 늘어납니다.", "cost": {"beans": 2}, "stats": [{"stat": "attack_damage", "add": 0.08}]},
	"latte": {"name": "부드러운 라테", "desc": "최대 체력이 15 늘어납니다.", "cost": {"beans": 2}, "stats": [{"stat": "max_hp", "flat": 15.0}]},
	"cold": {"name": "차가운 한 잔", "desc": "{Q}과(와) {E}을(를) 8% 자주 쓸 수 있습니다.", "cost": {"beans": 2}, "stats": [{"stat": "throw_cooldown", "add": -0.08}, {"stat": "e_cooldown", "add": -0.08}]},
	"mocha": {"name": "달콤한 모카", "desc": "크레딧을 15% 더 얻습니다.", "cost": {"beans": 2}, "stats": [{"stat": "credit_gain", "add": 0.15}]},
	"evening": {"name": "저녁의 디카페인", "desc": "전투를 마칠 때마다 체력을 1 회복합니다.", "cost": {"beans": 3}, "stats": [{"stat": "room_heal", "flat": 1.0}]},
	"starlight": {"name": "별빛 블렌드", "desc": "모든 피해가 6% 늘어나고, 희귀 등급 유물이 나올 확률도 8% 늘어납니다.", "cost": {"fine_beans": 1}, "stats": [{"stat": "damage", "add": 0.06}, {"stat": "rare_chance", "flat": 0.08}]},
}
const KITS := {
	"wallet": {"name": "여비 봉투", "desc": "크레딧 60을 더 지니고 시작합니다.", "cost": {"part": 50}, "stats": [{"stat": "start_credits", "flat": 60.0}]},
	"chip": {"name": "재설정 칩", "desc": "문 너머의 보상을 다시 뽑을 기회를 1번 더 가지고 시작합니다.", "cost": {"part": 60}, "stats": [{"stat": "start_dice", "flat": 1.0}]},
	"loupe": {"name": "감정용 돋보기", "desc": "유물의 선택지를 다시 뽑을 기회를 1번 더 가지고 시작합니다.", "cost": {"part": 70}, "stats": [{"stat": "start_pick_dice", "flat": 1.0}]},
	"filter": {"name": "휴대용 정수 필터", "desc": "치료 장치의 회복량이 30% 늘어납니다.", "cost": {"part": 60}, "stats": [{"stat": "fountain_heal", "add": 0.3}]},
	"soles": {"name": "부양석 깔창", "desc": "이동 속도가 6% 빨라지고, 함정에서 받는 피해가 절반이 됩니다.", "cost": {"floatstone": 1},
		"stats": [{"stat": "move_speed", "add": 0.06}, {"stat": "damage_taken", "add": -0.5, "when": {"tag": "trap"}}]},
}
## [내는 것, 받는 것]. 되돌려 바꾸면 언제나 손해라 끝없이 불릴 수 없다
const TRADES := [[{"part": 60}, {"beans": 1}], [{"beans": 2}, {"part": 40}], [{"beans": 5}, {"fine_beans": 1}], [{"fine_beans": 1}, {"beans": 3}],
	[{"part": 200}, {"floatstone": 1}], [{"floatstone": 1}, {"part": 80}], [{"shard": 200}, {"part": 40}], [{"fine_beans": 3}, {"antimatter": 1}]]


static func table(kind: String) -> Dictionary:
	return BREWS if kind == "brew" else KITS


static func can_pay(save: Save, cost: Dictionary) -> bool:
	return cost.keys().all(func(id: String) -> bool: return int(save.data["money"][id]) >= int(cost[id]))


static func pay(save: Save, cost: Dictionary) -> bool:
	if not can_pay(save, cost):
		return false
	for id: String in cost:
		save.spend(id, cost[id])
	return true


## 다음 탐사에 쓸 것을 하나 주문한다. 이미 주문했으면 바꿀 수 없다
static func order(save: Save, kind: String, id: String) -> bool:
	if save.data["cafe"].get(kind, "") != "" or not table(kind).has(id) or not pay(save, table(kind)[id]["cost"]):
		return false
	save.data["cafe"][kind] = id
	return true


static func trade(save: Save, index: int) -> bool:
	if not pay(save, TRADES[index][0]):
		return false
	for id: String in TRADES[index][1]:
		save.data["money"][id] += int(TRADES[index][1][id])
	return true


## 새 판에 싣고 비운다. 처음 가진 돈과 칩을 세기 전에 부른다
static func load_out(save: Save, state: RunState) -> void:
	for kind: String in ["brew", "kit"]:
		var id: String = save.data["cafe"].get(kind, "")
		if table(kind).has(id):
			state.mods.attach(kind, id)
		save.data["cafe"][kind] = ""
