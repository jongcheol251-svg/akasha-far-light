class_name BodenLines
extends RefCounted
## 보든의 방송: 충격 결론 자막과 채팅. 효과는 없고 웃음만 맡는다. 한 번 본 것은 모두 보기 전까지 다시 나오지 않는다.
## 음모론은 한눈에 말이 안 되는 가짜만 쓴다(studio/design/boden.md 5절)

## 적 종류를 부르는 말
const NAMES := {"robot": "로봇", "drone": "드론", "pod": "보급 포드", "sawbug": "톱니 벌레", "turret": "경비 포탑", "linker": "중계기", "miner": "지뢰 살포기", "satellite": "위성", "jelly": "해파리", "harpooner": "작살 해적", "hornhare": "뿔토끼", "mandrake": "자귀뿌리", "yateveo": "야테베오", "cockatrice": "코카트리스", "inquisitor": "심문관", "griffin": "그리폰", "sapling": "묘목", "pyre": "화형대", "elder_treant": "파수목", "grand_inquisitor": "대심문관", "crab": "게", "corpse": "시체", "spirit": "스피릿", "seeker": "수색자",
	"katana": "카타나 조직원", "guard": "경비병", "sniper": "저격수", "drummer": "북잡이", "chakram": "무희", "mirror": "거울 신도", "mirror_shade": "거울 분신", "fox_fire": "여우불", "fox_miko": "여우 무녀", "light_blade": "갈라진 칼날", "light_eye": "갈라진 눈", "light_core": "갈라진 심장", "starfire": "별불", "star_seed": "별씨앗", "vampire": "흡혈 용병", "vamp_bat": "박쥐", "priest": "사제", "angel": "천사", "devourer": "별먹이", "mote": "빛무리",
	"raider_red": "붉은 기체", "raider_blue": "푸른 기체", "raider_green": "초록 기체", "leviathan": "해룡", "leviathan_tail": "해룡의 꼬리", "serpent_mystic": "신비술사", "serpent_head": "물뱀", "merc_spear": "창잡이", "merc_axe": "도끼잡이", "vamp_lady": "카밀라", "vamp_lord": "로렌츠", "light_source": "빛의 근원"}
## 두 종류를 함께 엮었을 때. {a}와 {b}에 이름이 들어간다
const PAIRS := ["[단독] {a}, 알고 보니 {b}의 사촌", "[충격] {a}과(와) {b}, 같은 미용실 다녀", "[폭로] {a} 뒤에 {b} 있다. 물리적으로 뒤에 있다", "[단독] {b}의 월세, {a}이(가) 내고 있었다",
	"[속보] {a}과(와) {b}, 생일이 같은 달", "[추적] {a}이(가) 간 곳마다 {b}이(가) 있었다", "[충격] {a}과(와) {b}, 이름에 받침이 있거나 없다", "[제보] {b}, {a}에게 빌린 우산 안 돌려줘",
	"[단독] {a}과(와) {b}의 발소리, 거꾸로 틀면 노래", "[긴급] {a}, {b}과(와) 눈이 세 번 마주쳤다", "[분석] {a}을(를) 뒤집으면 {b}이(가) 된다. 안 해 봤다", "[충격] {a}과(와) {b}, 한 번도 같이 결석한 적 없다"]
## 한 종류만 여럿
const SAME := ["[충격] {a}, 서로 아는 사이", "[단독] {a} 모임, 총무는 따로 있다", "[폭로] {a}이(가) 이렇게 많은 이유, 누군가 세고 있다", "[속보] {a}, 사실은 한 명이 빨리 움직이는 것",
	"[제보] {a}들의 회식 장소 확인", "[분석] {a}의 줄 간격, 자로 잰 듯 정확하다", "[충격] {a}, 전원 왼쪽 신발 끈부터 묶어", "[단독] {a}의 침묵, 짜고 치는 침묵이었다"]
