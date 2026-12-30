class_name Stories
extends RefCounted
## 이야기 구역의 사건. 지역마다 네 가지이고, 탐사할 때마다 차례로 돌아 나온다.
## who: 제목, shape: person 또는 box, choices: {title, text, give(보상 하나 또는 여러 개), cost{credits|hp}}
## 어느 사건에서든 지금 모험가만 할 수 있는 일이 하나 더 나온다(own_choice). 제목은 사건의 own에 있으면 그것, 없으면 WAYS의 것.
## 고르면 그 사람만의 힘(OWN)이 한 겹 쌓여 탐사가 끝날 때까지 남는다. 다른 보상 하나보다 눈에 띄게 크게 둔다
## 인물의 이름이나 원작에 없는 설정은 만들지 않는다. 보상의 크기는 자동 판매기의 값으로 견준다(1지역 약 100, 2지역 약 150, 3지역 약 170, 4지역 약 200)

const ALL := {
	"starfall": [
		{"who": "표류 정비사", "text": "멈춘 승강기 옆에서 누군가 공구를 정리하고 있습니다.", "choices": [
			{"title": "상처를 맡긴다", "text": "체력을 42 회복합니다.", "give": {"type": "heal", "amount": 42}},
			{"title": "기록을 받는다", "text": "기록 조각 50개를 받습니다.", "give": {"type": "shard", "amount": 50}},
			{"title": "삯을 받는다", "text": "100 크레딧을 받습니다.", "give": {"type": "credits", "amount": 100}}]},
		{"who": "길 잃은 배달 로봇", "text": "주소가 모두 지워진 배달 로봇이 같은 자리를 맴돌고 있습니다. 짐칸은 아직 가득합니다.", "own": {"louis": "회로를 고쳐 준다"}, "choices": [
			{"title": "새 주소를 적어 준다", "text": "로봇이 사례로 100 크레딧을 건넵니다.", "give": {"type": "credits", "amount": 100}},
			{"title": "짐칸을 열어 본다", "text": "자동 판매기의 물건 2개를 무작위로 받습니다.", "give": [{"type": "vending"}, {"type": "vending"}]}]},
		{"who": "불 꺼진 광고판", "shape": "box", "text": "영웅을 비추던 광고판이 꺼져 있습니다. 끊어진 전선만 이으면 다시 켜질 것 같습니다.", "own": {"boden": "광고판에 방송을 띄운다"}, "choices": [
			{"title": "맨손으로 전선을 잇는다", "text": "광고판이 켜지며 지원 게이지가 3칸 차고, 기록 조각 40개를 받습니다.", "cost": {"hp": 20}, "give": [{"type": "call", "amount": 3}, {"type": "shard", "amount": 40}]},
			{"title": "안쪽 부품을 떼어 낸다", "text": "부품 25개를 받습니다.", "give": {"type": "part", "amount": 25}},
			{"title": "아래에 앉아 쉰다", "text": "체력을 42 회복합니다.", "give": {"type": "heal", "amount": 42}}]},
		{"who": "임시 대피소", "text": "셔터를 내린 가게 안에 주민들이 모여 있습니다. 문틈으로 누군가 조심스레 손을 내밉니다.", "own": {"lisha": "앞장서서 길을 터 준다"}, "choices": [
			{"title": "커피를 얻어 마신다", "text": "체력을 42 회복합니다.", "give": {"type": "heal", "amount": 42}},
			{"title": "숨겨 둔 물건을 산다", "text": "가진 유물 2개의 등급이 오릅니다.", "cost": {"credits": 60}, "give": {"type": "rarity_up", "amount": 2}},
			{"title": "주변을 살펴 준다", "text": "50 크레딧을 받고, 다음 전투 구역에서 시간제 보급 상자를 반드시 찾습니다.", "give": [{"type": "credits", "amount": 50}, {"type": "promise", "what": "chest"}]}]}],
	"ohsone": [
		{"who": "노점 요리사", "text": "물가의 노점에서 따뜻한 김이 오릅니다.", "choices": [
			{"title": "진한 국물", "text": "가진 유물 2개의 등급이 오릅니다.", "give": {"type": "rarity_up", "amount": 2}},
			{"title": "든든한 죽", "text": "가진 유물 4개의 레벨이 1씩 오릅니다.", "give": {"type": "resonance", "amount": 4, "random": true}},
			{"title": "상쾌한 음료", "text": "다음에 얻는 유물의 등급이 오릅니다.", "give": {"type": "mod", "id": "bright_thread"}}]},
		{"who": "그물을 걷는 어부", "text": "빛나는 바다에서 그물을 걷던 어부가 손을 흔듭니다. 그물이 낯선 물건에 걸려 올라오지 않습니다.", "own": {"florain": "저녁을 대신 차려 준다"}, "choices": [
			{"title": "함께 그물을 당긴다", "text": "그물에 걸린 유물 가운데 하나를 고릅니다.", "cost": {"hp": 30}, "give": {"type": "relic"}},
			{"title": "저녁을 얻어먹는다", "text": "체력을 60 회복합니다.", "give": {"type": "heal", "amount": 60}},
			{"title": "어제 건진 것을 산다", "text": "가진 유물 5개의 레벨이 1씩 오릅니다.", "cost": {"credits": 50}, "give": {"type": "resonance", "amount": 5, "random": true}}]},
		{"who": "가라앉는 연구선", "shape": "box", "text": "기울어진 배 안에서 기록 장치가 깜빡입니다. 물이 천천히 차오르고 있습니다.", "own": {"rubelia": "오닉스를 들여보낸다"}, "choices": [
			{"title": "기록 장치를 챙긴다", "text": "기록 조각 80개를 받습니다.", "give": {"type": "shard", "amount": 80}},
			{"title": "약품 상자를 연다", "text": "전투 15번 동안, 전투를 마칠 때마다 체력을 3 회복합니다.", "give": {"type": "mod", "id": "steady"}},
			{"title": "잠긴 방까지 헤엄친다", "text": "가진 유물 3개의 등급이 오릅니다.", "cost": {"hp": 30}, "give": {"type": "rarity_up", "amount": 3}}]},
		{"who": "오래된 구조 신호", "shape": "box", "text": "떠내려온 부표가 구조 신호를 되풀이합니다. 신호가 출발한 날짜는 수십 년 전입니다.", "own": {"robin": "바람에 답장을 싣는다"}, "choices": [
			{"title": "신호에 답한다", "text": "지원 게이지가 2칸 차고, 다음에 얻는 유물의 등급이 오릅니다.", "give": [{"type": "call", "amount": 2}, {"type": "mod", "id": "bright_thread"}]},
			{"title": "부표를 뜯어 쓴다", "text": "부품 35개를 받습니다.", "give": {"type": "part", "amount": 35}},
			{"title": "좌표를 적어 둔다", "text": "80 크레딧을 받고, 다음 전투 구역에 먼 빛으로 가는 공간의 균열이 반드시 나타납니다.", "give": [{"type": "credits", "amount": 80}, {"type": "promise", "what": "link"}]}]}],
	"mutulus": [
		{"who": "숲에 숨은 저항군", "text": "나무 위에서 활을 겨누던 엘프가 천천히 활을 내립니다. 제국 사람이 아니라는 것을 알아본 모양입니다.", "own": {"robin": "숲길을 봐 준다"}, "choices": [
			{"title": "약초를 나눠 받는다", "text": "체력을 65 회복합니다.", "give": {"type": "heal", "amount": 65}},
			{"title": "순찰로를 알려 준다", "text": "사례로 가진 유물 2개의 등급이 오릅니다.", "give": {"type": "rarity_up", "amount": 2}},
			{"title": "제국의 짐수레를 함께 턴다", "text": "짐수레에서 나온 유물 가운데 하나를 고릅니다.", "cost": {"hp": 35}, "give": {"type": "relic"}}]},
		{"who": "이끼 덮인 석판", "shape": "box", "text": "옛 왕국의 글자가 새겨진 석판이 뿌리에 감겨 있습니다. 손을 대면 글자가 희미하게 빛납니다.", "own": {"lisha": ["소리 내어 읽는다", "배운 적 없는 글자인데도 입이 먼저 움직입니다. 글자의 빛이 방패로 옮겨 옵니다."]}, "choices": [
			{"title": "글자를 옮겨 적는다", "text": "기록 조각 95개를 받습니다.", "give": {"type": "shard", "amount": 95}},
			{"title": "뿌리를 걷어 낸다", "text": "가진 유물 3개의 등급이 오릅니다.", "cost": {"hp": 32}, "give": {"type": "rarity_up", "amount": 3}},
			{"title": "빛을 유물에 옮긴다", "text": "가진 유물 5개의 레벨이 1씩 오릅니다.", "cost": {"credits": 60}, "give": {"type": "resonance", "amount": 5, "random": true}}]},
		{"who": "일손이 달리는 벌목꾼", "text": "제국에서 건너온 벌목꾼이 부러진 톱을 들고 한숨을 쉽니다. 이 숲에 온 뒤로 멀쩡한 연장이 하나도 없다고 합니다.", "own": {"boden": "저주 이야기를 들어 준다"}, "choices": [
			{"title": "연장을 고쳐 준다", "text": "품삯으로 160 크레딧을 받습니다.", "give": {"type": "credits", "amount": 160}},
			{"title": "도시락을 나눠 먹는다", "text": "체력을 65 회복합니다.", "give": {"type": "heal", "amount": 65}},
			{"title": "못 쓰는 연장을 얻는다", "text": "부품 40개를 받습니다.", "give": {"type": "part", "amount": 40}}]},
		{"who": "꽃밭의 약초꾼", "text": "귀를 막은 약초꾼이 비명꽃 사이를 발끝으로 걸어 다닙니다. 꽃이 오므린 틈에만 딸 수 있는 약초가 있다고 합니다.", "own": {"bryn": "덩굴로 꽃을 감싼다"}, "choices": [
			{"title": "숨을 죽이고 돕는다", "text": "전투 15번 동안, 전투를 마칠 때마다 체력을 3 회복합니다.", "give": {"type": "mod", "id": "steady"}},
			{"title": "꽃 한 송이를 꺾는다", "text": "내놓은 유물 가운데 하나를 고릅니다.", "cost": {"hp": 35}, "give": {"type": "relic"}},
			{"title": "말린 약초를 산다", "text": "가진 유물 4개의 레벨이 1씩 오릅니다.", "cost": {"credits": 40}, "give": {"type": "resonance", "amount": 4, "random": true}}]}],
	"akitsu": [
		{"who": "은퇴한 항해사", "text": "낡은 간판 아래에서 항해사가 옛 지도를 접고 있습니다.", "choices": [
			{"title": "소생 장치 점검", "text": "긴급 소생을 쓸 수 있는 횟수가 모두 채워집니다.", "give": {"type": "revive", "fill": true}},
			{"title": "수액 팩 묶음", "text": "구역 3곳 동안, 들어설 때마다 체력을 10% 회복합니다.", "give": {"type": "mod", "id": "drip"}},
			{"title": "질긴 육포", "text": "전투 6번 동안 기본 공격의 피해가 30% 늘어납니다.", "give": {"type": "mod", "id": "attack_jerky"}}]},
		{"who": "부양석 광부", "text": "떠 있는 바위에 몸을 묶은 광부가 곡괭이를 내려놓습니다. 발밑의 돌이 낮게 울립니다.", "own": {"baekha": ["바위를 단칼에 가른다", "힘을 빼고 단 한 번 벱니다. 바위가 소리 없이 갈라집니다."]}, "choices": [
			{"title": "돌을 직접 캔다", "text": "부양석 1개를 받습니다.", "cost": {"hp": 30}, "give": {"type": "floatstone", "amount": 1}},
			{"title": "짐을 날라 준다", "text": "품삯으로 150 크레딧을 받습니다.", "give": {"type": "credits", "amount": 150}},
			{"title": "바위에 누워 쉰다", "text": "체력을 50% 회복합니다.", "give": {"type": "heal", "ratio": 0.5}}]},
		{"who": "불을 지키는 대장장이", "text": "문 닫은 제련소에서 대장장이 한 사람이 식지 않는 쇳물을 지키고 있습니다.", "own": {"sirius": "밀린 대금을 받아 준다"}, "choices": [
			{"title": "유물을 달군다", "text": "가진 유물 5개의 레벨이 1씩 오릅니다.", "give": {"type": "resonance", "amount": 5, "random": true}},
			{"title": "장비를 맡긴다", "text": "장비 개조 하나를 고릅니다.", "cost": {"credits": 100}, "give": {"type": "upgrade"}},
			{"title": "장화를 빌린다", "text": "체력을 40 회복하고, 전투 10번 동안 함정에서 피해를 받지 않습니다.", "give": [{"type": "heal", "amount": 40}, {"type": "mod", "id": "cold_floor"}]}]},
		{"who": "이름을 묻지 않는 거래", "text": "경비의 눈을 피해 물건이 오갑니다. 아무도 서로의 이름을 묻지 않습니다.", "own": {"bryn": "덩굴로 엿듣는다"}, "choices": [
			{"title": "돈으로 산다", "text": "내놓은 유물 가운데 하나를 고릅니다.", "cost": {"credits": 90}, "give": {"type": "relic"}},
			{"title": "피로 값을 치른다", "text": "내놓은 유물 가운데 하나를 고릅니다.", "cost": {"hp": 40}, "give": {"type": "relic"}},
			{"title": "못 본 척 지나간다", "text": "입막음 돈으로 120 크레딧을 받습니다.", "give": {"type": "credits", "amount": 120}}]}],
}


