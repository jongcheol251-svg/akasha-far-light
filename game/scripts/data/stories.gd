class_name Stories
extends RefCounted
## 이야기 구역의 사건. 지역마다 네 가지이고, 탐사할 때마다 차례로 돌아 나온다.
## who: 제목, shape: person 또는 box, choices: {title, text, give(보상 하나 또는 여러 개), cost{credits|hp}, hero(그 모험가만 고를 수 있음)}
## 인물의 이름이나 원작에 없는 설정은 만들지 않는다. 보상의 크기는 자동 판매기의 값으로 견준다(1지역 약 100, 2지역 약 150, 3지역 약 170, 4지역 약 200)

const ALL := {
	"starfall": [
		{"who": "표류 정비사", "text": "멈춘 승강기 옆에서 누군가 공구를 정리하고 있습니다.", "choices": [
			{"title": "상처를 맡긴다", "text": "체력을 42 회복합니다.", "give": {"type": "heal", "amount": 42}},
			{"title": "기록을 받는다", "text": "기록 조각 50개를 받습니다.", "give": {"type": "shard", "amount": 50}},
			{"title": "삯을 받는다", "text": "100 크레딧을 받습니다.", "give": {"type": "credits", "amount": 100}}]},
		{"who": "길 잃은 배달 로봇", "text": "주소가 모두 지워진 배달 로봇이 같은 자리를 맴돌고 있습니다. 짐칸은 아직 가득합니다.", "choices": [
			{"title": "새 주소를 적어 준다", "text": "로봇이 사례로 100 크레딧을 건넵니다.", "give": {"type": "credits", "amount": 100}},
			{"title": "짐칸을 열어 본다", "text": "자동 판매기의 물건 2개를 무작위로 받습니다.", "give": [{"type": "vending"}, {"type": "vending"}]},
			{"title": "회로를 고쳐 준다", "text": "부품 25개와 70 크레딧을 받습니다.", "hero": "louis", "give": [{"type": "part", "amount": 25}, {"type": "credits", "amount": 70}]}]},
		{"who": "불 꺼진 광고판", "shape": "box", "text": "영웅을 비추던 광고판이 꺼져 있습니다. 끊어진 전선만 이으면 다시 켜질 것 같습니다.", "choices": [
			{"title": "맨손으로 전선을 잇는다", "text": "광고판이 켜지며 지원 게이지가 3칸 차고, 기록 조각 40개를 받습니다.", "cost": {"hp": 20}, "give": [{"type": "call", "amount": 3}, {"type": "shard", "amount": 40}]},
			{"title": "안쪽 부품을 떼어 낸다", "text": "부품 25개를 받습니다.", "give": {"type": "part", "amount": 25}},
			{"title": "아래에 앉아 쉰다", "text": "체력을 42 회복합니다.", "give": {"type": "heal", "amount": 42}},
			{"title": "광고판에 방송을 띄운다", "text": "지원 게이지가 3칸 차고, 후원금 60 크레딧을 받습니다.", "hero": "boden", "give": [{"type": "call", "amount": 3}, {"type": "credits", "amount": 60}]}]},
		{"who": "임시 대피소", "text": "셔터를 내린 가게 안에 주민들이 모여 있습니다. 문틈으로 누군가 조심스레 손을 내밉니다.", "choices": [
			{"title": "커피를 얻어 마신다", "text": "체력을 42 회복합니다.", "give": {"type": "heal", "amount": 42}},
			{"title": "맡겨 둔 물건을 산다", "text": "가진 유물 2개의 등급이 오릅니다.", "cost": {"credits": 60}, "give": {"type": "rarity_up", "amount": 2}},
			{"title": "주변을 살펴 준다", "text": "50 크레딧을 받고, 다음 전투 구역에서 시간제 보급 상자를 반드시 찾습니다.", "give": [{"type": "credits", "amount": 50}, {"type": "promise", "what": "chest"}]},
			{"title": "앞장서서 길을 터 준다", "text": "주민들의 응원을 받아 최대 체력이 25 늘어납니다. 체력이 회복되지는 않습니다.", "hero": "lisha", "give": {"type": "mod", "id": "spare_heart"}}]}],
	"ohsone": [
		{"who": "노점 요리사", "text": "물가의 노점에서 따뜻한 김이 오릅니다.", "choices": [
			{"title": "진한 국물", "text": "가진 유물 2개의 등급이 오릅니다.", "give": {"type": "rarity_up", "amount": 2}},
			{"title": "든든한 죽", "text": "가진 유물 4개의 레벨이 1씩 오릅니다.", "give": {"type": "resonance", "amount": 4, "random": true}},
			{"title": "상쾌한 음료", "text": "다음에 얻는 유물의 등급이 오릅니다.", "give": {"type": "mod", "id": "bright_thread"}}]},
		{"who": "그물을 걷는 어부", "text": "빛나는 바다에서 그물을 걷던 어부가 손을 흔듭니다. 그물에 낯선 물건이 걸려 올라오지 않습니다.", "choices": [
			{"title": "함께 그물을 당긴다", "text": "그물에 걸린 유물 가운데 하나를 고릅니다.", "cost": {"hp": 30}, "give": {"type": "relic"}},
			{"title": "저녁을 얻어먹는다", "text": "체력을 60 회복합니다.", "give": {"type": "heal", "amount": 60}},
			{"title": "어제 건진 것을 산다", "text": "가진 유물 5개의 레벨이 1씩 오릅니다.", "cost": {"credits": 50}, "give": {"type": "resonance", "amount": 5, "random": true}},
			{"title": "저녁을 대신 차려 준다", "text": "체력을 50 회복하고, 전투 6번 동안 기본 공격의 피해가 30% 늘어납니다.", "hero": "florain", "give": [{"type": "heal", "amount": 50}, {"type": "mod", "id": "attack_jerky"}]}]},
		{"who": "가라앉는 연구선", "shape": "box", "text": "기울어진 배 안에서 기록 장치가 깜빡입니다. 물이 천천히 차오르고 있습니다.", "choices": [
			{"title": "기록 장치를 챙긴다", "text": "기록 조각 80개를 받습니다.", "give": {"type": "shard", "amount": 80}},
			{"title": "약품 상자를 연다", "text": "전투 15번 동안, 전투를 마칠 때마다 체력을 3 회복합니다.", "give": {"type": "mod", "id": "steady"}},
			{"title": "잠긴 방까지 헤엄친다", "text": "가진 유물 3개의 등급이 오릅니다.", "cost": {"hp": 30}, "give": {"type": "rarity_up", "amount": 3}},
			{"title": "오닉스를 들여보낸다", "text": "가진 유물 2개의 등급이 오르고, 기록 조각 30개를 받습니다.", "hero": "rubelia", "give": [{"type": "rarity_up", "amount": 2}, {"type": "shard", "amount": 30}]}]},
		{"who": "오래된 구조 신호", "shape": "box", "text": "떠내려온 부표가 구조 신호를 되풀이합니다. 신호가 출발한 날짜는 수십 년 전입니다.", "choices": [
			{"title": "신호에 답한다", "text": "지원 게이지가 2칸 차고, 다음에 얻는 유물의 등급이 오릅니다.", "give": [{"type": "call", "amount": 2}, {"type": "mod", "id": "bright_thread"}]},
			{"title": "부표를 뜯어 쓴다", "text": "부품 35개를 받습니다.", "give": {"type": "part", "amount": 35}},
			{"title": "좌표를 적어 둔다", "text": "80 크레딧을 받고, 다음 전투 구역에 먼 빛으로 가는 공간의 균열이 반드시 나타납니다.", "give": [{"type": "credits", "amount": 80}, {"type": "promise", "what": "link"}]},
			{"title": "바람에 답장을 싣는다", "text": "지원 게이지가 4칸 차고, 60 크레딧을 받습니다.", "hero": "robin", "give": [{"type": "call", "amount": 4}, {"type": "credits", "amount": 60}]}]}],
	"mutulus": [
		{"who": "숲에 숨은 저항군", "text": "나무 위에서 활을 겨누던 엘프가 천천히 활을 내립니다. 제국 사람이 아니라는 것을 알아본 모양입니다.", "choices": [
			{"title": "약초를 나눠 받는다", "text": "체력을 65 회복합니다.", "give": {"type": "heal", "amount": 65}},
			{"title": "순찰로를 알려 준다", "text": "사례로 가진 유물 2개의 등급이 오릅니다.", "give": {"type": "rarity_up", "amount": 2}},
			{"title": "제국의 짐수레를 함께 턴다", "text": "짐수레에서 나온 유물 가운데 하나를 고릅니다.", "cost": {"hp": 35}, "give": {"type": "relic"}},
			{"title": "숲길을 봐 준다", "text": "체력을 45 회복하고, 전투 10번 동안 함정에서 피해를 받지 않습니다.", "hero": "robin", "give": [{"type": "heal", "amount": 45}, {"type": "mod", "id": "cold_floor"}]}]},
		{"who": "이끼 덮인 석판", "shape": "box", "text": "옛 왕국의 글자가 새겨진 석판이 뿌리에 감겨 있습니다. 손을 대면 글자가 희미하게 빛납니다.", "choices": [
			{"title": "글자를 옮겨 적는다", "text": "기록 조각 95개를 받습니다.", "give": {"type": "shard", "amount": 95}},
			{"title": "뿌리를 걷어 낸다", "text": "가진 유물 3개의 등급이 오릅니다.", "cost": {"hp": 32}, "give": {"type": "rarity_up", "amount": 3}},
			{"title": "빛을 유물에 옮긴다", "text": "가진 유물 5개의 레벨이 1씩 오릅니다.", "cost": {"credits": 60}, "give": {"type": "resonance", "amount": 5, "random": true}},
			{"title": "소리 내어 읽는다", "text": "기록 조각 60개를 받고, 다음에 얻는 유물의 등급이 오릅니다.", "hero": "lisha", "give": [{"type": "shard", "amount": 60}, {"type": "mod", "id": "bright_thread"}]}]},
		{"who": "일손이 달리는 벌목꾼", "text": "제국에서 옮겨 온 사람이 부러진 톱을 들고 한숨을 쉽니다. 이 숲에 와서 멀쩡한 연장이 하나도 없다고 합니다.", "choices": [
			{"title": "연장을 고쳐 준다", "text": "품삯으로 160 크레딧을 받습니다.", "give": {"type": "credits", "amount": 160}},
			{"title": "도시락을 나눠 먹는다", "text": "체력을 65 회복합니다.", "give": {"type": "heal", "amount": 65}},
			{"title": "못 쓰는 연장을 얻는다", "text": "부품 40개를 받습니다.", "give": {"type": "part", "amount": 40}},
			{"title": "저주 이야기를 들어 준다", "text": "방송 거리를 얻습니다. 지원 게이지가 3칸 차고 110 크레딧을 받습니다.", "hero": "boden", "give": [{"type": "call", "amount": 3}, {"type": "credits", "amount": 110}]}]},
		{"who": "꽃밭의 약초꾼", "text": "귀를 막은 약초꾼이 비명꽃 사이를 발끝으로 걸어 다닙니다. 꽃이 오므린 틈에만 딸 수 있는 약초가 있다고 합니다.", "choices": [
			{"title": "숨을 죽이고 돕는다", "text": "전투 15번 동안, 전투를 마칠 때마다 체력을 3 회복합니다.", "give": {"type": "mod", "id": "steady"}},
			{"title": "꽃 한 송이를 꺾는다", "text": "내놓은 유물 가운데 하나를 고릅니다.", "cost": {"hp": 35}, "give": {"type": "relic"}},
			{"title": "말린 약초를 산다", "text": "가진 유물 4개의 레벨이 1씩 오릅니다.", "cost": {"credits": 40}, "give": {"type": "resonance", "amount": 4, "random": true}},
			{"title": "덩굴로 꽃을 감싼다", "text": "체력을 50 회복하고 기록 조각 60개를 받습니다.", "hero": "bryn", "give": [{"type": "heal", "amount": 50}, {"type": "shard", "amount": 60}]}]}],
	"akitsu": [
		{"who": "은퇴한 항해사", "text": "낡은 간판 아래에서 항해사가 옛 지도를 접고 있습니다.", "choices": [
			{"title": "소생 장치 점검", "text": "긴급 소생을 쓸 수 있는 횟수가 모두 채워집니다.", "give": {"type": "revive", "fill": true}},
			{"title": "수액 팩 묶음", "text": "구역 3곳 동안, 들어설 때마다 체력을 10% 회복합니다.", "give": {"type": "mod", "id": "drip"}},
			{"title": "질긴 육포", "text": "전투 6번 동안 기본 공격의 피해가 30% 늘어납니다.", "give": {"type": "mod", "id": "attack_jerky"}}]},
		{"who": "부양석 광부", "text": "떠 있는 바위에 몸을 묶은 광부가 곡괭이를 내려놓습니다. 발밑의 돌이 낮게 울립니다.", "choices": [
			{"title": "돌을 직접 캔다", "text": "부양석 1개를 받습니다.", "cost": {"hp": 30}, "give": {"type": "floatstone", "amount": 1}},
			{"title": "짐을 날라 준다", "text": "품삯으로 150 크레딧을 받습니다.", "give": {"type": "credits", "amount": 150}},
			{"title": "바위에 누워 쉰다", "text": "체력을 50% 회복합니다.", "give": {"type": "heal", "ratio": 0.5}},
			{"title": "바위를 단칼에 가른다", "text": "부양석 1개와 80 크레딧을 받습니다.", "hero": "baekha", "give": [{"type": "floatstone", "amount": 1}, {"type": "credits", "amount": 80}]}]},
		{"who": "불을 지키는 대장장이", "text": "문 닫은 제련소에서 대장장이 한 사람이 식지 않는 쇳물을 지키고 있습니다.", "choices": [
			{"title": "유물을 달군다", "text": "가진 유물 5개의 레벨이 1씩 오릅니다.", "give": {"type": "resonance", "amount": 5, "random": true}},
			{"title": "장비를 맡긴다", "text": "장비 개조 하나를 고릅니다.", "cost": {"credits": 100}, "give": {"type": "upgrade"}},
			{"title": "장화를 빌린다", "text": "체력을 40 회복하고, 전투 10번 동안 함정에서 피해를 받지 않습니다.", "give": [{"type": "heal", "amount": 40}, {"type": "mod", "id": "cold_floor"}]},
			{"title": "밀린 대금을 받아 준다", "text": "수수료로 220 크레딧을 받습니다.", "hero": "sirius", "give": {"type": "credits", "amount": 220}}]},
		{"who": "이름을 묻지 않는 거래", "text": "경비의 눈을 피해 물건이 오갑니다. 아무도 서로의 이름을 묻지 않습니다.", "choices": [
			{"title": "돈으로 산다", "text": "내놓은 유물 가운데 하나를 고릅니다.", "cost": {"credits": 90}, "give": {"type": "relic"}},
			{"title": "피로 값을 치른다", "text": "내놓은 유물 가운데 하나를 고릅니다.", "cost": {"hp": 40}, "give": {"type": "relic"}},
			{"title": "못 본 척 지나간다", "text": "입막음 돈으로 120 크레딧을 받습니다.", "give": {"type": "credits", "amount": 120}},
			{"title": "덩굴로 엿듣는다", "text": "기록 조각 80개와 100 크레딧을 받습니다.", "hero": "bryn", "give": [{"type": "shard", "amount": 80}, {"type": "credits", "amount": 100}]}]}],
}


## 이번 탐사에서 만날 사건. 탐사할 때마다 다음 것으로 넘어가므로 네 번 안에는 되풀이되지 않는다
static func pick(region: String, runs: int) -> Dictionary:
	var list: Array = ALL[region]
	return list[posmod(runs, list.size())]


static func price(choice: Dictionary) -> String:
	var cost: Dictionary = choice.get("cost", {})
	if cost.has("credits"):
		return "대가: %d 크레딧" % cost["credits"]
	return "대가: 체력 %d" % cost["hp"] if cost.has("hp") else ""