## 혼자 있는 적
const ALONE := ["[속보] 범인은 이 안에 있다. 하나뿐이다", "[단독] {a}, 혼자인 척하고 있다", "[충격] {a}의 그림자, 본인과 똑같이 생겨", "[추적] {a}이(가) 여기 있는 이유, 여기 있기 때문",
	"[폭로] {a}, 방금 나를 봤다", "[제보] {a}의 알리바이, 아무도 묻지 않았다"]
## 보스
const BOSS := ["[양심 고백] 이 카메라, 처음부터 나만 찍었다", "[단독] {a}의 약점, 아픈 곳", "[특종] {a}, 우리 채널 구독 안 했다", "[충격] {a}, 등장할 때 음악을 직접 골랐다",
	"[폭로] {a}의 체력 막대, 누가 그려 줬나", "[긴급] {a}, 광명회 명단에 없다. 그래서 더 수상하다"]
## 아무도 맞지 않음
const NOBODY := ["[오보] 아무도 없었습니다", "[정정] 방금 결론은 연습이었습니다", "[단독] 이 방, 비어 있었다"]

## 채팅에 나오는 사람들. 아홉 명은 모험가의 실제 주인, 여섯 명은 이 세계를 만들고 지켜 온 사람들이다(제작자가 준 이름).
## 이름은 그 모험가의 색이나 금빛으로 뜬다. 나머지는 지어낸 시청자
const OWNERS := {"로딩중": "lisha", "김인간": "rubelia", "막짱이": "bryn", "Lagtime": "boden", "파르냐타": "robin", "Amae": "florain", "주명": "baekha", "황가련": "sirius", "백하양": "louis", "DRTN": "iskazena"}
const ELDERS: Array[String] = ["Kingcrab", "Mien", "령하", "리율", "ORANGE DRAGON"]
## 채팅: 상황 → [보낸 사람, 말]
const CHAT := {
	"link": [["황가련", "다 묶었으면 청구서 돌릴까요"], ["틸리언 렙", "연결 관계를 표로 정리해 두었습니다."], ["백하양", "저 실에 전기 흘려도 돼요?"], ["막짱이", "덩굴로 묶는 게 더 튼튼한데"], ["파르냐타", "실 없이도 맞힐 수 있음"], ["Mien", "이 채널은 볼 때마다 실이 늘어나네"],
		["DRTN", "다음 화에 실값 정산합니다"], ["광명회아님", "저희는 관계없습니다"], ["김인간", "강아지가 실 물고 갔어요"]],
	"doubt": [["틸리언 렙", "세 번째 의혹입니다. 기록했습니다."], ["황가련", "의혹에도 이자가 붙습니까"], ["주명", "저 친구 자세가 흔들리는군요"], ["령하", "수상하다 수상해"], ["리율", "눈을 피했음"], ["Lagtime", "저 말고 화면이 의심스럽습니다"],
		["Kingcrab", "게는 결백합니다"], ["막짱이", "저 녀석 열매 훔쳐 먹었음"], ["ORANGE DRAGON", "용의 눈은 못 속인다"]],
	"dodge": [["로딩중", "방금 거 이제 떴어요"], ["Lagtime", "렉 덕분에 피한 거 아님?"], ["틸리언 렙", "회피 각도 32도. 훌륭합니다."], ["파르냐타", "이건 클립 따야지"], ["주명", "후후. 한 수 배웠습니다"], ["백하양", "지금 속도 재 봤는데 말이 안 돼요!"],
		["Mien", "나이스 회피"], ["김인간", "강아지도 박수 치는 중"]],
	"hurt": [["어머니", "밥은 먹고 다니니"], ["Amae", "그러게 밥 먹고 방송하라니까"], ["틸리언 렙", "맞는 순간의 표정이 일품입니다."], ["황가련", "치료비 대출 상담 받습니다"], ["로딩중", "방패 빌려드려요?"], ["막짱이", "그거 저도 맞아 봄"], ["리율", "지금 거 다시 보기 되나요"],
		["어머니", "다친 거 아니지?"], ["령하", "아프겠다"], ["DRTN", "이 맛에 봅니다"]],
	"idle": [["Lagtime", "렉 아닙니다. 제 이름입니다"], ["로딩중", "저 때문에 멈춘 거 아니에요"], ["Kingcrab", "옆으로 걸으면 더 빠릅니다"], ["Amae", "멈춘 김에 밥 먹고 와"], ["틸리언 렙", "침묵의 의미를 분석 중입니다."], ["ORANGE DRAGON", "크아앙 (자는 중)"], ["김인간", "저는 인간입니다. 진짜로"], ["백하양", "저는 백하가 아니에요!"]],
	"end": [["틸리언 렙", "논리의 비약이 아름답습니다."], ["주명", "그 결론, 제법 흥미롭군요"], ["백하양", "공학적으로는 불가능한데 설득됐어요"], ["막짱이", "그게 왜 그렇게 돼 ㅋㅋㅋ"], ["황가련", "근거 부족. 그래도 구독료는 냈습니다"], ["광명회아님", "저희 아니라니까요"], ["어머니", "우리 아들 말 잘하네"],
		["파르냐타", "정령들도 웃음"], ["Kingcrab", "이 세계관 주인인데 저도 처음 듣습니다"], ["Mien", "옛날에도 이런 소리 하는 사람 있었는데"], ["령하", "설득당했다"], ["리율", "충격"], ["ORANGE DRAGON", "용도 믿었다"], ["DRTN", "이 채널 구독하길 잘했다"]],
}
## 지어낸 시청자들
const CROWD: Array[String] = ["무지개오징어", "새벽3시반", "김치찌개박사", "하늘고래77", "지나가던우주인", "은박지모자", "별사탕도둑", "야근탈출", "고양이집사9", "렌즈구름목격자", "감자전사", "오늘도지각", "달의뒷면거주자", "두부한모", "치즈스틱", "졸린수달", "안경닦이", "우주먼지", "소금빵러버", "삼각김밥", "비둘기요원", "물음표살인마", "뒷북장인", "눈팅만3년", "첫채팅임", "민트초코단", "낮잠요정", "편의점알바", "숨은그림", "전직광부", "양말한짝", "토성고리", "익명의해파리", "귤까먹는중", "물리학과F", "초록후드", "심야버스", "리모컨실종", "새우튀김", "음모론입문", "구독취소취소", "퇴근기원", "붕어빵지도", "탄산빠진콜라", "파란대문집", "옆집사는게", "모자이크", "무선마우스", "자막담당", "연필깎이", "반숙주의자", "별자리B형", "창가자리", "로봇아님", "진짜로봇아님", "알고리즘탑승", "할머니폰", "메모장"]
## 누가 해도 되는 말. 이름과 짝짓지 않고 아무나 한마디씩 한다. kill, boss, low, talk는 여기에만 있다
const TALK := {
	"link": ["실 추가요", "또 실이다 ㅋㅋㅋ", "이게 연결이 되네", "벽에 사진 붙일 자리 있음?", "빨간 실 협찬 받아야 됨", "오 엮인다 엮인다", "셋이 아는 사이였어?", "수사 드라마인 줄", "실값이 더 나오겠다", "아니 저걸 왜 묶어 ㅋㅋㅋㅋ", "촘촘하다", "뜨개질 방송 맞죠", "매듭 예쁘게 묶었다", "이제 도망 못 감", "저 실 어디서 파나요", "선생님 그건 그냥 줄인데요", "인과관계 완성", "묶는 손놀림 ㄷㄷ", "ㅋㅋㅋ 단체로 엮임", "다 한패였네", "관계도 그려 주세요", "실 끊어지면 어떡해", "거미세요?", "오늘 실 몇 개째임"],
	"doubt": ["의혹 +1", "합리적 의심이다", "나도 봤음 눈빛 이상함", "쟤 아까부터 그랬음", "수상함 그 자체", "???", "증거는 없지만 심증은 있음", "벌써 세 번째다", "저 표정은 뭔가 있어", "의심할 만하네", "아니 그냥 서 있는데 ㅋㅋㅋ", "물음표 백만 개", "일단 의심하고 보는 편", "기록해 둠", "냄새가 난다", "이건 좀 그럴듯한데", "눈 안 마주치는 거 봐", "저도 의심받고 있나요", "의혹 적립식임?", "확대해 주세요 확대", "돌려 보니까 진짜 수상함", "제보 넣었습니다", "이건 못 빠져나간다"],
	"dodge": ["와 이걸 피해?", "ㄴㅇㄱ", "클립 땄다", "방금 뭐임???", "폼 미쳤다", "반사 신경 뭐야", "무빙 ㄷㄷㄷ", "이걸 사네", "못 맞히쥬", "손 두 개 맞음?", "편집자님 여기요", "다시 보기 각", "이건 실력이다", "운도 실력", "한 끗 차이였다", "소름 돋음", "저거 피하는 거 처음 봄", "보고 피한 거 맞지?", "순간 이동인 줄", "침착해 ㅋㅋㅋ", "갑자기 잘해", "슬로우로 보고 싶다", "헉", "크으으", "이래서 본다", "눈으로 못 따라감"],
	"hurt": ["아야", "아이고 ㅋㅋㅋㅋ", "방금 말하느라 맞았죠", "이건 렉이다", "선생님 피하셔야죠", "또 맞았어", "왜 앞으로 가 ㅋㅋㅋ", "말을 줄이자", "아 제발", "내가 다 아프다", "체력 봐 체력", "보호막은 장식인가요", "저건 못 피하지 (피할 수 있음)", "병원비 모금 갑니다", "괜찮아 안 죽었어", "맞고 시작하는 편", "F", "맞으면서 배우는 거지", "방금 건 연출입니다", "카메라가 막아 줬어야지", "저걸 맞네", "표정 관리 ㅋㅋㅋ", "힐 어디 갔냐", "손 떨리는 거 다 보임", "엄마한테 이른다", "아니 진짜 ㅋㅋㅋㅋㅋ"],
	"idle": ["멈췄나?", "방송 켜져 있음?", "새로고침함", "화장실 간 듯", "사진 아님?", "저기요", "보든 자냐", "이 틈에 물 떠 옴", "정적 ㅋㅋㅋ", "생각 중인 척", "제가 나간 줄", "소리 안 들려요", "어 움직였다 아니네", "명상 방송", "풍경 좋다", "배경 음악 좋네요 제목 뭐예요", "여기서 뭐 하심", "광고 시간인가", "다들 살아 있지?", "나도 멈춰 봄", "대기 화면 바뀐 줄", "자리 비움인가요", "시청자끼리 놀자"],
	"end": ["ㅋㅋㅋㅋㅋㅋㅋㅋㅋ", "그게 왜 그렇게 돼", "결론이 산으로 감", "아니 근거가 없잖아 ㅋㅋㅋ", "설득당함", "완벽한 논리였다", "이거지", "속보 떴다", "와 소름", "박수 (짝짝짝)", "그래서 결론이 뭐라고요?", "논문 내세요", "노벨 음모론상", "오늘도 진실에 한 걸음", "이걸 믿네 (믿음)", "편집하면 역대급", "터졌다 ㅋㅋㅋㅋ", "이 맛에 구독함", "방금 말 자막으로 박아 주세요", "반박 불가", "누가 좀 말려 ㅋㅋㅋ", "역시 보든", "기사 떴나요", "세상이 다시 보인다", "진짜면 어떡하지", "친구한테 링크 보냄", "한 번 더 한 번 더", "오늘자 레전드", "나만 이해 못 함?", "ㄹㅇㅋㅋ", "메모했습니다"],
	"kill": ["깔끔", "ㄱㅇㄷ", "한 명 정리", "증인이 사라졌다", "인터뷰는 안 하나요", "나이스", "다음", "시원하다", "입막음 아님?", "굿", "방금 거 뭐 떨어뜨림?", "취재 완료", "오오", "정리됐다", "증거 인멸 ㅋㅋㅋ", "잘 가", "퇴근하셨네"],
	"boss": ["보스다", "왔다 왔다", "크기 뭐야 ㄷㄷ", "취재 요청은 하고 온 거죠?", "각오해라 (보든 아님)", "채팅 잠깐 쉬고 봅시다", "숨 참는 중", "이번 화 하이라이트", "인터뷰부터 해 봐", "떨린다", "이거 깨면 구독함", "체력 막대 길이 실화냐", "침착하게 가자", "패턴 외우는 중", "팝콘 준비 완료", "화면 녹화 켰음", "저건 진짜 광명회다", "도망쳐도 인정", "보든 파이팅", "보스 표정 봐", "쫄지 마"],
	"low": ["체력 체력 체력", "위험하다", "아 심장 아파", "도망쳐", "한 대 맞으면 끝임", "제발 조심", "못 보겠다", "살아만 있어라", "뒤로 뒤로", "침착해", "이걸 이기면 전설", "손에 땀 남", "회복 없어요?", "오늘 방송 여기까지인가", "눈 감고 소리만 듣는 중", "빨피다", "아직 모른다", "버텨"],
	"talk": ["안녕하세요 처음 왔어요", "ㅎㅇ", "ㅎㅇㅎㅇ", "오늘 몇 시까지 하나요", "저녁 뭐 먹지", "저 방금 왔는데 무슨 상황?", "처음부터 다시 설명 좀", "와 화질 좋아졌다", "다들 몇 시에 자요", "출석", "잔잔하니 좋네", "이거 켜 놓고 과제하는 중", "야근하면서 봅니다", "지하철에서 보는 중", "형 나 내일 시험이야", "시험공부 하세요 ㅋㅋㅋ", "오늘 하늘에 이상한 구름 봄", "그거 비행선임", "구름인데요", "저희 집 고양이도 봅니다", "고양이 보여 주세요", "채팅 빠르네", "도배 ㄴㄴ", "매니저님 어디 갔어요", "저 매니저 아니에요", "알림 듣고 달려옴", "구독 눌렀습니다", "구독 취소했다가 다시 함", "벌써 이 시간이야?", "달은 원래 네모였대요", "출처는?", "제 꿈이요", "지구는 도넛 모양입니다", "도넛 먹고 싶다", "우주에 비둘기가 있는 이유", "비둘기는 원래 카메라임", "이 방송도 감시당하는 중", "안녕하세요 감시자입니다", "농담입니다", "진짜 농담입니다", "뒤에 방금 뭐 지나감", "나도 봄", "못 봤는데", "다시 보기로 확인하러 감", "소리 좀 키워 주세요", "소리 좀 줄여 주세요", "ㅋㅋㅋㅋ 둘이 싸우네", "오늘 폼 좋은데?", "왼쪽 왼쪽", "오른쪽이라니까", "말 듣지 마세요", "화이팅", "좋은 방송이다", "명언 제조기", "이 사람 왜 구독자 적음?", "곧 떡상한다", "알고리즘이 날 여기로", "나도 이끌려 옴", "3년째 보는 중", "3년 전엔 안 이랬음", "지금이 더 나음", "안경 어디 거예요", "은박지 모자 추천 좀", "라면 끓이고 옴", "불 끄고 보니까 무섭네", "그 채널 어디 갔지", "여기입니다", "저장 버튼 어디임", "엄마가 누구냐고 물어봄", "신문 기자라고 해", "대충 과학자", "질문 있습니다", "답은 언제나 광명회", "또 광명회야 ㅋㅋㅋ", "끝나고 뒤풀이 방송 하나요", "아 렉", "나만 렉이야?", "저도요", "저는 괜찮은데요", "인터넷 회사도 한패임"],
}
## 후원에 딸려 오는 한마디
const TIPS := ["방금 그 장면 값입니다", "진실은 비싸니까요", "커피값 하세요. 원두는 직접 사시고요", "이번 달 용돈 다 썼습니다", "광명회 몰래 보냅니다", "엄마 카드 아닙니다", "제 이름 한 번만 불러 주세요",
	"다음엔 왼쪽을 의심해 보세요", "월급날입니다", "이 돈의 출처는 묻지 마세요", "은박지 모자 사세요", "살아서 돌아오세요", "방송 끄지 마세요", "저 로봇 눈빛 봤어요? 후원합니다", "치료비에 보태세요",
	"렌즈구름은 진짜입니다", "질문: 저녁 뭐 드세요?", "첫 후원입니다. 떨리네요", "구독 버튼 어디 있어요?", "취재비입니다. 영수증 주세요", "이 채널이 뜰 줄 알았습니다", "야식값 아꼈습니다", "보스한테도 마이크 좀 주세요", "오늘 화질 좋네요"]
