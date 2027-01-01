extends FoeAttack
## 공허의 응시: 머리 위의 눈이 열려 있는 동안, 그쪽을 바라보는 사람은 박자마다 정신을 다친다. 몸을 돌려 등지고 버틴다.
## hold(눈이 열려 있는 시간), beat(다치는 간격), wide(바라보는 것으로 치는 각도)

const TONE := Color(0.78, 0.5, 1.0)
const SIGHT := 2.2

var _beaten: int = 0
var _eye: Eye = null


func build() -> void:
	# 사람마다 바라보는 쪽을 보여 주는 쐐기
	add_mark(Shapes.sector(foe.radius + 1.6, 360.0, Color(color(1.0), 0.75), foe.radius + 1.35))


func begin() -> void:
	_beaten = 0
	HazardCry.shout(foe.game, "공허의 응시", TONE, "눈이 열려 있는 동안 등을 돌리고 바라보지 마세요")
	if Look.can_draw():
		_eye = Eye.make(foe)


func active() -> float:
	return float(spec["hold"]) * foe.pace


func _beat() -> float:
	return float(spec["beat"]) * foe.pace


## 지금 차례인 사람이 눈을 바라보고 있는가
func looked(hero: Hero) -> bool:
	return rad_to_deg(hero.facing.angle_to(Shapes.flat_dir(hero.position, foe.position, hero.facing))) <= float(spec["wide"]) * 0.5


func place_marks(progress: float) -> void:
	marks[0].scale = Vector3(1, 1, 1) * (1.0 + 0.5 * (1.0 - progress))
	if is_instance_valid(_eye):
		_eye.open = 1.0 if foe.attack == Enemy.Attack.ACTIVE else 0.85 * progress * progress
		_eye.watch(foe.game, looked)


func fire() -> void:
	_strike()


func during(_delta: float) -> void:
	var left := _beat() * _beaten - foe.attack_time
	show_mark(1.0 - clampf(left / _beat(), 0.0, 1.0))
	cue(left <= cue_lead() * foe.pace)
	if left <= Balance.EPS:
		_strike()


func _strike() -> void:
	_beaten += 1
	var game := foe.game
	cue(false)
	game.each(func() -> void:
		if looked(game.hero):
			hurt(foe.position)
			if Look.can_draw():
				game.feedback.sweep(foe.position + Vector3(0, 2.6, 0), game.hero.position, 0.5, TONE))
	game.sfx.play("ring")
	if Voxel.ready():
		game.feedback.hoop(foe.position, 7.5, TONE)


func stop() -> void:
	super()
	if is_instance_valid(_eye):
		_eye.queue_free()
	_eye = null


## 등져야 하는 동안인가(자동 플레이가 읽는다)
func averts() -> bool:
	return foe.attack == Enemy.Attack.ACTIVE and foe.attack_time < active() - 0.1 or foe.attack == Enemy.Attack.WINDUP and _left() < 0.5


## 허공에 벌어지는 커다란 눈과, 사람마다의 시선. 보이기만 한다
class Eye extends Node3D:
	var open: float = 0.0
	var _lids: Array[Node3D] = []
	var _pupil: Node3D
	## 눈동자의 본디 크기
	var _wide: Vector3 = Vector3.ONE
	var _sights: Dictionary = {}
	var _clock: float = 0.0

	static func make(foe: Foe) -> Eye:
		var out := Eye.new()
		foe.add_child(out)
		# 멀리 서 있어도 화면 위로 잘리지 않게 가슴 앞에 뜬다
		out.position = Vector3(0, 2.3, 1.5)
		var made := MapParts.extra("outer", "prop_void_eye")
		if made != null:
			out.add_child(made)
			out._pupil = made.find_child("pupil", true, false)
			for side: float in [-1.0, 1.0]:
				var lid: Node3D = made.find_child("lid_up" if side > 0.0 else "lid_down", true, false)
				lid.set_meta("side", side)
				out._lids.append(lid)
			out._wide = out._pupil.scale
			return out
		var ball := Shapes.sphere(0.95, Color(0.95, 0.88, 1.0))
		ball.scale = Vector3(1.55, 1.0, 0.55)
		ball.material_override = StageSet.light(Color(0.92, 0.84, 1.0), 1.5)
		out.add_child(ball)
		out._pupil = Shapes.sphere(0.5, Color(0.1, 0.0, 0.2), Vector3(0, 0, 0.42))
		out._wide = Vector3(0.5, 1.3, 0.5)
		out.add_child(out._pupil)
		for side: float in [-1.0, 1.0]:
			var lid := Shapes.sphere(1.02, Color(0.16, 0.08, 0.26))
			lid.scale = Vector3(1.6, 0.62, 0.66)
			out.add_child(lid)
			lid.set_meta("side", side)
			out._lids.append(lid)
		return out

	func watch(game: Game, sees: Callable) -> void:
		for who in game.seats:
			if not _sights.has(who):
				var mark := Shapes.sector(SIGHT, 70.0, Color.WHITE, 0.7)
				game.add_child(mark)
				_sights[who] = mark
			var at := who.hero
			var mark: MeshInstance3D = _sights[who]
			mark.visible = not at.dead
			mark.position = Vector3(at.position.x, 0.07, at.position.z)
			mark.rotation.y = Shapes.yaw(at.facing)
			mark.material_override = Shapes.material(Color(1.0, 0.25, 0.4, 0.6) if sees.call(at) else Color(0.4, 0.9, 1.0, 0.45), true)

	func _process(delta: float) -> void:
		_clock += delta
		for lid in _lids:
			var side: float = lid.get_meta("side")
			lid.position.y = side * lerpf(0.34, 1.25, open)
			lid.visible = open < 0.98
		_pupil.scale = _wide * Vector3(1.0 + 0.16 * sin(_clock * 9.0), 1.0, 1.0)
		scale = Vector3.ONE * (0.8 + 0.25 * open)

	func _exit_tree() -> void:
		for who in _sights:
			if is_instance_valid(_sights[who]):
				(_sights[who] as Node).queue_free()
		_sights.clear()
