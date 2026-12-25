class_name Texts
extends RefCounted
## 대사. 인물의 소유자가 있으므로 모두 임시이며 확정 대사가 아니다. '(임시)'는 확인받지 않았다는 표시로 자료에만 두고, 화면에서는 Screen.add_label이 뺀다.

const NAMES := {"lisha": "리샤", "boden": "보든", "baekha": "백하", "sirius": "시리우스", "rubelia": "루벨리아", "louis": "루이", "trader": "흑령회 상인", "bryn": "브린",
	"robin": "로빈", "florain": "플로레인"}

## when: first(첫 귀환), won(승리), lost_0~lost_3(그 지역에서 쓰러짐)
const LINES := [
	{"who": "lisha", "when": "first", "mood": "happy", "text": "(임시) 다녀왔어요! 생각보다 멀리 갔죠? 다음엔 더 갈 수 있어요."},
	{"who": "lisha", "when": "won", "mood": "happy", "text": "(임시) 해냈네요! 오늘은 다 같이 맛있는 거 먹어요!"},
	{"who": "lisha", "when": "lost_0", "mood": "concerned", "text": "(임시) 죄송해요, 도시에서 막혔네요. 다음에는 좀 더 잘해 볼게요!"},
	{"who": "lisha", "when": "lost_1", "mood": "surprised", "text": "(임시) 물속에서 튀어나올 줄은 몰랐어요. 다음엔 머리부터 노려 볼게요."},
	{"who": "lisha", "when": "lost_2", "mood": "determined", "text": "(임시) 둘이 호흡이 정말 잘 맞더라고요. 우리도 지지 말아요!"},
	{"who": "lisha", "when": "lost_3", "mood": "determined", "text": "(임시) 정말 조금 남았었는데! 다음엔 꼭 끝까지 가요."},
	{"who": "boden", "when": "first", "mood": "broadcast_grin", "text": "(임시) 여러분, 생환 특집입니다! 이 얼굴 이거, 뭔가 보고 온 얼굴이거든요?"},
	{"who": "boden", "when": "won", "mood": "happy", "text": "(임시) 이야, 이건 다시 봐도 명장면이겠는데요? 구독자 여러분, 서른일곱 분 모두 보셨습니까!"},
	{"who": "boden", "when": "lost_0", "mood": "concerned", "text": "(임시) 보십쇼. 그 기체, 돌진하기 직전에 꼭 멈칫합니다. 광명회가 급하게 만든 거죠. 확실합니다."},
	{"who": "boden", "when": "lost_1", "mood": "surprised", "text": "(임시) 이거 보이십니까? 머리가 나오면 몸통이 숨습니다. 숨는 데는 다 이유가 있는 겁니다, 여러분!"},
	{"who": "boden", "when": "lost_2", "mood": "broadcast_grin", "text": "(임시) 창이 물러나면 도끼가 옵니다. 순서가 있어요! 대본이 있다는 뜻이죠. 누가 썼을까요?"},
	{"who": "boden", "when": "lost_3", "mood": "sad", "text": "(임시) 방송 사고라니… 쯧, 오늘은 여기까지! 그 빛의 정체, 다음 편에서 제대로 보여드리죠."},
	{"who": "baekha", "when": "first", "mood": "neutral", "text": "(임시) 무사히 돌아오셨군요. 이번에는 어떤 것들을 만나셨는지 궁금하군요."},
	{"who": "baekha", "when": "won", "mood": "sly_smile", "text": "(임시) 끝까지 다녀오셨군요. 후후…. 그 싸움, 저도 곁에서 보고 싶었습니다."},
	{"who": "baekha", "when": "lost_0", "mood": "neutral", "text": "(임시) 강습 기체는 돌진 뒤에 출력이 떨어지더군요. 그 틈이면 충분하지요."},
	{"who": "baekha", "when": "lost_1", "mood": "happy", "text": "(임시) 머리마다 움직임이 다르더군요. 제법 흥미로운 상대였습니다."},
	{"who": "baekha", "when": "lost_2", "mood": "sly_smile", "text": "(임시) 창과 도끼의 합이 훌륭하더군요. 후후…. 다음에는 제가 먼저 겨뤄 보고 싶습니다."},
	{"who": "baekha", "when": "lost_3", "mood": "concerned", "text": "(임시) 그만한 상대는 드물지요. 아직 배울 것이 남았다는 뜻이기도 합니다."},
	{"who": "sirius", "when": "first", "mood": "neutral", "text": "(임시) 귀환을 확인했습니다 휴먼. 수리 도구는 저쪽에 준비해 두었습니다."},
	{"who": "sirius", "when": "won", "mood": "surprised", "text": "(임시) 투자 대비 양호한 성과입니다. …예상보다 훨씬 양호합니다 휴먼."},
	{"who": "sirius", "when": "lost_0", "mood": "neutral", "text": "(임시) 강습 기체의 돌진은 직선입니다. 측면 회피의 성공률이 가장 높습니다."},
	{"who": "sirius", "when": "lost_1", "mood": "concerned", "text": "(임시) 물가에서는 기동력이 떨어집니다. 위치부터 바꾸십시오 휴먼."},
	{"who": "sirius", "when": "lost_2", "mood": "sales_pitch", "text": "(임시) 적이 둘이면 하나씩 처리하는 것이 효율적입니다. 도끼를 먼저 권합니다."},
	{"who": "sirius", "when": "lost_3", "mood": "neutral", "text": "(임시) 손실은 확정되었습니다. 그러나 다음 승산은 올랐습니다. 복구를 돕겠습니다 휴먼."},
	{"who": "rubelia", "when": "first", "mood": "concerned", "text": "(임시) 어서 와요. 다친 곳부터 볼게요. 오닉스, 수건을 가져오렴."},
	{"who": "rubelia", "when": "won", "mood": "happy", "text": "(임시) 모두 무사해서 다행이에요. 오늘은 푹 쉬어요."},
	{"who": "rubelia", "when": "lost_0", "mood": "gentle_smile", "text": "(임시) 괜찮아요. 도시의 소리에 익숙해지면 움직임도 더 잘 보일 거예요."},
	{"who": "rubelia", "when": "lost_1", "mood": "neutral", "text": "(임시) 머리가 나올 때마다 물결이 먼저 일어요. 오닉스가 알려 줬어요."},
	{"who": "rubelia", "when": "lost_2", "mood": "neutral", "text": "(임시) 두 사람의 움직임에 일정한 순서가 있는 것 같아요. 하나씩 살펴봐요."},
	{"who": "rubelia", "when": "lost_3", "mood": "gentle_smile", "text": "(임시) 거기까지 간 것만으로도 큰 걸음이에요. 페블스, 자리를 좀 비켜 주렴. 쉬어야 한단다."},
	{"who": "louis", "when": "first", "mood": "curious", "text": "(임시) 돌아오셨네요! 방패 좀 봐도 돼요? 볼트, 너도 궁금했지?"},
	{"who": "louis", "when": "won", "mood": "happy", "text": "(임시) 해냈어요! 거봐, 볼트. 모든 톱니바퀴는 맞물리는 법이야!"},
	{"who": "louis", "when": "lost_0", "mood": "concerned", "text": "(임시) 음, 어디서부터 잘못됐을까요? 돌진 간격부터 다시 점검해 봐요."},
	{"who": "louis", "when": "lost_1", "mood": "surprised", "text": "(임시) 젖은 상태에서는 번개가 훨씬 잘 퍼져요. 꼭 조심하세요! 볼트, 너도야."},
	{"who": "louis", "when": "lost_2", "mood": "curious", "text": "(임시) 도끼 쪽은 돌진하면 바로 못 멈추더라고요. 관성을 이용해 보면 어때요?"},
	{"who": "louis", "when": "lost_3", "mood": "concerned", "text": "(임시) 그 빛, 지금까지 본 어떤 유물과도 달라요. …조심해야 해요. 측정 장치를 서둘러 볼게요."},
	{"who": "trader", "when": "first", "text": "(임시) 돌아온 손님은 언제나 환영입니다. 가격은 그대로입니다."},
	{"who": "trader", "when": "won", "text": "(임시) 끝까지 가신 손님이라니. 외상 한도를 올려 드려야겠군요."},
	{"who": "trader", "when": "lost_0", "text": "(임시) 도시락을 사 가셨으면 결과가 달랐을지도요."},
	{"who": "trader", "when": "lost_1", "text": "(임시) 물가용 장비가 입고됐습니다. 효과는 장담 못 합니다."},
	{"who": "trader", "when": "lost_2", "text": "(임시) 두 분 상대 요금은 따로 받지 않습니다."},
	{"who": "trader", "when": "lost_3", "text": "(임시) 마지막 상점의 물건, 다음엔 꼭 보고 가시지요."},
	{"who": "bryn", "when": "first", "mood": "offer", "text": "(임시) 돌아오셨군요. 열매는 여기 있습니다. 드실지는 당신이 정하실 일이고요."},
	{"who": "bryn", "when": "won", "mood": "happy", "text": "(임시) 대가를 치르고도 끝까지 가셨군요. 값을 너무 싸게 불렀나 봅니다."},
	{"who": "bryn", "when": "lost_0", "mood": "neutral", "text": "(임시) 정원까지 오지 못하셨군요. 기다렸다는 뜻은 아닙니다."},
	{"who": "bryn", "when": "lost_1", "mood": "concerned", "text": "(임시) 화연성에는 바다가 없었습니다. 있었다면 누군가 팔았겠지요. 다음에는 숨을 아끼십시오."},
	{"who": "bryn", "when": "lost_2", "mood": "offer", "text": "(임시) 대가가 비쌌습니까? 다음에는 거절하셔도 됩니다. 저는 권할 뿐이지요."},
	{"who": "bryn", "when": "lost_3", "mood": "sad", "text": "(임시) 그 빛은 보랏빛이었습니까? …아닙니다. 잊어 주십시오."},
]

