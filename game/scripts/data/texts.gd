class_name Texts
extends RefCounted
## 대사. 인물의 소유자가 있으므로 모두 임시이며 확정 대사가 아니다. '(임시)'는 확인받지 않았다는 표시로 자료에만 두고, 화면에서는 Screen.add_label이 뺀다.

const NAMES := {"lisha": "리샤", "boden": "보든", "baekha": "백하", "sirius": "시리우스", "rubelia": "루벨리아", "louis": "루이", "trader": "흑령회 상인", "bryn": "브린",
	"robin": "로빈", "florain": "플로레인", "cheshire": "체셔", "iskazena": "이스카제나"}

## when: first(첫 귀환), won(승리), lost_0~lost_4(그 지역에서 쓰러짐)
const LINES := [
	{"who": "lisha", "when": "first", "mood": "happy", "text": "(임시) 다녀왔어요! 생각보다 멀리 갔죠? 다음엔 더 갈 수 있어요."},
	{"who": "lisha", "when": "won", "mood": "happy", "text": "(임시) 해냈네요! 오늘은 다 같이 맛있는 거 먹어요!"},
	{"who": "lisha", "when": "lost_0", "mood": "concerned", "text": "(임시) 죄송해요, 도시에서 막혔네요. 다음에는 좀 더 잘해 볼게요!"},
	{"who": "lisha", "when": "lost_1", "mood": "surprised", "text": "(임시) 물속에서 튀어나올 줄은 몰랐어요. 다음엔 머리부터 노려 볼게요."},
	{"who": "lisha", "when": "lost_2", "mood": "concerned", "text": "(임시) 꽃이 소리를 지를 줄은 몰랐어요. 다음엔 적을 꽃 옆으로 데려가 볼게요!"},
	{"who": "lisha", "when": "lost_3", "mood": "determined", "text": "(임시) 둘이 호흡이 정말 잘 맞더라고요. 우리도 지지 말아요!"},
	{"who": "lisha", "when": "lost_4", "mood": "determined", "text": "(임시) 아, 정말 조금밖에 안 남았었는데! 다음엔 꼭 끝까지 가요."},
	{"who": "lisha", "when": "home", "mood": "happy", "text": "(임시) 다녀왔어요! 오늘은 여기까지 하고, 다음엔 더 멀리 가 봐요!"},
	{"who": "boden", "when": "first", "mood": "broadcast_grin", "text": "(임시) 여러분, 생환 특집입니다! 이 얼굴 이거, 뭔가 보고 온 얼굴이거든요?"},
	{"who": "boden", "when": "won", "mood": "happy", "text": "(임시) 이야, 이건 다시 봐도 명장면이겠는데요? 구독자 여러분, 서른일곱 분 모두 보셨습니까!"},
	{"who": "boden", "when": "lost_0", "mood": "concerned", "text": "(임시) 보십쇼. 그 기체, 돌진하기 직전에 꼭 멈칫합니다. 광명회가 급하게 만든 거죠. 확실합니다."},
	{"who": "boden", "when": "lost_1", "mood": "surprised", "text": "(임시) 이거 보이십니까? 머리가 나오면 몸통이 숨습니다. 숨는 데는 다 이유가 있는 겁니다, 여러분!"},
	{"who": "boden", "when": "lost_2", "mood": "surprised", "text": "(임시) 들으셨습니까? 꽃이 비명을 지릅니다! 누가 왜 심었을까요? 제보 기다리겠습니다, 여러분!"},
	{"who": "boden", "when": "lost_3", "mood": "broadcast_grin", "text": "(임시) 창이 물러나면 도끼가 옵니다. 순서가 있어요! 대본이 있다는 뜻이죠. 누가 썼을까요?"},
	{"who": "boden", "when": "lost_4", "mood": "sad", "text": "(임시) 방송 사고라니… 쯧, 오늘은 여기까지! 그 빛의 정체, 다음 편에서 제대로 보여드리죠."},
	{"who": "boden", "when": "home", "mood": "broadcast_grin", "text": "(임시) 스스로 돌아오셨다고요? 여러분, 이건 후퇴가 아닙니다. 다음 편 예고입니다!"},
	{"who": "baekha", "when": "first", "mood": "neutral", "text": "(임시) 무사히 돌아오셨군요. 이번에는 어떤 것들을 만나셨습니까?"},
	{"who": "baekha", "when": "won", "mood": "sly_smile", "text": "(임시) 끝까지 다녀오셨군요. 후후…. 그 싸움, 저도 곁에서 보고 싶었습니다."},
	{"who": "baekha", "when": "lost_0", "mood": "neutral", "text": "(임시) 강습 기체는 돌진 뒤에 출력이 떨어지더군요. 그 틈이면 충분하지요."},
	{"who": "baekha", "when": "lost_1", "mood": "happy", "text": "(임시) 머리마다 움직임이 다르더군요. 제법 흥미로운 상대였습니다."},
	{"who": "baekha", "when": "lost_2", "mood": "happy", "text": "(임시) 숲이 통째로 덤비더군요. 그래도 뿌리가 솟기 전에는 땅이 먼저 알려 줍니다."},
	{"who": "baekha", "when": "lost_3", "mood": "sly_smile", "text": "(임시) 창과 도끼의 합이 훌륭하더군요. 후후…. 다음에는 제가 먼저 겨뤄 보고 싶습니다."},
	{"who": "baekha", "when": "lost_4", "mood": "concerned", "text": "(임시) 그만한 상대는 드물지요. 저도 이길 방법을 궁리해 두겠습니다."},
	{"who": "baekha", "when": "home", "mood": "neutral", "text": "(임시) 물러설 때를 아는 것도 실력이지요. 장비를 살펴 두겠습니다."},
	{"who": "sirius", "when": "first", "mood": "neutral", "text": "(임시) 귀환을 확인했습니다 휴먼. 수리 도구는 저쪽에 준비해 두었습니다."},
	{"who": "sirius", "when": "won", "mood": "surprised", "text": "(임시) 투자 대비 양호한 성과입니다. …예상보다 훨씬 양호합니다 휴먼."},
	{"who": "sirius", "when": "lost_0", "mood": "neutral", "text": "(임시) 강습 기체의 돌진은 직선입니다. 측면 회피의 성공률이 가장 높습니다."},
	{"who": "sirius", "when": "lost_1", "mood": "concerned", "text": "(임시) 물가에서는 기동력이 떨어집니다. 위치부터 바꾸십시오 휴먼."},
	{"who": "sirius", "when": "lost_2", "mood": "neutral", "text": "(임시) 자귀뿌리는 쓰러진 뒤에 터집니다. 처치와 동시에 이탈하십시오 휴먼."},
	{"who": "sirius", "when": "lost_3", "mood": "sales_pitch", "text": "(임시) 적이 둘이면 하나씩 처리하는 것이 효율적입니다. 도끼를 먼저 권합니다."},
	{"who": "sirius", "when": "lost_4", "mood": "neutral", "text": "(임시) 손실은 확정되었습니다. 그러나 다음 승산은 올랐습니다. 복구를 돕겠습니다 휴먼."},
	{"who": "sirius", "when": "home", "mood": "neutral", "text": "(임시) 조기 정산입니까? 손실을 줄인 합리적인 판단입니다 휴먼."},
	{"who": "rubelia", "when": "first", "mood": "concerned", "text": "(임시) 어서 와요. 다친 곳부터 볼게요. 오닉스, 수건을 가져오렴."},
	{"who": "rubelia", "when": "won", "mood": "happy", "text": "(임시) 모두 무사해서 다행이에요. 오늘은 푹 쉬어요."},
	{"who": "rubelia", "when": "lost_0", "mood": "gentle_smile", "text": "(임시) 괜찮아요. 도시의 소리에 익숙해지면 움직임도 더 잘 보일 거예요."},
	{"who": "rubelia", "when": "lost_1", "mood": "neutral", "text": "(임시) 머리가 나올 때마다 물결이 먼저 일어요. 오닉스가 알려 줬어요."},
	{"who": "rubelia", "when": "lost_2", "mood": "gentle_smile", "text": "(임시) 그 숲은 오래 아팠던 것 같아요. 묘목이 다 자라기 전에 먼저 베어 주세요."},
	{"who": "rubelia", "when": "lost_3", "mood": "neutral", "text": "(임시) 두 사람의 움직임에 일정한 순서가 있는 것 같아요. 하나씩 살펴봐요."},
	{"who": "rubelia", "when": "lost_4", "mood": "gentle_smile", "text": "(임시) 거기까지 간 것만으로도 대단해요. 페블스, 자리를 좀 비켜 주렴. 쉬어야 한단다."},
	{"who": "rubelia", "when": "home", "mood": "gentle_smile", "text": "(임시) 무사히 돌아오셨네요. 급할 것 없으니 좀 쉬었다 가요."},
	{"who": "louis", "when": "first", "mood": "curious", "text": "(임시) 돌아오셨네요! 방패 좀 봐도 돼요? 볼트, 너도 궁금했지?"},
	{"who": "louis", "when": "won", "mood": "happy", "text": "(임시) 해냈어요! 거봐, 볼트. 모든 톱니바퀴는 맞물리는 법이야!"},
	{"who": "louis", "when": "lost_0", "mood": "concerned", "text": "(임시) 음, 어디서부터 잘못됐을까요? 돌진 간격부터 다시 점검해 봐요."},
	{"who": "louis", "when": "lost_1", "mood": "surprised", "text": "(임시) 젖은 상태에서는 번개가 훨씬 잘 퍼져요. 꼭 조심하세요! 볼트, 너도야."},
	{"who": "louis", "when": "lost_2", "mood": "curious", "text": "(임시) 비명꽃은 누가 다가가도 똑같이 반응해요. 적이 먼저 밟게 하면 어떨까요?"},
	{"who": "louis", "when": "lost_3", "mood": "curious", "text": "(임시) 도끼 쪽은 돌진하면 바로 못 멈추더라고요. 관성을 이용해 보면 어때요?"},
	{"who": "louis", "when": "lost_4", "mood": "concerned", "text": "(임시) 그 빛, 지금까지 본 어떤 유물과도 달라요. …조심해야 해요. 측정 장치를 서둘러 만들어 볼게요."},
	{"who": "louis", "when": "home", "mood": "happy", "text": "(임시) 어서 와요! 멀쩡하게 돌아온 게 제일이죠. 장비는 제가 봐 둘게요!"},
	{"who": "trader", "when": "first", "text": "(임시) 돌아온 손님은 언제나 환영입니다. 가격은 그대로입니다."},
	{"who": "trader", "when": "won", "text": "(임시) 끝까지 가신 손님이라니. 외상 한도를 올려 드려야겠군요."},
	{"who": "trader", "when": "lost_0", "text": "(임시) 도시락을 사 가셨으면 결과가 달랐을지도 모르지요."},
	{"who": "trader", "when": "lost_1", "text": "(임시) 물가용 장비가 입고됐습니다. 효과는 장담 못 합니다."},
	{"who": "trader", "when": "lost_2", "text": "(임시) 귀마개는 취급하지 않습니다. 찾는 분이 부쩍 늘었습니다만."},
	{"who": "trader", "when": "lost_3", "text": "(임시) 두 분 상대 요금은 따로 받지 않습니다."},
	{"who": "trader", "when": "lost_4", "text": "(임시) 마지막 상점의 물건, 다음엔 꼭 보고 가시지요."},
	{"who": "trader", "when": "home", "text": "(임시) 일찍 돌아오셨군요. 다음 손님보다 먼저 골라 보시지요."},
	{"who": "bryn", "when": "first", "mood": "offer", "text": "(임시) 돌아오셨군요. 열매는 여기 있습니다. 드실지는 당신이 정하실 일이고요."},
	{"who": "bryn", "when": "won", "mood": "happy", "text": "(임시) 대가를 치르고도 끝까지 가셨군요. 값을 너무 싸게 불렀나 봅니다."},
	{"who": "bryn", "when": "lost_0", "mood": "neutral", "text": "(임시) 정원까지 오지 못하셨군요. 기다렸다는 뜻은 아닙니다."},
	{"who": "bryn", "when": "lost_1", "mood": "concerned", "text": "(임시) 화연성에는 바다가 없었습니다. 있었다면 누군가 팔았겠지요. 다음에는 숨을 아끼십시오."},
	{"who": "bryn", "when": "lost_2", "mood": "sad", "text": "(임시) 그곳의 나무들은 사람보다 오래 기억합니다. 태우러 온 이들도 잊지 않겠지요."},
	{"who": "bryn", "when": "lost_3", "mood": "offer", "text": "(임시) 대가가 비쌌습니까? 다음에는 거절하셔도 됩니다. 저는 권할 뿐이지요."},
	{"who": "bryn", "when": "lost_4", "mood": "sad", "text": "(임시) 그 빛은 보랏빛이었습니까? …아닙니다. 잊어 주십시오."},
	{"who": "bryn", "when": "home", "mood": "neutral", "text": "(임시) 중간에 접는 것도 거래입니다. 손해를 볼 줄 아는 분은 드물지요."},
	{"who": "robin", "when": "first", "mood": "neutral", "text": "(임시) 무사히 돌아오셨군요. 지형을 쓰는 솜씨가 좋다고 들었습니다. 이번 경로를 여쭤봐도 되겠습니까."},
	{"who": "robin", "when": "won", "mood": "happy", "text": "(임시) 목적은 모두 이룬 것으로 이해하겠습니다. 훌륭한 결과입니다."},
	{"who": "robin", "when": "lost_0", "mood": "neutral", "text": "(임시) 옥상은 바람길이 좁습니다. 벽을 등지지 않는 편이 좋겠습니다."},
	{"who": "robin", "when": "lost_1", "mood": "focused", "text": "(임시) 물에 젖으면 발이 느려집니다. 적도 마찬가지입니다. 먼저 끌어들이십시오."},
	{"who": "robin", "when": "lost_2", "mood": "focused", "text": "(임시) 숲에서는 발밑부터 봅니다. 땅이 갈라지면 줄을 가로질러 비키십시오."},
	{"who": "robin", "when": "lost_3", "mood": "focused", "text": "(임시) 쇳물은 적에게도 뜨겁습니다. 먼저 밀어 넣으십시오."},
	{"who": "robin", "when": "lost_4", "mood": "concerned", "text": "(임시) 정령들도 그 빛을 꺼립니다. 접근하는 경로부터 다시 잡겠습니다."},
	{"who": "robin", "when": "home", "mood": "neutral", "text": "(임시) 전원 귀환을 확인했습니다. 좋은 판단이었습니다."},
	{"who": "florain", "when": "first", "mood": "neutral", "text": "(임시) 살아 돌아왔네. 그런데 그 도시락 뭐야? 그걸 돈 주고 사 먹었어?"},
	{"who": "florain", "when": "won", "mood": "happy", "text": "(임시) 뭐야, 진짜 이기고 왔네. …나쁘진 않아. 오늘은 내가 차려 줄게."},
	{"who": "florain", "when": "lost_0", "mood": "huffy", "text": "(임시) 도시에서 쓰러졌어? 풀 한 포기 없는 데라 그래. 이거 먹고 다시 가."},
	{"who": "florain", "when": "lost_1", "mood": "concerned", "text": "(임시) 바닷물 마셨어? 짜게 먹으면 안 된다니까. 자, 맹물부터."},
	{"who": "florain", "when": "lost_2", "mood": "huffy", "text": "(임시) 숲에서 난 거라고 아무거나 만지면 안 돼. 꽃도 화낼 줄 안다니까."},
	{"who": "florain", "when": "lost_3", "mood": "huffy", "text": "(임시) 용광로는 화력 조절이 엉망이야. 거기서 버틴 것만 해도 용하네."},
	{"who": "florain", "when": "lost_4", "mood": "concerned", "text": "(임시) 울상 짓지 마. 식기 전에 먹고, 다시 가면 되잖아."},
	{"who": "florain", "when": "home", "mood": "huffy", "text": "(임시) 일찍 왔네. …뭐, 밥때는 맞췄으니까 봐줄게. 앉아."},
	{"who": "cheshire", "when": "first", "mood": "mischievous", "text": "(임시) 첫 판치고는 오래 버텼는데? 자, 한 장 뽑아 봐. …아, 꽝이네. 농담이야."},
	{"who": "cheshire", "when": "won", "mood": "surprised", "text": "(임시) 와, 진짜 다 땄어? 그 판은 내가 봐도 하우스가 이기는 판이었는데."},
	{"who": "cheshire", "when": "lost_0", "mood": "mischievous", "text": "(임시) 저런, 운이 없었네. 한 번 더 해볼래? 이번엔 네가 섞어."},
	{"who": "cheshire", "when": "lost_1", "mood": "concerned", "text": "(임시) 고양이한테 물 이야기는 하지 말자. 털 젖는 상상만 해도 싫거든."},
	{"who": "cheshire", "when": "lost_2", "mood": "happy", "text": "(임시) 숲에서 길 잃는 거, 난 꽤 좋아해. 어디로 가도 재밌는 데가 나오잖아."},
	{"who": "cheshire", "when": "lost_3", "mood": "surprised", "text": "(임시) 꼬리 끝 그을린 거 봤어? 너 말고 나 말이야. 구경하다가 그만."},
	{"who": "cheshire", "when": "lost_4", "mood": "neutral", "text": "(임시) 크게 졌을 때일수록 웃어야지. 자, 표정 풀어. 다음 판 있잖아."},
	{"who": "cheshire", "when": "home", "mood": "happy", "text": "(임시) 딴 만큼만 챙겨서 일어나기가 제일 어렵거든. 잘했어."},
	{"who": "iskazena", "when": "first", "mood": "happy", "text": "(임시) 어서 와요~♡ 다친 데는 없어요? 있으면 보여 줘요. 전부 기억해 둘게요."},
	{"who": "iskazena", "when": "won", "mood": "madlove", "text": "(임시) 이겼네요! 정말, 정말 이겼네요~♡ 오늘 일은 영원히 잊지 않을 거예요."},
	{"who": "iskazena", "when": "lost_0", "mood": "concerned", "text": "(임시) 도시의 기계들은 영혼이 없어요. 그런 것한테 지면, 저 조금 분해요."},
	{"who": "iskazena", "when": "lost_1", "mood": "sad", "text": "(임시) 바다 밑에는 못 돌아온 사람이 많대요. 당신은 돌아와 줘서 다행이에요."},
	{"who": "iskazena", "when": "lost_2", "mood": "angry", "text": "(임시) 누가 그랬어요? 이름만 말해 줘요. …농담이에요~♡ 반쯤은요."},
	{"who": "iskazena", "when": "lost_3", "mood": "concerned", "text": "(임시) 뜨거웠죠? 이리 와요. 램프 곁이 여기서 제일 시원해요."},
	{"who": "iskazena", "when": "lost_4", "mood": "neutral", "text": "(임시) 그 빛, 가까이서 보니까 어땠어요? 저도 보고 싶어요. 다음엔 같이 가요."},
	{"who": "iskazena", "when": "home", "mood": "happy", "text": "(임시) 저 여기서 계속 기다렸어요~♡ 잘 돌아왔어요."},
]

