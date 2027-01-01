extends "res://tests/bot.gd"
## 한 판용 자동 플레이. 실력 수치와 기본 전투 판단은 bot.gd(재미 기준) 그대로이고,
## 새 적의 공격과 장판, 기둥, 지원 요청, 보상과 문 고르기만 더한다.

const DOOR_VALUE := {"relic": 10.0, "trial": 8.0, "upgrade": 10.0, "life": 8.0, "resonance": 7.0, "swift": 7.0, "credits": 6.0, "heal": 5.0}
const RARITIES := ["일반", "희귀", "영웅", "신화"]

var run: Object
## 가시 정원에서 할 일: random, none(들러서 거절), skip(지나침), 또는 계약 이름(비교 시험용. 나오지 않았어도 그 계약을 맺는다)
var pact: String = "random"
var loan: String = "random"
## 한 사람의 유물을 노리고 모은다: 유물 계열의 이름, 또는 "auto"(셋을 먼저 모은 사람을 고른다). 비우면 노리지 않는다
var focus: String = ""
var used: Dictionary = {}
var room_key: int = -1
var last_p: Vector3 = Vector3.INF
var slide: float = 0.0
var slide_until: float = 0.0
var stuck: float = 0.0
var hunting: bool = false
## 저스트 가드를 노릴 때 막기를 누를 시각. 그때까지는 하던 일을 한다
var guard_from: float = -1.0
var just_on: bool = true
## 신호가 보일 때마다 노린다(가장 많이 쓰는 경우를 재는 용도)
var just_all: bool = false
## 막기를 푸는 때가 실제로 맞는 때보다 얼마나 늦은가
var spare: float = 0.1
## 이번 틱에 막을 수 없는 공격을 피하는 중이다
var dodging: bool = false


func _hp_ratio() -> float:
	return game.lisha.hp / maxf(game.lisha.max_hp(), 1.0)


# --- 전투 ---

func tick(delta: float) -> void:
	_check_stuck(delta)
	if run.state.call >= 1.0 and clock >= next_think:
		# 가득 찼거나 위험할 때 쓴다
		if (run.state.call >= 4.0 or _hp_ratio() < 0.35) and rng.randf() < profile["skill"]:
			_tap(&"support")
	super.tick(delta)
	_obey()
	_avert()
	if game.seats.size() > 1:
		_help()


## 대심문관의 명: 알아들었으면 무기를 거둔다. 원과 빛줄기는 _avoid_walk가 본다
func _obey() -> void:
	for enemy: Enemy in game.enemies:
		if not enemy is Judge:
			continue
		var foe := enemy as Judge
		var rule: String = foe.decree.rule if foe.decree != null else ""
		var id := "edict%d%s" % [foe.get_instance_id(), rule]
		if rule != "hush":
			seen.erase("edict%dhush" % foe.get_instance_id())
			continue
		if _ready_for(id):
			for action: StringName in [&"attack", &"skill_q", &"skill_e"]:
				_hold(action, false)
				game.input.pressed.erase(action)


## 공허의 응시: 알아챘으면 눈이 닫힐 때까지 손을 멈추고 등을 돌린다
func _avert() -> void:
	for enemy: Enemy in game.enemies:
		if not enemy is Foe or (enemy as Foe).current == null or (enemy as Foe).current.spec["type"] != "gaze":
			continue
		var foe := enemy as Foe
		var id := "gaze%d" % foe.get_instance_id()
		if not foe.attack in [Enemy.Attack.WINDUP, Enemy.Attack.ACTIVE]:
			seen.erase(id)
		elif foe.current.call("averts") and _ready_for(id):
			for action: StringName in [&"attack", &"skill_q", &"skill_e"]:
				_hold(action, false)
				game.input.pressed.erase(action)
			var p := game.hero.position
			game.input.cursor_override = p + Shapes.flat_dir(foe.position, p, Vector3.BACK) * 4.0


