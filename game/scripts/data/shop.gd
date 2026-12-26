class_name Shop
extends RefCounted
## 상인과 자동 판매기의 품목, 보상으로 붙는 물건

## 시리우스 상점. give는 Rewards.give가 읽는 보상 하나
const MERCHANT := [
	{"id": "shard", "name": "기록 조각 25", "price": 25, "desc": "탐사선의 항해 기록기를 채우는 데 씁니다.", "give": {"type": "shard", "amount": 25}},
	{"id": "card", "name": "인증 카드", "price": 50, "desc": "탐사선에서 새로운 장비를 여는 데 씁니다.", "give": {"type": "card", "amount": 1}},
	{"id": "food", "name": "따뜻한 도시락", "price": 50, "desc": "체력을 30% 회복합니다.", "give": {"type": "heal", "ratio": 0.3}},
	{"id": "resonance_bit", "name": "공명석 조각", "price": 50, "desc": "가진 유물 하나의 레벨이 무작위로 1 오릅니다.", "give": {"type": "resonance", "amount": 1, "random": true}},
	{"id": "part", "name": "부품 20", "price": 75, "desc": "탐사선 공사에 씁니다.", "give": {"type": "part", "amount": 20}},
	{"id": "resonance", "name": "공명석", "price": 100, "desc": "유물 하나를 골라 레벨을 1 올립니다.", "give": {"type": "resonance", "amount": 1}},
	{"id": "life", "name": "생명 유지 장치", "price": 125, "desc": "최대 체력이 25 늘어납니다.", "give": {"type": "life", "amount": 1}},
	{"id": "relic_blind", "name": "봉인된 유물", "price": 125, "desc": "누구의 유물인지 열어 봐야 알 수 있는 유물입니다.", "give": {"type": "relic", "line": ""}},
	{"id": "relic", "name": "유물", "price": 150, "desc": "누구의 유물인지 미리 알고 고르는 유물입니다.", "give": {"type": "relic", "line": "?"}},
	{"id": "swift", "name": "보든의 유물", "price": 150, "desc": "공격과 대쉬, 발걸음을 빠르게 해 주는 유물입니다.", "give": {"type": "swift"}},
	{"id": "beans", "name": "원두", "price": 200, "desc": "탐사선의 동료들에게 선물하면 기뻐합니다.", "give": {"type": "beans", "amount": 1}},
	{"id": "upgrade", "name": "개조 부품", "price": 200, "desc": "기술을 바꿔 주는 개조 부품 하나를 고릅니다.", "give": {"type": "upgrade"}},
	{"id": "reforge", "name": "재조립 틀", "price": 275, "desc": "개조 부품 하나를 떼어 내고, 무작위로 2개를 새로 붙입니다.", "give": {"type": "reforge"}},
	{"id": "floatstone", "name": "부양석", "price": 500, "desc": "탐사선의 큰 공사에 쓰는 귀한 돌입니다.", "last": true, "give": {"type": "floatstone", "amount": 1}},
	{"id": "antimatter", "name": "반전 물질", "price": 600, "desc": "장비 형태를 강화하는 데 쓰는 귀한 물질입니다.", "last": true, "give": {"type": "antimatter", "amount": 1}},
]