const CHAT_GAP := 1.6
## 한꺼번에 몰리는 채팅의 수(적어도, 많아야)
const BURST := {"end": [3, 5], "dodge": [2, 3], "hurt": [2, 3], "link": [1, 3], "doubt": [1, 2], "boss": [3, 4], "low": [2, 3], "kill": [1, 1], "idle": [1, 2], "talk": [1, 1]}
## 이름과 말이 짝지어진 채팅이 나올 비율
const PAIRED := 0.22
const ROWS := 6

var caption: String = ""
var caption_time: float = 0.0
var feed: Array[Dictionary] = []
var _quiet: float = 0.0
var _seen: Dictionary = {}
## 곧 올라올 채팅: {left, moment}
var _coming: Array[Dictionary] = []
var _chatter: float = 1.5
var _wave: float = 0.0
var _boss_seen: bool = false
## 화면에 뜨는 수. 실제 시청자(base)의 둘레에서 조금씩 오르내린다
var viewers: float = 37.0
var base: int = 37
## 뜨는 중인 후원과 시청자 소식: {who, text, gift, left}
var cards: Array[Dictionary] = []
var rng := RandomNumberGenerator.new()


func _init() -> void:
	rng.randomize()


## 모두 한 번씩 나온 뒤에 다시 나온다
func _pick(pool: String, list: Array) -> Variant:
	var left: Array = _seen.get_or_add(pool, [])
	if left.is_empty():
		left.assign(range(list.size()))
	return list[left.pop_at(rng.randi_range(0, left.size() - 1))]