## 직접 다녀온 모험가의 한마디. 리샤는 LINES를 쓴다
const SELF := {
	"boden": {"first": ["broadcast_grin", "(임시) 여러분, 제가 직접 다녀왔습니다! 현장 화면, 단독 공개합니다!"], "won": ["happy", "(임시) 끝까지 갔습니다! 구독자 서른일곱 분, 이게 진실입니다!"], "lost": ["surprised", "(임시) 방송 사고입니다! 다음 편에서 바로 이어 가겠습니다, 여러분!"], "home": ["broadcast_grin", "(임시) 여기서 끊겠습니다! 방송은 끊는 맛이거든요. 뒷이야기는 다음 편에!"]},
	"sirius": {"first": ["neutral", "(임시) 귀환했습니다 휴먼. 손상은 허용 범위 안입니다."], "won": ["happy", "(임시) 채권을 전액 회수했습니다. 만족스러운 거래였습니다 휴먼."], "lost": ["neutral", "(임시) 미수금이 남았습니다. 수리를 마치는 대로 다시 방문하겠습니다."], "home": ["neutral", "(임시) 중간 정산을 마쳤습니다. 남은 채권은 다음 방문 때 회수하겠습니다 휴먼."]},
	"bryn": {"first": ["neutral", "(임시) 다녀왔습니다. 밖은 화연성보다 훨씬 넓더군요. 조금 어지러웠습니다."], "won": ["happy", "(임시) 좋은 거래였습니다. 이번에는 제가 이익을 본 것 같군요."], "lost": ["concerned", "(임시) 비싸게 배웠군요. 다음에는 값을 깎아 보지요."], "home": ["neutral", "(임시) 이쯤에서 접었습니다. 더 내면 값이 맞지 않아서요."]},
	"baekha": {"first": ["neutral", "(임시) 다녀왔습니다. 오랜만에 몸을 풀었군요."], "won": ["sly_smile", "(임시) 훌륭한 상대였습니다. 후후…. 한 번 더 청하고 싶을 만큼요."], "lost": ["concerned", "(임시) 한 수 배웠습니다. 궤도를 조금 고쳐 봐야겠군요."], "home": ["neutral", "(임시) 오늘은 여기까지입니다. 검을 거두는 것도 수련이지요."]},
	"rubelia": {"first": ["gentle_smile", "(임시) 다녀왔어요. 오닉스, 페블스, 너희도 애썼단다."], "won": ["happy", "(임시) 모두 힘을 합친 덕분이에요. 이제 조금 쉬어요."], "lost": ["neutral", "(임시) 괜찮아요. 과정을 바꾸면 결과도 달라질 거예요."], "home": ["gentle_smile", "(임시) 일찍 돌아왔어요. 오닉스, 페블스, 오늘은 쉬자꾸나."]},
	"louis": {"first": ["curious", "(임시) 다녀왔어요! 볼트, 아까 그 기계 봤지? 뜯어 보고 싶었는데!"], "won": ["happy", "(임시) 해냈어요! 볼트, 우리 꽤 잘 맞았지?"], "lost": ["concerned", "(임시) 톱니 하나가 어긋났어요. 고쳐서 다시 가면 돼요."], "home": ["happy", "(임시) 먼저 돌아왔어요! 볼트, 적어 온 것부터 정리하자."]},
	"robin": {"first": ["neutral", "(임시) 복귀했어. 길은 다 외웠으니 다음은 더 빨라."], "won": ["happy", "(임시) 의뢰 완료. 다들 고생했어."], "lost": ["concerned", "(임시) 판단이 늦었어. 다음엔 경로를 바꾸지."], "home": ["neutral", "(임시) 여기서 물러났어. 무리해서 얻을 건 없었거든."]},
	"florain": {"first": ["neutral", "(임시) 다녀왔어. 밖에는 먹을 만한 게 하나도 없더라."], "won": ["happy", "(임시) 나쁘진 않네. 밥이나 먹자."], "lost": ["huffy", "(임시) 불이 너무 셌어. 다음엔 제대로 익혀 줄 거야."], "home": ["neutral", "(임시) 배고파서 왔어. 왜, 그게 이유면 안 돼?"]},
	"cheshire": {"first": ["happy", "(임시) 다녀왔어. 관객은 좀 험했는데, 무대는 괜찮더라."], "won": ["mischievous", "(임시) 마지막 패까지 전부 내 거였어. 어떻게 했냐고? 마술사한테 그걸 묻네."], "lost": ["neutral", "(임시) 이번 판은 내줬어. 고양이는 목숨이 여럿이잖아."], "home": ["happy", "(임시) 땄을 때 일어나는 것도 실력이야."]},
	"iskazena": {"first": ["happy", "(임시) 다녀왔어요~♡ 램프가 조금 따뜻해졌어요. 만져 볼래요?"], "won": ["madlove", "(임시) 전부 끝까지 안아 주고 왔어요. 아무도 놓지 않았어요~♡"], "lost": ["sad", "(임시) 놓쳤어요. 괜찮아요. 다음에는 더 꽉 안을 거예요."], "home": ["neutral", "(임시) 보고 싶어서 일찍 왔어요. 그게 이유면 안 돼요?"]},
}