## 자동 판매기. stats나 on이 있으면 encounters 전투 동안 붙고, give가 있으면 바로 준다. 값은 자료 2.2절, 뜻이 없는 것은 바꿨다
const VENDING := {
	"signal": {"name": "신호 증폭 칩", "price": 15, "desc": "전투 6번 동안, 지원 게이지가 0.6칸 이상 찬 채로 전투를 시작합니다.", "encounters": 6,
		"stats": [{"stat": "call_start", "flat": 0.6}]},
	"magic_ink": {"name": "반격 충전재", "price": 20, "desc": "전투 6번 동안 막을 때 나가는 공격의 피해가 50% 늘어납니다.", "encounters": 6, "stats": [{"stat": "magic_damage", "add": 0.5}]},
	"spare_heart": {"name": "빈 생명 카트리지", "price": 100, "desc": "최대 체력이 25 늘어납니다. 체력이 회복되지는 않습니다.", "stats": [{"stat": "max_hp", "flat": {"stack": 25}}], "no_heal": true},
	"q_jerky": {"name": "매운 육포", "price": 35, "desc": "전투 6번 동안 {Q}의 피해가 40% 늘어납니다.", "encounters": 6, "stats": [{"stat": "q_damage", "add": 0.4}]},
	"attack_jerky": {"name": "질긴 육포", "price": 40, "desc": "전투 6번 동안 기본 공격의 피해가 30% 늘어납니다.", "encounters": 6, "stats": [{"stat": "attack_damage", "add": 0.3}]},
	"first_strike": {"name": "선제 표식", "price": 30, "desc": "전투 6번 동안 다치지 않은 적에게 주는 피해가 50% 늘어납니다.", "encounters": 6,
		"stats": [{"stat": "damage", "add": 0.5, "when": {"undamaged": true}}]},
	"scavenge": {"name": "수거 허가증", "price": 25, "desc": "전투 3번 동안, 적을 쓰러뜨리면 15%의 확률로 체력을 5 회복합니다.", "encounters": 3,
		"on": [{"event": "kill", "chance": 0.15, "do": "heal", "amount": 5}]},
	"lucky_pull": {"name": "뽑기 캡슐", "price": 45, "desc": "자동 판매기의 물건 가운데 하나가 무작위로 나옵니다.", "give": {"type": "vending"}},
	"cold_floor": {"name": "절연 장화", "price": 75, "desc": "전투 10번 동안 함정에서 피해를 받지 않습니다.", "encounters": 10,
		"stats": [{"stat": "damage_taken", "mul": 0.0, "when": {"tag": "trap"}}]},
	"parts_box": {"name": "부품 상자", "price": 70, "desc": "부품 20개가 들어 있습니다.", "give": {"type": "part", "amount": 20}},
	"drip": {"name": "수액 팩", "price": 45, "desc": "구역 3곳 동안, 들어설 때마다 체력을 10% 회복합니다.", "encounters": 3, "on": [{"event": "room_start", "do": "heal", "ratio": 0.1}]},
	"tailwind": {"name": "가속 주스", "price": 10, "desc": "전투 8번 동안 이동 속도가 20% 빨라집니다.", "encounters": 8, "stats": [{"stat": "move_speed", "add": 0.2}]},
	"revive": {"name": "긴급 소생권", "price": 200, "desc": "긴급 소생을 1번 더 쓸 수 있습니다.", "give": {"type": "revive", "amount": 1}},
	"snack": {"name": "응급 간식", "price": 22, "desc": "체력을 30% 회복합니다.", "give": {"type": "heal", "ratio": 0.3}},
	"link_map": {"name": "균열 탐지기", "price": 40, "desc": "다음 전투 구역에 공간의 균열이 반드시 나타납니다. 너머에는 먼 빛의 유물이 있습니다.", "give": {"type": "promise", "what": "link"}},
	"breaker": {"name": "절단 공구", "price": 65, "desc": "전투 6번 동안 방어구에 주는 피해가 50% 늘어납니다.", "encounters": 6, "stats": [{"stat": "armor_damage", "add": 0.5}]},
	"back_guide": {"name": "뒷길 안내서", "price": 60, "desc": "전투 6번 동안 적의 등 뒤에서 주는 피해가 50% 늘어납니다.", "encounters": 6, "stats": [{"stat": "damage", "add": 0.5, "when": {"back": true}}]},
	"support_ticket": {"name": "지원 요청권", "price": 40, "desc": "지원 게이지가 2칸 찹니다.", "give": {"type": "call", "amount": 2}},
	"blood_deal": {"name": "헌혈 단말기", "price": 0, "desc": "체력 30을 내고 45 크레딧을 받습니다.", "give": {"type": "blood", "hp": 30, "amount": 45}},
	"guard_gel": {"name": "충격 흡수 젤", "price": 50, "desc": "전투 8번 동안, 공격을 막아 낼 때 보호막을 더 많이 얻습니다.", "encounters": 8, "stats": [{"stat": "guard_convert", "flat": 0.2}]},
	"trap_hack": {"name": "함정 조작기", "price": 35, "desc": "전투 6번 동안 함정이 적에게 주는 피해가 6배가 됩니다.", "encounters": 6, "stats": [{"stat": "trap_damage", "add": 5.0}]},
	"shard_box": {"name": "기록 묶음", "price": 15, "desc": "기록 조각 20개가 들어 있습니다.", "give": {"type": "shard", "amount": 20}},
	"steady": {"name": "안정제", "price": 55, "desc": "전투 15번 동안, 전투를 마칠 때마다 체력을 3 회복합니다.", "encounters": 15, "stats": [{"stat": "room_heal", "flat": 3.0}]},
	"chest_map": {"name": "보급 상자 지도", "price": 25, "desc": "다음 전투 구역에서 시간제 보급 상자를 반드시 찾습니다. 유물, 공명석, 생명 유지 장치가 들어 있을 때도 있습니다.", "give": {"type": "promise", "what": "chest"}},
	"bright_thread": {"name": "빛나는 실", "price": 70, "desc": "다음에 얻는 유물의 등급이 오릅니다.", "until_relic": true,
		"stats": [{"stat": "rare_chance", "flat": 1.0}, {"stat": "epic_chance", "flat": 0.2}]},
}

## 플로레인이 따지러 오는 음식
const FOODS := ["food", "snack", "q_jerky", "attack_jerky", "tailwind"]

const ITEMS := {
	"life": {"name": "생명 유지 장치", "desc": "최대 체력이 {a} 늘어납니다.", "show": {"a": {"stack": 25}}, "stats": [{"stat": "max_hp", "flat": {"stack": 25}}]},
}
