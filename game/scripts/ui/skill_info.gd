class_name SkillInfo
extends RefCounted
## 화면 아래 기술 칸의 설명: 그 기술이 지금 어떤 기술이고, 가진 것 가운데 무엇이 그 기술을 바꾸고 있는가.
## 상태는 읽기만 한다. 보여 주는 일은 SkillTip이 한다

const KEYS: Array[String] = ["attack", "guard", "q", "e", "dash", "call"]
const DASH := "몸을 날리는 동안에는 공격에 맞지 않습니다."
## 대쉬가 남다른 모험가
const OWN_DASH := {"cheshire": "순간이동합니다. 있던 자리에서는 카드가 터집니다."}
const CALL := "지원 게이지로 동료를 부릅니다. 4칸이 모두 찼을 때 훨씬 강합니다."
const CALL_EMPTY := "이름이 '지원'으로 끝나는 유물을 얻으면 동료를 부를 수 있습니다."
## 기술 칸 위의 막대: 이름, 막대 위에 늘 적히는 한 줄, 설명창에서 덧붙이는 말
const GAUGES := {
	"lisha": ["", "", ""],
	"boden": ["화제성", "서로 다른 기술을 섞어 쓰면 오릅니다. 40부터 후원이 들어오고, 80부터 선물이 더 붙습니다.", "3초 동안 아무것도 하지 않으면 내려갑니다. 40을 넘으면 걸음과 재장전도 빨라집니다."],
	"sirius": ["강제 집행", "E를 지금 쓰면 때리는 횟수입니다. 커서에서 가까운 적의 외상이 많을수록 늘어납니다.", "외상이 16 쌓일 때마다 한 번 더 때립니다."],
	"bryn": ["낙인", "E로 열매를 먹으면 한 칸이 찹니다. 세 칸까지 함께 이어집니다.", "힘(붉은색)은 피해, 견딤(은색)은 받는 피해, 활력(노란색)은 빠르기를 올립니다. 세 칸이 넘으면 오래된 것부터 사라집니다."],
	"baekha": ["잠식", "청명검을 뽑으면 차오릅니다. 가득 차기 전에 E로 거두세요.", "많이 찼을 때 거둘수록 크게 베지만, 가득 차면 체력을 잃습니다."],
	"rubelia": ["교감", "정령과 함께 싸우면 오릅니다. 높을수록 정령이 강해지고 E가 오래갑니다.", "정령이 돕거나 막아 낼 때 오르고, E를 쓰면 일부만 남습니다."],
	"louis": ["전하", "대검으로 때리면 모입니다. 많이 모아 E를 쓸수록 강합니다.", "톱니를 맞물려도 모입니다. 번개의 창과 되갚는 번개에 조금씩 씁니다."],
	"robin": ["정령의 호의", "불, 물, 바람의 정령을 번갈아 부르면 오르고, 모든 피해가 늘어납니다.", "같은 정령을 이어 부르면 조금 내려가고, E를 쓰면 절반이 됩니다."],
	"florain": ["맛의 기록", "기본 공격과 Q로 적에게 맞힌 맛입니다. 세 칸이 차면 E로 요리합니다.", "매운맛 셋은 폭발, 단맛 셋은 회복 음식, 쓴맛 셋은 약화 김, 세 맛 하나씩은 특선 요리입니다."],
	"cheshire": ["덱", "남은 카드와 켜진 문양입니다. 우클릭으로 섞으면 문양이 바뀝니다.", "눈금보다 적게 남았을 때 섞으면 다음 여섯 번의 카드가 강해집니다."],
	"iskazena": ["영혼", "쓰러진 적에게서 모은 영혼입니다. 탐사가 끝날 때까지 남습니다.", "적은 하나, 정예는 셋, 보스는 여덟을 남깁니다."],
}
## 설명창에 적는 짧은 설명(좌클릭, 우클릭, Q, E). 자세한 설명은 출발 화면이 Heroes의 skills로 보여 준다
const BRIEF := {
	"lisha": ["세 번 이어 베고, 세 번째가 가장 강합니다.", "막은 만큼 보호막을 얻습니다. 맞기 직전에 들면 더 얻습니다.", "방패를 던지고, 다시 누르면 방패로 돌진합니다.", "잠시 쓰러지지 않고, 끝날 때 보호막만큼 강한 충격파가 터집니다."],
	"boden": ["여러 번 맞히면 의혹이 쌓입니다.", "막으면서 재장전하고, 막아 낸 적에게도 의혹을 붙입니다.", "뒤로 물러나며 드론을 남깁니다. 드론이 포착한 적은 피해를 나눠 받습니다.", "의혹과 포착한 적이 많을수록 크게 터집니다."],
	"sirius": ["때릴수록 외상이 쌓이고, 외상에는 이자가 붙습니다.", "맞기 직전에 누르면 흘리고 받아칩니다. 때린 적에게는 외상이 붙습니다.", "달려가 붙잡은 적을 던집니다.", "커서에서 가까운 적을 여러 번 때립니다. 그동안 적이 쓰러지면 바로 다시 쓸 수 있습니다."],
	"bryn": ["적에게 가시를 박습니다. 가득 차면 세 번째 타격이나 Q로 터뜨립니다.", "맞기 직전에 누르면 받아칩니다. 4초 안에 다시 누르면 계약자와 함께 보호막을 얻습니다.", "계약자의 주변에 덩굴이 솟아 적을 묶고, 맞은 적이 많을수록 체력을 회복합니다.", "체력을 내고 낙인을 새깁니다. E를 누른 뒤 좌클릭은 힘, 우클릭은 견딤, Q는 활력입니다."],
	"baekha": ["커서 자리에 검을 던져 꽂고, 지나는 길의 적을 꿰뚫습니다.", "꽂힌 검을 거두며 벱니다. 맞기 직전에 누르면 공격도 흘립니다.", "커서를 올린 검으로 날아가며 벱니다.", "좌클릭이 강한 검격으로 바뀌고 잠식이 쌓입니다. 다시 누르면 쌓인 만큼 크게 벱니다."],
	"rubelia": ["세 번 이어 벱니다. 마지막 타격에 맞은 적에게 정령이 달려듭니다.", "정령이 막고 주변을 벱니다. 오닉스는 적을 밀어내고, 페블스는 보호막을 더 줍니다.", "정령을 풀어놓고 다른 정령을 부릅니다. 다시 누르면 풀어놓은 정령과 자리를 바꿉니다.", "오닉스는 쌍검, 페블스는 대검이 됩니다. 다시 누르면 힘을 터뜨리며 몸을 던집니다."],
	"louis": ["느리고 무겁게 휘두르고, 맞힐 때마다 전하를 모읍니다.", "맞기 직전에 누르면 공격을 흘립니다. 길게 누르면 술식을 두르고, 놓으면 번개의 창을 던집니다.", "볼트가 벼락을 부르는 마법진을 새깁니다. 다시 누르면 볼트에게 이동합니다.", "볼트와 마법진을 번개로 잇고, 겨눈 곳에 큰 벼락을 떨어뜨립니다. 전하를 모두 씁니다."],
	"robin": ["화살 6발을 이어 쏘고, 마지막 화살은 불씨를 남깁니다.", "맞기 직전에 누르면 흘리고, 주변의 적을 밀치고 적십니다.", "바람을 타고 뛰며 화살통을 채웁니다. 다음 화살 3발이 적을 꿰뚫습니다.", "화살비를 쏟고, 적에게 남은 불씨와 바람, 물기를 모두 터뜨립니다."],
	"florain": ["매운맛은 터지고, 단맛은 일행을 회복시키고, 쓴맛은 적을 약화시킵니다.", "누를 때마다 맛이 바뀝니다. 맞기 직전에 누르면 공격을 흘리고 김이 터집니다.", "바람을 타고 날아가며, 지금 맛의 효과를 남깁니다.", "적에게 맞힌 맛 세 가지로 요리합니다. 바닥의 음식은 누구든 먹을 수 있습니다."],
	"cheshire": ["카드 세 장을 부채꼴로 던집니다.", "덱을 섞고 문양 하나를 켭니다. 맞기 직전에 누르면 공격도 튕겨 냅니다.", "분신을 남기고 숨습니다. 숨어 있다가 던지는 첫 카드는 훨씬 강합니다.", "방금 쓴 우클릭이나 Q를 더 크게 흉내 냅니다."],
	"iskazena": ["앞을 두 번 베고, 세 번째는 주변을 모두 벱니다. 도끼가 손에 있어야 합니다.", "모든 방향을 막습니다. 막으면서 좌클릭하면 영혼 셋을 써서 주변을 크게 베고, 3초 동안 좌클릭이 강해집니다.", "도끼를 던집니다. 맞히면 달려들어 5초 동안 강해지고, 빗나가면 주우러 가야 합니다.", "켜 두면 체력이 줄고, 체력이 적을수록 빠르고 강해집니다. 다시 누르면 끕니다."],
}
## 붙어 있는 것을 보여 주는 차례
const SOURCES: Array[String] = ["relic", "upgrade", "form", "pact", "vending", "own", "keepsake", "recorder"]
## 수치 이름과 사건이 어느 기술의 것인가
const STATS := {"throw": "q", "hover": "q", "leap": "q", "guard": "guard", "magic": "guard", "attack": "attack", "q": "q", "e": "e", "dash": "dash", "call": "call"}
## 어떤 기술로 때리든 듣는 수치. 조건이 기술을 가리키면 그 기술의 것이다
const LIFTS: Array[String] = ["damage", "crit", "crit_damage"]
const TAGS := {"leap": "q", "throw": "q", "step1": "attack", "step2": "attack", "step3": "attack"}
const EVENTS := {"swing": "attack", "guard": "guard", "mist": "guard", "throw": "q", "catch": "q", "leap_end": "q", "dash_start": "dash", "dash_end": "dash", "evade": "dash", "e_start": "e", "e_end": "e", "call": "call"}
## 설명에 이 말이 나오면 그 기술에 관한 것이다
const SAID := {"attack": ["기본 공격"], "guard": ["저스트 가드", "공격을 막으면", "막을 때", "막아 내", "막아 낼", "막기의", "막기 게이지"], "q": ["{Q"], "e": ["{E"], "dash": ["대쉬"], "call": ["지원 요청", "지원 게이지"]}
## 개조 부품과 장비 형태는 그 모험가의 말로 적혀 있다
const OWN := {
	"lisha": {"q": ["방패 돌진", "방패로 돌진", "던진 방패", "날아가는 방패", "방패를 다시", "방패를 던"]},
	"boden": {"attack": ["의혹이 쌓", "기관권총", "탄창", "의혹이 가득", "맞힐 때마다"], "guard": ["막는 동안", "막아 낸", "재장전", "막으면서"], "q": ["현장 중계", "포착"], "e": ["생방송", "결론"]},
	"sirius": {"attack": ["외상이 {a}", "외상도", "외상은"], "guard": ["받아치", "받아친", "즉시 청구"], "q": ["방문 수금", "던져진"], "e": ["강제 집행", "외상", "수리 부품"]},
	"bryn": {"attack": ["덩굴 낫", "가시가 ", "가시의 피해"], "guard": ["가시 계약", "받아치"], "q": ["가시 화원"], "e": ["열매", "낙인", "대가", "이자"]},
	"baekha": {"attack": ["꽂힌 검", "던진 검", "검이 꽂힌", "마지막 타격", "검이 다시 차", "가질 수 있는 검", "검을 다섯"], "guard": ["흘려 베기", "거두는 검"], "q": ["검으로 날아"], "e": ["청명검", "잠식"]},
	"rubelia": {"attack": ["정령의 피해", "타격", "오닉스가 회복"], "guard": ["반격의 피해"], "q": ["정령을 보내면", "정령을 보낼", "정령 보내기", "정령을 30%", "페블스가 나올"], "e": ["정령 무장", "교감"]},
	"louis": {"attack": ["타격", "타격이 맞물", "톱니가 맞물", "빨리 모입"], "guard": ["빨리 모입", "역전류", "술식", "번개의 창"], "q": ["볼트", "마법진"], "e": ["모든 톱니"]},
	"robin": {"attack": ["불화살", "바람 화살", "불씨"], "guard": ["운디네의 물결"], "q": ["실프의 바람", "바람 화살", "바람을 타고"], "e": ["일제 사격", "호의"]},
	"florain": {"attack": ["화살"], "guard": ["아지랑이", "불이 "], "q": ["실피의 바람"], "e": ["요리", "음식", "기록"]},
	"cheshire": {"attack": ["카드를 ", "승부수", "덱이", "하트의", "다이아몬드의", "첫 카드"], "guard": ["셔플", "승부수", "덱을 섞", "문양이 켜"], "q": ["분신", "숨어 있다가"], "e": ["흉내"], "dash": ["순간이동"]},
	"iskazena": {"attack": ["영혼을 실은"], "guard": ["영혼을 실은", "영혼을 하나"], "q": ["도끼를 맞힌", "도끼가", "달려들"], "e": ["영혼 전사", "영혼이 "]},
}