## 함께일 때: 쓰러진 동료에게 가장 가까운 사람이 가서 일으킨다
func _help() -> void:
	_hold(&"interact", false)
	var me := game.seat
	if me.is_down() or dodging or clock < guard_until:
		return
	# 나눌 체력이 없으면 가지 않는다
	if me.hero.hp < 25.0:
		return
	var best: Seat = null
	for who in game.seats:
		if not who.is_down():
			continue
		var away := Shapes.flat_distance(who.hero.position, me.hero.position)
		if game.seats.any(func(s: Seat) -> bool: return s != me and not s.is_down() and Shapes.flat_distance(s.hero.position, who.hero.position) < away):
			continue
		if best == null or away < Shapes.flat_distance(best.hero.position, me.hero.position):
			best = who
	if best == null:
		return
	_hold(&"attack", false)
	_hold(&"guard", false)
	var gap := Shapes.flat_distance(best.hero.position, me.hero.position)
	if gap < RunRules.RAISE_REACH - 0.4:
		_move(Vector3.ZERO)
		_hold(&"interact", true)
		return
	var dir := Shapes.flat_dir(me.hero.position, best.hero.position, Vector3.ZERO)
	if Arena.floor != null:
		dir = Shapes.flat_dir(me.hero.position, Arena.floor.route(me.hero.position, best.hero.position, me.hero.radius)["goal"], dir)
	_move(dir)


func _away_from(point: Vector3) -> Vector3:
	var p := game.lisha.position
	var away := Shapes.flat_dir(point, p, Vector3.RIGHT)
	var goal := p + away * 3.0
	if Arena.floor != null:
		# 오목한 방에서는 여덟 방향 가운데 위협에서 가장 멀어지는 쪽
		var best := away
		var top := -INF
		for i in 8:
			var dir := away.rotated(Vector3.UP, TAU * i / 8.0)
			var score := Shapes.flat_distance(Arena.clamp_point(p + dir * 3.0, 0.5), point) - 0.05 * minf(i, 8 - i)
			if score > top:
				top = score
				best = dir
		return best
	if Shapes.flat_distance(goal, Arena.clamp_point(goal, 0.5)) > 0.05:
		away = Shapes.flat_dir(p, Vector3.ZERO, Vector3.RIGHT)
	return away


func _move(dir: Vector3) -> void:
	if hunting and dir != Vector3.ZERO:
		dir = _path(dir)
	super._move(_around(dir).rotated(Vector3.UP, slide))


func _think(p: Vector3) -> void:
	hunting = Arena.floor != null
	super(p)
	hunting = false


## 가장 가까운 적까지 모퉁이를 돌아가는 방향
func _path(direct: Vector3) -> Vector3:
	var p := game.lisha.position
	var target: Enemy = null
	for enemy: Enemy in game.enemies:
		if enemy.targetable and (target == null or Shapes.flat_distance(enemy.position, p) < Shapes.flat_distance(target.position, p)):
			target = enemy
	if target == null:
		return direct
	var goal: Vector3 = Arena.floor.route(p, target.position, game.lisha.radius)["goal"]
	return Shapes.flat_dir(p, goal, direct)


# --- 지형 ---

## 가려는 앞에 쇳물이나 틈이 있으면 알아챈 만큼 돌아간다
func _around(dir: Vector3) -> Vector3:
	if dir == Vector3.ZERO or not game.terrain.active():
		return dir
	var p := game.lisha.position
	for i in game.terrain.patches.size():
		var patch: Dictionary = game.terrain.patches[i]
		if patch["type"] == "water" or not game.terrain.inside(patch, p, 1.2):
			continue
		var out := game.terrain.outward(patch, p)
		if dir.dot(out) < -0.1 and _ready_for("edge%d" % i):
			var along := out.rotated(Vector3.UP, PI * 0.5)
			return along if along.dot(dir) >= 0.0 else -along
	return dir


