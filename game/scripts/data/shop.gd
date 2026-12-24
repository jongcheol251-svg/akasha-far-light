class_name Shop
extends RefCounted
## 상인과 자동 판매기의 품목, 보상으로 붙는 물건

## 시리우스 상점. give는 Rewards.give가 읽는 보상 하나
const MERCHANT := [
	{"id": "shard", "name": "기록 조각 25", "price": 25, "desc": "항해 기록기를 채우는 재화", "give": {"type": "shard", "amount": 25}},
	{"id": "card", "name": "인증 카드 1", "price": 50, "desc": "탐사선에서 장비를 여는 재화", "give": {"type": "card", "amount": 1}},
	{"id": "food", "name": "따뜻한 도시락", "price": 50, "desc": "체력 30% 회복", "give": {"type": "heal", "ratio": 0.3}},
	{"id": "resonance_bit", "name": "공명석 조각", "price": 50, "desc": "무작위 유물 레벨 +1", "give": {"type": "resonance", "amount": 1, "random": true}},
	{"id": "part", "name": "부품 20", "price": 75, "desc": "탐사선 공사에 쓰는 재화", "give": {"type": "part", "amount": 20}},
	{"id": "resonance", "name": "공명석", "price": 100, "desc": "고른 유물 레벨 +1", "give": {"type": "resonance", "amount": 1}},
	{"id": "life", "name": "생명 유지 장치", "price": 125, "desc": "최대 체력 +25", "give": {"type": "life", "amount": 1}},
	{"id": "relic_blind", "name": "봉인된 유물", "price": 125, "desc": "무작위 계열의 유물", "give": {"type": "relic", "line": ""}},
	{"id": "relic", "name": "유물", "price": 150, "desc": "계열이 보이는 유물", "give": {"type": "relic", "line": "?"}},
	{"id": "swift", "name": "신속 유물", "price": 150, "desc": "대쉬와 속도를 다루는 신속 계열 유물", "give": {"type": "swift"}},
	{"id": "beans", "name": "원두", "price": 200, "desc": "탐사선 사람들에게 주는 선물", "give": {"type": "beans", "amount": 1}},
	{"id": "upgrade", "name": "개조 부품", "price": 200, "desc": "장비의 동작을 바꾸는 부품 하나를 고름", "give": {"type": "upgrade"}},
	{"id": "reforge", "name": "재조립 틀", "price": 275, "desc": "개조 부품 1개를 빼고 무작위 2개를 붙임", "give": {"type": "reforge"}},
	{"id": "floatstone", "name": "부양석", "price": 1000, "desc": "탐사선의 큰 공사에 쓰는 재화", "last": true, "give": {"type": "floatstone", "amount": 1}},
	{"id": "antimatter", "name": "반전 물질", "price": 1200, "desc": "장비 형태를 강화하는 재화", "last": true, "give": {"type": "antimatter", "amount": 1}},
]

