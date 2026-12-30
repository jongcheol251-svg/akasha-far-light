class_name Aura
extends Node3D
## 각성한 사람의 몸을 두르는 힘. 그 유물을 준 사람의 색으로 빛 조각이 피어오르고 별 셋이 몸을 돈다. 규칙은 건드리지 않는다

const STARS := 3
const WIDE := 0.9
## 로빈의 초월: 이름 없는 정령이 떠 있는 자리(effects/familiar.gd가 여기서 날려 보낸다)
const PERCH := Vector3(-0.95, 1.7, -0.2)

var _seat: Seat
var _on: Array = []
var _stars: Array = []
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
		here._top = top
		here._dress(want)


func _dress(want: Array) -> void:
	_on = want
	_stars.clear()
	_friend = null
	for child in get_children():
		child.queue_free()
	for i in want.size():
		var tone: Color = Relics.LINES[want[i]]["color"]
		var dust := Plume.cubes(self, 16, 1.2, 0.55 + i * 0.12, tone, 0.8, 1.7, 0.09)
		dust.gravity = Vector3.ZERO
		dust.position.y = 0.25
		# 초월하면 별이 두 배로 돌고 빛이 하늘로 솟는다
		var high: bool = want[i] in _top
		if high:
			var column := Plume.cubes(self, 26, 0.9, 0.7, tone.lightened(0.5), 2.2, 4.2, 0.08)
			column.gravity = Vector3.ZERO
			column.position.y = 0.1
		if high and want[i] == "frost":
			_friend = _spirit(tone)
		for n in STARS * (2 if high else 1):
			var star := Node3D.new()
			for turn: float in [0.0, PI * 0.25]:
				var bit := Shapes.instance(HeroShot._box(Vector3(0.17, 0.17, 0.17) if turn > 0.0 else Vector3(0.08, 0.42, 0.08)), Shapes.material(tone.lightened(0.35), true))
				bit.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				bit.rotation.y = turn
				star.add_child(bit)
			add_child(star)
			_stars.append([star, i, n])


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
	for item: Array in _stars:
		# 각성이 둘이면 서로 반대로 돈다
		var way: float = _clock * (1.9 if item[1] % 2 == 0 else -1.6) + TAU * item[2] / (STARS * (2 if _on[item[1]] in _top else 1))
		(item[0] as Node3D).position = Vector3(cos(way) * WIDE, 1.0 + item[1] * 0.4 + 0.16 * sin(way * 2.0), sin(way) * WIDE)