## 허리까지 잠기면 알아채고 물 밖으로 걸어 나간다
func _leave_sea(p: Vector3) -> bool:
	if game.hero.statuses.get("sunk", {}).get("stacks", 0) < 2:
		seen.erase("sea")
		return false
	# 물에 잠긴 것은 누구나 느끼므로 놓치지는 않고 반응만 늦다
	if not seen.has("sea"):
		seen["sea"] = clock + maxf(rng.randfn(profile["react"], profile["react"] * 0.25), 0.1)
	if clock < seen["sea"]:
		return false
	var out := Vector3.ZERO
	for g: Gimmick in game.terrain.gimmicks:
		if g.spec["type"] == "flood" and g.call("wet", p):
			out -= g.spec["side"] as Vector3
	if out == Vector3.ZERO:
		for patch: Dictionary in game.terrain.patches:
			if patch["type"] == "water" and game.terrain.inside(patch, p, 0.0):
				out += game.terrain.outward(patch, p)
	if out.length() < 0.1:
		return false
	_hold(&"guard", false)
	super._move(out.normalized())
	return true


func _avoid_terrain(p: Vector3) -> bool:
	if _leave_sea(p):
		return true
	for g: Gimmick in game.terrain.gimmicks:
		if g.spec["type"] != "crumble":
			continue
		if not g.call("doomed", p):
			seen.erase("crumble")
		elif _ready_for("crumble"):
			# 틈은 바깥으로 뻗어 있으므로 가운데로 가면 건너지 않는다
			_hold(&"guard", false)
			_hold(&"attack", false)
			super._move(Shapes.flat_dir(p, Vector3.ZERO, Vector3.RIGHT))
			return true
	for i in game.terrain.patches.size():
		var patch: Dictionary = game.terrain.patches[i]
		if patch["type"] == "water":
			continue
		if not game.terrain.inside(patch, p, 2.0):
			# 멀어지면 잊고, 다음에 다시 알아채야 한다
			seen.erase("edge%d" % i)
			seen.erase("in%d" % i)
		elif game.terrain.inside(patch, p, 0.5 if patch["type"] == "gap" else 0.0):
			# 밟고 있으면 아픈 것을 알므로 놓치지는 않고 반응만 늦다
			if not seen.has("in%d" % i):
				seen["in%d" % i] = clock + maxf(rng.randfn(profile["react"], profile["react"] * 0.25), 0.1)
			if clock >= seen["in%d" % i]:
				_hold(&"guard", false)
				_hold(&"attack", false)
				super._move(game.terrain.outward(patch, p))
				return true
	return false



## 가려는데 제자리면(기둥에 걸림) 잠깐 옆으로 돈다
func _check_stuck(delta: float) -> void:
	var walking := game.input.move_dir() != Vector3.ZERO and not game.input.is_held(&"guard")
	# 기둥 앞에서 좌우로 떨기만 하는 것도 걸린 것이다
	if not walking or Shapes.flat_distance(last_p, game.lisha.position) > 0.3:
		stuck = 0.0
		last_p = game.lisha.position
	else:
		stuck += delta
	if clock > slide_until:
		slide = 0.0
	if stuck > 0.4:
		stuck = 0.0
		slide = PI * 0.45 * (1.0 if rng.randf() < 0.5 else -1.0)
		slide_until = clock + 0.7

func _avoid_unblockable(p: Vector3) -> bool:
	dodging = _avoid_rings(p) or super(p) or _avoid_terrain(p) or _avoid_zone(p) or _avoid_attack(p) or _avoid_walk(p)
	return dodging