## 선물을 받을 때
const THANKS := {
	"boden": "(임시) 여러분, 보십쇼! 원두입니다! 협찬 아니고 진짜 선물이에요!",
	"baekha": "(임시) 귀한 것을 받았군요. 향이 좋습니다. 답례로 이걸 받아 주시지요.",
	"sirius": "(임시) 뇌물은… 아니군요. 감사합니다 휴먼. 이쪽이 도움이 될 겁니다.",
	"rubelia": "(임시) 고마워요. 잘 마실게요. 이건 제 마음이에요.",
	"louis": "(임시) 와, 원두다! 고마워요! 볼트, 이건 배터리 아니야. 아, 대신 이거 써 보세요!",
	"bryn": "(임시) 대가는요? …없습니까? 이럴 때는 뭐라고 해야 합니까?",
	"trader": "(임시) 손님이 주시는 건 처음이군요. 덤을 드리지요.",
	"robin": "(임시) 감사합니다. 이동 중에 마시기 좋겠습니다.",
	"florain": "(임시) 원두? 흥, 볶는 건 내가 할게. …고마워.",
	"cheshire": "(임시) 선물? 뒷면에 표시는 안 해 뒀지? 고마워. 이건 답례, 속임수 없는 걸로.",
	"iskazena": "(임시) 저한테요? 정말요? 버리지 않을 거예요. 평생이요~♡",
}


