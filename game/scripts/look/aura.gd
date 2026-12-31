class_name Aura
extends Node3D
## 각성한 사람의 몸을 두르는 힘. 유물을 준 사람마다 모양이 다르다. 초월하면 수가 늘고 빛이 하늘로 솟는다. 규칙은 건드리지 않는다.
## 루이 몸을 튀는 번개 / 루벨리아 엇갈려 도는 두 물결 / 리샤 맴도는 육각 방패 / 브린 가시덩굴과 지는 꽃잎 / 시리우스 금화의 띠 / 백하 등 뒤에 펼친 검
## 플로레인 발밑의 불과 고추 / 로빈 세 빛깔의 정령 / 체셔 둘러선 카드 / 이스카제나 감도는 영혼과 하트 / 보든 바람과 날리는 쪽지

const WIDE := 0.95
## 로빈의 초월: 이름 없는 정령이 떠 있는 자리(effects/familiar.gd가 여기서 날려 보낸다)
const PERCH := Vector3(-0.95, 1.7, -0.2)
## 사람마다 [모양, 수, 초월했을 때의 수]
const PIECES := {"storm": ["bolt", 4, 7], "tide": ["band", 2, 3], "bond": ["hexagon", 3, 5], "mirage": ["heart", 0, 3], "debt": ["coin", 6, 10], "edge": ["blade", 5, 9],
	"venom": ["pepper", 3, 5], "frost": ["wisp", 3, 6], "cards": ["card", 6, 10], "soul": ["wisp", 3, 5], "swift": ["slip", 4, 7]}

var _seat: Seat
var _on: Array = []
var _parts: Array = []
var _top: Array = []
var _friend: Node3D
var _clock: float = 0.0


## look/stage.gd가 사람마다 매 장면 부른다. 각성한 것이 있을 때만 만든다
static func tend(game: Game, who: Seat) -> void:
	var want: Array = who.mods.of_source("awaken").map(func(e: Dictionary) -> String: return e["id"])
	var here: Aura = who.hero.get_meta("aura") if who.hero.has_meta("aura") else null
	if here == null:
		if want.is_empty():
			return
		here = Aura.new()
		here._seat = who
		who.hero.set_meta("aura", here)
		game.add_child(here)
	var top: Array = who.mods.of_source("zenith").map(func(e: Dictionary) -> String: return e["id"])
	if here._on != want or here._top != top:
		# 막 각성하거나 초월한 순간에는 그 사람의 힘이 크게 터진다
		for line: String in want:
			if not line in here._on or line in top and not line in here._top:
				game.feedback.owned(who, RelicFx.woken.bind(game.feedback, line, who.hero.position, 3.2))
		here._top = top
		here._dress(want)


func _dress(want: Array) -> void:
	_on = want
	_parts.clear()
	_friend = null
	for child in get_children():
		child.queue_free()
	for i in want.size():
		var line: String = want[i]
		var tone: Color = Relics.LINES[line]["color"]
		var high: bool = line in _top
		if high:
			var column := Plume.cubes(self, 30, 0.9, 0.7, tone.lightened(0.5), 2.2, 4.4, 0.07)
			column.gravity = Vector3.ZERO
			column.position.y = 0.1
			if line == "frost":
				_friend = _spirit(tone)
		var piece: Array = PIECES[line]
		var many: int = piece[2] if high else piece[1]
		var group: Array[Node3D] = []
		for n in many:
			var part := _piece(piece[0], line, tone, n)
			add_child(part)
			group.append(part)
		_parts.append([line, i, group])
		_floor(line, tone, i, high)


func _piece(kind: String, line: String, tone: Color, n: int) -> Node3D:
	match kind:
		"bolt":
			var bolt := Voxel.steady("bolt", [1.2, n % 6], tone)
			bolt.scale = Vector3.ONE * 0.8
			return bolt
		"band":
			return Voxel.steady("band", [WIDE + 0.12 * n, 3 + n], tone.lightened(0.12 * n))
		"coin":
			return Voxel.solid("coin", [])
		"pepper":
			return Voxel.solid("pepper", [n % 2])
		"slip":
			return Voxel.solid("slip", [])
		"wisp":
			return Voxel.solid("wisp", [StatusLook.SPIRITS[n % 3] if line == "frost" else tone.lightened(0.12 * (n % 2))])
	return Voxel.solid(kind, [tone if line != "edge" else RelicFx.EDGE])


