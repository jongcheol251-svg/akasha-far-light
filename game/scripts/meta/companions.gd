class_name Companions
extends RefCounted
## 의뢰서를 넣어 모험단에 합류시키는 인물 열 명. WHO는 그 가운데 호감도 혜택이 있는 두 사람이다. 기획은 studio/design/companions.md
## 의뢰서를 넣을 조건은 인물마다 다르다(REQUESTS). 호감도는 상점과 계약의 혜택만 정한다
## 점수 = 선물한 수(bonds) + 한 일(deeds) + 그 사람의 유물을 고른 수(helped) / 3. STEPS만큼 모으면 호감도가 오른다.
## 호감도는 열한 명 모두에게 있다. 1과 3에서 그 사람의 유물이 더 나오고(Relics.LOCKS), 2부터 언제나 듣는 지원이 붙어 10까지 커진다(AIDS)

const WHO: Array[String] = ["sirius", "bryn"]
const MAX_LEVEL := 10
## 호감도 1~10에 닿는 점수. 4까지는 금방, 그 뒤로는 갈수록 천천히 오른다
const STEPS: Array[int] = [2, 4, 6, 8, 11, 14, 18, 22, 27, 32]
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
	"florain": {"need": 1, "what": "탐사선에 지은 모험가 카페"},
	"cheshire": {"need": 25, "what": "문이나 유물을 다시 뽑은 횟수"},
	"iskazena": {"need": 30, "what": "쓰러뜨린 정예 적"},
}
const PERKS := {
	"sirius": ["상점에서 외상을 쓸 수 있습니다. 가격의 130%를 갚습니다.", "외상으로 갚는 돈이 가격의 120%로 줄어듭니다. 상점의 품목을 새로 재입고할 수 있고, 상점마다 첫 번은 무료입니다.", "상점에 상품이 하나 더 나옵니다.", "외상으로 갚는 돈이 가격의 110%로 줄어듭니다.",
		"다음 탐사에 가져갈 물건을 탐사선에서 예약할 수 있습니다."],
	"bryn": ["가시 정원에서 계약 2개 가운데 하나를 고릅니다.", "가시 정원에서 계약 3개 가운데 하나를 고릅니다.", "가시 정원에서 계약을 한 번 다시 뽑을 수 있습니다.", "계약을 맺은 채 지역 보스를 2번 쓰러뜨리면, 탐사가 끝날 때 인증 카드 1장을 받습니다.",
		"다음 탐사의 계약을 탐사선에서 미리 맺을 수 있습니다."],
}
## 다음 탐사의 조력자로 고정할 수 있는 호감도. 열 단계의 75%를 처음 넘는 단계다
const PIN_LEVEL := 8
## 유물을 이만큼 고를 때마다 점수 1
const HELP_EACH := 3
## 언제나 듣는 영구 지원. 누구로 떠나든 함께 듣는다. 호감도 2에서 붙고 4에서 두 배, 5부터는 오를 때마다 more만큼 더 커진다(10에서 멈춘다)
## unit: percent면 %로, 아니면 수 그대로 보인다. short는 현황판의 얼굴 아래에 적는 짧은 이름
const AIDS := {
	"lisha": {"name": "함께 선 방패", "short": "받는 피해", "text": "받는 피해가 %s 줄어듭니다.", "stat": "damage_taken", "key": "add", "sign": -1.0, "base": 0.02, "more": 0.01, "unit": "percent"},
	"boden": {"name": "발 빠른 제보", "short": "희귀 유물 확률", "text": "희귀 등급 유물이 나올 확률이 %s 늘어납니다.", "stat": "rare_chance", "key": "flat", "base": 0.04, "more": 0.015, "unit": "percent"},
	"baekha": {"name": "한 수 가르침", "short": "치명타 확률", "text": "치명타 확률이 %s 늘어납니다.", "stat": "crit", "key": "flat", "base": 0.015, "more": 0.005, "unit": "percent"},
	"sirius": {"name": "우대 금리", "short": "크레딧 획득", "text": "크레딧을 %s 더 얻습니다.", "stat": "credit_gain", "key": "add", "base": 0.05, "more": 0.02, "unit": "percent"},
	"rubelia": {"name": "맑은 물길", "short": "치료 장치 회복", "text": "치료 장치의 회복량이 %s 늘어납니다.", "stat": "fountain_heal", "key": "add", "base": 0.1, "more": 0.04, "unit": "percent"},
	"louis": {"name": "여분 축전지", "short": "지원 게이지", "text": "지원 게이지가 %s 빨리 찹니다.", "stat": "call_gain", "key": "add", "base": 0.08, "more": 0.03, "unit": "percent"},
	"bryn": {"name": "뿌리 깊은 덩굴", "short": "최대 체력", "text": "최대 체력이 %s 늘어납니다.", "stat": "max_hp", "key": "flat", "base": 4.0, "more": 2.0},
	"robin": {"name": "바람의 길", "short": "이동 속도", "text": "이동 속도가 %s 빨라집니다.", "stat": "move_speed", "key": "add", "base": 0.02, "more": 0.01, "unit": "percent"},
	"florain": {"name": "든든한 한 끼", "short": "전투 뒤 회복", "text": "전투를 마칠 때마다 체력을 %s 회복합니다.", "stat": "room_heal", "key": "flat", "base": 0.5, "more": 0.25},
	"cheshire": {"name": "한 장 더", "short": "Q 대기시간", "text": "Q 기술의 재사용 대기시간이 %s 짧아집니다.", "stat": "throw_cooldown", "key": "add", "sign": -1.0, "base": 0.03, "more": 0.01, "unit": "percent"},
	"iskazena": {"name": "꺼지지 않는 램프", "short": "공격 거리", "text": "기본 공격이 %s 더 멀리 닿습니다.", "stat": "attack_range", "key": "add", "base": 0.03, "more": 0.01, "unit": "percent"},
}
const DEEDS := {"sirius": "외상을 제때 갚으면 호감도가 오릅니다.", "bryn": "계약을 맺은 채 지역 보스를 쓰러뜨리면 호감도가 오릅니다."}
## 상점의 품목을 새로 들여올 수 있는 호감도
const RESTOCK := 1
const LOAN_RATES := [1.3, 1.2, 1.2, 1.1, 1.1]
## 예약할 수 있는 판매기 품목과 값(부품)
const RESERVES := ["attack_jerky", "q_jerky", "guard_gel", "back_guide", "bright_thread"]
const RESERVE_COST := 10