## 선물을 받을 때
const THANKS := {
	"boden": "(임시) 여러분, 보십쇼! 원두입니다! 협찬 아니고 진짜 선물이에요!",
	"baekha": "(임시) 귀한 것을 받았군요. 향이 좋습니다. 답례로 이걸 받아 주시지요.",
	"sirius": "(임시) 뇌물은… 아니군요. 감사합니다 휴먼. 이쪽이 도움이 될 겁니다.",
	"rubelia": "(임시) 고마워요. 잘 마실게요. 이건 제 마음이에요.",
	"louis": "(임시) 와, 원두다! 고마워요! 볼트, 이건 배터리 아니야. 아, 대신 이거 써 보세요!",
	"bryn": "(임시) 대가는요? …없습니까. 이런 경우에는, 뭐라고 해야 합니까.",
	"trader": "(임시) 손님이 주시는 건 처음이군요. 덤을 드리지요.",
}


const THANKS_MOODS := {"boden": "happy", "baekha": "happy", "sirius": "surprised", "rubelia": "gentle_smile", "louis": "happy", "bryn": "surprised"}


## 시리우스의 외상 설명. 둘째 쪽의 빈칸은 갚을 비율(%), 셋째 쪽의 빈칸은 갚는 지역
const LOAN := ["(임시) 자금이 부족합니까? 시리우스 론을 이용해 보십시오 휴먼. 조건은 세 가지입니다.",
	"(임시) 첫째, 당장 크레딧이 모자라도 상품 하나를 외상으로 가져갈 수 있습니다. 갚을 금액은 가격의 %d%%입니다.",
	"(임시) 둘째, %s의 보스를 쓰러뜨릴 때까지 크레딧을 모으십시오. 충분하다면 그 자리에서 자동으로 지불됩니다.",
	"(임시) 셋째, 모자라다면 가장 최근에 얻은 유물 하나를 대신 받아 갑니다. 그 경우 크레딧은 받지 않습니다.",
	"(임시) 숨은 조건은 없습니다. 감당할 수 있는 만큼만 빌리십시오 휴먼."]