## 발밑과 둘레에 흩날리는 것
func _floor(line: String, tone: Color, i: int, high: bool) -> void:
	var more := 1.6 if high else 1.0
	var wide := 0.62 + i * 0.14
	match line:
		"storm":
			_dust(tone.lightened(0.4), 12 * more, 0.28, wide, 1.4, 3.4, 0.05)
		"tide":
			add_child(Voxel.steady("band", [1.25, 5], tone.darkened(0.15)))
			_dust(tone.lightened(0.35), 12 * more, 0.8, wide, 1.6, 2.6, 0.07).gravity = Vector3(0, -4.0, 0)
		"bond":
			add_child(Voxel.steady("ring", [1.2], tone))
			_dust(tone.lightened(0.4), 9 * more, 1.0, wide, 0.7, 1.4, 0.06)
		"mirage":
			add_child(Voxel.steady("wreath", [1.15], RelicFx.INK))
			for k in 2:
				var fall := _dust([tone, tone.lightened(0.45)][k], 8 * more, 1.7, 1.0, 0.1, 0.4, 0.08)
				fall.position.y = 2.3
				fall.gravity = Vector3(0.35 if k == 0 else -0.35, -1.0, 0)
		"debt":
			_dust(RelicFx.GOLD, 12 * more, 0.7, wide, 1.2, 2.4, 0.06).gravity = Vector3(0, -2.4, 0)
		"edge":
			_dust(RelicFx.EDGE.lightened(0.3), 9 * more, 0.9, wide, 1.0, 1.9, 0.05)
		"venom":
			_dust(Color(1.0, 0.45, 0.12), 22 * more, 0.5, wide * 1.15, 1.4, 2.6, 0.1)
			_dust(RelicFx.STEAM, 6 * more, 1.2, wide, 1.2, 1.8, 0.12)
		"frost":
			for spirit in StatusLook.SPIRITS:
				_dust(spirit, 5 * more, 0.8, wide, 0.9, 1.8, 0.06)
		"cards":
			_dust(tone.lightened(0.3), 8 * more, 0.9, wide, 0.9, 1.7, 0.07)
			_dust(Color(0.95, 0.96, 1.0), 6 * more, 0.9, wide, 0.9, 1.7, 0.06)
		"soul":
			_dust(tone, 16 * more, 0.9, wide * 1.1, 0.8, 1.7, 0.1)
		"swift":
			add_child(Voxel.steady("gale", [1.05], tone.lightened(0.2)))
			_dust(tone.lightened(0.5), 10 * more, 0.4, wide * 1.4, 1.8, 3.2, 0.05)


func _dust(tone: Color, count: float, life: float, wide: float, slow: float, fast: float, size: float) -> CPUParticles3D:
	var out := Plume.cubes(self, int(count), life, wide, tone, slow, fast, size)
	out.gravity = Vector3.ZERO
	out.position.y = 0.15
	return out


## 이름 없는 정령: 겹쳐 놓은 빛나는 조각들
func _spirit(tone: Color) -> Node3D:
	var body := Node3D.new()
	for part: Array in [[Vector3(0.42, 0.42, 0.42), Vector3.ZERO, 0.05], [Vector3(0.26, 0.26, 0.26), Vector3(0, 0.34, 0), 0.6], [Vector3(0.12, 0.3, 0.12), Vector3(-0.3, 0.05, 0), 0.0], [Vector3(0.12, 0.3, 0.12), Vector3(0.3, 0.05, 0), 0.0]]:
		var bit := Shapes.instance(HeroShot._box(part[0]), Shapes.material(tone.lightened(part[2]), true))
		bit.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		bit.position = part[1]
		body.add_child(bit)
	add_child(body)
	return body


func _process(delta: float) -> void:
	if _seat == null or not is_instance_valid(_seat.hero):
		queue_free()
		return
	var hero := _seat.hero
	visible = hero.visible and not hero.dead and not _on.is_empty()
	if not visible:
		return
	_clock += delta
	position = hero.position
	if _friend != null:
		_friend.position = PERCH + Vector3(0, 0.14 * sin(_clock * 2.6), 0)
		_friend.rotation.y = _clock * 0.9
	for item: Array in _parts:
		var group: Array[Node3D] = item[2]
		# 각성이 둘이면 겹치지 않게 조금 밖에서 돈다
		var wide: float = WIDE + 0.22 * item[1]
		for n in group.size():
			_place(item[0], group[n], n, group.size(), wide)