## 고리는 bot.gd 대신 여기서 본다. 훈련실의 봇은 고리가 생기는 순간 이미 알고 있어 사람보다 훨씬 잘 피한다.
## 여기서는 절반은 예고를 보고 준비하고, 나머지는 고리가 나온 뒤 반응 시간만큼 늦게 움직인다
func _avoid_rings(p: Vector3) -> bool:
	for ring: ShockRing in game.rings:
		seen["ring%d" % ring.get_instance_id()] = -INF
		if ring.passed:
			continue
		var id := "wave%d" % ring.get_instance_id()
		if not seen.has(id):
			var lead := 0.12 + rng.randfn(0.0, profile["react"] * 0.35) if rng.randf() < profile["notice"] else -INF
			var late := 0.0 if rng.randf() < 0.5 else maxf(rng.randfn(profile["react"], profile["react"] * 0.25), 0.1)
			seen[id] = lead
			seen[id + "at"] = clock + late
		# 통나무의 빈틈이나 물뱀의 옆으로 걷는다
		var way := ring.refuge(p)
		if way != Vector3.INF and _ready_for("gap%d" % ring.get_instance_id()):
			_hold(&"guard", false)
			_hold(&"attack", false)
			_move(Shapes.flat_dir(p, way, Vector3.RIGHT))
			if ring.ahead(p, game.lisha.radius) / ring.speed < 0.12 and game.lisha.dash.cooldown <= 0.0:
				_tap(&"dash")
			return true
		var gap := ring.ahead(p, game.lisha.radius)
		if clock >= seen[id + "at"] and gap >= -0.2 and gap / ring.speed <= seen[id] and game.lisha.dash.cooldown <= 0.0:
			seen[id] = -INF
			_hold(&"guard", false)
			_tap(&"dash")
			return true
	return false


## 줄지어 떨어지는 공격, 밝은 원, 이어진 선, 돌며 쫓아오는 적: 비켜설 자리로 걷고, 늦었으면 대쉬한다
func _avoid_walk(p: Vector3) -> bool:
	for enemy: Enemy in game.enemies:
		if not enemy is Foe:
			continue
		var foe := enemy as Foe
		var id := "walk%d" % foe.get_instance_id()
		if foe.current != null and foe.current.beat_no() > 0:
			id += "_%d" % foe.current.beat_no()
		var goal := foe.refuge(p)
		if goal == Vector3.INF:
			if not foe.attack in [Enemy.Attack.WINDUP, Enemy.Attack.ACTIVE]:
				for old: String in seen.keys():
					if old == id or old.begins_with("walk%d_" % foe.get_instance_id()):
						seen.erase(old)
			continue
		if not _ready_for(id):
			continue
		_hold(&"guard", false)
		_hold(&"attack", false)
		_move(Shapes.flat_dir(p, goal, Vector3.RIGHT))
		if foe.current != null and foe.current.lands_in() < 0.15 and game.lisha.dash.cooldown <= 0.0:
			_tap(&"dash")
		return true
	return false


func _avoid_zone(p: Vector3) -> bool:
	for zone: Zone in game.zones:
		var id := "zone%d" % zone.get_instance_id()
		if not zone.spec.get("lisha", false):
			continue
		if zone.waiting or zone.delay > 1.0:
			seen.erase(id)
			continue
		if Shapes.flat_distance(zone.position, p) - zone.radius - game.lisha.radius > 0.2 or not _ready_for(id):
			continue
		_hold(&"guard", false)
		_hold(&"attack", false)
		_move(_away_from(zone.position))
		if zone.delay < 0.25 and game.lisha.dash.cooldown <= 0.0:
			_tap(&"dash")
		return true
	return false