func conclude(hit: Array[Enemy]) -> void:
	var kinds: Array[String] = []
	var boss := ""
	for enemy in hit:
		var title: String = NAMES.get(_kind(enemy), "정체불명")
		if enemy.is_boss:
			boss = title
		if not kinds.has(title):
			kinds.append(title)
	var text := ""
	if hit.is_empty():
		text = _pick("nobody", NOBODY)
	elif boss != "":
		text = String(_pick("boss", BOSS)).format({"a": boss})
	elif kinds.size() >= 2:
		text = String(_pick("pairs", PAIRS)).format({"a": kinds[0], "b": kinds[1]})
	elif hit.size() >= 2:
		text = String(_pick("same", SAME)).format({"a": kinds[0]})
	else:
		text = String(_pick("alone", ALONE)).format({"a": kinds[0]})
	caption = Words.josa(text)
	caption_time = 3.0
	_quiet = 0.6
	_later = "end"


var _later: String = ""


static func tone_of(who: String) -> Color:
	if OWNERS.has(who):
		return Portraits.color(OWNERS[who]).lightened(0.2)
	# 다른 시청자는 이름마다 정해진 옅은 색
	return Color(1.0, 0.86, 0.4) if who in ELDERS else Color.from_hsv(fmod(absf(float(who.hash() % 997)) / 997.0, 1.0), 0.32, 0.86)


