class_name Words
extends RefCounted
## 화면에 보이는 글의 공통 처리: 모험가마다 다른 기술 이름, 받침에 맞는 조사, 용어 풀이.
## 글의 기준은 studio/design/text-guide.md

## 설명에 나오는 용어의 풀이. 평소에는 이름에 색만 들어가고, SHIFT를 누르고 있는 동안 보인다
const TERMS := {
	"치명타": "피해가 %s배로 들어가는 공격입니다. 터지면 적 위에 금빛 글자로 피해가 뜹니다.",
	"채무": "1.1초가 지나면 한꺼번에 터지는 피해입니다.",
	"약화": "적이 주는 피해가 30% 줄어듭니다.",
	"표적": "치명타를 맞기 쉬워지는 표시입니다. 6초 동안 이어집니다.",
	"노출": "등 뒤에서 맞으면 더 아픈 상태입니다.",
	"매운맛": "4초 동안 피해를 주고, 비틀거리느라 공격이 빗나가게 합니다. 5번 쌓이면 눈물이 쏙 빠져 1초 동안 주저앉습니다. 버티는 적은 대신 큰 피해를 받습니다.",
	"매혹": "넋을 잃고 멈춥니다. 보스에게는 통하지 않습니다.",
	"정령꼬임": "1초마다 조금씩 다치고, 많이 꼬일수록 느려집니다. 열이나 꼬이면 정령에게 붙들려 1.2초 동안 움직이지 못합니다. 보스는 붙들리지 않습니다.",
	"균열": "움직이는 동안 피해를 받습니다.",
	"감전": "공격하려는 순간 피해를 받습니다.",
	"젖음": "걸음이 조금 느려지고, 번개에 더 크게 다치며, 정령이 더 많이 꼬입니다.",
	"외상": "두면 이자가 붙어 불어나는 빚입니다. 많을수록 강제 집행(E)이 더 여러 번 때립니다.",
	"의혹": "긴급 생방송(E)이 터질 때, 붙어 있는 의혹이 많을수록 크게 다칩니다.",
	"포착": "포착된 적들은 서로의 피해를 나눠 받습니다.",
	"불씨": "5초 동안 1초마다 피해를 줍니다. 일제 사격(E)에 맞으면 폭발합니다.",
	"가시": "박힌 적은 맞을 때마다 더 다칩니다. 가득 찬 적을 세 번째 타격이나 Q로 때리면 주변까지 찢습니다.",
	"주먹 세례": "안에 들어온 적을 계속 때립니다.",
	"스킬 가속": "높을수록 기술을 자주 쓸 수 있습니다. 100이면 재사용 대기시간이 절반, 200이면 3분의 1이 됩니다. 쌓일수록 줄어드는 폭은 작아지고, 500까지만 오릅니다.",
	"보호막": "체력보다 먼저 줄어드는 여분의 체력입니다.",
	"긴급 소생": "쓰러졌을 때 그 자리에서 다시 일어섭니다.",
	"무적": "공격을 받아도 다치지 않습니다.",
	"낙인": "힘은 피해, 견딤은 받는 피해, 활력은 공격과 이동 속도를 좋게 합니다. 세 개까지 함께 이어집니다.",
}
## 글에서 다른 꼴로 나오거나 같은 글자의 다른 말이 있는 용어를 찾는 방법. 없으면 이름 그대로 찾는다
const FINDS := {
	"정령꼬임": "정령꼬임|꼬[이인일여입][가-힣]*",
	"균열": "(?<!공간의 )균열",
	"젖음": "젖[은음습어으][가-힣]*",
	"가시": "가시(?=를 박|의 피해|가 박|가 [0-9]|가 가득)",
}
## 색으로 짚어 주는 용어: 적에게 거는 것과 나에게 이로운 것. 그 밖의 말에는 색을 쓰지 않는다
const BAD: Array[String] = ["채무", "약화", "표적", "노출", "매운맛", "매혹", "정령꼬임", "균열", "감전", "젖음", "외상", "의혹", "포착", "불씨", "가시", "주먹 세례"]
const GOOD: Array[String] = ["치명타", "스킬 가속", "보호막", "긴급 소생", "무적", "낙인"]
const BAD_TONE := "ff9d86"
const GOOD_TONE := "8fe6b8"
## 반격하는 모험가(Heroes의 counter)에게는 '막기'라는 말을 그 사람이 하는 일로 바꿔 보여 준다. 차례대로 바꾼다
const TURNS := [["저스트 가드가 되는 시간", "반격할 수 있는 시간"], ["막기 게이지가 다시 차는 시간", "반격의 재사용 대기시간"], ["막기 게이지가 그만큼 빨리 찹니다", "반격을 그만큼 자주 할 수 있습니다"], ["막을 때 나가는 공격", "반격"], ["막을 때 나가는", "반격할 때 나가는"], ["막을 때 생긴", "반격할 때 생긴"], ["공격을 막으면", "반격에 성공하면"], ["공격을 막아 내면", "반격에 성공하면"], ["공격을 막아 낼 때", "반격에 성공할 때"], ["막은 피해", "흘린 피해"], ["막기의", "반격의"], ["막기", "반격"]]
const COUNTER_NOTE := "공격이 닿기 직전에 우클릭을 눌러 흘리면, 저절로 나가는 되받아치기입니다."
const GUARD_NOTE := "우클릭을 누르고 있는 동안 공격을 막으면 저절로 나갑니다. 때를 맞추지 않아도 되지만, 들고 있거나 막을 때마다 막기 게이지가 줄어듭니다."
const PAIRS := {"을(를)": ["을", "를"], "이(가)": ["이", "가"], "은(는)": ["은", "는"], "과(와)": ["과", "와"], "(이)나": ["이나", "나"]}

