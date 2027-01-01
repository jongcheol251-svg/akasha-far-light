extends FoeAttack
## 차례가 있는 큰 기술의 바탕. 혼자서는 쓰지 않고, 기술마다 이것을 이어받아 무엇이 언제 어디를 때리는지만 적는다.
## 자리 하나(note): {shape("disc" 원, "strip" 띠, "fan" 부채꼴), at, dir, wide(반지름이나 반폭), long(띠의 길이), angle(부채꼴의 각도),
##   prop(떨어지는 것을 만드는 함수), from(떨어지기 시작하는 자리까지), stand(바닥에서의 높이),
##   show(보이는 때), hit(때리는 때), stay(때린 뒤에도 이만큼 남아 닿으면 다친다), power(피해에 곱하는 수)}. 때는 모두 예고를 시작하고부터의 실제 초다.
## 이어받는 것: compose(시작할 때 적을 것), write(매 틱 더 적을 것), length(예고 뒤로 이어지는 시간), landed(때리는 순간의 모습), burns(움직이는 위험).
## lead(첫 예고의 초), glyph(화면에 찍는 한자), about(안내 글)

## 자동 플레이가 내다보는 시간과 그 걸음
const AHEAD := 1.5
const PACE := 0.1
const CUE := 0.18

var notes: Array[Dictionary] = []
## 때린 자리의 수
var struck: int = 0
## 시작할 때의 빠르기. 공격의 시계를 실제 초로 되돌린다
var _rate: float = 1.0
var _spots: Dictionary = {}
static var _stock: Dictionary = {}
## 글자가 크게 찍혀 있는 동안에는 안내 글을 미룬다
const CALL := 0.62
var _called: bool = true


func compose() -> void:
	pass


func write(_now: float) -> void:
	pass


func length() -> float:
	return 0.1


func landed(_note: Dictionary) -> void:
	pass


## 실제 초 when에 p가 움직이는 것에 닿는가
func burns(_p: Vector3, _room: float, _when: float) -> bool:
	return false


## 위험한 자리나 위험한 것이 이미 보이는가
func tells() -> bool:
	return not notes.is_empty()


func tone() -> Color:
	return color(1.0)


func begin() -> void:
	_wipe()
	struck = 0
	_rate = foe.rush()
	_spots.clear()
	if spec.has("glyph"):
		Kanji.stamp(foe.game, spec["glyph"], tone())
	_called = not spec.has("about")
	compose()


func windup() -> float:
	return float(spec.get("lead", 1.2)) * foe.rush()


func active() -> float:
	return length() * foe.rush()


## 예고를 시작하고 흐른 실제 초
func now() -> float:
	return foe.attack_time / _rate if foe.attack == Enemy.Attack.WINDUP else float(spec.get("lead", 1.2)) + foe.attack_time / _rate


func finish() -> float:
	return float(spec.get("lead", 1.2)) + length()


func place_marks(_progress: float) -> void:
	_run()


func fire() -> void:
	_run()


func during(_delta: float) -> void:
	_run()


func cue(_on: bool) -> void:
	pass


func stop() -> void:
	super()
	if foe.attack != Enemy.Attack.ACTIVE:
		_wipe()


func quit() -> void:
	super()
	_wipe()


func _wipe() -> void:
	for note in notes:
		_rub(note)
	notes.clear()


func _rub(note: Dictionary) -> void:
	for node: Variant in note.get("nodes", []):
		if is_instance_valid(node):
			node.queue_free()
	note.erase("nodes")


# --- 적기 ---

func disc(at: Vector3, wide: float, show: float, hit: float, more: Dictionary = {}) -> Dictionary:
	return _add({"shape": "disc", "at": Vector3(at.x, 0, at.z), "dir": Vector3.BACK, "wide": wide, "show": show, "hit": hit}, more)


func strip(from: Vector3, to: Vector3, wide: float, show: float, hit: float, more: Dictionary = {}) -> Dictionary:
	return _add({"shape": "strip", "at": Vector3(from.x, 0, from.z), "dir": Shapes.flat_dir(from, to, Vector3.BACK), "long": Shapes.flat_distance(from, to), "wide": wide, "show": show, "hit": hit}, more)


func cone(at: Vector3, dir: Vector3, angle: float, wide: float, show: float, hit: float, more: Dictionary = {}) -> Dictionary:
	return _add({"shape": "fan", "at": Vector3(at.x, 0, at.z), "dir": dir, "angle": angle, "wide": wide, "show": show, "hit": hit}, more)


func _add(note: Dictionary, more: Dictionary) -> Dictionary:
	note.merge(more, true)
	notes.append(note)
	return note


## 살아 있는 사람 가운데 n번째의 자리
func prey(n: int = 0) -> Vector3:
	var at: Array[Vector3] = []
	foe.game.each(func() -> void:
		if not foe.game.hero.dead:
			at.append(foe.game.hero.position))
	var out: Vector3 = at[posmod(n, at.size())] if not at.is_empty() else foe.game.hero.position
	return Vector3(out.x, 0, out.z)