const THANKS_MOODS := {"boden": "happy", "baekha": "happy", "sirius": "surprised", "rubelia": "gentle_smile", "louis": "happy", "bryn": "surprised", "robin": "happy", "florain": "happy", "cheshire": "mischievous", "iskazena": "madlove"}


## 다음 탐사의 조력자로 고정했을 때의 대답
const PINNED := {
	"lisha": "(임시) 저를요? 좋아요! 이번에도 제가 옆에서 지켜 드릴게요.",
	"boden": "(임시) 고정 출연입니까? 여러분, 들으셨습니까! 다음 탐사는 제가 끝까지 중계합니다!",
	"baekha": "(임시) 저를 콕 집어 불러 주시는군요. 후후, 다음에는 어떤 강자를 만날지 기대됩니다.",
	"sirius": "(임시) 일정을 비워 두었습니다. 추가 요금은… 받지 않겠습니다 휴먼.",
	"rubelia": "(임시) 네, 같이 가요. 물의 정령들에게도 미리 말해 둘게요.",
	"louis": "(임시) 정말요? 그럼 장비부터 점검해 둘게요! 볼트, 우리 다음에도 나간대!",
	"bryn": "(임시) 알겠습니다. 다음 탐사에는 제가 꼭 가겠습니다. 이건 계약서 없이도 지킵니다.",
	"robin": "(임시) 좋아, 다음엔 나도 가지. 바람길은 내가 먼저 봐 둘게.",
	"florain": "(임시) 뭐, 정 그렇다면 가 줄게. 도시락은 넉넉하게 쌀 테니까 남기지 마.",
	"cheshire": "(임시) 뽑기도 전에 날 고른 거야? 좋아, 다음 판에는 내가 꼭 들어 있을게.",
	"iskazena": "(임시) 저만요? 저 한 명만요? 꼭 갈게요. 마음 바꾸시면 안 돼요~♡",
}
const PINNED_MOODS := {"sirius": "neutral", "rubelia": "gentle_smile", "cheshire": "mischievous", "iskazena": "madlove"}


