class_name Ball
extends Duet
## 두 임원의 협공: 흡혈귀의 무도회. 집행이사(세검)가 이끌고 법무이사(혈마법)가 판을 깐다.
## dark: 불이 꺼진 방에서 세검이 잇달아 지나간다. dance: 방 가운데에서 죽음의 무도를 춘다. glass: 띄운 피의 잔을 세검이 깨며 지나간다.
## stage: 피가 방의 반씩 차오르는 동안 세검이 쫓는다. embrace: 피의 실로 묶고 세검이 찌른다(찌르기를 실의 주인에게 이끌면 둘 다 넘어진다)

const MOVES: Array[String] = ["dark", "dance", "glass", "stage", "embrace"]
const CALLS := {
	"dark": ["불이 꺼집니다", "세검이 지나갈 길이 어둠 속에서 빛납니다. 빛나는 선에서 비켜서세요"],
	"dance": ["죽음의 무도", "가운데의 피 웅덩이에서 물러나 탄 사이로 피하세요. 춤이 끝나면 둘 다 비틀거립니다"],
	"glass": ["피의 건배", "공중에 뜬 잔을 세검이 차례로 깹니다. 깨진 잔에서 조각이 사방으로 튑니다"],
	"stage": ["피의 무대", "바닥의 반씩 피가 차오릅니다. 비어 있는 쪽으로 넘어가세요"],
	"embrace": ["피의 포옹", "묶이면 실의 주인 뒤로 도세요. 돌진이 주인을 치면 둘 다 넘어집니다"],
}
const BLOOD := Color(0.85, 0.08, 0.2)
## 무도의 피 웅덩이: 크기, 다시 다치기까지. 도는 거리와 빠르기, 세검이 튀어나오는 간격
const POOL := 3.7
const POOL_BEAT := 0.55
const ORBIT := 1.0
const SPIN := 5.2
const LEAPS := 2.5
## 춤이 끝난 뒤 비틀거리는 시간
const WEARY := 2.6
const SIGHT := 3.5

## 반드시 보여 줄 협공. 끝나면 비운다
var due: String = ""
var _left: int = 0
var _spin: float = 0.0
var _beat: float = 0.0
var _until: float = 0.0
var _pool: Node3D = null
var _glasses: Array[Dictionary] = []
var _dim: bool = false


func moves() -> Array[String]:
	return MOVES


func longest() -> float:
	return 20.0


func _lord() -> VampMate:
	return _mate() as VampMate


func _wild() -> bool:
	return (lead as VampMate).second


func tick(delta: float) -> void:
	_beat -= delta
	if now == "dance" and step == 2:
		_turn(delta)
	super(delta)


func _begin() -> void:
	if due != "":
		now = due
		last = due
		shown[due] = true
		step = 0
		clock = 0.0
	else:
		super()
	var words: Array = CALLS[now]
	HazardCry.shout(lead.game, words[0], Color(1.0, 0.3, 0.38), words[1])
	lead.game.sfx.play("warn")


func _end() -> void:
	if now == due:
		due = ""
	_tidy()
	super()


## 단계가 바뀌거나 쓰러졌다. 하던 것을 거둔다
func halt() -> void:
	_tidy()
	now = ""
	step = 0
	clock = 0.0
	if is_instance_valid(lead):
		lead.aim_point = Vector3.INF


func _tidy() -> void:
	if is_instance_valid(_pool):
		_pool.queue_free()
	_pool = null
	for item in _glasses:
		if is_instance_valid(item["node"]):
			(item["node"] as Node3D).queue_free()
	_glasses.clear()
	if _dim and is_instance_valid(lead):
		Gloom.lift(lead.game)
	_dim = false
	if is_instance_valid(lead):
		lead.aim_point = Vector3.INF


static func _center() -> Vector3:
	return Vector3(Arena.floor.center.x, 0, Arena.floor.center.z) if Arena.floor != null else Vector3.ZERO


# --- 불이 꺼집니다: 암흑과 잇단 돌진 ---