@warning_ignore("integer_division")
static func points(save: Save, who: String) -> int:
	return mini(int(save.data["bonds"].get(who, 0)) + int(save.data["deeds"].get(who, 0)) + int(save.data["helped"].get(who, 0)) / HELP_EACH, most())


static func most() -> int:
	return STEPS[MAX_LEVEL - 1]


## 상점과 계약의 혜택은 호감도 4까지 자란다
static func perk(save: Save, who: String) -> int:
	return mini(level(save, who), PERKS[who].size() - 1)


## 그 호감도에서 받는 영구 지원의 크기
static func aid_power(who: String, at: int) -> float:
	var aid: Dictionary = AIDS[who]
	return 0.0 if at < 2 else float(aid["base"]) * (1.0 if at < 4 else 2.0) + float(aid["more"]) * maxi(at - 4, 0)


static func aid_text(who: String, at: int) -> String:
	return AIDS[who]["text"] % _aid_size(who, at)


## 부호를 붙인 크기: "+7%", "-8%"
static func aid_mark(who: String, at: int) -> String:
	return ("+" if AIDS[who].get("sign", 1.0) > 0.0 else "-") + _aid_size(who, at)


static func _aid_size(who: String, at: int) -> String:
	var share: bool = AIDS[who].get("unit", "") == "percent"
	return String.num(aid_power(who, at) * (100.0 if share else 1.0), 2).trim_suffix(".0") + ("%" if share else "")


## 그 사람의 유물을 골랐다. 호감도가 올랐으면 true
static func help(save: Save, who: String) -> bool:
	var before := level(save, who)
	save.data["helped"][who] = int(save.data["helped"].get(who, 0)) + 1
	return level(save, who) > before


## 아직 나오지 않는 유물
static func locked(save: Save) -> Array:
	return [] if all_joined else Relics.LOCKS.keys().filter(func(id: String) -> bool: return level(save, Relics.LINES[Relics.ALL[id]["line"]]["who"]) < Relics.LOCKS[id])


static func line_of(who: String) -> String:
	for line: String in Relics.LINES:
		if Relics.LINES[line].get("who", "") == who:
			return line
	return ""


## 다음 탐사의 조력자로 고정할 수 있는가. 모험단에 합류해 탐사선에 있는 사람만 된다
static func can_pin(save: Save, who: String) -> bool:
	return AIDS.has(who) and (who == "lisha" or joined(save, who)) and level(save, who) >= PIN_LEVEL