static func _kind(enemy: Enemy) -> String:
	return enemy.kind if enemy.kind != "" else ("drone" if enemy is Drone else ("pod" if enemy is Pod else "robot"))


func say(moment: String) -> void:
	if _quiet > 0.0 or not (CHAT.has(moment) or TALK.has(moment)):
		return
	_quiet = CHAT_GAP * (4.0 if moment == "idle" else 1.0)
	_post(moment)
	var span: Array = BURST.get(moment, [1, 1])
	var wait := 0.0
	for i in rng.randi_range(span[0], span[1]) - 1:
		wait += rng.randf_range(0.18, 0.7)
		_coming.append({"left": wait, "moment": moment})


## 후원이 들어왔다. gifts: 실제로 받은 것들
func donate(gifts: PackedStringArray) -> void:
	var known: Array = OWNERS.keys() + ELDERS
	var who: String = _pick("tip_regulars", known) if rng.randf() < 0.3 else _pick("crowd", CROWD)
	_card(who, _pick("tips", TIPS), " · ".join(gifts))


func gained(more: int) -> void:
	_card("", "명장면이 퍼지고 있습니다!", "시청자 +%d명" % more)


func _card(who: String, text: String, gift: String) -> void:
	cards.append({"who": who, "text": text, "gift": gift, "left": 3.2})
	# 밀리면 앞의 것을 얼른 넘긴다
	if cards.size() > 2:
		cards[0]["left"] = minf(cards[0]["left"], 0.4)