func _dark(mate: PackMate) -> void:
	var game := lead.game
	var hero := game.hero.position
	match step:
		0:
			_left = (6 if _wild() else 4) + (1 if _fury() else 0)
			mate.go(hero + Shapes.flat_dir(hero, mate.position, Vector3.BACK) * 9.0, 1.3)
			lead.go(hero + Shapes.flat_dir(hero, lead.position, Vector3.FORWARD) * 7.0, 1.3)
			_dim = true
			Gloom.fall(game, 0.95, _lit, 0.9, Color(0.07, 0.0, 0.03))
			_next()
		1:
			if clock > 1.2 and lead.idle():
				_next()
		2:
			if _left <= 0:
				if lead.idle():
					lead.stun = maxf(lead.stun, 1.6)
					_end()
			elif lead.idle():
				_left -= 1
				_use(lead, "lunge")
				if _wild() and _left % 2 == 0 and mate.idle():
					_use(mate, "seek")
				_next()
		3:
			# 다음 찌르기를 위해 어둠 속에서 자리를 옮긴다
			if lead.attack == Enemy.Attack.NONE:
				if _left > 0:
					var way := game.fight_rng.randf() * TAU
					lead.go(hero + Vector3(sin(way), 0, cos(way)) * 6.5, 0.3 if _wild() else 0.45)
				step = 2


## 어둠 속에서 보이는 자리: 사람들, 세검의 주인, 그 앞의 길
func _lit() -> Array:
	var out: Array = []
	if not is_instance_valid(lead):
		return out
	for who in lead.game.standing().slice(0, 4):
		out.append([who.hero.position, SIGHT if who == lead.game.me else 1.6])
	if lead.attack == Enemy.Attack.WINDUP:
		out.append([lead.position, 1.5])
		for i in 3:
			out.append([lead.position + lead.attack_dir * (3.0 + 3.0 * i), 1.0])
	return out


# --- 죽음의 무도 ---

func _dance(mate: PackMate) -> void:
	var middle := _center()
	match step:
		0:
			lead.go(middle + Vector3(-ORBIT, 0, 0), 1.0)
			mate.go(middle + Vector3(ORBIT, 0, 0), 1.0)
			_spin = 0.0
			_pool = Node3D.new()
			lead.game.add_child(_pool)
			_pool.position = middle
			var rim := Warn.area(POOL, 360.0, Color(0.65, 0.2, 1.0), false)
			rim.position.y = 0.06
			_pool.add_child(rim)
			if Look.can_draw():
				_pool.add_child(Shapes.sector(POOL, 360.0, Color(BLOOD.darkened(0.3), 0.5)))
				var foam := Spray.make(_pool, 60, 0.9, Vector3(POOL * 0.7, 0.1, POOL * 0.7), Color(0.95, 0.12, 0.25, 0.8), 0.26, Vector3.UP, 1.0, 3.4, -3.0)
				foam.emitting = true
			_next()
		1:
			if clock > 1.0 and lead.idle() and mate.idle():
				_use(mate, "waltz")
				_until = LEAPS
				_beat = 0.0
				_next()
		2:
			if not mate.attack in [Enemy.Attack.WINDUP, Enemy.Attack.ACTIVE]:
				if lead.attack in [Enemy.Attack.NONE, Enemy.Attack.RECOVER]:
					for who: PackMate in [lead, mate]:
						who.cancel_attack(1.0)
						who.stun = maxf(who.stun, WEARY)
					_end()
				return
			if mate.attack != Enemy.Attack.ACTIVE:
				return
			if clock >= _until and lead.idle():
				_until = clock + LEAPS * (0.75 if _wild() else 1.0)
				_use(lead, "lunge")


## 둘은 서로를 축으로 돈다. 튀어나간 세검은 찌르고 나서 웅덩이로 돌아온다
func _turn(delta: float) -> void:
	var mate := _mate()
	if mate == null:
		return
	_spin += SPIN * delta * (1.3 if _wild() else 1.0)
	var out := Vector3(sin(_spin), 0, cos(_spin)) * ORBIT
	var middle := _center()
	mate.position = mate.position.move_toward(middle + out, 14.0 * delta)
	mate.body.rotation.y = _spin * 2.0
	if lead.attack == Enemy.Attack.NONE and lead.stun <= 0.0:
		lead.position = lead.position.move_toward(middle - out, 16.0 * delta)
		lead.body.rotation.y = _spin * 2.0 + PI
	if mate.attack == Enemy.Attack.ACTIVE and _beat <= 0.0:
		_beat = POOL_BEAT
		lead.game.each(func() -> void:
			if not lead.game.hero.dead and Shapes.flat_distance(lead.game.hero.position, middle) < POOL:
				lead.skill("pool").hurt(middle))
		lead.skill("pool").set_meta("used", true)


# --- 피의 건배: 띄운 잔을 깨며 지나간다 ---

