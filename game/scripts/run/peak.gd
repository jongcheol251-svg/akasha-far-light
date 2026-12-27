class_name Peak
extends RefCounted
## 고점 표시: 이번 탐사에서 가장 컸던 한 방, 5초 동안의 피해, 끊기지 않고 이은 타격. 판의 기록(record["peak"])에 쌓고 규칙에는 영향이 없다.
## 기록을 크게 넘으면 내 화면에서 숫자가 불타오른다(RunHud). 결산 창과 탐사 기록이 이것을 읽는다

const SPAN := 5.0
## 5초를 나누는 칸
const PARTS := 10
## 이 시간 안에 다시 맞히지 못하면 이은 타격이 끊긴다
const LINK := 2.0
## 이보다 작은 기록은 불태우지 않는다
const HIT_FLOOR := 60.0
const RUSH_FLOOR := 250.0
const CHAIN_FLOOR := 30
## 불태우려면 앞선 기록을 이만큼 넘어야 한다. 조금씩 갈아 치울 때마다 번쩍이지 않게
const BEAT := 1.12
const NAMES := {"hit": "가장 큰 한 방", "rush": "5초 동안의 피해", "chain": "이은 타격"}


static func blank() -> Dictionary:
	return {"hit": 0.0, "hit_by": [], "rush": 0.0, "rush_by": [], "chain": 0, "shown": {"hit": 0.0, "rush": 0.0, "chain": 0}, "bins": [], "slot": 0, "run": 0, "last": -9.0}


## 옛 저장에는 없다
static func of(record: Dictionary) -> Dictionary:
	return record.get_or_add("peak", blank())


## 맞힌 피해 하나를 적는다. by는 함께 터진 것들("relic:이름", "slot:attack"). 불태울 만한 새 기록이면 그 종류를 돌려준다
static func note(record: Dictionary, dealt: float, by: Array) -> Array[String]:
	var out: Array[String] = []
	if dealt <= 0.0:
		return out
	var peak := of(record)
	var now := float(record["time"])
	if dealt > peak["hit"]:
		peak["hit"] = dealt
		peak["hit_by"] = by.slice(0, 6)
	if dealt >= HIT_FLOOR and dealt > float(peak["shown"]["hit"]) * BEAT:
		peak["shown"]["hit"] = dealt
		out.append("hit")
	# 5초의 피해: 반 초짜리 칸 열 개를 돌려 쓴다
	var bins: Array = peak["bins"]
	if bins.size() != PARTS:
		bins.clear()
		for i in PARTS:
			bins.append([0.0, {}])
	var slot := int(now * PARTS / SPAN)
	for i in mini(slot - int(peak["slot"]), PARTS):
		bins[(slot - i) % PARTS] = [0.0, {}]
	peak["slot"] = slot
	var bin: Array = bins[slot % PARTS]
	bin[0] += dealt
	for key: String in by:
		bin[1][key] = float(bin[1].get(key, 0.0)) + dealt / by.size()
	var sum := 0.0
	for item: Array in bins:
		sum += item[0]
	if sum > peak["rush"]:
		peak["rush"] = sum
		var shares := {}
		for item: Array in bins:
			for key: String in item[1]:
				shares[key] = float(shares.get(key, 0.0)) + item[1][key]
		var keys := shares.keys()
		keys.sort_custom(func(a: String, b: String) -> bool: return shares[a] > shares[b] if not is_equal_approx(shares[a], shares[b]) else a < b)
		peak["rush_by"] = keys.slice(0, 6)
	if sum >= RUSH_FLOOR and sum > float(peak["shown"]["rush"]) * 1.25:
		peak["shown"]["rush"] = sum
		out.append("rush")
	peak["run"] = int(peak["run"]) + 1 if now - float(peak["last"]) <= LINK else 1
	peak["last"] = now
	if peak["run"] > int(peak["chain"]):
		peak["chain"] = peak["run"]
		if peak["run"] >= CHAIN_FLOOR and peak["run"] >= int(peak["shown"]["chain"]) + CHAIN_FLOOR:
			peak["shown"]["chain"] = peak["run"]
			out.append("chain")
	return out


## 다치면 이은 타격이 끊긴다
static func broken(record: Dictionary) -> void:
	of(record)["run"] = 0


## 탐사가 끝나면 모험가마다의 최고 기록에 남긴다. 새로 넘은 것의 이름을 돌려준다
static func keep(save: Save, hero: String, record: Dictionary) -> Array[String]:
	var best: Dictionary = save.data["peaks"].get_or_add(hero, {"hit": 0.0, "rush": 0.0, "chain": 0})
	var out: Array[String] = []
	var peak := of(record)
	for kind: String in NAMES:
		if float(peak[kind]) > float(best[kind]):
			if float(best[kind]) > 0.0:
				out.append(kind)
			best[kind] = peak[kind]
	return out