## 모험가마다 [사람을 만났을 때의 제목, 글], [물건을 만났을 때의 제목, 글]
const WAYS := {
	"lisha": [["먼저 손을 내민다", "사정을 듣고 필요한 일을 앞장서서 돕습니다. 떠날 때 모두가 리샤의 이름을 부르며 배웅합니다."], ["위험한 쪽부터 치운다", "다음에 올 사람이 다치지 않게 주변을 치웁니다. 멀리서 지켜보던 사람이 고맙다며 손을 흔듭니다."]],
	"boden": [["인터뷰를 청한다", "마이크를 들이밀자 이야기가 술술 나옵니다. 방송 제목은 '아무도 말하지 않는 진실'입니다."], ["생방송을 켠다", "별것 아닌 물건에 그럴듯한 사연을 붙입니다. 채팅창이 빠르게 올라갑니다."]],
	"sirius": [["명함을 건넨다", "필요한 것과 줄 수 있는 것을 조목조목 적습니다. 단골이 한 사람 늘었습니다."], ["값을 매긴다", "쓸 만한 것을 골라 장부에 올립니다. 버려진 물건치고는 값이 꽤 나갑니다."]],
	"bryn": [["조용히 거래를 청한다", "상대가 손해 보지 않을 만큼만 받습니다. 거래가 끝나자 덩굴에 작은 매듭이 하나 생깁니다."], ["덩굴로 더듬는다", "덩굴이 틈새로 스며들어 오래 숨어 있던 것을 찾아냅니다."]],
	"baekha": [["차를 한잔 나눈다", "차를 마시며 검 이야기를 나눕니다. 헤어질 때는 마음이 한결 가벼워집니다."], ["칼끝으로 결을 읽는다", "힘을 빼고 단번에 벱니다. 어지럽던 마음도 차분해집니다."]],
	"rubelia": [["두 정령을 소개한다", "오닉스가 물방울을 튕기고 페블스가 어깨를 으쓱합니다. 굳어 있던 상대의 얼굴이 조금 풀립니다."], ["정령에게 맡긴다", "오닉스가 틈으로 스며들고 페블스가 무거운 것을 받칩니다. 말하지 않아도 손발이 잘 맞습니다."]],
	"louis": [["고장 난 것을 봐 준다", "신이 나서 공구를 펼칩니다. 고치는 김에 새 설계도까지 그립니다."], ["뜯어서 살펴본다", "어떻게 움직이는지 알아낸 다음 더 낫게 조립합니다."]],
	"robin": [["바람의 소식을 전한다", "실프가 물어 온 소식을 짧게 들려줍니다. 듣던 사람이 고개를 끄덕입니다."], ["정령들에게 묻는다", "세 정령이 저마다 다른 곳을 가리킵니다. 가 보니 세 곳 모두 쓸 만한 것이 있습니다."]],
	"florain": [["한 끼 차려 준다", "있는 재료로 뚝딱 한 상을 냅니다. 모두 그릇을 깨끗이 비웁니다."], ["주변에서 재료를 찾는다", "남들이 지나친 풀과 열매를 챙깁니다. 새 조리법이 떠오릅니다."]],
	"cheshire": [["카드 한 장을 뽑게 한다", "어떤 카드를 뽑든 이기는 쪽은 정해져 있습니다. 구경하던 사람이 웃음을 터뜨립니다."], ["속임수를 하나 심는다", "빈 상자에서 모자가, 모자에서 카드가 나옵니다. 다음 무대에 쓸 만합니다."]],
	"iskazena": [["떠난 사람의 이름을 묻는다", "먼저 떠난 사람의 이름을 함께 불러 줍니다. 램프의 빛이 조금 밝아집니다."], ["남은 영혼을 부른다", "오래 머물던 영혼들이 램프로 모여듭니다. 이제 외롭지 않습니다."]],
}

