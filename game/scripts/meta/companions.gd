class_name Companions
extends RefCounted
## 의뢰서를 넣어 모험단에 합류시키는 인물 여덟 명. WHO는 그 가운데 호감도 혜택이 있는 두 사람이다. 기획은 studio/design/companions.md
## 의뢰서를 넣을 조건은 인물마다 다르다(REQUESTS). 호감도는 상점과 계약의 혜택만 정한다
## 점수 = 선물한 수(bonds) + 한 일(deeds). 2점마다 호감도 1

const WHO: Array[String] = ["sirius", "bryn"]
const MAX_LEVEL := 4
const POINTS := 2
## 한 판에 '한 일'로 오르는 점수의 한도(호감도 1)
const PER_RUN := 2

## 의뢰 조건: need를 채우면 의뢰서를 넣을 수 있다. 센 값은 save.data["requests"][인물]
const REQUESTS := {
	"sirius": {"need": 1500, "what": "시리우스의 상점에서 쓴 크레딧"},
	"bryn": {"need": 5, "what": "브린과 맺은 계약"},
	"boden": {"need": 20, "what": "체력이 30% 아래인 채로 이긴 전투"},
	"baekha": {"need": 30, "what": "한 번도 다치지 않고 이긴 전투"},
	"rubelia": {"need": 6, "what": "이야기 구역에서 지난번과 다르게 고른 선택"},
	"louis": {"need": 10, "what": "장비에 붙인 개조 부품"},
	"robin": {"need": 40, "what": "함정이나 지형으로 쓰러뜨린 적"},
	"florain": {"need": 10, "what": "탐사 중에 산 음식"},
}
const PERKS := {
	"sirius": ["상점에서 외상을 쓸 수 있습니다. 가격의 130%를 갚습니다.", "외상으로 갚는 돈이 가격의 120%로 줄어듭니다.", "상점에 상품이 하나 더 나옵니다.", "외상으로 갚는 돈이 가격의 110%로 줄어듭니다.",
		"다음 탐사에 가져갈 물건을 탐사선에서 예약할 수 있습니다."],
	"bryn": ["가시 정원에서 계약 2개 가운데 하나를 고릅니다.", "가시 정원에서 계약 3개 가운데 하나를 고릅니다.", "가시 정원에서 계약을 한 번 다시 뽑을 수 있습니다.", "계약을 맺은 채 지역 보스를 2번 쓰러뜨리면, 탐사가 끝날 때 인증 카드 1장을 받습니다.",
		"다음 탐사의 계약을 탐사선에서 미리 맺을 수 있습니다."],
}
const DEEDS := {"sirius": "외상을 제때 갚으면 호감도가 오릅니다.", "bryn": "계약을 맺은 채 지역 보스를 쓰러뜨리면 호감도가 오릅니다."}
const LOAN_RATES := [1.3, 1.2, 1.2, 1.1, 1.1]
## 예약할 수 있는 판매기 품목과 값(부품)
const RESERVES := ["attack_jerky", "q_jerky", "guard_gel", "back_guide", "bright_thread"]
const RESERVE_COST := 10


static func points(save: Save, who: String) -> int:
	return mini(int(save.data["bonds"].get(who, 0)) + int(save.data["deeds"].get(who, 0)), MAX_LEVEL * POINTS)


@warning_ignore("integer_division")
static func level(save: Save, who: String) -> int:
	return points(save, who) / POINTS


## 디버그판: 모두 합류한 것으로 친다. 저장에는 남기지 않는다
static var all_joined: bool = false


static func joined(save: Save, who: String) -> bool:
	return all_joined or save.data["crew"].get(who, false)


## 한 일로 점수를 준다. 이번 판의 한도를 넘거나 이미 가득하면 false
static func deed(save: Save, state: RunState, who: String) -> bool:
	var done: int = state.deeds.get(who, 0)
	if done >= PER_RUN or points(save, who) >= MAX_LEVEL * POINTS:
		return false
	state.deeds[who] = done + 1
	save.data["deeds"][who] = int(save.data["deeds"].get(who, 0)) + 1
	return true


## 의뢰 조건에 드는 일을 했다
static func count(save: Save, who: String, amount: int) -> void:
	save.data["requests"][who] = counted(save, who) + amount


static func counted(save: Save, who: String) -> int:
	return int(save.data["requests"].get(who, 0))


## 탐사선에 와 있는가. 로빈과 플로레인은 조건에 드는 일을 한 번이라도 하면 찾아온다
static func met(save: Save, who: String) -> bool:
	return save.data["seen"].has(who) or joined(save, who) or (who in ["robin", "florain"] and counted(save, who) > 0)


static func can_request(save: Save, who: String) -> bool:
	return counted(save, who) >= int(REQUESTS[who]["need"]) and not joined(save, who)


## 의뢰서를 넣고 이야기를 마쳤다
static func join(save: Save, who: String) -> bool:
	if not can_request(save, who):
		return false
	save.data["crew"][who] = true
	return true


static func reserve(save: Save, id: String) -> bool:
	if level(save, "sirius") < 4 or save.data["reserve"] != "" or not id in RESERVES or not save.spend("part", RESERVE_COST):
		return false
	save.data["reserve"] = id
	return true


## 이번에 고를 수 있는 계약 3개. 쓰기 전까지 바뀌지 않는다(다시 열어 원하는 짝을 뽑지 못하게)
static func early_pacts(save: Save) -> Array:
	if save.data["early_offer"].is_empty():
		var rng := RandomNumberGenerator.new()
		rng.randomize()
		save.data["early_offer"] = Pacts.roll(rng, 3, true)
	return save.data["early_offer"]


static func set_early(save: Save, id: String) -> bool:
	if level(save, "bryn") < 4 or (id != "" and not id in early_pacts(save)):
		return false
	save.data["early_pact"] = id
	return true


## 새 판에 예약한 물건과 미리 맺은 계약을 싣는다. 한 번 쓰면 비운다
static func load_out(save: Save, state: RunState) -> void:
	var item: String = save.data["reserve"]
	if Shop.VENDING.has(item):
		state.mods.attach("vending", item)
	save.data["reserve"] = ""
	var pact: String = save.data["early_pact"]
	if not Pacts.find(pact).is_empty():
		state.mods.attach("pact", pact)
		if Pacts.find(pact).get("now", {}).get("type", "") == "revive":
			state.revives += 1
		# 한 판에 계약은 하나
		state.used["garden"] = true
		# 거래 횟수는 첫 지역 보스를 이긴 뒤에 센다(출발과 포기를 되풀이해 채우지 못하게)
		state.used["early_pact"] = true
		save.data["early_offer"] = []
	save.data["early_pact"] = ""
