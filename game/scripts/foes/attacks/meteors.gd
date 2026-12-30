extends FoeAttack
## 빛의 유성우: 불덩이의 고리가 제단의 바깥에서 가운데로 잇달아 조여든다(meteor_ring.gd). 고리마다 빈틈이 옮겨 간다.
## count(고리의 수), beat(고리 사이), speed, damage. 쏘는 동안 스스로는 움직이지 않아 때릴 수 있다

const TONE := Color(1.0, 0.78, 0.36)

var _fired: int = 0
var _way: float = 0.0


func build() -> void:
	add_mark(Shapes.sector(1.0, 360.0, Color(TONE, 0.85), 0.9))


func place_marks(progress: float) -> void:
	var size := lerpf(4.5, foe.radius + 0.5, progress)
	marks[0].scale = Vector3(size, 1, size)
	marks[0].position.y = 0.06


func begin() -> void:
	HazardCry.shout(foe.game, "빛의 유성우", TONE, "조여드는 불덩이 사이의 빈틈으로 빠져나가세요", 2.6)


func active() -> float:
	return float(spec["beat"]) * foe.rush() * (int(spec["count"]) - 1) + 2.6 * foe.rush()


func fire() -> void:
	stop()
	_fired = 0
	_way = foe.game.fight_rng.randf() * TAU
	_send()


func during(_delta: float) -> void:
	if _fired < int(spec["count"]) and foe.attack_time >= float(spec["beat"]) * foe.rush() * _fired - Balance.EPS:
		_send()


func _send() -> void:
	_fired += 1
	_way += deg_to_rad(foe.game.fight_rng.randf_range(50.0, 85.0)) * (1.0 if foe.game.fight_rng.randf() < 0.5 else -1.0)
	var ring := MeteorRing.new()
	ring.damage = float(spec["damage"]) * foe.power
	ring.speed = spec["speed"]
	ring.gaps = [_way, _way + PI]
	foe.game.add_child(ring)
	ring.setup(foe.game, Vector3.ZERO)
	foe.game.rings.append(ring)
	foe.game.sfx.play("warn")
