class_name Status
extends RefCounted
## 상태 이상의 틀. 적과 리샤가 같은 방법으로 받는다.
## mode burst: 시간이 끝나면 power만큼 한 번. tick: interval마다 power×중첩. move: 움직이는 동안 interval마다.
## attack: 다음 공격 때 power. none: 능력치 변화만
## 능력치(중첩마다 더함): dealt 주는 피해, taken 받는 피해, speed 이동, pace 행동 속도
## peak: 이만큼 쌓이면 한 번 크게 터진다. 같은 적에게는 PEAK_REST초 뒤에야 다시 일어난다
##   취기 5번 = 만취: 1초 동안 쓰러진다. 쓰러지지 않는 적(보스, 방어구)은 취기 4번치 피해를 한꺼번에 받는다
##   서리 10번 = 꽁꽁 언다: 1.2초 동안 멈춘다. 보스와 방어구를 두른 적은 얼지 않는다
## 취한 적은 비틀거리며 걷고, 공격의 조준도 흔들린다(sway)
## 보정 수치(없으면 표의 값): <id>_time, <id>_max, <id>_power, <id>_interval, <id>_<능력치>

const PEAK_REST := 8.0
const DRUNK := 1.0
const DRUNK_BITE := 4.0
const FREEZE := 1.2

const DEFS := {
	"debt": {"name": "채무", "mode": "burst", "time": 1.1, "max": 1},
	"weak": {"name": "약화", "mode": "none", "time": 4.0, "max": 1, "stats": {"dealt": -0.3}},
	"marked": {"name": "표적", "mode": "none", "time": 6.0, "max": 1},
	"exposed": {"name": "노출", "mode": "none", "time": 5.0, "max": 1},
	"hangover": {"name": "취기", "mode": "tick", "time": 4.0, "interval": 0.5, "max": 5, "peak": 5},
	"chill": {"name": "서리", "mode": "none", "time": 8.0, "max": 10, "peak": 10, "stats": {"speed": -0.04, "pace": -0.04}},
	"rupture": {"name": "균열", "mode": "move", "time": 3.0, "interval": 0.2, "max": 1},
	"jolt": {"name": "감전", "mode": "attack", "time": 10.0, "max": 1},
	# 적이 리샤에게 거는 독(교단 사제 등)
	# 물에 들어가면 걸린다. 번개 피해가 커지고 서리가 더 쌓이며 화염을 덜 받는다
	"wet": {"name": "젖음", "mode": "none", "time": 2.0, "max": 1, "stats": {"speed": -0.12}},
	"venom": {"name": "독", "mode": "tick", "time": 5.0, "interval": 1.0, "max": 1},
}


static func add(game: Game, target: Actor, id: String, power: float, stacks: int = 1) -> void:
	var def: Dictionary = DEFS[id]
	if target is Enemy and ((target as Enemy).dead or not (target as Enemy).targetable):
		return
	if target is Hero and id in (target as Hero).immune():
		return
	if id == "chill" and target.statuses.has("wet"):
		stacks += 1
	var mods := game.mods
	power = mods.stat(id + "_power", power)
	var fresh := not target.statuses.has(id)
	var item: Dictionary = target.statuses.get_or_add(id, {"stacks": 0, "time": 0.0, "beat": mods.stat(id + "_interval", def.get("interval", 0.0)), "power": 0.0})
	item["stacks"] = mini(item["stacks"] + stacks, int(mods.stat(id + "_max", def.get("max", 1))))
	if not fresh:
		power = maxf(item["power"], power) + mods.stat(id + "_repeat", 0.0)
	# 더 세게 건 사람의 유물을 따른다
	if fresh or power > item["power"]:
		item["by"] = game.seat
		item["credit"] = game.credit
	item["power"] = maxf(item["power"], power)
	# 늦게 터지는 피해는 다시 걸어도 터지는 때가 미뤄지지 않는다
	if fresh or def["mode"] != "burst":
		item["time"] = mods.stat(id + "_time", def["time"])
	if target is Enemy and def.has("peak") and item["stacks"] >= int(def["peak"]) and float((target as Enemy).peaks.get(id, 0.0)) <= 0.0:
		_peak(game, target as Enemy, id, item)
	if target is Enemy and not (target as Enemy).dead:
		game.event("status", {"target": target, "status": id, "pos": target.position})