const LOAN_MOODS := ["sales_pitch", "neutral", "neutral", "concerned", "happy"]


## 호감도가 가득 찬 뒤의 합류 이야기. 인물의 소유자가 확인하기 전까지는 짧은 임시 글이다
const JOIN := {
	"sirius": ["(임시) 의뢰서를 확인했습니다 휴먼. 거래 기록도 양호합니다. 답하기 전에 보여 드릴 장부가 있습니다.",
		"(임시) 직원들의 이름입니다. 이 장부에 금액은 없습니다. 저는 이 사람들을… 잊지 않으려고 적었습니다.",
		"(임시) 합류하면 승산이 오릅니다. 그것이 첫 번째 이유입니다. 두 번째 이유는 말로 하기 어렵군요. 함께 가겠습니다 휴먼."],
	"bryn": ["(임시) 의뢰서라. 보통은 제가 내밀고, 상대가 받아먹지요. 순서가 바뀌니 낯설군요.",
		"(임시) 첫 계약자는 가론이라고 했습니다. 좋은 거래였습니다. 그런데 이름이 아직 잊히지 않습니다. 손해를 본 쪽은 누구였을까요.",
		"(임시) 이번에는 열매가 없습니다. 조건도 없고요. 보랏빛 하늘을 찾을 때까지… 같이, 가도 되겠습니까."],
}
const JOIN_MOODS := {"sirius": ["neutral", "sad", "happy"], "bryn": ["surprised", "sad", "happy"]}


