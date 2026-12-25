class_name BodenLines
extends RefCounted
## 보든의 방송: 충격 결론 자막과 채팅. 효과는 없고 웃음만 맡는다. 한 번 본 것은 모두 보기 전까지 다시 나오지 않는다.
## 음모론은 한눈에 말이 안 되는 가짜만 쓴다(studio/design/boden.md 5절)

## 적 종류를 부르는 말
const NAMES := {"robot": "로봇", "drone": "드론", "pod": "보급 포드", "sawbug": "톱니 벌레", "turret": "경비 포탑", "crab": "게", "corpse": "시체", "spirit": "스피릿", "seeker": "수색자",
	"katana": "카타나 조직원", "guard": "경비병", "sniper": "저격수", "vampire": "흡혈 용병", "vamp_bat": "박쥐", "priest": "사제", "angel": "천사", "devourer": "별먹이", "mote": "빛무리",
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

## 채팅: 상황 → [보낸 사람, 말]
const CHAT := {
	"link": [["빨간실장인", "실 색깔 좋네요"], ["틸리언 렙", "연결 관계를 표로 정리해 두었습니다."], ["귤까는중", "ㅋㅋㅋ 다 엮네"], ["우주먼지", "이번엔 진짜 같은데"], ["37번째구독자", "편집 없이 간다고?"], ["광명회아님", "저희는 관계없습니다"]],
	"doubt": [["틸리언 렙", "세 번째 의혹입니다. 기록했습니다."], ["귤까는중", "저 친구 땀 흘리는데"], ["우주먼지", "수상하다 수상해"], ["37번째구독자", "눈을 피했음"], ["졸린고래", "나도 의심받고 싶다"]],
	"dodge": [["귤까는중", "방금 뭐임"], ["우주먼지", "운 아님?"], ["틸리언 렙", "회피 각도 32도. 훌륭합니다."], ["37번째구독자", "이건 클립 따야지"], ["졸린고래", "자다 깼는데 멋있네"]],
	"hurt": [["어머니", "밥은 먹고 다니니"], ["귤까는중", "ㅋㅋㅋㅋㅋ"], ["틸리언 렙", "맞는 순간의 표정이 일품입니다."], ["우주먼지", "지금 거 다시 보기 되나요"], ["졸린고래", "아프겠다"], ["어머니", "다친 거 아니지?"], ["37번째구독자", "이 맛에 봅니다"]],
	"idle": [["우주먼지", "렉 걸림?"], ["귤까는중", "화면 멈췄나요"], ["졸린고래", "잠 온다"], ["틸리언 렙", "침묵의 의미를 분석 중입니다."]],
	"end": [["틸리언 렙", "논리의 비약이 아름답습니다."], ["귤까는중", "그게 왜 그렇게 돼 ㅋㅋㅋ"], ["우주먼지", "설득당했다"], ["37번째구독자", "이 채널 구독하길 잘했다"], ["광명회아님", "저희 아니라니까요"], ["어머니", "우리 아들 말 잘하네"], ["졸린고래", "충격"]],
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
		hud._canvas.draw_string(hud.font, at, who, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(1.0, 0.75, 0.4, fade))
		hud._canvas.draw_string(hud.font, at + Vector2(hud.font.get_string_size(who, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x, 0), line["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(1, 1, 1, fade))
