class_name Works
extends RefCounted
## 탐사선 공사 가운데 판에 영향을 주는 것. 비용은 부품 또는 부양석.
## needs: 먼저 해야 하는 공사. stats와 on은 구역에 들어갈 때마다 'works' 보정으로 붙는다

const ALL := {
	"fountain_1": {"name": "치료 장치: 스타폴 시티", "desc": "스타폴 시티에 치료 장치가 놓인 구역이 나타납니다.", "cost": {}},
	"fountain_2": {"name": "치료 장치: 오숀", "desc": "오숀에 치료 장치가 놓인 구역이 나타납니다.", "cost": {"part": 20}},
	"fountain_3": {"name": "치료 장치: 무툴루스", "desc": "무툴루스에 치료 장치가 놓인 구역이 나타납니다.", "cost": {"part": 30}},
	"fountain_4": {"name": "치료 장치: 아키츠", "desc": "아키츠에 치료 장치가 놓인 구역이 나타납니다.", "cost": {"part": 40}},
	"purified": {"name": "정수 필터", "desc": "치료 장치가 최대 체력의 10%만큼 더 회복시켜 줍니다.", "cost": {"part": 20},
		"stats": [{"stat": "fountain_heal", "flat": 0.1}]},
	"holy": {"name": "고급 정수 필터", "desc": "치료 장치가 최대 체력의 10%만큼 한 번 더 회복시켜 줍니다.", "cost": {"part": 40}, "needs": "purified",
		"stats": [{"stat": "fountain_heal", "flat": 0.1}]},
	"chest_1": {"name": "시간제 보급 상자", "desc": "전투 구역에 시간제 보급 상자가 나타납니다.", "cost": {"part": 10}},
	"chest_2": {"name": "보급 상자 확장", "desc": "보급 상자의 보상이 25% 늘어납니다.", "cost": {"part": 150}, "needs": "chest_1",
		"stats": [{"stat": "chest_reward", "add": 0.25}]},
	"chest_3": {"name": "보급 상자 대형화", "desc": "보급 상자의 보상이 25% 더 늘어납니다.", "cost": {"part": 500}, "needs": "chest_2",
		"stats": [{"stat": "chest_reward", "add": 0.25}]},
	# 항아리 대신 전투를 끝낼 때 크레딧 # 자체
	"urns_1": {"name": "크레딧 상자", "desc": "전투를 마칠 때마다 4 크레딧을 더 얻습니다.", "cost": {"part": 40},
		"on": [{"event": "room_end", "do": "gain_bonus", "give": "credits", "amount": 4}]},
	"urns_2": {"name": "크레딧 상자 증설", "desc": "전투를 마칠 때 얻는 크레딧이 4 더 늘어납니다.", "cost": {"part": 80}, "needs": "urns_1",
		"on": [{"event": "room_end", "do": "gain_bonus", "give": "credits", "amount": 4}]},
	"urns_3": {"name": "크레딧 상자 대량 설치", "desc": "전투를 마칠 때 얻는 크레딧이 4 더 늘어납니다.", "cost": {"part": 120}, "needs": "urns_2",
		"on": [{"event": "room_end", "do": "gain_bonus", "give": "credits", "amount": 4}]},
	"keepsake_rest": {"name": "휴식 구역 보관함", "desc": "휴식 구역에서 소지품을 바꿀 수 있습니다.", "cost": {"part": 10}},
	"desk": {"name": "고급 공사 설계실", "desc": "부양석이 드는 큰 공사를 시작할 수 있습니다.", "cost": {"floatstone": 2}},
	"dark_hp": {"name": "기록 반응로", "desc": "기록 조각을 보상으로 받을 때마다 최대 체력이 5 늘어납니다.", "cost": {"floatstone": 3}, "needs": "desk",
		"on": [{"event": "gain", "do": "gain_bonus", "currency": "shard", "give": "max_hp", "amount": 5}]},
	"card_dice": {"name": "인증 분석기", "desc": "인증 카드를 보상으로 받을 때마다 문 너머의 보상을 다시 뽑을 기회를 1번 얻습니다.", "cost": {"floatstone": 3}, "needs": "desk",
		"on": [{"event": "gain", "do": "gain_bonus", "currency": "card", "give": "dice", "amount": 1}]},
	"part_credit": {"name": "부품 환전기", "desc": "부품을 보상으로 받을 때마다 20 크레딧을 얻습니다.", "cost": {"floatstone": 3}, "needs": "desk",
		"on": [{"event": "gain", "do": "gain_bonus", "currency": "part", "give": "credits", "amount": 20}]},
	"bean_level": {"name": "원두 로스터", "desc": "원두를 보상으로 받을 때마다 가진 유물 하나의 레벨이 1 오릅니다.", "cost": {"floatstone": 3}, "needs": "desk",
		"on": [{"event": "gain", "do": "gain_bonus", "currency": "beans", "give": "level", "amount": 1}]},
	"boss_parts": {"name": "격파 기록 장치", "desc": "지역 보스를 쓰러뜨리면 부품을 더 받습니다.", "cost": {"floatstone": 4}, "needs": "desk"},
	"sealed": {"name": "봉쇄 구역 관문", "desc": "위험도 5, 10, 15부터 첫째, 둘째, 셋째 지역에 봉쇄 구역이 나타납니다.", "cost": {"floatstone": 5}, "needs": "desk"},
	"extreme": {"name": "강적 분석실", "desc": "위험 항로 계약 '난폭한 강적'을 4단계까지 올릴 수 있습니다.", "cost": {"part": 100}},
	# 여기부터는 기관실이 아니라 다른 방에 선다(AWAY). 자리(Ship.work_spot)가 필요 없으므로 맨 끝에 둔다
	"cafe": {"name": "모험가 카페", "desc": "휴게실에 카페가 열립니다. 다음 탐사에 가져갈 커피와 보급품을 준비할 수 있고, 플로레인이 주인으로 찾아옵니다.", "cost": {"part": 30}},
	"bench": {"name": "장비 정비대", "desc": "장비실에 정비대가 들어섭니다. 떠나기 전에 부품을 내고 원하는 개조 부품 하나를 붙일 수 있고, 루이가 맡아 줍니다.", "cost": {"floatstone": 2}},
}
## 기관실에 기계가 놓이지 않는 공사
const AWAY: Array[String] = ["cafe", "bench"]