## 새 적의 공격이 지금 리샤에게 닿을 만한가
func _threatens(foe: Foe, p: Vector3) -> bool:
	var spec: Dictionary = foe.current.spec
	var at: Vector3 = foe.position
	var distance := Shapes.flat_distance(at, p)
	match spec["type"]:
		"summon", "ring", "bomb", "shot", "tide", "raise", "march", "pull", "mine", "split", "rally", "logs", "snake", "pierce", "bloomfall", "meteors":
			return false  # 고리, 장판, 탄은 생긴 뒤에 본다
		"lanes", "safe", "planet", "link", "whirl", "cage", "verdict", "censer", "ricochet", "volley", "edict", "bells", "torii", "twins", "beats", "sortie", "zigzag", "moonlit", "carouse", "trine", "airs", "antler", "sake", "gaze", "maw", "boulder", "rampage", "stride", "hundred", "tag", "night", "parade", "hands", "orrery", "stasis", "rewind", "spiral", "devour", "tears":
			return false  # 비켜설 자리를 보고 걸어서 피한다(_avoid_walk)
		"leap", "leash":
			return distance < maxf(spec.get("start", 0.0), spec.get("range", 0.0)) + 1.0
		"fan":
			return distance < spec["range"] + 0.9
		"beam", "charge", "slam":
			var reach: float = spec["length"] if spec.has("length") else spec["speed"] * spec["active"]
			var to := p - at
			to.y = 0.0
			var ahead := to.dot(foe.attack_dir)
			var aside := (to - foe.attack_dir * ahead).length()
			return spec.has("sweep") or spec.get("arms", 1) > 1 or (ahead > -0.5 and ahead < reach + 1.0 and aside < spec["width"] + 1.2)
	return distance < spec.get("range", spec.get("radius", spec.get("start", 3.0))) + 1.0


func _avoid_attack(p: Vector3) -> bool:
	for enemy: Enemy in game.enemies:
		if not enemy is Foe or (enemy as Foe).current == null:
			continue
		var foe := enemy as Foe
		var spec: Dictionary = foe.current.spec
		var id := "purple%d" % foe.get_instance_id()
		if foe.attack == Enemy.Attack.ACTIVE and spec["type"] == "beam" and spec.get("arms", 1) > 1 and _ready_for("ride%d" % foe.get_instance_id()):
			# 도는 광선: 알아챘으면 도는 쪽으로 함께 돌며 다음 광선과의 사이를 지킨다
			var way: float = foe.current.turning()[1]
			var out := Shapes.flat_dir(foe.position, p, Vector3.RIGHT)
			_hold(&"guard", false)
			_hold(&"attack", false)
			_move((out.rotated(Vector3.UP, PI * 0.5 * way) - out * (0.5 if Shapes.flat_distance(foe.position, p) > 4.0 else 0.0)).normalized())
			return true
		if foe.attack != Enemy.Attack.WINDUP:
			seen.erase(id)
			if foe.attack != Enemy.Attack.ACTIVE:
				seen.erase("ride%d" % foe.get_instance_id())
			continue
		if not spec.get("unblockable", false) or not _threatens(foe, p) or not _ready_for(id):
			continue
		_hold(&"guard", false)
		_hold(&"attack", false)
		var away := _away_from(foe.position)
		if spec["type"] in ["beam", "charge", "slam"]:
			away = foe.attack_dir.rotated(Vector3.UP, PI * 0.5)
			if away.dot(p - foe.position) < 0.0:
				away = -away
		_move(away)
		var left: float = foe.current.windup() - foe.attack_time
		if spec["type"] == "leap":
			left += spec["active"]
		if left < 0.15 and game.lisha.dash.cooldown <= 0.0:
			_tap(&"dash")
			seen[id] = INF
		return true
	return false


func _guards_now() -> bool:
	return clock >= guard_from


## 실력(skill)만큼의 확률로 막기를 늦춰 맞기 직전에 누른다. 반응이 느릴수록 때가 어긋나 놓치기도 한다
func _respond(from: Vector3, time: float) -> void:
	var before := guard_until
	super(from, time)
	# 반격은 누구나 맞기 직전에 맞춰 누르려 한다. 시간이 널널해 대개 맞지만, 서두르거나 늦으면 놓친다
	if guard_until > before and game.hero.counters() and clock >= before:
		guard_from = clock + maxf(time - spare - 0.24 + rng.randfn(0.0, profile["react"] * 0.3), 0.0)
		return
	if guard_until > before and game.hero.id == "lisha" and just_on and game.shield.in_hand() and clock >= before \
			and time - spare > Lisha.JUST_LEAD - 0.05 and (just_all or rng.randf() < profile["skill"]):
		guard_from = clock + time - spare - 0.18 + rng.randfn(0.0, profile["react"] * 0.15)