## {say(기술 설명), facts(지금 수치), items([{name, note(레벨), text, color, line, icon}]), all(모든 기술에 듣는 것의 이름)}
static func of(hero: Hero, slot: String) -> Dictionary:
	if slot == "gauge":
		return {"say": GAUGES[hero.id][2], "facts": [], "items": [], "all": []}
	var mods := hero.game.mods
	var at := KEYS.find(slot)
	var data := {"full": 0.0}
	if at < 5:
		data = hero.slots()[at]
	var say: String = OWN_DASH.get(hero.id, DASH) if slot == "dash" else (CALL if slot == "call" else BRIEF[hero.id][at])
	if slot == "call" and not mods.of_source("relic").any(func(e: Dictionary) -> bool: return e["data"].get("slot", "") == "call"):
		say = CALL_EMPTY
	var items: Array[Dictionary] = []
	var every: Array[String] = []
	for source: String in SOURCES:
		for entry in mods.of_source(source):
			# 아직 강화하지 않은 장비 형태는 바꾸는 것이 없다
			if source == "form" and Mods.describe(entry["data"], entry) == entry["data"].get("zero", ""):
				continue
			if slot in touches(hero.id, entry["data"]):
				items.append(_item(hero, source, entry))
			elif slot != "call" and slot != "dash" and _lifts_all(entry["data"]):
				every.append(entry["data"]["name"] if source != "pact" else Pacts.find(entry["id"])["name"])
	return {"say": say, "facts": _facts(hero, slot, data), "items": items, "all": every}