## 그 사람만의 힘. 고를 때마다 한 겹씩 쌓인다(stack). give는 그 자리에서 받는 것
const OWN := {
	"lisha": {"name": "모두의 응원", "desc": "최대 체력이 {a} 늘고, {Q}의 피해가 {b} 늘어납니다.", "show": {"a": {"stack": 12}, "b": {"stack": 0.2, "percent": true}},
		"stats": [{"stat": "max_hp", "flat": "a"}, {"stat": "damage", "add": "b", "when": {"slot": "q"}}],
		"gain": "체력도 30 회복합니다.", "give": [{"type": "heal", "amount": 30}]},
	"boden": {"name": "입소문", "desc": "화제성이 {a} 빨리 오르고, 기본 공격의 피해가 {b} 늘어납니다.", "show": {"a": {"stack": 0.2, "percent": true}, "b": {"stack": 0.08, "percent": true}},
		"stats": [{"stat": "heat_gain", "add": "a"}, {"stat": "attack_damage", "add": "b"}],
		"gain": "시청자도 200명 늘어, 이번 탐사 내내 후원이 커집니다.", "give": [{"type": "own", "amount": 200}]},
	"sirius": {"name": "단골 장부", "desc": "물건값이 {a} 싸지고, {E}의 피해가 {b} 늘어납니다.", "show": {"a": {"stack": 0.08, "percent": true}, "b": {"stack": 0.2, "percent": true}},
		"stats": [{"stat": "price", "add": {"stack": -0.08}}, {"stat": "damage", "add": "b", "when": {"slot": "e"}}],
		"gain": "계약금 90 크레딧도 받습니다.", "give": [{"type": "credits", "amount": 90}]},
	"bryn": {"name": "묵은 매듭", "desc": "가시의 피해가 {a} 늘고, 약화된 적에게 주는 피해가 {b} 늘어납니다.", "show": {"a": {"stack": 0.2, "percent": true}, "b": {"stack": 0.08, "percent": true}},
		"stats": [{"stat": "thorn_damage", "add": "a"}, {"stat": "damage", "add": "b", "when": {"status": "weak"}}],
		"gain": "체력도 40 회복합니다.", "give": [{"type": "heal", "amount": 40}]},
	"baekha": {"name": "벼린 마음", "desc": "치명타 확률이 {a} 늘고, 날아가는 검의 피해가 {b} 늘어납니다.", "show": {"a": {"stack": 0.05, "percent": true}, "b": {"stack": 0.15, "percent": true}},
		"stats": [{"stat": "crit", "flat": "a"}, {"stat": "sword_damage", "add": "b"}],
		"gain": "가진 유물 하나의 등급도 오릅니다.", "give": [{"type": "rarity_up", "amount": 1}]},
	"rubelia": {"name": "두 정령의 믿음", "desc": "정령의 피해가 {a} 늘고, 교감이 {b} 빨리 깊어집니다.", "show": {"a": {"stack": 0.2, "percent": true}, "b": {"stack": 0.2, "percent": true}},
		"stats": [{"stat": "spirit_damage", "add": "a"}, {"stat": "bond_gain", "add": "b"}],
		"gain": "가진 유물 2개의 레벨도 1씩 오릅니다.", "give": [{"type": "resonance", "amount": 2, "random": true}]},
	"louis": {"name": "새로 그린 설계도", "desc": "마법진의 피해가 {a} 늘고, 전하가 {b} 빨리 모입니다.", "show": {"a": {"stack": 0.2, "percent": true}, "b": {"stack": 0.15, "percent": true}},
		"stats": [{"stat": "gadget_damage", "add": "a"}, {"stat": "charge_gain", "add": "b"}],
		"gain": "부품 20개와 60 크레딧도 받습니다.", "give": [{"type": "part", "amount": 20}, {"type": "credits", "amount": 60}]},
	"robin": {"name": "정령의 벗", "desc": "정령의 호의가 {a} 빨리 오르고, 불씨의 피해가 {b} 늘어납니다.", "show": {"a": {"stack": 0.2, "percent": true}, "b": {"stack": 0.2, "percent": true}},
		"stats": [{"stat": "favor_gain", "add": "a"}, {"stat": "ember_damage", "add": "b"}],
		"gain": "지원 게이지도 2칸 찹니다.", "give": [{"type": "call", "amount": 2}]},
	"florain": {"name": "비밀 조리법", "desc": "요리의 힘이 {a} 늘고, 바닥에 놓인 음식이 {b} 오래 남습니다.", "show": {"a": {"stack": 0.15, "percent": true}, "b": {"stack": 0.25, "percent": true}},
		"stats": [{"stat": "cook_power", "add": "a"}, {"stat": "dish_time", "add": "b"}],
		"gain": "체력도 35 회복합니다.", "give": [{"type": "heal", "amount": 35}]},
	"cheshire": {"name": "소매 속의 비책", "desc": "분신의 피해가 {a} 늘고, {E}의 재사용 대기시간이 {b} 짧아집니다.", "show": {"a": {"stack": 0.2, "percent": true}, "b": {"stack": 0.08, "percent": true}},
		"stats": [{"stat": "twin_power", "add": "a"}, {"stat": "e_cooldown", "add": {"stack": -0.08}}],
		"gain": "소매에서 자동 판매기의 물건 하나도 나옵니다.", "give": [{"type": "vending"}]},
	"iskazena": {"name": "함께 가는 영혼들", "desc": "모든 공격이 {a} 넓어지고, 체력이 절반 아래면 피해가 {b} 늘어납니다.", "show": {"a": {"stack": 0.05, "percent": true}, "b": {"stack": 0.12, "percent": true}},
		"stats": [{"stat": "attack_range", "add": "a"}, {"stat": "damage", "add": "b", "when": {"hp_below": 0.5}}],
		"gain": "영혼 10개도 램프에 들어옵니다.", "give": [{"type": "own", "amount": 10}]},
}


