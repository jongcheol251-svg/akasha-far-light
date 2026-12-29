class_name Voyage
extends RefCounted
## 모두가 함께 보는 머리말 '먼 빛' 한 편. 처음 항구에 섰을 때 나온다. 그 뒤의 이야기는 모험가마다 다르다(Tales). 기획은 studio/design/story.md
## 대사는 모두 임시다. 인물의 소유자가 확인하기 전에는 확정이 아니다
## pages: [인물, 표정, 말]. 인물이 ""이면 이야기꾼의 글

const NAME := "먼 빛"
const PAGES := [
		["", "", "아카샤 은하의 끝, 외우주에 없던 빛 하나가 떠올랐습니다. 지도에 실린 어느 별의 빛도 아닙니다.\n모험가 동맹은 조사할 사람을 찾았고, 당신의 모험단이 의뢰를 받았습니다."],
		["louis", "surprised", "저 빛 좀 보세요! 거리도 온도도 잴 때마다 달라요. 볼트, 너도 털이 곤두섰지?"],
		["sirius", "neutral", "동맹이 먼저 보낸 탐사대 셋은 아직 돌아오지 않았습니다 휴먼. 선금이 두둑한 이유입니다."],
		["baekha", "neutral", "곧장 갈 수는 없겠군요. 항로가 하룻밤 사이에도 뒤바뀝니다. 스타폴 시티부터 한 곳씩 이어 가야겠지요."],
		["boden", "broadcast_grin", "여러분, 은하 최초 공개입니다! 제목은 벌써 정했거든요. '먼 빛의 항로', 어떻습니까!"],
		["rubelia", "gentle_smile", "위험해지면 배가 바로 불러들일 거예요. 유물은 흩어져도, 보고 배운 건 남아요. 서두르지 않아도 괜찮아요."],
		["lisha", "determined", "그럼 제가 먼저 다녀올게요! 다 같이 가고, 다 같이 돌아오는 거예요. 약속이에요!"]]


static func seen(save: Save) -> bool:
	return int(save.data["voyage"]["seen"]) > 0


static func scene() -> TaleScreen:
	var out := TaleScreen.new()
	out.head = NAME
	out.small = "모두의 이야기"
	out.pages = PAGES
	return out