static func _item(hero: Hero, source: String, entry: Dictionary) -> Dictionary:
	var data: Dictionary = entry["data"]
	if source == "relic":
		var note: String = "레벨 %d" % entry["level"] if entry["level"] > 1 else ""
		return {"name": data["name"], "note": note, "text": Mods.describe(data, entry), "color": Relics.LINES[data["line"]]["color"], "line": data["line"], "icon": Offers.icon(hero.id, data)}
	var text := Mods.describe(data, entry) if source != "pact" else Pacts.describe(entry["id"]).replace("\n\n", "  ")
	return {"name": data["name"], "note": "", "text": text, "color": Chart.GOLD, "line": "part", "icon": ""}


## 이 보정이 건드리는 기술들
static func touches(hero: String, data: Dictionary) -> Array[String]:
	var out: Array[String] = []
	if data.has("slot"):
		out.append(data["slot"] if data["slot"] != "magic" else "guard")
	_walk(data, out)
	var text := String(data.get("desc", "")) + String(data.get("gain", ""))
	for slot: String in KEYS:
		for word: String in SAID[slot] + OWN.get(hero, {}).get(slot, []):
			if text.contains(word) and not slot in out:
				out.append(slot)
	return out


## 수치와 사건을 훑는다. 잠깐 붙는 보정(grant) 안쪽까지 본다
static func _walk(data: Dictionary, out: Array[String]) -> void:
	for spec: Dictionary in data.get("stats", []):
		_note(STATS.get(String(spec["stat"]).get_slice("_", 0), ""), out)
		if spec["stat"] in LIFTS:
			_aimed(spec.get("when", {})).map(func(slot: String) -> void: _note(slot, out))
	for spec: Dictionary in data.get("on", []):
		_note(EVENTS.get(spec["event"], ""), out)
		if spec["event"] in ["hit", "effect_hit"]:
			_aimed(spec.get("when", {})).map(func(slot: String) -> void: _note(slot, out))
		if spec.get("data") is Dictionary:
			_walk(spec["data"], out)