## 지금 모험가만 할 수 있는 일. held는 이미 쌓은 겹
static func own_choice(story: Dictionary, hero: String, held: int) -> Dictionary:
	var way: Array = WAYS[hero][1 if story.get("shape", "person") == "box" else 0]
	var mine: Variant = story.get("own", {}).get(hero, way)
	if mine is String:
		mine = [mine, way[1]]
	var data: Dictionary = OWN[hero]
	return {"title": mine[0], "hero": hero,
		"text": "%s\n%s %s" % [mine[1], Mods.describe(data, {"stacks": 1, "data": data}), data["gain"]],
		"tail": "  ·  %s %d겹" % [data["name"], held] if held > 0 else "",
		"give": [{"type": "mod", "source": "own", "id": hero}] + data["give"]}


## 이번 탐사에서 만날 사건. 탐사할 때마다 다음 것으로 넘어가므로 네 번 안에는 되풀이되지 않는다
static func pick(region: String, runs: int) -> Dictionary:
	var list: Array = ALL[region]
	return list[posmod(runs, list.size())]


static func price(choice: Dictionary) -> String:
	var cost: Dictionary = choice.get("cost", {})
	if cost.has("credits"):
		return "대가: %d 크레딧" % cost["credits"]
	return "대가: 체력 %d" % cost["hp"] if cost.has("hp") else ""
