class_name Rampart
extends Zone
## 리샤의 유물이 세우는 방벽. 안으로 들어온 적의 탄환을 튕겨 낸다. 적과 사람은 그대로 지나다닌다
## spec: radius, time, follow, color

const SHOW_GAP := 0.2

## 탄환을 튕겨 내는 일(effects/rampart.gd가 넣는다)
var turn: Callable
var _shown: float = 0.0


func setup(owner_game: Game, at: Vector3, new_spec: Dictionary) -> void:
	game = owner_game
	by = game.seat
	credit = game.credit
	spec = new_spec
	position = Vector3(at.x, 0, at.z)
	radius = spec["radius"]
	left = spec["time"]


func tick(delta: float) -> void:
	if spec["follow"]:
		position = by.hero.position
	left -= delta
	_shown -= delta
	if _shown <= 0.0:
		_shown = SHOW_GAP
		game.feedback.voxel("rampart", [snappedf(radius, 0.2)], spec["color"], position, left * 0.7, SHOW_GAP + 0.08)
	if turn.is_valid():
		turn.call(position, radius)
	if left <= Balance.EPS:
		done = true
