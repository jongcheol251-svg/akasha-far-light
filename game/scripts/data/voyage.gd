class_name Voyage
extends RefCounted
## 본편 '먼 빛' 10편. 탐사선에 돌아올 때 조건이 되면 한 편씩, 순서대로 나온다. 기획은 studio/design/story.md
## 대사는 모두 임시다. 인물의 소유자가 확인하기 전에는 확정이 아니다
## when: runs(탐사를 마친 수), reached(가 본 지역 0~4), source(빛의 근원을 만남), wins(이긴 수)
## pages: [인물, 표정, 말]. 인물이 ""이면 이야기꾼의 글. 브린·로빈·플로레인은 합류했을 때만 말한다

const LATE := ["bryn", "robin", "florain"]
const CHAPTERS := [
	{"name": "먼 빛", "when": {}, "last": "항로를 연다", "pages": [
		["", "", "아카샤 은하의 끝, 외우주에 없던 빛 하나가 떠올랐습니다. 지도에 실린 어느 별의 빛도 아닙니다.\n모험가 동맹은 조사할 사람을 찾았고, 당신의 모험단이 의뢰를 받았습니다."],
		["louis", "surprised", "저 빛 좀 보세요! 거리도 온도도 잴 때마다 달라요. 볼트, 너도 털이 곤두섰지?"],
		["sirius", "neutral", "동맹이 먼저 보낸 탐사대 셋은 아직 돌아오지 않았습니다 휴먼. 선금이 두둑한 이유입니다."],
		["baekha", "neutral", "곧장 갈 수는 없겠군요. 항로가 하룻밤 사이에도 뒤바뀝니다. 스타폴 시티부터 한 곳씩 이어 가야겠지요."],
		["boden", "broadcast_grin", "여러분, 은하 최초 공개입니다! 제목은 벌써 정했거든요. '먼 빛의 항로', 어떻습니까!"],
		["rubelia", "gentle_smile", "위험해지면 배가 바로 불러들일 거예요. 유물은 흩어져도, 보고 배운 건 남아요. 서두르지 않아도 괜찮아요."],
		["lisha", "determined", "그럼 제가 먼저 다녀올게요! 다 같이 가고, 다 같이 돌아오는 거예요. 약속이에요!"]]},
	{"name": "저마다 다른 빛", "when": {"runs": 1}, "last": "기억해 둔다", "pages": [
		["lisha", "concerned", "저기, 이상한 이야기인데요. 배로 불려 오기 직전에 빛 속에서 집이 보였어요. 아주 오래전에 살던 집이요."],
		["boden", "surprised", "잠깐만요, 집이요? 저는 제 방송국이 보였습니다! 사기당하기 전의, 그 넓은 스튜디오가요!"],
		["baekha", "neutral", "저는 산장의 마당이었습니다. 지금은 없는 곳이지요. 낙엽 쓰는 소리까지 들리더군요."],
		["sirius", "neutral", "기록 장치에는 아무것도 찍히지 않았습니다. 그런데 모두가 무언가를 보았습니다. 보는 사람에 따라 달라지는 빛입니다 휴먼."],
		["louis", "concerned", "저도 봤어요. …그 이야기는 나중에 할게요. 지금은 빛이 왜 그러는지 알아내는 게 먼저예요."],
		["rubelia", "neutral", "모두 가장 돌아가고 싶은 때를 본 거예요. 빛이 무엇을 바라는지는 아직 몰라요. 보이는 대로 믿지는 말아요."]]},
	{"name": "빛을 쫓는 사람들", "when": {"reached": 1}, "last": "뒤를 쫓는다", "pages": [
		["rubelia", "concerned", "오숀은 제 고향이에요. 저 바다가 이렇게 어두웠던 적은 없었어요."],
		["rubelia", "neutral", "섬을 차지한 건 요르문간드르 수색자예요. 예언된 멸망을 막겠다면서, 세상을 손에 쥐려는 사람들이죠."],
		["sirius", "neutral", "그들의 장비에서 외우주 좌표가 나왔습니다. 목적지가 우리와 같습니다. 경쟁자가 생겼습니다 휴먼."],
		["baekha", "neutral", "예언을 지우려고 과거로 가겠다는 것이군요. 물에 비친 달을 베려는 셈이지요."],
		["louis", "curious", "저 빛을 지나면 정말 과거로 갈 수 있을까요? 이론으로는… 아니, 아니에요. 먼저 확인할 게 있어요."],
		["rubelia", "gentle_smile", "저도 그 답이 궁금해요. 그래도 제 고향부터 지킬게요. 오닉스, 페블스, 앞장서 주렴."]]},
	{"name": "막힌 하늘길", "when": {"reached": 3}, "last": "길을 뚫는다", "pages": [
		["baekha", "neutral", "아키츠는 제가 어릴 때 지낸 곳입니다. 부양석이 나오기 전에는 별을 보는 것 말고 할 일이 없는 동네였지요."],
		["sirius", "neutral", "블러드팩 컴퍼니의 계약서를 입수했습니다. 의뢰인은 트라이퀘트러 순수 교단. 내용은 '외우주로 가는 길을 막을 것'입니다."],
		["boden", "broadcast_grin", "보십쇼, 용병들이 지키는 건 광산이 아니라 하늘길이었습니다! 배가 뜨는 방향마다 서 있었거든요. 광명회가 빛을 독차지하려는 겁니다!"],
		["lisha", "happy", "마지막 말만 빼면 맞는 것 같아요! 그런데 교단은 왜 길을 막을까요? 좋은 빛이면 같이 보면 되잖아요."],
		["baekha", "sly_smile", "붙잡는 사람이 곁에 있으면 돌아가기 어렵지요. 그러니 길부터 막는 겁니다. 후후…. 우리는 붙잡는 쪽이 되겠군요."],
		["louis", "concerned", "빛도 커졌어요. 잴 때마다 달랐는데, 커졌다는 것만은 이제 확실해요."]]},
	{"name": "끊기는 목소리", "when": {"reached": 4}, "last": "귀를 기울인다", "pages": [
		["", "", "외우주에 가까워지자 통신에 잡음이 섞이기 시작했습니다. 빛이 밝아질수록 목소리는 멀어집니다."],
		["louis", "concerned", "반전 물질이 되돌아갈 때 나오는 전자기 펄스예요. 이만한 양이면… 저 안에서 무언가가 계속 반전 물질로 바뀌고 있다는 뜻이에요."],
		["rubelia", "neutral", "교단 사람들은 반전 세계로 돌아가면 구원받는다고 믿어요. 저 빛이 그 문이라고 생각하겠죠."],
		["sirius", "neutral", "교단의 천사는 사람이 아닙니다. 빛을 본떠 만든 것입니다. 망설일 필요는 없습니다 휴먼."],
		["boden", "broadcast_grin", "음성이 끊기면 자막으로 가겠습니다, 여러분. 방송은 멈추지 않습니다!"],
		["lisha", "happy", "통신이 끊겨도 괜찮아요. 돌아오는 길은 다 외워 뒀거든요! 그러니까 배에서 기다려 주세요."]]},
	{"name": "이름을 부르는 빛", "when": {"source": 1}, "last": "다시 찾아간다", "pages": [
		["", "", "빛의 근원에는 사람의 모습을 한 것이 서 있었습니다. 여러 사람의 목소리가 한꺼번에 말했습니다.\n돌아가자, 라고."],
		["lisha", "sad", "그 빛이 제 이름을 불렀어요. 아는 목소리였는데… 한 사람의 목소리가 아니었어요."],
		["sirius", "concerned", "음성을 분석했습니다. 서로 다른 목소리가 사백이 넘습니다. 그중 셋은 먼저 떠난 탐사대의 대장들입니다."],
		["louis", "sad", "그럼 사라진 게 아니라 저 안에 있는 거예요. 전부 다…."],
		["rubelia", "concerned", "우리를 해치려는 마음은 느껴지지 않았어요. 돌아가고 싶은 마음밖에 없는 거예요. 그래서 더 위험하고요."],
		["baekha", "neutral", "강하더군요. 지키려는 것이 있는 자의 검이었습니다. 다음에는 베는 것 말고 듣는 준비도 하고 가야겠지요."]]},
	{"name": "멀리서 온 빛", "when": {"wins": 1}, "last": "다른 방법을 찾는다", "pages": [
		["louis", "surprised", "알아냈어요! 저 빛은 별이 아니라 연결 지대예요. 우리 세계와 반전 세계가 맞닿은 곳, 그것도 사람의 마음으로 열린 곳이요."],
		["rubelia", "neutral", "돌아가고 싶다는 마음이 하나씩 모여서 저만큼 커진 거예요. 은하 곳곳에서, 아주 오랫동안."],
		["louis", "concerned", "그런데 빛 속에서 과거를 바꾸려 하면, 바꾸려던 사람이 통째로 반전 물질이 돼요. 그렇게 또 빛이 되는 거고요."],
		["sirius", "neutral", "빛이 커지면 더 많은 사람이 봅니다. 더 많은 사람이 들어갑니다. 이자가 이자를 낳는 구조입니다 휴먼."],
		["boden", "sad", "…여러분, 이건 진짜 특종인데 말입니다. 속보로 내보내면 그걸 보고 찾아갈 분이 있습니다. 이 영상은 아직 안 올리겠습니다."],
		["lisha", "determined", "분명히 이겼는데도 다시 켜졌어요. 그럼 힘으로 끄는 건 답이 아니네요. 다른 방법을 찾아봐요, 같이요."]]},
	{"name": "돌아가지 않은 이유", "when": {"wins": 1}, "last": "고개를 끄덕인다", "pages": [
		["sirius", "sad", "직원들이 살아 있던 날이 보였습니다. 문은 열려 있었습니다. 들어갈 확률을 계산하다가… 멈췄습니다."],
		["sirius", "neutral", "제가 그날로 사라지면, 그들이 여기까지 데려다준 저도 없어집니다. 받아들일 수 없는 손실입니다 휴먼."],
		["baekha", "neutral", "저도 산장의 마당을 보고 왔습니다. 스승님께서 빗자루를 들고 계시더군요. 인사만 드리고 나왔습니다. 꼭 한 번 하고 싶던 인사였지요."],
		["lisha", "sad", "저는 예전에 살던 곳이 보였어요. 그리웠어요, 정말로. 그래도 지금 저를 기다리는 사람은 여기 있잖아요."],
		["rubelia", "gentle_smile", "저도 같은 곳을 봤어요, 리샤. 혼자 기억하는 게 아니라서 다행이에요."],
		["louis", "sad", "…구하지 못한 사람들이 웃고 있었어요. 볼트가 소매를 물지 않았으면, 한 발 더 갔을 거예요."],
		["boden", "happy", "저는 속기 전날이 보였습니다. 말려 주고 싶더군요. 그런데 그날 안 속았으면 여러분을 못 만났습니다! 이거 손해입니까, 이득입니까?"],
		["bryn", "sad", "보랏빛 하늘이었습니다. 찾던 곳이지요. 하지만 바람이 불지 않더군요. 제가 꾼 꿈보다도 비어 있었습니다."],
		["robin", "neutral", "함께 자란 애들이 보였어. 그때 그대로. …그 애들은 이미 거기 없어. 다들 자기 길을 갔으니까."],
		["florain", "sad", "엄마 부엌 냄새가 났어. 근데 맛이 안 나더라. 맛도 못 보는 부엌이 무슨 소용이야."]]},
	{"name": "대답", "when": {"wins": 2}, "last": "한 번 더 간다", "pages": [
		["louis", "curious", "이번에 가까이 가서 확실해졌어요. 빛은 힘으로 꺼지지 않아요. 그런데 우리가 말을 걸 때마다 조금씩 조용해졌어요."],
		["rubelia", "neutral", "돌아가자는 말에 아무도 대답해 주지 않았던 거예요. 다들 따라 들어가거나, 도망치기만 했으니까요."],
		["baekha", "sly_smile", "그렇다면 할 일은 하나군요. 이기고, 곁에 남아서, 대답하는 것. 후후…. 어려운 쪽이 더 마음에 듭니다."],
		["sirius", "neutral", "필요한 것을 정리했습니다. 잡음을 뚫을 중계기 하나, 그리고 전원의 목소리입니다. 비용은 제가 부담합니다 휴먼."],
		["boden", "surprised", "시리우스 씨가 돈을 낸다고요? 여러분, 이게 오늘의 진짜 특종입니다!"],
		["lisha", "determined", "한 번만 더 가요. 이번에는 싸우러 가는 게 아니라, 대답해 주러 가는 거예요."]]},
	{"name": "먼 빛의 항로", "when": {"wins": 3}, "last": "다음 항로를 연다", "pages": [
		["", "", "빛의 근원이 무릎을 꿇었습니다. 이번에는 아무도 물러서지 않았습니다.\n탐사선의 중계기가 켜지고, 빛 속으로 목소리가 하나씩 건너갑니다."],
		["rubelia", "gentle_smile", "그리운 마음은 잘못이 아니에요. 내려놓지 않아도 괜찮아요. 안은 채로도 걸을 수 있어요."],
		["sirius", "neutral", "당신들의 이름을 장부에 적었습니다. 금액은 없습니다. 잊지 않기 위한 장부입니다."],
		["baekha", "neutral", "좋은 승부였습니다. 이제 검을 내려놓으셔도 됩니다. 남은 길은 저희가 걷겠습니다."],
		["louis", "curious", "여러분이 남긴 기록은 제가 전부 옮겨 적을게요. 다음 사람이 이어서 읽을 수 있게요. 볼트, 도와줄 거지?"],
		["boden", "concerned", "여러분의 이야기는 제가 전하겠습니다. 구독자는 서른일곱 분이지만, 한 분도 흘려듣지 않으실 겁니다."],
		["bryn", "neutral", "값은 이미 치르셨습니다. 더 내실 것은 없습니다. …이제, 쉬시지요."],
		["robin", "neutral", "나가는 길은 표시해 뒀어. 서두를 필요 없어. 기다릴 테니까."],
		["florain", "huffy", "배고프지? 넉넉하게 했으니까 와서 먹어. …식기 전에."],
		["lisha", "sad", "돌아갈 수 없는 날이 있다는 거, 저도 알아요. 그래도 그날이 있어서 지금의 제가 있어요. 잊지 않을게요. 꼭이요."],
		["", "", "빛은 꺼지지 않았습니다. 다만 조금 작아지고, 따뜻해졌습니다.\n이제 그 안에서 들리는 말은 '돌아가자'가 아닙니다. '다녀오세요'입니다."],
		["", "", "멀리서 온 빛은 언제나 지나간 날의 모습입니다. 길을 비추어 줄 수는 있지만, 그 안에서 살 수는 없습니다.\n모험단은 빛을 등지고 다음 항로를 엽니다."],
		["lisha", "happy", "자, 이번에는 어디부터 갈까요? 아직 안 가 본 별이 이렇게나 많잖아요!"]]},
]