## 자동 판매기. stats나 on이 있으면 encounters 전투 동안 붙고, give가 있으면 바로 준다. 값은 자료 2.2절, 뜻이 없는 것은 바꿨다
const VENDING := {
	"signal": {"name": "신호 증폭 칩", "price": 15, "desc": "전투 시작 때 지원 게이지 최소 0.6칸 (전투 6번)", "encounters": 6,
		"stats": [{"stat": "call_start", "flat": 0.6}]},
	"magic_ink": {"name": "막기 충전재", "price": 20, "desc": "막기 반격 피해 +50% (전투 6번)", "encounters": 6, "stats": [{"stat": "magic_damage", "add": 0.5}]},
	"spare_heart": {"name": "빈 생명 카트리지", "price": 100, "desc": "최대 체력 +25 (회복 없음)", "stats": [{"stat": "max_hp", "flat": {"stack": 25}}], "no_heal": true},
	"q_jerky": {"name": "매운 육포", "price": 35, "desc": "방패(Q) 피해 +40% (전투 6번)", "encounters": 6, "stats": [{"stat": "q_damage", "add": 0.4}]},
	"attack_jerky": {"name": "질긴 육포", "price": 40, "desc": "공격 피해 +30% (전투 6번)", "encounters": 6, "stats": [{"stat": "attack_damage", "add": 0.3}]},
	"first_strike": {"name": "선제 표식", "price": 30, "desc": "다치지 않은 적에게 피해 +50% (전투 6번)", "encounters": 6,
		"stats": [{"stat": "damage", "add": 0.5, "when": {"undamaged": true}}]},
	"scavenge": {"name": "수거 허가증", "price": 25, "desc": "처치하면 15% 확률로 체력 5 회복 (전투 3번)", "encounters": 3,
		"on": [{"event": "kill", "chance": 0.15, "do": "heal", "amount": 5}]},
	"lucky_pull": {"name": "뽑기 캡슐", "price": 45, "desc": "판매기 품목 무작위 1개", "give": {"type": "vending"}},
	"cold_floor": {"name": "절연 장화", "price": 75, "desc": "함정 피해를 받지 않음 (전투 10번)", "encounters": 10,
		"stats": [{"stat": "damage_taken", "mul": 0.0, "when": {"tag": "trap"}}]},
	"parts_box": {"name": "부품 상자", "price": 70, "desc": "부품 20", "give": {"type": "part", "amount": 20}},
	"drip": {"name": "점적 팩", "price": 45, "desc": "구역에 들어갈 때 체력 10% 회복 (구역 3번)", "encounters": 3, "on": [{"event": "room_start", "do": "heal", "ratio": 0.1}]},
	"tailwind": {"name": "가속 주스", "price": 10, "desc": "이동 속도 +20% (전투 8번)", "encounters": 8, "stats": [{"stat": "move_speed", "add": 0.2}]},
	"revive": {"name": "회수 보류권", "price": 200, "desc": "긴급 회수 보류 +1", "give": {"type": "revive", "amount": 1}},
	"snack": {"name": "응급 간식", "price": 22, "desc": "체력 30% 회복", "give": {"type": "heal", "ratio": 0.3}},
	"link_map": {"name": "연결 지대 지도", "price": 40, "desc": "다음 전투 구역에 연결 지대 문이 반드시 생김", "give": {"type": "promise", "what": "link"}},
	"breaker": {"name": "절단 공구", "price": 65, "desc": "방어구 피해 +50% (전투 6번)", "encounters": 6, "stats": [{"stat": "armor_damage", "add": 0.5}]},
	"back_guide": {"name": "뒷길 안내서", "price": 60, "desc": "등 뒤 피해 +50% (전투 6번)", "encounters": 6, "stats": [{"stat": "damage", "add": 0.5, "when": {"back": true}}]},
	"support_ticket": {"name": "지원 요청권", "price": 40, "desc": "지원 게이지 2칸", "give": {"type": "call", "amount": 2}},
	"blood_deal": {"name": "헌혈 단말기", "price": 0, "desc": "체력 30을 내고 크레딧 45", "give": {"type": "blood", "hp": 30, "amount": 45}},
	"guard_gel": {"name": "충격 흡수 젤", "price": 50, "desc": "막은 피해의 과생명 전환 +20%p (전투 8번)", "encounters": 8, "stats": [{"stat": "guard_convert", "flat": 0.2}]},
	"trap_hack": {"name": "함정 조작기", "price": 35, "desc": "함정이 적에게 주는 피해 +500% (전투 6번)", "encounters": 6, "stats": [{"stat": "trap_damage", "add": 5.0}]},
	"shard_box": {"name": "기록 묶음", "price": 15, "desc": "기록 조각 20", "give": {"type": "shard", "amount": 20}},
	"steady": {"name": "안정제", "price": 55, "desc": "방을 끝낼 때 체력 3 회복 (전투 15번)", "encounters": 15, "stats": [{"stat": "room_heal", "flat": 3.0}]},
	"chest_map": {"name": "보급 상자 지도", "price": 50, "desc": "다음 전투 구역에 시간제 보급 상자가 반드시 생김", "give": {"type": "promise", "what": "chest"}},
	"bright_thread": {"name": "빛나는 실", "price": 70, "desc": "다음 유물의 등급이 오름", "until_relic": true,
		"stats": [{"stat": "rare_chance", "flat": 1.0}, {"stat": "epic_chance", "flat": 0.2}]},
}

const ITEMS := {
	"life": {"name": "생명 유지 장치", "desc": "최대 체력 +{a}", "show": {"a": {"stack": 25}}, "stats": [{"stat": "max_hp", "flat": {"stack": 25}}]},
}