## 후원 알림의 자리. above는 오른쪽 위의 글(크레딧, 계약, 소생, 저주)이 끝나는 높이이고, 언제나 그 아래에 놓는다
static func card_rect(size: Vector2, wide: float, high: float, above: float, slide: float = 0.0) -> Rect2:
	return Rect2(size.x - wide - 24.0 + slide, maxf(96.0, above + 6.0), wide, high)


## 후원 알림: 오른쪽에서 밀려 들어와 잠깐 머문다. 위에서 내려오면 그 위의 글을 지나며 가린다
func _draw_card(hud: Hud, size: Vector2, above: float) -> void:
	var card: Dictionary = cards[0]
	var left: float = card["left"]
	var shade := minf(left * 3.0, 1.0)
	var slide := pow(1.0 - minf((3.2 - left) * 5.0, 1.0), 2.0) * 60.0
	var head: String = Words.josa("%s 님이 후원했습니다!" % card["who"]) if card["who"] != "" else card["text"]
	var strong := Chart.strong()
	var wide := maxf(strong.get_string_size(head, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x, strong.get_string_size(card["gift"], HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x)
	if card["who"] != "":
		wide = maxf(wide, hud.font.get_string_size(card["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x)
	wide += 74.0
	var high := 84.0 if card["who"] != "" else 62.0
	var rect := card_rect(size, wide, high, above, slide)
	hud._canvas.draw_rect(rect, Color(0.09, 0.07, 0.16, 0.9 * shade))
	hud._canvas.draw_rect(Rect2(rect.position, Vector2(5, high)), Color(1.0, 0.32, 0.3, shade))
	hud._canvas.draw_rect(rect, Color(1.0, 0.82, 0.4, 0.65 * shade), false, 1.5)
	var coin := rect.position + Vector2(32, high * 0.5)
	hud._canvas.draw_circle(coin, 15.0, Color(1.0, 0.78, 0.25, shade))
	Chart.star(hud._canvas, coin, 9.0)
	var x := rect.position.x + 58.0
	hud._canvas.draw_string(strong, Vector2(x, rect.position.y + 24), head, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(1.0, 0.9, 0.62, shade))
	hud._canvas.draw_string(strong, Vector2(x, rect.position.y + 50), card["gift"], HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(1, 1, 1, shade))
	if card["who"] != "":
		hud._canvas.draw_string(hud.font, Vector2(x, rect.position.y + 72), card["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.86, 0.86, 0.94, 0.95 * shade))


## 한 줄 올린다. 대개는 아무 시청자나 아무 말을 한다
func _post(moment: String) -> void:
	var line: Array
	if CHAT.has(moment) and rng.randf() < PAIRED:
		line = _pick(moment, CHAT[moment])
	else:
		var regulars: Array = OWNERS.keys() + ELDERS
		var who: String = _pick("regulars", regulars) if rng.randf() < 0.25 else _pick("crowd", CROWD)
		line = [who, _pick("talk:" + moment, TALK[moment])]
	feed.append({"who": line[0], "text": line[1], "left": 6.0, "age": 0.0})
	if feed.size() > ROWS:
		feed.pop_front()


func tick(delta: float, game: Game) -> void:
	_quiet = maxf(_quiet - delta, 0.0)
	caption_time = maxf(caption_time - delta, 0.0)
	if _later != "" and _quiet <= 0.0:
		var now := _later
		_later = ""
		say(now)
	for item in _coming.duplicate():
		item["left"] -= delta
		if item["left"] <= 0.0:
			_coming.erase(item)
			_post(item["moment"])
	for line in feed.duplicate():
		line["left"] -= delta
		line["age"] += delta
		if line["left"] <= 0.0:
			feed.erase(line)
	# 싸우는 동안에는 아무도 시키지 않아도 떠든다
	var fighting := game != null and not game.enemies.is_empty()
	var boss := fighting and game.enemies.any(func(e: Enemy) -> bool: return e.is_boss)
	if boss and not _boss_seen:
		say("boss")
	_boss_seen = boss
	viewers = lerpf(viewers, base * (1.0 + 0.05 * sin(_wave)), minf(delta * 1.5, 1.0))
	_wave += delta * rng.randf_range(0.2, 1.4)
	if not cards.is_empty():
		cards[0]["left"] -= delta
		if cards[0]["left"] <= 0.0:
			cards.pop_front()
	_chatter -= delta
	if _chatter <= 0.0:
		_chatter = rng.randf_range(1.3, 3.4) if fighting else rng.randf_range(4.0, 8.0)
		_post("talk")


## above: 오른쪽 위의 글이 끝나는 높이
func draw(hud: Hud, size: Vector2, chat: bool, above: float = 0.0) -> void:
	if not cards.is_empty():
		_draw_card(hud, size, above)
	if caption_time > 0.0:
		var wide := hud.font.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 28).x + 60.0
		var fade := minf(caption_time * 2.0, 1.0)
		var slide := (1.0 - minf((3.0 - caption_time) * 6.0, 1.0)) * 80.0
		var rect := Rect2(size.x * 0.5 - wide * 0.5 - slide, size.y - 226, wide, 48)
		hud._canvas.draw_rect(rect, Color(0.75, 0.08, 0.1, 0.92 * fade))
		hud._canvas.draw_rect(Rect2(rect.position + Vector2(0, 42), Vector2(wide, 6)), Color(1.0, 0.85, 0.3, fade))
		hud._canvas.draw_string(hud.font, rect.position + Vector2(30, 33), caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Color(1, 1, 1, fade))
	if not chat:
		return
	if feed.is_empty():
		return
	var low := size.y - 138.0
	var top := low - feed.size() * 23.0
	hud._canvas.draw_circle(Vector2(29, top - 5), 4.0, Color(1.0, 0.25, 0.25))
	hud._canvas.draw_string_outline(hud.font, Vector2(39, top), "생방송  %d명 시청 중" % int(viewers), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, 4, Color(0, 0, 0, 0.7))
	hud._canvas.draw_string(hud.font, Vector2(39, top), "생방송  %d명 시청 중" % int(viewers), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.85, 0.85, 0.9, 0.85))
	for i in feed.size():
		var line: Dictionary = feed[i]
		var fade: float = minf(line["left"], 1.0)
		# 새 채팅은 아래에서 밀고 올라온다
		var rise := (1.0 - minf(feed[-1]["age"] * 7.0, 1.0)) * 23.0
		var at := Vector2(24, low - (feed.size() - 1 - i) * 23.0 + rise)
		var who := "%s  " % line["who"]
		hud._canvas.draw_string_outline(hud.font, at, who + line["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, 5, Color(0, 0, 0, 0.8 * fade))
		hud._canvas.draw_string(hud.font, at, who, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(tone_of(line["who"]), fade))
		hud._canvas.draw_string(hud.font, at + Vector2(hud.font.get_string_size(who, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x, 0), line["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(1, 1, 1, fade))