## dir로 from에서 벽까지의 자리
static func wall_at(from: Vector3, dir: Vector3, most: float = 40.0) -> Vector3:
	var far := 0.0
	while far < most and Shapes.flat_distance(Arena.clamp_walls(from + dir * (far + 0.5), 0.0), from + dir * (far + 0.5)) < 0.05:
		far += 0.5
	return from + dir * far


## 방을 가로지르는 줄의 두 끝
static func across(through: Vector3, dir: Vector3) -> Array[Vector3]:
	return [wall_at(through, -dir), wall_at(through, dir)]


func home() -> Vector3:
	var at: Vector3 = (foe as Boss).awake_home() if foe is Boss else Vector3.ZERO
	return Vector3(at.x, 0, at.z)


func spin() -> float:
	return foe.game.fight_rng.randf() * TAU


static func way(turn: float) -> Vector3:
	return Vector3(sin(turn), 0, cos(turn))


# --- 흐름 ---

func _run() -> void:
	var t := now()
	if not _called and (not spec.has("glyph") or t >= CALL):
		_called = true
		HazardCry.shout(foe.game, spec["way"], tone(), spec["about"])
	write(t)
	var game := foe.game
	for note in notes.duplicate():
		if note.get("done", false):
			if t <= float(note["hit"]) + float(note.get("stay", 0.0)):
				game.each(func() -> void:
					if inside(note, game.hero.position, game.hero.radius * 0.3):
						smite(note["at"], float(note.get("burn", 0.6))))
			continue
		if t < float(note["show"]) - Balance.EPS:
			continue
		_paint(note, t)
		if t >= float(note["hit"]) - Balance.EPS:
			note["done"] = true
			struck += 1
			_rub(note)
			game.each(func() -> void:
				if inside(note, game.hero.position, game.hero.radius * 0.6):
					smite(note["at"], float(note.get("power", 1.0))))
			landed(note)
	var over := func(note: Dictionary) -> bool: return note.get("done", false) and t > float(note["hit"]) + float(note.get("stay", 0.0))
	if notes.any(over):
		notes = notes.filter(func(note: Dictionary) -> bool: return not over.call(note))
	if foe.attack == Enemy.Attack.ACTIVE:
		game.each(func() -> void:
			if burns(game.hero.position, game.hero.radius * 0.45, t):
				touched())


## 움직이는 것에 닿았다
func touched() -> void:
	smite(foe.position, 1.0)


func smite(from: Vector3, power: float) -> void:
	foe.game.combat.apply(foe.game.hero, float(spec["damage"]) * power, "hurt", from, foe, ["melee", "unblockable"] as Array[String])


static func inside(note: Dictionary, p: Vector3, room: float) -> bool:
	var to := Vector3(p.x - note["at"].x, 0, p.z - note["at"].z)
	match note["shape"]:
		"disc":
			return to.length() <= float(note["wide"]) + room
		"strip":
			var ahead := to.dot(note["dir"])
			return ahead >= -room and ahead <= float(note["long"]) + room and (to - note["dir"] * ahead).length() <= float(note["wide"]) + room
	var far := to.length()
	if far > float(note["wide"]) + room:
		return false
	if far <= room + 0.05 or float(note["angle"]) >= 360.0:
		return true
	return (note["dir"] as Vector3).angle_to(to) <= deg_to_rad(float(note["angle"]) * 0.5) + asin(minf(room / far, 1.0))


# --- 그리기 ---

## 같은 모양은 한 번만 만들어 나누어 쓴다
func _mark(note: Dictionary, fill: bool) -> MeshInstance3D:
	var flat: bool = note["shape"] == "strip"
	var key := [note["shape"], float(note["wide"]), float(note.get("angle", 360.0)), fill, purple()]
	if not _stock.has(key):
		var made: MeshInstance3D = Warn.strip(float(note["wide"]) * 2.0, color(1.0), fill) if flat else Warn.area(float(note["wide"]), float(note.get("angle", 360.0)), color(1.0), fill)
		_stock[key] = [made.mesh, made.material_override]
		made.free()
	var out := MeshInstance3D.new()
	out.mesh = _stock[key][0]
	out.material_override = _stock[key][1]
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	foe.game.add_child(out)
	out.rotation.y = Shapes.yaw(note["dir"])
	return out


## 방을 거의 덮는 큰 자리는 덜 눈부시게 번쩍인다
static func _soft() -> Material:
	if not _stock.has("soft"):
		_stock["soft"] = Look.flat(Color(1.0, 0.95, 1.0, 0.2))
	return _stock["soft"]