## 비용이 없는 공사는 처음부터 되어 있다. 카페는 주인이 이미 합류했으면(예전 저장) 지은 것으로 친다
static func owned(save: Save, id: String) -> bool:
	return save.data["works"].has(id) or (id == "cafe" and Companions.joined(save, "florain")) or (ALL.has(id) and ALL[id]["cost"].is_empty())


static func can_build(save: Save, id: String) -> bool:
	if owned(save, id) or not ALL.has(id):
		return false
	var needs: String = ALL[id].get("needs", "")
	if needs != "" and not owned(save, needs):
		return false
	for money: String in ALL[id]["cost"]:
		if save.data["money"][money] < ALL[id]["cost"][money]:
			return false
	return true


static func build(save: Save, id: String) -> bool:
	if not can_build(save, id):
		return false
	for money: String in ALL[id]["cost"]:
		save.spend(money, ALL[id]["cost"][money])
	save.data["works"][id] = true
	return true


## 가진 공사의 효과를 모은 보정 데이터. 없으면 빈 Dictionary
static func mod_data(save: Save) -> Dictionary:
	var stats: Array = []
	var on: Array = []
	for id: String in ALL:
		if owned(save, id):
			stats.append_array(ALL[id].get("stats", []))
			on.append_array(ALL[id].get("on", []))
	if stats.is_empty() and on.is_empty():
		return {}
	return {"name": "탐사선 공사", "stats": stats, "on": on}