func _place(line: String, part: Node3D, n: int, many: int, wide: float) -> void:
	var share := TAU * n / many
	match line:
		"storm":
			# 0.08초마다 몸의 다른 자리를 타고 튄다. 가끔 바닥으로 내리친다
			var beat := int(_clock * 12.0) + n * 5
			var turn := (beat * 7 % 23) / 23.0 * TAU
			var down := beat % 4 == 0
			part.position = Vector3(sin(turn) * wide * 0.75, 1.5 if down else 0.35 + (beat * 5 % 9) / 9.0 * 1.4, cos(turn) * wide * 0.75)
			part.rotation = Vector3(PI * 0.5 if down else ((beat * 3) % 5 - 2) * 0.35, turn + 1.7, 0)
			part.visible = beat % 3 != 0
		"tide":
			part.position = Vector3(0, 0.75 + 0.4 * n + 0.1 * sin(_clock * 2.2 + n), 0)
			part.rotation = Vector3(0.38 * (1.0 if n % 2 == 0 else -1.0), _clock * (2.4 if n % 2 == 0 else -2.0), 0)
		"bond":
			var turn := _clock * 1.1 + share
			part.position = Vector3(sin(turn) * wide * 1.12, 0.95 + 0.08 * sin(_clock * 2.4 + share), cos(turn) * wide * 1.12)
			part.rotation = Vector3(0, turn, 0)
		"mirage":
			var turn := _clock * 0.9 + share
			part.position = Vector3(sin(turn) * wide, 1.5 + 0.15 * sin(_clock * 2.0 + share), cos(turn) * wide)
		"debt":
			# 비스듬한 띠를 따라 제자리에서도 돈다
			var turn := _clock * 1.9 + share
			part.position = Vector3(sin(turn) * wide * 1.05, 0.95 + 0.38 * sin(turn + 0.7), cos(turn) * wide * 1.05)
			part.rotation.y = _clock * 5.0 + share
			part.scale = Vector3.ONE * 0.8
		"edge":
			# 등 뒤에 부채처럼 펼쳐진 검. 끝이 바깥을 본다
			var lean := (n - (many - 1) * 0.5) * minf(2.7 / maxf(many - 1, 1), 0.55)
			var far := 1.15 + 0.07 * sin(_clock * 2.0 + n * 0.9)
			part.position = Vector3(sin(lean) * far, 0.95 + cos(lean) * far, -0.45)
			part.rotation = Vector3(-PI * 0.5, 0, 0)
			part.rotate(Vector3.BACK, -lean)
			part.scale = Vector3.ONE * 0.95
		"venom":
			var turn := _clock * 2.0 + share
			part.position = Vector3(sin(turn) * wide, 1.0 + 0.3 * sin(_clock * 3.2 + n * 2.0), cos(turn) * wide)
			part.rotation = Vector3(0, turn, 0.4 * sin(_clock * 4.0 + n))
		"frost":
			# 저마다 다른 기울기의 길을 돈다
			var turn := _clock * (2.0 + 0.25 * (n % 3)) + share
			var way := Vector3(sin(turn) * wide, 0, cos(turn) * wide).rotated(Vector3.BACK, [0.6, -0.6, 0.1][n % 3])
			part.position = way + Vector3(0, 1.0 + 0.1 * (n % 3), 0)
			part.scale = Vector3.ONE * (1.25 + 0.15 * sin(_clock * 6.0 + n))
		"cards":
			# 세워 둔 카드가 회전목마처럼 돌고, 한 장씩 차례로 뒤집힌다
			var turn := _clock * 1.5 + share
			var flip := clampf(fposmod(_clock * 1.6 - n, many), 0.0, 1.0)
			part.position = Vector3(sin(turn) * wide * 1.08, 1.05 + 0.1 * sin(_clock * 2.6 + n) + 0.3 * sin(flip * PI), cos(turn) * wide * 1.08)
			part.rotation = Vector3(PI * 0.5, 0, 0)
			part.rotate(Vector3.UP, turn + flip * TAU)
		"soul":
			var turn := _clock * 1.7 + share
			part.position = Vector3(sin(turn) * wide * 1.1, 0.9 + 0.5 * sin(turn * 0.5 + n * 1.9), sin(turn * 2.0) * wide * 0.6)
			part.rotation.z = -1.3 * signf(cos(turn))
			part.scale = Vector3.ONE * (1.6 + 0.2 * sin(_clock * 4.0 + n))
		"swift":
			var turn := _clock * 4.2 + share
			part.position = Vector3(sin(turn) * wide * 1.15, 0.55 + 0.35 * n / many + 0.25 * sin(_clock * 3.0 + n * 1.3), cos(turn) * wide * 1.15)
			part.rotation = Vector3(0.7 * sin(_clock * 5.0 + n), turn + 0.8, 0.5)
			part.scale = Vector3.ONE * 0.62
