class_name Rewards
extends RefCounted
## 문 보상의 종류, 가방 뽑기, 이름. 실제로 주는 일은 RunDirector.give가 한다.
## 보상: {type, line, amount, boost, skull, lines(계열 충돌)}

const NAMES := {"relic": "유물", "swift": "보든의 유물", "far": "먼 빛의 유물", "resonance": "연마석", "life": "생명 유지 장치", "credits": "크레딧",
	"upgrade": "개조 부품", "shard": "기록 조각", "part": "부품", "card": "인증 카드", "beans": "원두", "fine_beans": "특급 원두",
	"antimatter": "반전 물질", "floatstone": "부양석", "trial": "갈림길의 시험", "heal": "회복", "call": "지원 게이지", "rush_gift": "보스 러시의 보상"}
const ABOUT := {"swift": "더 빠른 움직임과 공격", "resonance": "가진 유물 하나의 레벨 올리기", "life": "최대 체력 늘리기", "upgrade": "기술 하나를 크게 바꾸기"}
## 중도 참여한 사람도 받는 보상. 크레딧은 일행이 번 평균을 한꺼번에 주고, 영구 재화는 주지 않는다
const KEPT: Array[String] = ["relic", "swift", "resonance", "upgrade", "life", "rarity_up"]
const GOLD_COLOR := Color(1.0, 0.8, 0.35)
const BLUE_COLOR := Color(0.45, 0.7, 1.0)


static func is_gold(reward: Dictionary) -> bool:
	return not reward["type"] in RunRules.BLUE_BAG


## 문 하나의 보상. taken은 같은 갈림길에 이미 나온 보상, exclude는 다시 뽑을 때 피할 보상
static func draw(state: RunState, rng: RandomNumberGenerator, taken: Array = [], force_gold: bool = false, force_blue: bool = false) -> Dictionary:
	var ratio: float = Regions.ALL[state.region]["blue"] * pow(RunRules.BLUE_STREAK, state.blue_streak)
	ratio -= state.mods.stat("gold_chance", 0.0)
	var gold := (rng.randf() >= ratio or force_gold) and not force_blue
	var bag: Array = state.bag_gold if gold else state.bag_blue
	var fits := _fitting(state, bag, taken)
	if fits.is_empty():
		bag.clear()
		var fresh: Dictionary = RunRules.GOLD_BAG if gold else RunRules.BLUE_BAG
		for type: String in fresh:
			for i in int(fresh[type]):
				bag.append(type)
		fits = _fitting(state, bag, taken)
	var type: String = "credits" if fits.is_empty() else bag.pop_at(fits[rng.randi_range(0, fits.size() - 1)])
	var reward := {"type": type}
	if type == "relic":
		var lines := _free_lines(state, taken)
		reward["line"] = _drawn(state, lines, rng)
		# 계열 물건은 다음 유물의 계열을 정한다(계열 충돌은 나오지 않는다)
		var gift := MetaRules.gift_line(state)
		if lines.has(gift):
			reward["line"] = gift
		var met := Offers.met_lines(state)
		if not lines.has(gift) and met.size() >= 2 and rng.randf() < RunRules.TRIAL:
			var first := rng.randi_range(0, met.size() - 1)
			var second := (first + rng.randi_range(1, met.size() - 1)) % met.size()
			reward = {"type": "trial", "lines": [met[first], met[second]]}
	return reward


## 고정한 조력자의 유물이 자주, 많이 모은 사람의 유물이 조금 더 자주 나온다. 한 사람을 노리고 모을 수 있게
static func _drawn(state: RunState, lines: Array[String], rng: RandomNumberGenerator) -> String:
	var ids: Array = state.mods.of_source("relic").map(func(e: Dictionary) -> String: return e["id"])
	var weights := lines.map(func(line: String) -> float: return 1.0 + RunRules.DRAWN * mini(Links.count_of(ids, line), RunRules.DRAWN_MOST) + (RunRules.DRAWN_PIN if line == state.pinned else 0.0))
	var at: float = rng.randf() * weights.reduce(func(a: float, b: float) -> float: return a + b, 0.0)
	for i in lines.size():
		at -= weights[i]
		if at < 0.0:
			return lines[i]
	return lines[-1]


static func _free_lines(state: RunState, taken: Array) -> Array[String]:
	return Offers.lines(state).filter(func(line: String) -> bool:
		return not taken.any(func(r: Dictionary) -> bool: return r.get("line", "") == line))


## 지금 줄 수 있는 보상의 가방 안 자리
static func _fitting(state: RunState, bag: Array, taken: Array) -> Array[int]:
	var out: Array[int] = []
	var relics := state.mods.of_source("relic")
	for i in bag.size():
		var type: String = bag[i]
		var ok := true
		match type:
			"relic":
				ok = not _free_lines(state, taken).is_empty()
			"swift":
				# 첫 유물은 반드시 계열 유물
				ok = not relics.is_empty() and Offers.has_offer(state, "swift") and Offers.helping(state, "swift")
			"resonance":
				ok = not Offers.levelable(state).is_empty()
			"upgrade":
				ok = state.mods.of_source("upgrade").size() < RunRules.UPGRADE_MAX[state.region] and not _upgrades_left(state).is_empty()
		if ok and type != "relic" and taken.any(func(r: Dictionary) -> bool: return r["type"] == type):
			ok = false
		if ok:
			out.append(i)
	return out


static func _upgrades_left(state: RunState) -> Array:
	return Upgrades.ALL.keys().filter(func(id: String) -> bool: return Upgrades.fits(id, state))


## 표에 정해진 수량. amount가 이미 있으면 그대로
static func amount(reward: Dictionary) -> int:
	if reward.has("amount"):
		return int(reward["amount"])
	var row: Array = RunRules.AMOUNTS.get(reward["type"], [1, 1, 1])
	return row[2] if reward.get("boost", false) else (row[1] if reward.get("skull", false) else row[0])


static func title(reward: Dictionary) -> String:
	if reward.is_empty():
		return ""
	var type: String = reward["type"]
	if type == "trial":
		return "갈림길의 시험: %s · %s" % [Relics.short(reward["lines"][0]), Relics.short(reward["lines"][1])]
	var text: String = NAMES.get(type, type)
	if type == "rush_gift":
		return "유물 %d개" % reward["relics"] + ("와 개조 부품 %d개" % reward["upgrades"] if reward["upgrades"] > 0 else "")
	if reward.get("line", "") in Relics.LINES:
		text = Relics.LINES[reward["line"]]["name"]
	elif amount(reward) > 1:
		text += " %d" % amount(reward)
	return text + (" ★" if reward.get("boost", false) else "")


## 문에 적는 한 줄: 그 계열이나 보상이 하는 일
static func about(reward: Dictionary) -> String:
	if reward["type"] == "trial":
		return "한 사람의 유물을 먼저 받고, 다른 사람과 겨뤄 이기면 그 유물도 받습니다"
	if reward.get("line", "") in Relics.LINES:
		return Relics.LINES[reward["line"]]["about"]
	return ABOUT.get(reward["type"], "")


static func color(reward: Dictionary) -> Color:
	if reward.get("line", "") in Relics.LINES:
		return Relics.LINES[reward["line"]]["color"]
	return GOLD_COLOR if is_gold(reward) else BLUE_COLOR
