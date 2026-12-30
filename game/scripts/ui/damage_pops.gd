class_name DamagePops
extends RefCounted
## 적에게 준 피해를 그 적의 머리 위에 숫자로 띄운다. 겉모습만이고 판정과 난수에는 손대지 않는다.
## 직접 때린 피해는 희게, 유물이 낸 피해는 하늘색으로, 상태이상의 피해는 작은 보라색으로, 치명타는 크고 금빛으로 보인다.
## 설정의 '적에게 준 피해를 숫자로 보이기'를 끄면 치명타의 숫자까지 모두 숨는다

const LIFE := 0.75
const CRIT_LIFE := 0.95
## 같은 적에게 이만큼 안에 겹친 같은 기술이나 유물의 피해는 더해서 하나로 보인다
const JOIN := {"hit": 0.09, "relic": 0.12, "status": 0.4}
const MOST := 48
const COLORS := {"hit": Color(1.0, 0.98, 0.94), "relic": Color(0.62, 0.88, 1.0), "status": Color(0.86, 0.66, 1.0)}
const SIZES := {"hit": 23, "relic": 19, "status": 17}
## 잇달아 뜨는 숫자가 겹치지 않게 서는 자리(화면의 가로)
const LANES: Array[float] = [0.0, 30.0, -30.0, 54.0, -54.0]

static var on: bool = true
## 시험용: 화면이 없어도 모은다
static var forced: bool = false

var items: Array[Dictionary] = []
var _lane: Dictionary = {}


## key: 무엇이 낸 피해인가(Combat.ledger_key). mine: 내가 준 피해. 동료의 것은 작고 옅게 보인다
func add(target: Enemy, dealt: float, hit: Combat.Hit, key: String, mine: bool) -> void:
	if not on or dealt <= 0.0 or not (forced or Look.can_draw()):
		return
	var kind := "status" if hit.tags.has("status") else ("relic" if hit.tags.has("effect") else "hit")
	var who := target.get_instance_id()
	for i in range(items.size() - 1, -1, -1):
		var item := items[i]
		if item["who"] == who and item["mine"] == mine and item["kind"] == kind and item["key"] == key and float(item["age"]) <= float(JOIN[kind]):
			item["dealt"] += dealt
			item["crit"] = item["crit"] or hit.crit
			return
	var lane: int = _lane.get(who, 0)
	_lane[who] = (lane + 1) % LANES.size()
	items.append({"who": who, "at": target.position + Vector3(0, target.bar_height() + 0.4, 0), "dealt": dealt, "kind": kind, "key": key, "crit": hit.crit, "mine": mine, "age": 0.0, "lane": LANES[lane]})
	if items.size() > MOST:
		items.pop_front()


## 유물이 낸 치명타: 방금 뜬 숫자를 치명타로 바꾼다
func mark(target: Enemy) -> void:
	for i in range(items.size() - 1, -1, -1):
		if items[i]["who"] == target.get_instance_id() and items[i]["mine"]:
			items[i]["crit"] = true
			return


## 최고 기록의 큰 숫자가 뜰 자리를 비운다
func leave(target: Enemy) -> void:
	items = items.filter(func(item: Dictionary) -> bool: return item["who"] != target.get_instance_id())


func clear() -> void:
	items.clear()
	_lane.clear()


func tick(delta: float) -> void:
	if items.is_empty():
		_lane.clear()
		return
	for item in items:
		item["age"] += delta
	items = items.filter(func(item: Dictionary) -> bool: return item["age"] < (CRIT_LIFE if item["crit"] else LIFE))


func draw(hud: Hud) -> void:
	for item in items:
		# 1보다 작은 피해는 더해질 때까지 보이지 않는다
		if roundi(item["dealt"]) < 1:
			continue
		var crit: bool = item["crit"]
		var spent: float = item["age"] / (CRIT_LIFE if crit else LIFE)
		var ink := minf((1.0 - spent) * 2.6, 1.0)
		var high: float = SIZES[item["kind"]] + (8 if crit else 0)
		if not item["mine"]:
			high *= 0.8
			ink *= 0.6 * Veil.mates
		if ink <= 0.02:
			continue
		# 튀어나오듯 크게 떴다가 제 크기로 줄며 떠오른다
		high *= lerpf(1.45 if crit else 1.25, 1.0, minf(float(item["age"]) * 9.0, 1.0))
		var spot := hud._screen_pos((item["at"] as Vector3) + Vector3(0, (1.0 - pow(1.0 - spent, 2.0)) * 0.9, 0))
		# 치명타는 글자가 길어 다른 숫자의 윗줄에 뜬다
		spot += Vector2(0, -26) if crit else Vector2(item["lane"], 0)
		var tone: Color = Color(1.0, 0.84, 0.3) if crit else COLORS[item["kind"]]
		hud._text(spot, ("치명타! " if crit and item["mine"] else "") + ResultScreen.comma(item["dealt"]), roundi(high), Color(tone, ink))