func _glass(mate: PackMate) -> void:
	var game := lead.game
	match step:
		0:
			mate.go(game.hero.position + Shapes.flat_dir(game.hero.position, mate.position, Vector3.BACK) * 7.0, 0.9)
			var many := 5 if _wild() else 3
			var turn := game.fight_rng.randf() * TAU
			for i in many:
				var way := turn + TAU * i / many * 2.0
				var at := Shapes.clamp_room(game.hero.position + Vector3(sin(way), 0, cos(way)) * lerpf(2.6, 4.6, game.fight_rng.randf()), 1.0)
				_glasses.append({"at": at, "node": _cup(at)})
			_next()
		1:
			if clock < 1.1 or not lead.idle():
				return
			if _glasses.is_empty():
				_end()
				return
			lead.aim_point = _glasses[0]["at"]
			_use(lead, "pass")
			_next()
		2:
			if lead.attack == Enemy.Attack.ACTIVE and Shapes.flat_distance(lead.position, _glasses[0]["at"]) < 1.3 or lead.attack in [Enemy.Attack.NONE, Enemy.Attack.RECOVER]:
				_break_cup(mate)
				step = 3
		3:
			if lead.attack == Enemy.Attack.NONE:
				lead.aim_point = Vector3.INF
				step = 1


func _break_cup(mate: PackMate) -> void:
	var cup: Dictionary = _glasses.pop_front()
	FoeShot.scatter(mate.skill("shards"), cup["at"], lead.attack_dir)
	lead.game.sfx.play("break")
	lead.game.feedback.burst((cup["at"] as Vector3) + Vector3(0, 1, 0), 1.5, BLOOD)
	(cup["node"] as Node3D).queue_free()


func _cup(at: Vector3) -> Node3D:
	var out := Node3D.new()
	lead.game.add_child(out)
	out.position = at
	out.add_child(Shapes.sector(0.95, 360.0, Color(1.0, 0.2, 0.3, 0.85), 0.8))
	if Look.can_draw():
		var glass := Color(1.0, 0.75, 0.8, 0.75)
		out.add_child(Shapes.cylinder(0.05, 0.5, glass, Vector3(0, 0.95, 0)))
		out.add_child(Shapes.cylinder(0.24, 0.05, glass, Vector3(0, 0.7, 0)))
		var bowl := Shapes.sphere(0.36, BLOOD, Vector3(0, 1.45, 0))
		bowl.material_override = StageSet.light(BLOOD, 1.6)
		out.add_child(bowl)
	return out


# --- 피의 무대: 반씩 차오르는 피와 쫓아오는 세검 ---

func _stage(mate: PackMate) -> void:
	match step:
		0:
			_use(mate, "stage")
			_next()
		1:
			if mate.attack in [Enemy.Attack.NONE, Enemy.Attack.RECOVER]:
				if lead.attack == Enemy.Attack.NONE:
					_end()
			elif lead.idle() and mate.attack == Enemy.Attack.ACTIVE:
				var hero := lead.game.hero.position
				if Shapes.flat_distance(lead.position, hero) > 3.6:
					lead.go(hero + Shapes.flat_dir(hero, lead.position, Vector3.BACK) * 2.6, 0.5)
				else:
					_use(lead, "stab")


# --- 피의 포옹: 묶고 찌른다 ---

func _embrace(mate: PackMate) -> void:
	var held: bool = mate.attack == Enemy.Attack.ACTIVE and mate.current != null and mate.current.spec.get("id", "") == "cord"
	var free := lead.attack in [Enemy.Attack.NONE, Enemy.Attack.RECOVER]
	match step:
		0:
			_use(mate, "cord")
			lead.go(mate.position + Shapes.flat_dir(mate.position, lead.position, Vector3.BACK) * 7.5, 2.2)
			_rushes = 4 if _wild() else 2
			_next()
		1:
			if held:
				_next()
			elif mate.attack != Enemy.Attack.WINDUP:
				_end()
		2:
			if held and lead.attack == Enemy.Attack.ACTIVE and Shapes.flat_distance(lead.position, mate.position) < lead.radius + mate.radius + 0.15:
				mate.current.call("snap", 2.4)
				lead.cancel_attack(1.5)
				lead.stun = maxf(lead.stun, 2.4)
				_end()
			elif not held and free:
				_end()
			elif held and lead.attack == Enemy.Attack.NONE and lead.stun <= 0.0 and _rushes > 0:
				_rushes -= 1
				_use(lead, "lunge")


# --- 자동 플레이가 읽는 것 ---

func refuge(p: Vector3) -> Vector3:
	if now == "dance" and step in [1, 2] and Shapes.flat_distance(p, _center()) < POOL + 0.8:
		return Arena.clamp_point(p + Shapes.flat_dir(_center(), p, Vector3.BACK) * 3.0, 0.5)
	return Vector3.INF