## 조건이 가리키는 기술들. 가리키지 않으면 비어 있다
static func _aimed(when: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for slot: String in when.get("slots", []) + [when.get("slot", ""), TAGS.get(when.get("tag", ""), "")]:
		_note(slot if slot != "magic" else "guard", out)
	return out


static func _note(slot: String, out: Array[String]) -> void:
	if slot != "" and not slot in out:
		out.append(slot)


## 어떤 기술로 때리든 세지는 것
static func _lifts_all(data: Dictionary) -> bool:
	if data.get("stats", []).any(func(s: Dictionary) -> bool: return s["stat"] in LIFTS and _aimed(s.get("when", {})).is_empty()):
		return true
	return data.get("on", []).any(func(s: Dictionary) -> bool: return s.get("data") is Dictionary and _lifts_all(s["data"]))


## 지금의 수치. 모험가마다의 균형 배율은 빼고, 얻은 것이 바꾼 만큼만 보여 준다
static func _facts(hero: Hero, slot: String, data: Dictionary) -> Array[String]:
	var mods := hero.game.mods
	var out: Array[String] = []
	var part := slot if slot != "guard" else "magic"
	if slot in ["attack", "guard", "q", "e", "dash"]:
		var titles: Array[String] = ["damage", part + "_damage"]
		var plain := 1.0
		for title in titles:
			plain *= float(mods.scale.get(title, 1.0))
		var now := mods.stat_of(titles, 1.0)
		if slot == "attack":
			var hits := hero.attacks().map(func(a: Dictionary) -> String: return _number(a["damage"] * now))
			out.append("피해 " + " / ".join(hits))
		var change := roundi((now / plain - 1.0) * 100.0)
		if change != 0 and slot == "attack":
			out[0] += " (%s%d%%)" % ["+" if change > 0 else "-", absi(change)]
		elif change != 0:
			out.append("%s %s%d%%" % [Words.turned("막을 때 나가는 공격의 피해") if slot == "guard" else "피해", "+" if change > 0 else "-", absi(change)])
		if slot != "dash":
			var crit := mods.stat_of(["crit", part + "_crit"], 0.0)
			if crit > 0.0:
				var times := Words.crit_times(mods)
				out.append("치명타 %d%% (피해 %s배)" % [roundi(crit * 100.0), times])
	if slot == "attack":
		var pace := roundi((mods.stat("attack_speed", 1.0) / float(mods.scale.get("attack_speed", 1.0)) - 1.0) * 100.0)
		if pace != 0:
			out.append("공격 속도 %s%d%%" % ["+" if pace > 0 else "-", absi(pace)])
	elif slot == "guard":
		if hero.counters():
			out.append("받아칠 수 있는 시간 %s초" % String.num(hero.counter_window(), 2))
	if slot in ["guard", "q", "e", "dash"] and data["full"] > 0.0:
		var haste := mods.haste({"guard": "guard_cooldown", "q": "throw_cooldown", "e": "e_cooldown", "dash": "dash_cooldown"}[slot])
		out.append("대기시간 %s초" % _number(data["full"]) + (" (스킬 가속 %d)" % roundi(haste) if haste > 0.0 else ""))
	if slot == "dash":
		var times := int(mods.stat("dash_count", 1.0))
		if times > 1:
			out.append("이어서 %d번" % times)
	return out


static func _number(value: float) -> String:
	return String.num(value, 1).trim_suffix(".0")
