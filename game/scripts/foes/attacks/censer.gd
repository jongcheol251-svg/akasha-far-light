extends FoeAttack
## 향로 돌리기: 사슬에 매단 불타는 향로가 몸 둘레를 돌며 멀어졌다가 돌아온다. 막을 수 있다.
## count(향로의 수), near와 range(가장 가까울 때와 멀 때의 거리), size, spin(1초에 도는 각도), again(다시 맞는 간격)

const LINKS := 7

var _turn: float = 0.0
var _way: float = 1.0
var _wait: Dictionary = {}
var _balls: Posts
var _chains: Posts
var _trail: float = 0.0


func build() -> void:
	add_area(float(spec["range"]) + float(spec["size"]), 360.0)
	var many := int(spec["count"])
	_balls = Posts.make(BoxMesh.new(), many * 2, 1.0)
	_chains = Posts.make(BoxMesh.new(), many * LINKS)
	for i in many * 2:
		_balls.paint(i, Color(1.0, 0.62, 0.22) if i < many else Color(0.95, 0.88, 0.6))
	for i in many * LINKS:
		_chains.paint(i, Color(0.78, 0.68, 0.4))
	foe.add_child(_balls)
	foe.add_child(_chains)


func begin() -> void:
	_turn = Shapes.yaw(foe.attack_dir)
	_way = 1.0 if foe.game.fight_rng.randf() < 0.5 else -1.0
	_wait.clear()


func stop() -> void:
	super()
	if _balls != null:
		_balls.clear()
		_chains.clear()


func far() -> float:
	if foe.attack != Enemy.Attack.ACTIVE:
		return spec["near"]
	return lerpf(spec["near"], spec["range"], sin(clampf(foe.attack_time / active(), 0.0, 1.0) * PI))


func place_marks(progress: float) -> void:
	marks[1].scale = Vector3(progress, 1, progress)
	_draw()


func _spot(i: int) -> Vector3:
	var turn := _turn + TAU * i / int(spec["count"])
	return Vector3(foe.position.x, 0, foe.position.z) + Vector3(sin(turn), 0, cos(turn)) * far()


func _draw() -> void:
	var many := int(spec["count"])
	for i in many:
		var at := _spot(i) + Vector3(0, 0.85, 0)
		var size := float(spec["size"])
		_balls.put(i, at, Vector3.ONE * size * 1.25, _turn * 2.0)
		_balls.put(many + i, at + Vector3(0, size * 0.75, 0), Vector3(size * 0.8, size * 0.4, size * 0.8), _turn * 2.0)
		for k in LINKS:
			_chains.put(i * LINKS + k, (foe.position + Vector3(0, 1.5, 0)).lerp(at, (k + 0.5) / LINKS), Vector3(0.13, 0.13, 0.26), _turn)


func fire() -> void:
	foe.game.sfx.play("swish")


func during(delta: float) -> void:
	_turn += deg_to_rad(float(spec["spin"])) * _way * delta
	show_mark(1.0)
	marks[1].visible = false
	_trail -= delta
	if _trail <= 0.0 and Voxel.ready():
		_trail = 0.09
		for i in int(spec["count"]):
			foe.game.feedback.spark(_spot(i) + Vector3(0, 0.7, 0), Color(1.0, 0.55, 0.2))
	foe.game.each(_cut.bind(delta))


func _cut(delta: float) -> void:
	var who := foe.game.hero
	_wait[who] = float(_wait.get(who, 0.0)) - delta
	if _wait[who] > 0.0:
		return
	for i in int(spec["count"]):
		if touches(_spot(i), spec["size"]):
			if hurt(_spot(i)) != "ignored":
				_wait[who] = spec.get("again", 0.8)
			return


## 다음 향로가 쓸고 지나갈 때까지
func lands_in() -> float:
	if foe.attack != Enemy.Attack.ACTIVE:
		return INF
	var who := foe.game.hero
	if absf(Shapes.flat_distance(foe.position, who.position) - far()) > who.radius + float(spec["size"]):
		return INF
	var at := Shapes.yaw(Shapes.flat_dir(foe.position, who.position, Vector3.BACK))
	var soon := INF
	for i in int(spec["count"]):
		soon = minf(soon, fposmod((at - _turn - TAU * i / int(spec["count"])) * _way, TAU))
	return maxf(soon / deg_to_rad(float(spec["spin"])) - 0.1, 0.0)


func refuge(p: Vector3) -> Vector3:
	if Shapes.flat_distance(foe.position, p) > float(spec["range"]) + 1.4:
		return Vector3.INF
	return p + Shapes.flat_dir(foe.position, p, Vector3.RIGHT) * 2.0