## 시리우스의 외상 설명. 둘째 쪽의 빈칸은 갚을 비율(%), 셋째 쪽의 빈칸은 갚는 지역
const LOAN := ["(임시) 자금이 부족합니까? 시리우스 론을 이용해 보십시오 휴먼. 조건은 세 가지입니다.",
	"(임시) 첫째, 당장 크레딧이 모자라도 상품 하나를 외상으로 가져갈 수 있습니다. 갚을 금액은 가격의 %d%%입니다.",
	"(임시) 둘째, %s의 보스를 쓰러뜨릴 때까지 크레딧을 모으십시오. 충분하다면 그 자리에서 자동으로 지불됩니다.",
	"(임시) 셋째, 모자라다면 가장 최근에 얻은 유물 하나를 대신 받아 갑니다. 그 경우 크레딧은 받지 않습니다.",
	"(임시) 숨은 조건은 없습니다. 감당할 수 있는 만큼만 빌리십시오 휴먼."]
## 시리우스로 플레이할 때, 자기 상점의 약관을 스스로 읽는 말
const LOAN_OWN := ["(임시) 자금 부족. …제 상점에서 제가 외상을 써야 하는 상황입니다. 약관을 확인하겠습니다.",
	"(임시) 상품 하나를 지금 가져가고, 가격의 %d%%를 갚는다. 제가 쓴 조항입니다. 예외 조항은… 없군요. 꼼꼼했습니다.",
	"(임시) 기한은 %s의 보스를 쓰러뜨릴 때까지. 크레딧이 충분하면 그 자리에서 자동으로 지불됩니다.",
	"(임시) 모자라면 가장 최근에 얻은 유물 하나를 압류한다. 압류하는 쪽도 저, 당하는 쪽도 저입니다.",
	"(임시) 동의합니다. …서명란이 두 개입니다. 양쪽 다 제 이름입니다."]