## 지금까지 본 편의 수
static func seen(save: Save) -> int:
	return int(save.data["voyage"]["seen"])


static func ended(save: Save) -> bool:
	return seen(save) >= CHAPTERS.size()


## 탐사를 마칠 때마다 어디까지 가 보았는지 적는다
static func note(save: Save, region: int, source: bool) -> void:
	var data: Dictionary = save.data["voyage"]
	data["reached"] = maxi(int(data["reached"]), region)
	if source:
		data["source"] = 1


static func ready(save: Save) -> bool:
	if ended(save):
		return false
	var now := {"runs": int(save.data["stats"]["runs"]), "wins": int(save.data["stats"]["wins"]), "reached": int(save.data["voyage"]["reached"]), "source": int(save.data["voyage"]["source"])}
	# 이 기능이 생기기 전에 이긴 기록
	if now["wins"] > 0:
		now["reached"] = Regions.LAST
		now["source"] = 1
	var when: Dictionary = CHAPTERS[seen(save)]["when"]
	for key: String in when:
		if now[key] < when[key]:
			return false
	return true


## 지금 말할 수 있는 사람의 쪽만
static func pages(save: Save, index: int) -> Array:
	return CHAPTERS[index]["pages"].filter(func(page: Array) -> bool: return not page[0] in LATE or Companions.joined(save, page[0]))


## 한 편을 보여 준다. 끝까지 보거나 건너뛰면 then을 부른다
static func play(save: Save, index: int, asker: Callable, then: Callable, at: int = 0) -> void:
	var list := pages(save, index)
	var page: Array = list[at]
	var last := at == list.size() - 1
	var request := {"title": CHAPTERS[index]["name"], "body": page[2], "guard": 0.15, "options": [{"title": CHAPTERS[index]["last"] if last else "계속"}],
		"on_pick": func(_i: int) -> void:
			if last:
				then.call()
			else:
				play(save, index, asker, then, at + 1)}
	if page[0] != "":
		request.merge({"who": page[0], "mood": page[1], "title": Texts.NAMES[page[0]]}, true)
	if not last:
		request["cancel"] = "건너뛰기"
		request["on_cancel"] = then
	asker.call(request)