## 지금 조작하는 모험가. 설명에 나오는 기술 이름이 이 사람의 것으로 바뀐다
static var hero: String = "lisha"


## 설명의 빈칸에 들어갈 기술 이름
static func names() -> Dictionary:
	var out: Dictionary = Heroes.ALL[hero]["words"].duplicate()
	# E가 이어지는 모험가에게만 길어진다는 말을 한다
	out["E연장"] = "나고, 효과가 50% 길어집니다." if Heroes.ALL[hero].get("long_e", false) else "납니다."
	return out


static func counters() -> bool:
	return Heroes.ALL[hero].get("counter", false)


## 막기를 말하는 글을 지금 모험가에 맞춘다
static func turned(text: String) -> String:
	if counters():
		for pair: Array in TURNS:
			text = text.replace(pair[0], pair[1])
	return text


## 받침에 맞는 조사로 바꾼다: "방패을(를)" → "방패를", "30(으)로" → "30으로"
static func josa(text: String) -> String:
	for mark: String in PAIRS:
		var at := text.find(mark)
		while at > 0:
			text = text.substr(0, at) + PAIRS[mark][0 if _final(text, at) > 0 else 1] + text.substr(at + mark.length())
			at = text.find(mark)
	var ro := text.find("(으)로")
	while ro > 0:
		# 받침이 ㄹ이면 '로'
		text = text.substr(0, ro) + ("로" if _final(text, ro) in [0, 8] else "으로") + text.substr(ro + 4)
		ro = text.find("(으)로")
	return text


## at 바로 앞 글자의 받침 번호. 0이면 없음, 8이면 ㄹ
static func _final(text: String, at: int) -> int:
	# 따옴표로 묶은 이름은 따옴표 앞의 글자를 읽는다
	while at > 1 and text[at - 1] in ["'", "\"", ")"]:
		at -= 1
	var code := text.unicode_at(at - 1)
	if code >= 0xAC00 and code <= 0xD7A3:
		return (code - 0xAC00) % 28
	# 숫자는 읽는 소리대로: 영 일 이 삼 사 오 육 칠 팔 구
	if code >= 48 and code <= 57:
		return [21, 8, 0, 16, 0, 0, 1, 8, 8, 0][code - 48]
	return 0


## 줄이 낱말 가운데에서 끊기지 않게, 붙어 있는 한글 사이에 보이지 않는 이음표(U+2060)를 넣는다
static func whole(text: String) -> String:
	var out := ""
	for i in text.length():
		out += text[i]
		if i + 1 < text.length() and text[i] not in [" ", "\n"] and text[i + 1] not in [" ", "\n"]:
			out += "\u2060"
	return out


## 치명타일 때 피해가 몇 배가 되는가. 모험가마다의 균형 배율은 뺀다
static func crit_times(mods: Mods) -> String:
	return String.num(snappedf(mods.stat("crit_damage", Mods.CRIT) / float(mods.scale.get("crit_damage", 1.0)), 0.01)).trim_suffix(".0")


static var _finds: Dictionary = {}


static func _find(patterns: Array) -> RegEx:
	var key := "|".join(patterns.map(func(word: String) -> String: return FINDS.get(word, word)))
	if not _finds.has(key):
		_finds[key] = RegEx.create_from_string(key)
	return _finds[key]


## 이 글에 나온 용어의 풀이. crit은 지금의 치명타 배율
static func notes(text: String, crit: String = "3") -> PackedStringArray:
	var out: PackedStringArray = []
	for word: String in TERMS:
		if _find([word]).search(text) != null:
			out.append("%s: %s" % [word, TERMS[word] % crit if word == "치명타" else TERMS[word]])
	if counters() and text.contains("반격"):
		out.append("반격: " + COUNTER_NOTE)
	elif not counters() and (text.contains("공격을 막으면") or text.contains("막을 때 나가는")):
		out.append("막기: " + GUARD_NOTE)
	return out


## RichTextLabel에 넣을 글. 버프와 디버프의 이름에만 색을 입힌다
static func marked(text: String) -> String:
	# 색 표시는 이음표를 넣고 꺾쇠를 피한 뒤에 붙인다. 그때까지는 쓰지 않는 글자로 자리만 잡아 둔다
	for item: Array in [[BAD, "\uE000"], [GOOD, "\uE001"]]:
		text = _find(item[0]).sub(text, item[1] + "$0" + "\uE002", true)
	text = whole(text).replace("[", "[lb]")
	return text.replace("\uE000", "[color=#%s]" % BAD_TONE).replace("\uE001", "[color=#%s]" % GOOD_TONE).replace("\uE002", "[/color]")
