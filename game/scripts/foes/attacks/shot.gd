extends FoeAttack
## 탄. count(한 번에), spread(도), volley(잇달아 쏘는 횟수, active 동안 나눠 쏨), speed, size, homing(초당 도), range, pierce, twist(잇달아 쏠 때마다 도는 각도), speeds(잇달아 쏠 때마다 번갈아 쓰는 빠르기), back(이만큼 날아간 뒤 되돌아온다)

var _fired: int = 0
## 부채로 쏘는 탄이 이보다 많으면 가운데 한 줄만 보여 준다
const LANES := 7


func build() -> void:
	for i in _lanes():
		add_filling(maxf(float(spec.get("size", 0.25)) * 2.0, 0.3))


func _lanes() -> int:
	var count: int = spec.get("count", 1)
	return count if count <= LANES and spec.get("spread", 0.0) < 360.0 else 1


func place_marks(progress: float) -> void:
	var length := minf(spec.get("range", 14.0), spec.get("aim", 8.0))
	for i in _lanes():
		place_filling(i, foe.attack_dir.rotated(Vector3.UP, _turn(i) if _lanes() > 1 else 0.0), length, progress)


## i번째 탄이 벌어지는 각도
func _turn(i: int) -> float:
	var count: int = spec.get("count", 1)
	var spread := deg_to_rad(spec.get("spread", 0.0))
	# 한 바퀴면 끝이 겹치지 않게 나눈다. 홀수여도 한 발은 겨눈 쪽으로 간다
	return 0.0 if count <= 1 else (TAU * (i - count / 2) / count if spread >= TAU else lerpf(-spread * 0.5, spread * 0.5, float(i) / (count - 1)))


func fire() -> void:
	stop()
	_fired = 0
	_volley()


## 곁들여 쏠 때는 모험가 쪽으로 한꺼번에 쏜다
func burst() -> void:
	var was := foe.attack_dir
	foe.attack_dir = Shapes.flat_dir(foe.position, foe.game.hero.position, was)
	_volley()
	foe.attack_dir = was


func during(_delta: float) -> void:
	var total: int = spec.get("volley", 1)
	while _fired < total and foe.attack_time >= spec["active"] * _fired / total:
		_volley()


func _volley() -> void:
	_fired += 1
	var count: int = spec.get("count", 1)
	var what := spec
	if spec.has("speeds"):
		var ways: Array = spec["speeds"]
		what = spec.merged({"speed": ways[(_fired - 1) % ways.size()]}, true)
	for i in count:
		var shot := FoeShot.new()
		shot.spec = what
		shot.owner_attack = self
		foe.game.add_child(shot)
		shot.setup(foe.game, foe.position, foe.attack_dir.rotated(Vector3.UP, _turn(i) + deg_to_rad(spec.get("twist", 0.0)) * (_fired - 1)))
		foe.game.projectiles.append(shot)