const LOAN_MOODS := ["sales_pitch", "neutral", "neutral", "concerned", "happy"]


## 호감도가 가득 찬 뒤의 합류 이야기. 인물의 소유자가 확인하기 전까지는 짧은 임시 글이다
const JOIN := {
	"sirius": ["(임시) 의뢰서를 확인했습니다 휴먼. 거래 기록도 양호합니다. 답하기 전에 보여 드릴 장부가 있습니다.",
		"(임시) 직원들의 이름을 적은 장부입니다. 받을 금액은 없습니다. 잊지 않으려고 적어 두었습니다.",
		"(임시) 제가 합류하면 승산이 오릅니다. 다른 이유도 있습니다만, 설명하기 어렵습니다. 함께 가겠습니다 휴먼."],
	"bryn": ["(임시) 의뢰서로군요. 보통은 제가 내밀고 상대가 받는데, 반대가 되니 낯섭니다.",
		"(임시) 제 첫 계약자는 가론이라는 분이었습니다. 좋은 거래였는데, 아직도 그 이름이 잊히지 않습니다. 손해는 제가 본 걸까요.",
		"(임시) 이번에는 열매도 조건도 없습니다. 보랏빛 하늘을 찾을 때까지, 같이 가도 되겠습니까?"],
	"boden": ["(임시) 여러분, 지금 제 손에 의뢰서가 도착했습니다! 그런데 공교롭게도, 저도 드릴 서류가 있거든요?",
		"(임시) 섭외 요청서입니다! 아슬아슬하게 살아남은 그 장면들, 우리 채널에 써도 됩니까? 관찰해 보니 위험할수록 왼발부터 나가시더라고요. 광명회도 모르는 사실입니다!",
		"(임시) 그럼 서류를 맞바꾸는 겁니다. 좋아요와 구독 누르고 계속 가보죠!"],
	"baekha": ["(임시) 상처 없이 돌아오시는 날이 늘었더군요. 자세도 눈에 띄게 좋아지셨습니다.",
		"(임시) 저는 수배된 몸입니다. 함께 다니면 번거로운 일이 생길지도 모르지요. 그래도 괜찮으시겠습니까?",
		"(임시) 후후…. 그렇게 쉽게 답하시다니. 좋습니다. 제 검이 닿는 곳까지 모시지요."],
	"rubelia": ["(임시) 질 때마다 다른 길을 찾아서 다시 떠나셨다고 들었어요. 쉬운 일이 아닌데 말이에요.",
		"(임시) 어떤 예언에는 제 이름이 적혀 있어요. 하지만 적힌 대로 살고 싶지는 않아요. 과정이 바뀌면 결과도 바뀌는 법이니까요.",
		"(임시) 같이 가요. 오닉스, 페블스, 인사하렴. 새 식구란다."],
	"louis": ["(임시) 그 장비, 개조한 흔적이 열 군데나 있네요! 잠깐만요, 이 이음새는 누가 했어요? 솜씨가 좋은데요!",
		"(임시) 저도 데려가 주세요. 선각자의 유물은 실험실에서는 볼 수 없거든요. 다치는 사람이 없게, 제가 꼭 먼저 점검할게요.",
		"(임시) 정말요? 볼트, 들었지? 모든 톱니바퀴는 맞물리는 법이야!"],
	"robin": ["(임시) 의뢰서는 읽었습니다. 목적은 '먼 빛'의 조사와 전원 귀환. 그렇게 이해하겠습니다.",
		"(임시) 한 가지만 확인하겠습니다. 길에서 도망친 사람을 만나면, 의뢰보다 그쪽이 먼저입니다. 괜찮으십니까.",
		"(임시) 조건이 맞네. 그럼 이제 말 놓을게. 출발하지."],
	"florain": ["(임시) 야. 이 배에 카페 지은 거 너야? 화덕 자리는 괜찮네. 근데 커피는 누가 내려?",
		"(임시) …설마 자판기 놓을 생각이었어? 됐고, 앞치마 줘. 원두는 내가 볶을 테니까 너는 남기지만 마.",
		"(임시) 착각하지 마. 네가 걱정돼서 타는 거 아니야. 내 가게가 걱정돼서 타는 거야."],
	"cheshire": ["(임시) 어, 이거 의뢰서네. 너, 주사위 다시 굴린 횟수 세어 본 적 있어? 난 셌어. 나보다 끈질기더라.",
		"(임시) 나 원래 카지노에서 일했거든. 거기 사람들은 집에 갈 생각을 안 해. 근데 너희는 꼭 배로 돌아오더라. 신기했어.",
		"(임시) 좋아, 한 판 껴 줘. 재미없어지면 말없이 사라질 거야. 그러니까, 재밌게 해 줘."],
	"iskazena": ["(임시) 의뢰서요? 저한테요? 다시 읽어 봐도 돼요? …정말 제 이름이 적혀 있네요.",
		"(임시) 이 램프에는 떠나지 못한 사람들이 있어요. 혼자 두면 추워하거든요. 저도 혼자 있는 건 잘 못해요.",
		"(임시) 함께 갈게요. 대신 약속해요. 아무도 두고 가지 않기로요. 우린 영원히 함께예요~♡"],
}
const JOIN_MOODS := {"sirius": ["neutral", "sad", "happy"], "bryn": ["surprised", "sad", "happy"], "boden": ["surprised", "broadcast_grin", "happy"], "baekha": ["neutral", "concerned", "sly_smile"],
	"rubelia": ["neutral", "concerned", "happy"], "louis": ["surprised", "concerned", "happy"], "robin": ["neutral", "focused", "happy"], "florain": ["angry", "concerned", "huffy"],
	"cheshire": ["surprised", "neutral", "mischievous"], "iskazena": ["surprised", "sad", "madlove"]}