func _paint(note: Dictionary, t: float) -> void:
	if not Look.can_draw() or note.get("bare", false):
		return
	if not note.has("nodes"):
		note["nodes"] = [_mark(note, false), _mark(note, true)]
		if note.has("prop"):
			var made: Node3D = note["prop"].call()
			foe.game.add_child(made)
			made.rotation.y = 0.0 if note.get("face", false) else Shapes.yaw(note["dir"])
			note["nodes"].append(made)
	var gone := clampf((t - float(note["show"])) / maxf(float(note["hit"]) - float(note["show"]), 0.05), 0.02, 1.0)
	for k in 2:
		var node: MeshInstance3D = note["nodes"][k]
		var part := 1.0 if k == 0 else gone
		if note["shape"] == "strip":
			var long := maxf(float(note["long"]) * part, 0.01)
			node.position = note["at"] + note["dir"] * long * 0.5 + Vector3(0, 0.05 + 0.02 * k, 0)
			node.scale = Vector3(1, 1, long)
		else:
			node.position = note["at"] + Vector3(0, 0.045 + 0.02 * k, 0)
			node.scale = Vector3(part, 1, part)
		node.material_overlay = (_soft() if note["shape"] == "fan" and float(note["wide"]) > 10.0 else glow()) if float(note["hit"]) - t <= CUE else null
	# 떨어지는 것: from에서 시작해 점점 빨라지며 stand 높이로 내려온다
	if note["nodes"].size() > 2 and is_instance_valid(note["nodes"][2]):
		note["nodes"][2].position = note["at"] + Vector3(0, float(note["stand"]), 0) + note["from"] * (1.0 - gone * gone)


# --- 자동 플레이가 읽는 것 ---

func beat_no() -> int:
	return struck


func lands_in() -> float:
	var t := now()
	var hero := foe.game.hero
	var out := INF
	for note in notes:
		if not note.get("done", false) and t >= float(note["show"]) and inside(note, hero.position, hero.radius * 0.6):
			out = minf(out, float(note["hit"]) - t)
	return out * _rate


## p에서 to로 걸어가 머물 때, 내다보는 동안 처음 다치는 때까지. 다치지 않으면 INF
func _trip(p: Vector3, to: Vector3, seen: Array[Dictionary], t: float) -> float:
	var room := foe.game.hero.radius + 0.12
	var far := Shapes.flat_distance(p, to)
	var dir := Shapes.flat_dir(p, to, Vector3.ZERO) if far > 0.01 else Vector3.ZERO
	var at := 0.0
	var spot := p
	while at < AHEAD:
		for note in seen:
			var hit: float = note["hit"]
			if hit + float(note.get("stay", 0.0)) >= t + at and hit < t + at + PACE and inside(note, spot, room):
				return at
		if burns(spot, room, t + at):
			return at
		for zone in foe.game.zones:
			if zone.spec.get("lisha", false) and not zone.done and zone.delay <= at and zone.delay + zone.left >= at and Shapes.flat_distance(zone.position, spot) < zone.radius + 0.1:
				return at
		at += PACE
		spot = drift(spot + dir * minf(Shapes.flat_distance(spot, to), Balance.MOVE_SPEED * 0.94 * PACE), PACE, t + at)
	return INF


## 가만히 있어도 밀리거나 끌려가는 만큼
func drift(p: Vector3, _delta: float, _when: float) -> Vector3:
	return p


func refuge(p: Vector3) -> Vector3:
	var t := now()
	var id := foe.game.hero.get_instance_id()
	var kept: Array = _spots.get(id, [-9.0, Vector3.INF])
	if t - float(kept[0]) < 0.05 and t >= float(kept[0]):
		return kept[1]
	var goal := _seek(p, kept[1], t)
	_spots[id] = [t, goal]
	return goal


func _seek(p: Vector3, kept: Vector3, t: float) -> Vector3:
	var seen: Array[Dictionary] = []
	seen.assign(notes.filter(func(note: Dictionary) -> bool: return t >= float(note["show"]) and float(note["hit"]) < t + AHEAD))
	if _trip(p, p, seen, t) == INF:
		return Vector3.INF
	if kept != Vector3.INF and Shapes.flat_distance(kept, p) > 0.12 and _trip(p, kept, seen, t) == INF:
		return kept
	var body := Vector3(foe.position.x, p.y, foe.position.z)
	var wide := foe.radius + foe.game.hero.radius - 0.08 if not foe.hollow else 0.0
	var best := Vector3.INF
	var most := 0.0
	for far: float in [0.7, 1.4, 2.2, 3.2, 4.4, 6.0, 8.0]:
		for i in 16:
			var at := p + way(TAU * i / 16.0) * far
			if Shapes.flat_distance(Arena.clamp_point(at, 0.5), at) > 0.1 or Geometry3D.get_closest_point_to_segment(body, p, at).distance_to(body) < minf(wide, p.distance_to(body)):
				continue
			var safe := _trip(p, at, seen, t)
			if safe == INF:
				return at
			if safe > most:
				most = safe
				best = at
	return best