func _watch_attacks(p: Vector3) -> void:
	super(p)
	for enemy: Enemy in game.enemies:
		if not enemy is Foe or (enemy as Foe).current == null:
			continue
		var foe := enemy as Foe
		var spec: Dictionary = foe.current.spec
		var id := "red%d" % foe.get_instance_id()
		if foe.attack != Enemy.Attack.WINDUP:
			seen.erase(id)
		elif not spec.get("unblockable", false) and _threatens(foe, p) and _ready_for(id):
			spare = spec.get("active", 0.1) + 0.1
			_respond(foe.position, foe.current.windup() - foe.attack_time + spare)
			spare = 0.1
			seen[id] = INF


# --- 전투 밖 ---

## 전투가 없을 때 매 틱. 걸어가는 시간은 재지 않으므로 곧바로 옮겨 가서 쓴다. 쓸 것이 없으면 false
func explore() -> bool:
	game.input.release_all()
	var key: int = run.state.visited
	if key != room_key:
		room_key = key
		used.clear()
	var doors: Array[Prop] = []
	for prop: Prop in game.props.duplicate():
		if not prop.enabled or prop.done_by.has(game.seat.index):
			continue
		var role: String = prop.data.get("role", "")
		if role == "door":
			doors.append(prop)
		elif game.seat != game.me and role in ["chest", "trial", "link", "sealed"]:
			continue  # 모두의 것은 방장이 연다
		elif role != "keepsakes" and not used.has(prop.get_instance_id()):
			used[prop.get_instance_id()] = true
			if _wants(role):
				_use(prop)
				return true
	if doors.is_empty() or game.seat != game.me or not run.owing().is_empty():
		return false
	var best: Prop = doors[0]
	var top := -INF
	for door in doors:
		var score := _door_score(door.data["room"]) + _ahead(door.data["room"]) + rng.randfn(0.0, 4.0 * profile["react"])
		if score > top:
			top = score
			best = door
	_use(best)
	return true


func _use(prop: Prop) -> void:
	# 사람은 걸어가야 한다. 바닥이 끊겨 닿지 않는 문은 순간이동으로 가리지 않고 알린다
	if prop.data.get("role", "") == "door" and Arena.floor != null and not Arena.floor.reaches(game.lisha.position, prop.position, prop.reach, game.lisha.radius):
		printerr("실패: 걸어서 닿지 않는 문 %s %s" % [run.state.room["kind"], prop.position])
	game.lisha.position = Vector3(prop.position.x, 0, prop.position.z)
	prop.use()


func _wants(role: String) -> bool:
	match role:
		"purge":
			return false
		"fountain":
			return _hp_ratio() < 0.95
		"chest":
			return _hp_ratio() > 0.5 and rng.randf() < 0.6
		"link":
			return _hp_ratio() > 0.6 and rng.randf() < 0.5
		"sealed":
			return _hp_ratio() > 0.7 and rng.randf() < profile["skill"]
	return true


## 지도에서 그 문 너머에 이어지는 길의 값. 멀수록 덜 친다
func _ahead(room: Dictionary) -> float:
	if not room.has("node") or run.state.region == Regions.LAST or Rush.on(run.state):
		return 0.0
	var nodes: Array = run.state.map["nodes"]
	var worth := {}
	for i in range(nodes.size() - 1, int(room["node"]) - 1, -1):
		var best := 0.0
		for next: int in nodes[i]["next"]:
			var node: Dictionary = nodes[next]
			# 먼 방은 보상의 색만 안다
			var seen: Dictionary = {"kind": node["kind"], "skull": node["skull"], "reward": {"type": "shard" if node["blue"] else "relic"} if node["kind"] == "fight" else {"type": "relic", "boost": true}}
			if node["mystery"]:
				seen["kind"] = "story"
			best = maxf(best if next != nodes[i]["next"][0] else -INF, 0.8 * (_door_score(seen) + worth[next]))
		worth[i] = best
	return worth[int(room["node"])]