## 아직 한 번도 탐사를 떠나지 않았을 때, 본부의 항구에서 하는 말: [표정, 말]
const HELLO := {
	"trader": ["neutral", "(임시) 먼 길을 앞둔 손님이시군요. 돌아오신 뒤에도 이 자리에 있겠습니다."],
	"boden": ["broadcast_grin", "(임시) 여러분, 여기는 동맹 본부입니다! 저 배가 하필 오늘 뜬다? 우연일 리가 없죠. 보십쇼!"],
	"baekha": ["neutral", "(임시) 배에 실을 짐을 살피던 참입니다. 저 추진기, 출력이 제법이더군요. 어디까지 가실 생각입니까?"],
	"sirius": ["sales_pitch", "(임시) 시리우스 론 임시 출장소입니다. 출항 전 상담은 무료입니다 휴먼. 상환 계획만 준비하십시오."],
	"rubelia": ["gentle_smile", "(임시) 앞서 떠난 탐사대의 기록을 찾고 있어요. 도움이 될 만한 것을 추려 둘게요."],
	"louis": ["curious", "(임시) 탐사선 점검은 끝났어요! 엔진 소리 들어 볼래요? 볼트가 제일 좋아하는 소리예요."],
	"bryn": ["offer", "(임시) 온실이 비어 있기에 잠시 빌렸습니다. 열매가 익거든 하나 드리지요. 받으실지는 당신이 정하시고요."],
	"robin": ["neutral", "(임시) 숲의 정령들이 배가 뜨는 쪽을 자꾸 봅니다. 떠나시기 전에 바람의 방향은 확인해 두십시오."],
	"florain": ["huffy", "(임시) 뭘 봐. 빈속으로 배 타려고? 앉아. 금방 돼."],
	"cheshire": ["mischievous", "(임시) 심심하면 한 장 뽑아 볼래? 배가 떠나기 전까지는 공짜야."],
	"iskazena": ["happy", "(임시) 멀리 떠나는 거예요? 램프를 가까이 해 봐요. 돌아올 때까지 켜 둘게요~♡"],
}


