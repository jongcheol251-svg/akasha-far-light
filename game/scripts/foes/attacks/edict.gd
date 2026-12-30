extends FoeAttack
## 칙령: 대심문관이 한 가지를 명한다. 명을 어긴 사람의 발밑에는 beat마다 심판의 빛이 떨어진다. 빛은 예고가 있어 비켜서면 다치지 않는다.
## hush(공격하지 마라), march(멈추지 마라), near(가까이 오너라), far(물러서라)를 섞어서 하나씩 명한다.
## count(잇달아 명하는 수), each(명 하나가 가는 시간), beat, near와 far(원의 크기), radius와 fuse(떨어지는 빛), damage

const GOLD := Color(1.0, 0.8, 0.3)
const RULES := {
	"hush": ["무기를 거두어라!", "공격하면 발밑에 심판의 빛이 떨어집니다"],
	"march": ["멈추지 마라!", "멈춰 서면 발밑에 심판의 빛이 떨어집니다"],
	"near": ["가까이 오너라!", "금빛 원 밖에 서면 심판의 빛이 떨어집니다"],
	"far": ["물러서라!", "금빛 원 안에 서면 심판의 빛이 떨어집니다"],
}
## 다음 명을 듣고 몸을 옮길 틈
const GRACE := 1.1
## 한 박자 동안 이만큼은 걸어야 움직인 것으로 친다
const STEP := 0.8

var rule: String = ""
var _bag: Array[String] = []
var _index: int = 0
var _beats: int = 0
## 지난 틱에 서 있던 자리와, 이번 박자에 걸은 길이
var _steps: Dictionary = {}
var _was: Dictionary = {}


func build() -> void:
	for id: String in ["near", "far"]:
		var size: float = spec[id]
		add_mark(Shapes.sector(size, 360.0, Color(GOLD, 0.95), size - 0.14))
		# 서야 하는 원은 옅게 채우고, 벗어나야 하는 원은 다른 예고처럼 빗금으로 채운다
		add_mark(Shapes.sector(size, 360.0, Color(GOLD, 0.2)) if id == "near" else Warn.area(size, 360.0, GOLD, false))


func begin() -> void:
	_index = 0
	_proclaim()


## 네 가지를 다 명할 때까지 같은 명을 되풀이하지 않는다
func _proclaim() -> void:
	if _bag.is_empty():
		_bag.assign(RULES.keys())
		for i in range(_bag.size() - 1, 0, -1):
			var k := foe.game.fight_rng.randi_range(0, i)
			var keep := _bag[i]
			_bag[i] = _bag[k]
			_bag[k] = keep
		if _bag[-1] == rule:
			_bag.reverse()
	rule = _bag.pop_back()
	_beats = 0
	_was.clear()
	_steps.clear()
	HazardCry.shout(foe.game, RULES[rule][0], GOLD, RULES[rule][1], (_each() + (windup() if _index == 0 else GRACE)) / maxf(foe.rush(), 0.1))
	foe.game.sfx.play("warn")


func _each() -> float:
	return spec["each"]


func active() -> float:
	var count: int = spec.get("count", 1)
	return _each() * count + GRACE * (count - 1)


func place_marks(_progress: float) -> void:
	for i in 4:
		marks[i].visible = rule == ("near" if i < 2 else "far")
		marks[i].position.y = 0.06 + 0.01 * (i % 2)


func fire() -> void:
	cue(false)
	show_mark(1.0)


func during(_delta: float) -> void:
	var span := _each() + GRACE
	var now := mini(int(foe.attack_time / span), int(spec.get("count", 1)) - 1)
	if now != _index:
		_index = now
		_proclaim()
	show_mark(1.0)
	foe.game.each(_track)
	# 둘째 명부터는 잠시 틈을 주고 살핀다
	var time := foe.attack_time - span * _index - (GRACE if _index > 0 else 0.0)
	var beat: float = spec["beat"]
	while time >= beat * _beats and _beats <= int(_each() / beat):
		foe.game.each(_judge)
		_beats += 1


func _track() -> void:
	var hero := foe.game.hero
	_steps[hero] = float(_steps.get(hero, 0.0)) + (Shapes.flat_distance(_was[hero], hero.position) if _was.has(hero) else 0.0)
	_was[hero] = hero.position


func _judge() -> void:
	var hero := foe.game.hero
	if hero.dead:
		return
	var broken := _breaks(hero)
	_steps[hero] = 0.0
	if not broken or _beats == 0:
		return
	foe.game.add_zone(hero.position, {"radius": spec["radius"], "damage": spec["damage"], "delay": fuse(), "warn": fuse(), "lisha": true,
		"tags": ["melee", "unblockable"], "color": GOLD, "attacker": foe, "plume": Color(1.0, 0.86, 0.45, 0.9), "bare": true})


## 지금 차례인 사람이 명을 어기고 있는가
func _breaks(hero: Hero) -> bool:
	match rule:
		"hush":
			return hero.state in [Hero.State.ATTACK, Hero.State.THROW_WINDUP, Hero.State.LEAP, Hero.State.E_WINDUP]
		"march":
			return float(_steps.get(hero, 0.0)) < STEP
		"near":
			return Shapes.flat_distance(foe.position, hero.position) > float(spec["near"])
	return Shapes.flat_distance(foe.position, hero.position) < float(spec["far"])


## 원을 보고 옮겨 설 자리
func refuge(p: Vector3) -> Vector3:
	var far := Shapes.flat_distance(foe.position, p)
	if rule == "near" and far > float(spec["near"]) - 0.5:
		return foe.position
	if rule == "far" and far < float(spec["far"]) + 0.4:
		return Arena.clamp_point(p + Shapes.flat_dir(foe.position, p, Vector3.BACK) * 3.0, 0.5)
	return Vector3.INF
