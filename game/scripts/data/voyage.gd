class_name Voyage
extends RefCounted
## 모두가 함께 보는 머리말 '먼 빛' 한 편. 처음 항구에 섰을 때 나온다. 그 뒤의 이야기는 모험가마다 다르다(Tales). 기획은 studio/design/story.md
## 대사는 모두 임시다. 인물의 소유자가 확인하기 전에는 확정이 아니다
## pages: [인물, 표정, 말]. 인물이 ""이면 이야기꾼의 글

const NAME := "먼 빛"
const PAGES := [
		["", "", "아카샤 외우주에 존재한 적 없던 빛이 나타났습니다. 지도에 실린 어느 별의 빛도 아니었습니다.\n모험가 동맹은 빛을 조사할 사람을 모았고, 당신의 모험단이 의뢰를 맡았습니다."],
		["louis", "surprised", "저 빛 좀 보세요! 거리도 온도도 잴 때마다 달라요. 볼트, 너도 털이 곤두섰지?"],
		["sirius", "neutral", "동맹이 먼저 보낸 탐사대 셋은 아직 돌아오지 않았습니다 휴먼. 그래서 선금이 많습니다."],
		["baekha", "neutral", "곧장 갈 수는 없겠군요. 항로가 하룻밤 사이에도 뒤바뀝니다. 스타폴 시티부터 차례로 지나가야겠지요."],
		["boden", "broadcast_grin", "여러분, 은하 최초 공개입니다! 제목은 벌써 정했거든요. '먼 빛의 항로', 어떻습니까!"],
		["rubelia", "gentle_smile", "위험해지면 배가 바로 불러들일 거예요. 유물은 잃어버려도 다시 찾으면 되니까, 무리하지 말아요."],
		["lisha", "determined", "그럼 제가 먼저 다녀올게요! 누가 가든 꼭 무사히 돌아오기예요. 약속!"]]


static func seen(save: Save) -> bool:
	return int(save.data["voyage"]["seen"]) > 0


static func scene() -> TaleScreen:
	var out := TaleScreen.new()
	out.head = NAME
	out.small = "모두의 이야기"
	out.pages = PAGES
	return out