static func _peak(game: Game, target: Enemy, id: String, item: Dictionary) -> void:
	target.peaks[id] = PEAK_REST
	var firm := target.is_boss or target.immovable or target.armor > 0.0
	match id:
		"hangover":
			game.feedback.voxel("splash", [target.radius + 1.0], RelicFx.tone("venom"), target.position, 0.0, 0.6)
			if firm:
				_hurt(game, target, item["power"] * item["stacks"] * DRUNK_BITE, item.get("credit", ""))
				return
			target.stun = maxf(target.stun, DRUNK)
		"chill":
			if firm:
				return
			RelicFx.area(game.feedback, "frost", target.position, target.radius + 1.2)
			target.stun = maxf(target.stun, FREEZE)
			target.frozen = FREEZE
	target.cancel_attack(1.0)


## 취한 적의 흔들림(각도). 많이 쌓일수록 크다
static func sway(target: Actor) -> float:
	var item: Dictionary = target.statuses.get("hangover", {})
	return sin(float(item.get("sway", 0.0)) * 3.6) * 0.055 * mini(int(item["stacks"]), 6) if not item.is_empty() else 0.0


## 물에 있는 동안 매 틱 부르므로 '상태 이상을 걸었다'는 사건은 내지 않는다
static func soak(target: Actor) -> void:
	target.statuses["wet"] = {"stacks": 1, "time": DEFS["wet"]["time"], "beat": 0.0, "power": 0.0}


static func factor(target: Actor, stat: String) -> float:
	var out := 1.0
	var game: Game = target.get("game")
	for id: String in target.statuses:
		var change: float = DEFS[id].get("stats", {}).get(stat, 0.0)
		if game != null:
			var by: Seat = target.statuses[id].get("by", game.seat)
			change += by.mods.stat("%s_%s" % [id, stat], 0.0)
		if change != 0.0:
			out *= maxf(1.0 + change * target.statuses[id]["stacks"], 0.1)
	return out


static func tick(target: Actor, delta: float, game: Game) -> void:
	var was := game.seat
	for id: String in target.statuses.keys():
		var item: Dictionary = target.statuses.get(id, {})
		if item.is_empty():
			continue
		game.take(item.get("by", was))
		var def: Dictionary = DEFS[id]
		item["time"] -= delta
		match def["mode"]:
			"tick":
				item["sway"] = float(item.get("sway", 0.0)) + delta
				item["beat"] -= delta
				if item["beat"] <= Balance.EPS:
					item["beat"] += game.mods.stat(id + "_interval", def["interval"])
					_hurt(game, target, item["power"] * item["stacks"], item.get("credit", ""))
			"move":
				var moved: bool = item.has("at") and Shapes.flat_distance(item["at"], target.position) > 0.005
				item["at"] = target.position
				item["beat"] -= delta
				if item["beat"] <= Balance.EPS:
					item["beat"] = def["interval"]
					if moved or item.get("moved", false):
						_hurt(game, target, item["power"], item.get("credit", ""))
					item["moved"] = false
				elif moved:
					item["moved"] = true
			"attack":
				item["beat"] -= delta
				if item["beat"] <= Balance.EPS and target is Enemy and (target as Enemy).is_attacking():
					item["beat"] = 1.0
					_hurt(game, target, item["power"], item.get("credit", ""))
					if game.mods.stat(id + "_keep", 0.0) <= 0.0:
						target.statuses.erase(id)
						continue
		if item["time"] <= Balance.EPS:
			target.statuses.erase(id)
			if def["mode"] == "burst":
				_collect(game, target)
				_hurt(game, target, item["power"], item.get("credit", ""))
				if target is Enemy:
					game.event("burst", {"target": target, "status": id, "power": item["power"], "pos": target.position})
	game.take(was)


## 미뤄 둔 피해가 터지는 모습: 금화와 붉은 칼자국
static func _collect(game: Game, target: Actor) -> void:
	game.feedback.owned(game.seat if target is Enemy else null, func() -> void: RelicFx.area(game.feedback, "debt", target.position, target.radius + 0.7))


static func _hurt(game: Game, target: Actor, amount: float, credit: String = "") -> void:
	if amount <= 0.0:
		return
	var was := game.credit
	game.credit = credit
	var tags: Array[String] = ["status"]
	if target is Enemy:
		tags.append("effect")
	game.combat.apply(target, amount, "effect", target.position, null, tags)
	game.credit = was


static func summary(target: Actor) -> String:
	var parts: PackedStringArray = []
	for id: String in target.statuses:
		var stacks: int = target.statuses[id]["stacks"]
		parts.append(DEFS[id]["name"] + (str(stacks) if stacks > 1 else ""))
	return " ".join(parts)