static func _new_here(save: Save, who: String, self_talk: bool) -> bool:
	return not self_talk and int(save.data["stats"].get("runs", 0)) == 0 and HELLO.has(who)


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
	if last.get("returned", false):
		return "home"
	return "won" if last.get("won", false) else "lost_%d" % clampi(int(last.get("region", 0)), 0, 4)


## self_talk: 직접 다녀온 사람의 말
static func pick_for(save: Save, who: String, self_talk: bool = false) -> String:
	if _new_here(save, who, self_talk):
		return HELLO[who][1]
	if self_talk and SELF.has(who):
		return SELF[who][situation(save.data["stats"]).split("_")[0]][1]
	return pick(who, situation(save.data["stats"]))


static func mood_for(save: Save, who: String, self_talk: bool = false) -> String:
	if _new_here(save, who, self_talk):
		return HELLO[who][0]
	if self_talk and SELF.has(who):
		return SELF[who][situation(save.data["stats"]).split("_")[0]][0]
	return find(who, situation(save.data["stats"])).get("mood", "neutral")


## 여러 쪽짜리 이야기를 말하는 화면의 요청. 마지막 쪽을 넘기면 then을 부른다. skip이면 Esc로 끝까지 넘길 수 있다
static func pages(who: String, texts: Array, moods: Array, then: Callable, asker: Callable, last_word: String = "알겠다", skip: bool = false, page: int = 0) -> void:
	var last := page == texts.size() - 1
	var request := {"title": NAMES[who], "who": who, "talk": true, "mood": moods[page] if page < moods.size() else "neutral", "body": texts[page], "guard": 0.15,
		"options": [{"title": last_word if last else "계속"}], "on_pick": func(_i: int) -> void:
			if last:
				then.call()
			else:
				pages(who, texts, moods, then, asker, last_word, skip, page + 1)}
	if skip and not last:
		request["cancel"] = "건너뛰기"
		request["on_cancel"] = then
	asker.call(request)