## 고정한 한 사람. 없으면 빈 글자
static func pinned(save: Save) -> String:
	return save.data["pinned"] if can_pin(save, save.data["pinned"]) else ""


## 고정하거나 푼다. 고정할 수 있는 사람은 한 명뿐이라 먼저 고정한 사람은 풀린다
static func pin(save: Save, who: String) -> bool:
	if not can_pin(save, who):
		return false
	save.data["pinned"] = "" if pinned(save) == who else who
	return true


## 남이 보낸 값: 아는 사람이 아니면 없는 것으로 친다
static func sound_pin(value: Variant) -> String:
	return value if value is String and AIDS.has(value) else ""


## 그 호감도에서 열리는 것 한 줄
static func opened(who: String, at: int) -> String:
	if at == 2 or at >= 4:
		return "영구 지원 '%s': %s%s" % [AIDS[who]["name"], aid_text(who, at), " 다음 탐사의 조력자로 고정할 수 있습니다." if at == PIN_LEVEL else ""]
	var fresh := Relics.LOCKS.keys().filter(func(id: String) -> bool: return Relics.LOCKS[id] == at and Relics.LINES[Relics.ALL[id]["line"]]["who"] == who)
	return "" if fresh.is_empty() else "%s의 유물 %d개가 더 나옵니다." % [Texts.NAMES[who], fresh.size()]


## 지금까지 열린 영구 지원을 모두 붙인다
static func attach_aids(save: Save, mods: Mods) -> void:
	mods.detach_source("aid")
	for who: String in AIDS:
		var at := level(save, who)
		if at >= 2:
			var aid: Dictionary = AIDS[who]
			mods.attach_data("aid", who, {"name": aid["name"], "stats": [{"stat": aid["stat"], aid["key"]: aid_power(who, at) * float(aid.get("sign", 1.0))}]})


static func level(save: Save, who: String) -> int:
	var have := points(save, who)
	return STEPS.filter(func(need: int) -> bool: return have >= need).size()


## 디버그판: 모두 합류한 것으로 친다. 저장에는 남기지 않는다
static var all_joined: bool = false


static func joined(save: Save, who: String) -> bool:
	return all_joined or save.data["crew"].get(who, false)


## 한 일로 점수를 준다. 이번 판의 한도를 넘거나 이미 가득하면 false
static func deed(save: Save, state: RunState, who: String) -> bool:
	var done: int = state.deeds.get(who, 0)
	if done >= PER_RUN or points(save, who) >= most():
		return false
	state.deeds[who] = done + 1
	save.data["deeds"][who] = int(save.data["deeds"].get(who, 0)) + 1
	return true


## 의뢰 조건에 드는 일을 했다
static func count(save: Save, who: String, amount: int) -> void:
	save.data["requests"][who] = counted(save, who) + amount


static func counted(save: Save, who: String) -> int:
	if who == "florain":
		return 1 if Works.owned(save, "cafe") else 0
	return int(save.data["requests"].get(who, 0))


## 탐사선에 와 있는가. 로빈, 체셔, 이스카제나는 조건에 드는 일을 한 번이라도 하면, 플로레인은 카페를 지으면 찾아온다
static func met(save: Save, who: String) -> bool:
	return save.data["seen"].has(who) or joined(save, who) or (who in ["robin", "florain", "cheshire", "iskazena"] and counted(save, who) > 0)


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
		save.data["early_offer"] = Pacts.roll(rng, 3, true, save.data["hero"])
	# 그사이 모험가를 바꿔 대가가 뜻이 없어졌으면 그 대가만 남은 것으로 바꾼다
	var offer: Array = save.data["early_offer"]
	for i in offer.size():
		var cost: String = offer[i].get_slice("+", 1)
		if not Pacts.fits(cost, save.data["hero"]):
			for other: String in Pacts.COSTS:
				if Pacts.fits(other, save.data["hero"]) and not offer.any(func(id: String) -> bool: return id.ends_with("+" + other)):
					offer[i] = Pacts.make(offer[i].get_slice("+", 0), other)
					break
	return offer


static func set_early(save: Save, id: String) -> bool:
	if level(save, "bryn") < 4 or (id != "" and not id in early_pacts(save)):
		return false
	save.data["early_pact"] = id
	return true


## 새 판에 예약한 물건과 미리 맺은 계약을 싣는다. 한 번 쓰면 비운다
static func load_out(save: Save, state: RunState) -> void:
	state.locked = locked(save)
	attach_aids(save, state.mods)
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
