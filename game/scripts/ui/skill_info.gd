class_name SkillInfo
extends RefCounted
## 화면 아래 기술 칸의 설명: 그 기술이 지금 어떤 기술이고, 가진 것 가운데 무엇이 그 기술을 바꾸고 있는가.
## 상태는 읽기만 한다. 보여 주는 일은 SkillTip이 한다

const KEYS: Array[String] = ["attack", "guard", "q", "e", "dash", "call"]
const DASH := "빠르게 몸을 날립니다. 그동안에는 공격에 맞지 않습니다."
## 대쉬가 남다른 모험가
const OWN_DASH := {"cheshire": "움직이는 쪽으로 순간이동합니다. 있던 자리에서 카드가 터져 주변에 피해를 주고, 그동안에는 공격에 맞지 않습니다."}
const CALL := "지원 게이지를 써서 동료의 도움을 부릅니다. 게이지가 4칸 모두 찼을 때 쓰면 훨씬 강합니다."
const CALL_EMPTY := "아직 비어 있습니다. 이름이 '지원'으로 끝나는 유물을 얻으면 이 칸이 열려, R로 동료의 도움을 부를 수 있습니다. 부르는 데 쓰는 게이지는 적과 싸우는 동안 찹니다."
## 기술 칸 위의 막대: 이름, 한 줄 설명, 자세한 설명
const GAUGES := {
	"lisha": ["", "", ""],
	"boden": ["화제성", "서로 다른 기술을 섞어 쓰면 오릅니다. 40부터 후원이 들어오고, 80부터 선물이 더 붙습니다.", "기술을 번갈아 쓰거나 적을 쓰러뜨리면 오르고, 3초 동안 아무것도 하지 않으면 내려갑니다. 40을 넘으면 걸음과 재장전이 빨라지고 싸우는 동안 크레딧을 후원받습니다. 80을 넘으면 지원 게이지, 회복 구슬, 공격력 가운데 하나를 더 받고, 포착된 적이 나눠 받는 피해도 늘어납니다. 전투를 완벽하게 또는 아슬아슬하게 이기면 시청자가 늘고, 시청자가 많을수록 후원이 커집니다."],
	"sirius": ["강제 집행", "E를 지금 쓰면 때리는 횟수입니다. 커서에서 가까운 적의 외상이 많을수록 늘어납니다.", "커서에서 가장 가까운 적에게 강제 집행(E)을 쓰면 몇 번 때리는지입니다. 기본은 여섯 번이고, 외상이 16 쌓일 때마다 한 번 늘어납니다. 외상은 두면 이자가 붙어 저절로 불어납니다."],
	"bryn": ["낙인", "E로 열매를 먹으면 한 칸이 찹니다. 세 칸까지 함께 이어집니다.", "열매를 먹으면 새겨지는 힘입니다. 힘(붉은색)은 피해, 견딤(은색)은 받는 피해, 활력(노란색)은 빠르기를 올리며, 모두 계약자에게 붙습니다. 세 칸이 찬 뒤에 또 먹으면 가장 오래된 낙인이 사라집니다."],
	"baekha": ["잠식", "청명검을 뽑으면 차오릅니다. 가득 차기 전에 E로 거두세요.", "청명검(E)을 뽑은 동안, 그리고 때릴 때마다 차오릅니다. 많이 찼을 때 거둘수록 크게 베지만, 가득 차면 체력을 잃습니다. 검을 거두면 천천히 내려갑니다."],
	"rubelia": ["교감", "정령과 함께 싸우면 오릅니다. 높을수록 정령이 강해지고 E가 오래갑니다.", "정령이 공격을 돕거나, 정령을 보내거나, 막아 낼 때 오릅니다. 높을수록 정령의 피해가 커지고 정령 무장(E)이 오래갑니다. 정령 무장을 쓰면 일부만 남습니다."],
	"louis": ["전하", "대검으로 때리면 모입니다. 많이 모아 E를 쓸수록 강합니다.", "대검을 맞히거나 톱니를 맞물리면 모입니다. 모든 톱니(E)가 모은 전하를 한꺼번에 쓰며, 많을수록 피해가 커집니다. 역전류로 공격을 흘릴 때도 조금 씁니다."],
	"robin": ["정령의 호의", "불, 물, 바람의 정령을 번갈아 부르면 오르고, 모든 피해가 늘어납니다.", "마지막 화살은 샐러맨더(불), 운디네의 물결(우클릭)은 운디네(물), 실프의 바람(Q)은 실프(바람)를 부릅니다. 앞서 부른 정령과 다른 정령을 부르면 오르고, 같은 정령을 이어 부르면 조금 내려갑니다. 많을수록 모든 피해가 늘어나며, 일제 사격(E)을 쓰면 절반이 됩니다."],
	"florain": ["맛의 기록", "최근에 쓴 맛 세 가지입니다. 세 칸이 차면 E로 요리합니다.", "화살을 쏘거나, 공격을 흘리거나, 실피의 바람을 쓰면 그때의 맛이 한 칸 남습니다. 매운맛 셋은 폭발, 단맛 셋은 회복 음식, 쓴맛 셋은 약화 김이고, 세 맛을 하나씩 쓰면 특선 요리입니다. 순서는 상관없습니다. '불'은 아지랑이로 공격을 흘리면 오르고, 높을수록 요리가 강해집니다."],
	"cheshire": ["덱", "남은 카드와 켜진 문양입니다. 우클릭으로 섞으면 문양이 바뀝니다.", "카드는 모두 54장이고 한 번에 세 장씩 던집니다. 우클릭으로 섞으면 덱이 다시 차고, 방금 쓰던 것과 다른 문양 하나가 켜져 그 덱이 끝날 때까지 이어집니다. 눈금보다 적게 남았을 때 섞으면 '승부수'가 되어 다음 여섯 번의 카드가 강해집니다. 카드를 다 쓰면 잠시 뒤 저절로 섞이지만, 이때는 문양이 켜지지 않습니다."],
	"iskazena": ["영혼", "쓰러진 적에게서 모은 영혼입니다. 탐사가 끝날 때까지 남습니다.", "적이 쓰러지면 영혼이 하나, 정예는 셋, 보스는 여덟이 램프로 날아옵니다. 막으면서 좌클릭하면 셋을 써서 다음 세 번의 공격이 강해집니다. 광애(E)를 켠 채 체력이 30% 아래로 내려가면 체력 대신 영혼이 타고, 그동안 영혼 전사가 함께 벱니다."],
}
## 박자를 맞추면 생기는 추가 효과(Heroes의 timing)를 어느 기술의 설명에 붙이는가
const TIMING := {"lisha": "guard", "boden": "guard", "sirius": "guard", "bryn": "e", "baekha": "q", "rubelia": "q", "louis": "attack", "robin": "attack", "florain": "e", "cheshire": "guard", "iskazena": "guard"}
## 붙어 있는 것을 보여 주는 차례와 이름
const SOURCES := {"relic": "", "upgrade": "개조 부품", "form": "장비 형태", "pact": "계약", "vending": "자동 판매기", "own": "이야기에서 얻은 힘", "keepsake": "소지품", "recorder": "항해 기록기"}
## 수치 이름과 사건이 어느 기술의 것인가
const STATS := {"throw": "q", "hover": "q", "leap": "q", "guard": "guard", "magic": "guard", "attack": "attack", "q": "q", "e": "e", "dash": "dash", "call": "call"}
## 어떤 기술로 때리든 듣는 수치. 조건이 기술을 가리키면 그 기술의 것이다
const LIFTS: Array[String] = ["damage", "crit", "crit_damage"]
const TAGS := {"leap": "q", "throw": "q", "step1": "attack", "step2": "attack", "step3": "attack"}
const EVENTS := {"swing": "attack", "guard": "guard", "mist": "guard", "throw": "q", "catch": "q", "leap_end": "q", "dash_start": "dash", "dash_end": "dash", "evade": "dash", "e_start": "e", "e_end": "e", "call": "call"}
## 설명에 이 말이 나오면 그 기술에 관한 것이다
const SAID := {"attack": ["기본 공격"], "guard": ["공격을 막으면", "막을 때", "막아 내", "막아 낼", "막기의", "막기 게이지"], "q": ["{Q"], "e": ["{E"], "dash": ["대쉬"], "call": ["지원 요청", "지원 게이지"]}
## 개조 부품과 장비 형태는 그 모험가의 말로 적혀 있다
const OWN := {
	"lisha": {"q": ["방패 돌진", "방패로 돌진", "던진 방패", "날아가는 방패", "방패를 다시", "방패를 던"]},
	"boden": {"attack": ["기관권총", "탄창", "의혹이 가득", "맞힐 때마다"], "guard": ["막는 동안", "막아 낸", "재장전", "막으면서"], "q": ["현장 중계", "포착"], "e": ["생방송", "결론"]},
	"sirius": {"attack": ["외상이 {a}", "외상도", "외상은"], "guard": ["받아치", "받아친", "즉시 청구"], "q": ["방문 수금", "던져진"], "e": ["강제 집행", "외상", "수리 부품"]},
	"bryn": {"attack": ["덩굴 낫", "가시가 ", "가시의 피해"], "guard": ["가시 계약", "받아치"], "q": ["덩굴이", "덩굴로"], "e": ["열매", "낙인", "대가", "이자"]},
	"baekha": {"attack": ["던진 검", "검이 꽂힌", "마지막 타격", "검이 다시 차", "가질 수 있는 검", "검을 다섯"], "guard": ["흘려 베기", "거두는 검"], "q": ["검으로 날아"], "e": ["청명검", "잠식"]},
	"rubelia": {"attack": ["정령의 피해", "타격", "오닉스가 회복"], "guard": ["반격의 피해"], "q": ["정령을 보낼", "정령 보내기", "정령을 30%", "페블스가 나올"], "e": ["정령 무장", "교감"]},
	"louis": {"attack": ["타격", "타격이 맞물", "톱니가 맞물", "빨리 모입"], "guard": ["빨리 모입", "역전류"], "q": ["볼트", "장치"], "e": ["모든 톱니"]},
	"robin": {"attack": ["불화살", "바람 화살", "불씨"], "guard": ["운디네의 물결"], "q": ["실프의 바람", "바람 화살", "바람을 타고"], "e": ["일제 사격", "호의"]},
	"florain": {"attack": ["화살"], "guard": ["아지랑이", "불이 "], "q": ["실피의 바람"], "e": ["요리", "음식", "기록"]},
	"cheshire": {"attack": ["카드를 ", "승부수", "덱이", "하트의", "다이아몬드의", "첫 카드"], "guard": ["승부수", "덱을 섞", "문양이 켜"], "q": ["분신", "숨어 있다가"], "e": ["흉내"], "dash": ["순간이동"]},
	"iskazena": {"attack": ["영혼을 실은"], "guard": ["영혼을 실은", "영혼을 하나"], "q": ["도끼를 맞힌", "도끼가", "달려들"], "e": ["영혼 전사", "영혼이 "]},
}


