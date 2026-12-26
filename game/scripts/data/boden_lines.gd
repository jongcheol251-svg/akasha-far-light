class_name BodenLines
extends RefCounted
## 보든의 방송: 충격 결론 자막과 채팅. 효과는 없고 웃음만 맡는다. 한 번 본 것은 모두 보기 전까지 다시 나오지 않는다.
## 음모론은 한눈에 말이 안 되는 가짜만 쓴다(studio/design/boden.md 5절)

## 적 종류를 부르는 말
const NAMES := {"robot": "로봇", "drone": "드론", "pod": "보급 포드", "sawbug": "톱니 벌레", "turret": "경비 포탑", "linker": "중계기", "miner": "지뢰 살포기", "satellite": "위성", "jelly": "해파리", "harpooner": "작살 해적", "hornhare": "뿔토끼", "mandrake": "자귀뿌리", "yateveo": "야테베오", "cockatrice": "코카트리스", "inquisitor": "심문관", "griffin": "그리폰", "sapling": "묘목", "elder_treant": "파수목", "grand_inquisitor": "대심문관", "crab": "게", "corpse": "시체", "spirit": "스피릿", "seeker": "수색자",
	"katana": "카타나 조직원", "guard": "경비병", "sniper": "저격수", "drummer": "북잡이", "chakram": "무희", "mirror": "거울 신도", "mirror_shade": "거울 분신", "light_shade": "빛의 분신", "starfire": "별불", "star_seed": "별씨앗", "vampire": "흡혈 용병", "vamp_bat": "박쥐", "priest": "사제", "angel": "천사", "devourer": "별먹이", "mote": "빛무리",
	"raider_red": "붉은 기체", "raider_blue": "푸른 기체", "raider_green": "초록 기체", "leviathan": "해룡", "serpent_mystic": "신비술사", "serpent_head": "물뱀", "pack_spear": "창잡이", "pack_axe": "도끼잡이", "light_source": "빛의 근원"}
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
const OWNERS := {"로딩중": "lisha", "김인간": "rubelia", "막짱이": "bryn", "Lagtime": "boden", "파르냐타": "robin", "Amae": "florain", "주명": "baekha", "황가련": "sirius", "백하양": "louis"}
const ELDERS: Array[String] = ["Kingcrab", "Mien", "령하", "DRTN", "리율", "ORANGE DRAGON"]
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
const CHAT_GAP := 3.2

var caption: String = ""
var caption_time: float = 0.0
var feed: Array[Dictionary] = []
var _quiet: float = 0.0
var _seen: Dictionary = {}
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
	return Color(1.0, 0.86, 0.4) if who in ELDERS else Color(0.78, 0.76, 0.72)


static func _kind(enemy: Enemy) -> String:
	return enemy.kind if enemy.kind != "" else ("drone" if enemy is Drone else ("pod" if enemy is Pod else "robot"))


func say(moment: String) -> void:
	if _quiet > 0.0 or not CHAT.has(moment):
		return
	_quiet = CHAT_GAP
	var line: Array = _pick(moment, CHAT[moment])
	feed.append({"who": line[0], "text": line[1], "left": 5.0})
	if feed.size() > 3:
		feed.pop_front()


func tick(delta: float, _game: Game) -> void:
	_quiet = maxf(_quiet - delta, 0.0)
	caption_time = maxf(caption_time - delta, 0.0)
	if _later != "" and _quiet <= 0.0:
		var now := _later
		_later = ""
		say(now)
	for line in feed.duplicate():
		line["left"] -= delta
		if line["left"] <= 0.0:
			feed.erase(line)


func draw(hud: Hud, size: Vector2, chat: bool) -> void:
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
	for i in feed.size():
		var line: Dictionary = feed[i]
		var fade: float = minf(line["left"], 1.0)
		var at := Vector2(24, size.y - 138 - (feed.size() - 1 - i) * 24)
		var who := "%s  " % line["who"]
		hud._canvas.draw_string_outline(hud.font, at, who + line["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, 5, Color(0, 0, 0, 0.8 * fade))
		hud._canvas.draw_string(hud.font, at, who, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(tone_of(line["who"]), fade))
		hud._canvas.draw_string(hud.font, at + Vector2(hud.font.get_string_size(who, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x, 0), line["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(1, 1, 1, fade))