## 판이 끝날 때의 도움말. 멈춘 지역의 것을 판마다 하나씩 돌아가며 보여 준다
static func tip(save: Save, region: int) -> String:
	var tips: Array = Regions.ALL[region]["tips"]
	return tips[posmod(int(save.data["stats"]["runs"]) - 1, tips.size())]


static func find(who: String, when: String) -> Dictionary:
	for line: Dictionary in LINES:
		if line["who"] == who and line["when"] == when:
			return line
	return {}


static func pick(who: String, when: String) -> String:
	return find(who, when).get("text", "")


## 저장된 지난 판을 보고 상황을 고른다
static func situation(stats: Dictionary) -> String:
	if int(stats.get("runs", 0)) <= 1 and not stats.get("last", {}).get("won", false):
		return "first"
	var last: Dictionary = stats.get("last", {})
	return "won" if last.get("won", false) else "lost_%d" % clampi(int(last.get("region", 0)), 0, 3)


static func pick_for(save: Save, who: String) -> String:
	return pick(who, situation(save.data["stats"]))


static func mood_for(save: Save, who: String) -> String:
	return find(who, situation(save.data["stats"])).get("mood", "neutral")


## 여러 쪽짜리 이야기를 말하는 화면의 요청. 마지막 쪽을 넘기면 then을 부른다. skip이면 Esc로 끝까지 넘길 수 있다
static func pages(who: String, texts: Array, moods: Array, then: Callable, asker: Callable, last_word: String = "알겠다", skip: bool = false, page: int = 0) -> void:
	var last := page == texts.size() - 1
	var request := {"title": NAMES[who], "who": who, "mood": moods[page] if page < moods.size() else "neutral", "body": texts[page], "guard": 0.15,
		"options": [{"title": last_word if last else "계속"}], "on_pick": func(_i: int) -> void:
			if last:
				then.call()
			else:
				pages(who, texts, moods, then, asker, last_word, skip, page + 1)}
	if skip and not last:
		request["cancel"] = "건너뛰기"
		request["on_cancel"] = then
	asker.call(request)