## {key, name, say(기술 설명), facts(지금 수치), items([{name, note, text, color, line, icon}]), all(모든 기술에 듣는 것의 이름)}
static func of(hero: Hero, slot: String) -> Dictionary:
	if slot == "gauge":
		var about: Array = GAUGES[hero.id]
		return {"key": "", "name": about[0], "say": about[2], "facts": [hero.gauge().get("text", "")], "items": [], "all": [], "plain": true}
	var mods := hero.game.mods
	var at := KEYS.find(slot)
	var data := {"key": "R", "name": "지원 요청", "full": 0.0}
	if at < 5:
		data = hero.slots()[at]
	var say: String = OWN_DASH.get(hero.id, DASH) if slot == "dash" else (CALL if slot == "call" else Heroes.ALL[hero.id]["skills"][at][3])
	if slot == "call" and not mods.of_source("relic").any(func(e: Dictionary) -> bool: return e["data"].get("slot", "") == "call"):
		say = CALL_EMPTY
	if TIMING.get(hero.id, "") == slot:
		say += "\n박자  " + Heroes.ALL[hero.id]["timing"]
	var items: Array[Dictionary] = []
	var every: Array[String] = []
	for source: String in SOURCES:
		for entry in mods.of_source(source):
			var about := touches(hero.id, entry["data"])
			if slot in about:
				items.append(_item(hero, source, entry))
			elif slot != "call" and slot != "dash" and _lifts_all(entry["data"]):
				every.append(entry["data"]["name"] if source != "pact" else Pacts.find(entry["id"])["name"])
	return {"key": data["key"], "name": data["name"], "say": say, "facts": _facts(hero, slot, data), "items": items, "all": every}