func _door_score(room: Dictionary) -> float:
	var hurt := 1.0 - _hp_ratio()
	match room["kind"]:
		"garden":
			return -100.0 if pact == "skip" else (100.0 if pact != "random" else 6.0)
		"fountain", "rest":
			return 4.0 + hurt * 14.0
		"story":
			return 7.0
		"shop":
			return 6.0 + run.state.credits / 80.0
		"boss":
			return 30.0 if room.get("challenge", false) else 9.0
		"rush_end", "camp":
			return 9.0
	var score: float = DOOR_VALUE.get(room["reward"].get("type", ""), 3.0)
	if room["reward"].get("boost", false):
		score += 2.0
	if focus != "" and room["reward"].get("line", "") == _aim():
		score += 8.0
	if room.get("skull", false):
		score -= 1.0 + hurt * 6.0
	return score


## 지금 노리는 사람
func _aim() -> String:
	if focus != "auto":
		return focus
	var ids: Array = run.state.mods.of_source("relic").map(func(e: Dictionary) -> String: return e["id"])
	var best := ""
	var most := 2
	for line: String in Links.AWAKEN:
		if Links.count_of(ids, line) > most:
			most = Links.count_of(ids, line)
			best = line
	return best


## 유물의 이름에서 그 유물을 준 사람들을 찾는다
static func _names() -> Dictionary:
	if _known.is_empty():
		for id: String in Relics.ALL:
			_known[Relics.ALL[id]["name"]] = [Relics.ALL[id]["line"], Relics.ALL[id].get("line2", "")]
	return _known


static var _known: Dictionary = {}


## 선택 화면을 대신 고른다
func answer(request: Dictionary) -> void:
	if request.get("kind", "") == "pact" and pact != "random":
		if pact == "none":
			request["on_pick"].call(request["ids"].size())
		else:
			# "mix"는 시드마다 얻는 것과 대가의 64가지 짝을 차례로 고르게 쓴다
			var n: int = run.state.seed_value
			@warning_ignore("integer_division")
			var id := Pacts.make(Pacts.GAINS.keys()[n % 8], Pacts.COSTS.keys()[n / 8 % 8]) if pact == "mix" else pact
			run._remove("garden")
			run.sign_pact(id)
		return
	if request.get("kind", "") == "swap":
		request["on_pick"].call(1)
		return
	var options: Array = request.get("options", [])
	var best := -1
	var top := -INF
	for i in options.size():
		if not options[i].get("enabled", true):
			continue
		var note: String = options[i].get("note", "")
		if note.begins_with("외상") and (loan == "none" or (loan == "random" and rng.randf() < 0.5)):
			continue
		# 외상이 있으면 갚을 돈은 남긴다
		if run.state.debt > 0 and note.ends_with(" 크레딧") and run.state.credits - int(note) < run.state.debt and int(note) > 0:
			continue
		var score := rng.randfn(0.0, 2.0 * profile["react"])
		for r in RARITIES.size():
			if note.contains(RARITIES[r]):
				score += r
		if String(options[i].get("text", "")).contains("대신합니다"):
			score -= 1.5
		if focus != "" and _aim() != "" and _names().get(options[i].get("title", ""), []).has(_aim()):
			score += 6.0
		if score > top:
			top = score
			best = i
	if best >= 0:
		request["on_pick"].call(best)
	elif request.has("on_cancel"):
		request["on_cancel"].call()