static func _item(hero: Hero, source: String, entry: Dictionary) -> Dictionary:
	var data: Dictionary = entry["data"]
	if source == "relic":
		var note: String = Relics.LINES[data["line"]]["name"]
		if data.has("line2"):
			note = "%s + %s의 유물 · 융합" % [Relics.short(data["line"]), Relics.short(data["line2"])]
		elif data.get("tier", 1) >= 3:
			note += " · 전설"
		else:
			note += " · %s" % Offers.RARITY_NAMES[entry["rarity"]]
		if entry["level"] > 1:
			note += " · 레벨 %d" % entry["level"]
		return {"name": data["name"], "note": note, "text": Mods.describe(data, entry), "color": Relics.LINES[data["line"]]["color"], "line": data["line"], "icon": Offers.icon(hero.id, data)}
	var text := Mods.describe(data, entry) if source != "pact" else Pacts.describe(entry["id"]).replace("\n\n", "  ")
	return {"name": data["name"], "note": SOURCES[source], "text": text, "color": Chart.GOLD, "line": "part", "icon": ""}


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
				out.append("치명타 확률 %d%%" % roundi(crit * 100.0))
				var hurts := "" if slot != "attack" else " (%s)" % " / ".join(hero.attacks().map(func(a: Dictionary) -> String: return _number(a["damage"] * now * mods.stat("crit_damage", Mods.CRIT))))
				out.append("치명타면 피해 %s배%s" % [times, hurts])
	if slot == "attack":
		var pace := roundi((mods.stat("attack_speed", 1.0) / float(mods.scale.get("attack_speed", 1.0)) - 1.0) * 100.0)
		if pace != 0:
			out.append("공격 속도 %s%d%%" % ["+" if pace > 0 else "-", absi(pace)])
	elif slot == "guard":
		if hero.counters():
			out.append("받아칠 수 있는 시간 %s초" % String.num(hero.counter_window(), 2))
		else:
			out.append("모든 방향을 막음" if hero.guard_angle() >= 360.0 else "앞쪽을 막음")
	if slot in ["guard", "q", "e", "dash"] and data["full"] > 0.0:
		out.append("재사용 대기시간 %s초" % _number(data["full"]))
	if slot == "dash":
		var times := int(mods.stat("dash_count", 1.0))
		if times > 1:
			out.append("이어서 %d번" % times)
	return out


static func _number(value: float) -> String:
	return String.num(value, 1).trim_suffix(".0")
