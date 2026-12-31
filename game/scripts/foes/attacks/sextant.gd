extends FoeAttack
## 육등분 회전 폭발: 보스를 중심으로 방 전체를 여섯 조각으로 나누고, 도는 쪽으로 한 조각씩 차례로 터진다.
## 방금 터진 조각이 가장 늦게 다시 터지므로, 도는 쪽의 반대로 넘어가면 산다.
## count(터지는 횟수), beat(다음 조각까지), pair(맞은편 조각도 함께), drift(조각들이 도는 빠르기, 초당 도)

const PART := TAU / 6.0

var _base: float = 0.0
var _way: float = 1.0
var _done: int = 0
var _skin: ShaderMaterial


func build() -> void:
	_skin = ShaderMaterial.new()
	_skin.shader = load("res://scripts/look/sextant.gdshader")
	_skin.set_shader_parameter("tint", color(1.0))
	add_mark(Shapes.instance(PlaneMesh.new(), _skin))


func begin() -> void:
	var game := foe.game
	if Arena.floor != null:
		marks[0].mesh = Arena.floor.mesh()
	else:
		(marks[0].mesh as PlaneMesh).size = Arena.half * 2.0
	_done = 0
	_way = 1.0 if game.fight_rng.randf() < 0.5 else -1.0
	# 겨눈 사람이 선 조각부터 터진다
	_base = Shapes.yaw(Shapes.flat_dir(foe.position, game.hero.position, Vector3.BACK)) - _way * PART * 0.5
	HazardCry.shout(game, "돌아가는 심판", Color(1.0, 0.82, 0.36), "화살표를 거슬러, 방금 터진 조각으로 넘어가세요", 2.6)


## 신호가 켜져도 바닥 전체가 아니라 터질 조각만 하얗게 빛난다
func cue(on: bool) -> void:
	super(on)
	marks[0].material_overlay = null
	_skin.set_shader_parameter("hot", 1.0 if on else 0.0)


func _beat() -> float:
	return float(spec["beat"]) * foe.pace


func active() -> float:
	return super.active() + _beat() * (int(spec["count"]) - 1)


func place_marks(progress: float) -> void:
	marks[0].position = Vector3(-foe.position.x, 0.045 - foe.position.y, -foe.position.z)
	_skin.set_shader_parameter("middle", Vector2(foe.position.x, foe.position.z))
	_skin.set_shader_parameter("base", _base)
	_skin.set_shader_parameter("way", _way)
	_skin.set_shader_parameter("now", _done % 6)
	_skin.set_shader_parameter("progress", progress)
	_skin.set_shader_parameter("pair", spec.get("pair", false))
	_skin.set_shader_parameter("last", int(spec["count"]) - 1 - _done)


## 도는 쪽으로 센 조각의 번호와 그 안에서의 자리(0~1)
func _part(p: Vector3) -> float:
	return fposmod((Shapes.yaw(Shapes.flat_dir(foe.position, p, Vector3.BACK)) - _base) * _way, TAU) / PART


func _struck(p: Vector3, n: int) -> bool:
	var gap := posmod(int(_part(p)) - n, 6)
	return gap == 0 or gap == 3 and spec.get("pair", false)


func fire() -> void:
	_blast()


func during(delta: float) -> void:
	_base += _way * deg_to_rad(float(spec.get("drift", 8.0))) * delta
	if _done >= int(spec["count"]):
		return
	var left := _beat() * _done - foe.attack_time
	show_mark(1.0 - clampf(left / _beat(), 0.0, 1.0))
	cue(left <= cue_lead() * foe.pace)
	if left <= Balance.EPS:
		_blast()


func _blast() -> void:
	stop()
	var game := foe.game
	game.each(func() -> void:
		if _struck(game.hero.position, _done):
			hurt(foe.position))
	if Voxel.ready():
		for side: int in ([0, 3] if spec.get("pair", false) else [0]):
			for i in 3:
				var way := _base + _way * PART * (_done + side + (i + 0.5) / 3.0)
				var dir := Vector3(sin(way), 0, cos(way))
				game.feedback.sweep(foe.position + dir * 1.5, foe.position + dir * Arena.ray_length(foe.position, dir, 30.0), 1.1, Color(1.0, 0.82, 0.42) if i == 1 else color(1.0))
	game.feedback.shake(0.25, 0.2)
	game.sfx.play("shock")
	_done += 1


func _next(p: Vector3) -> float:
	for n in range(_done, mini(_done + 6, int(spec["count"]))):
		if _struck(p, n):
			return _left() + _beat() * n if foe.attack == Enemy.Attack.WINDUP else _beat() * n - foe.attack_time
	return INF


func lands_in() -> float:
	return _next(foe.game.hero.position)


## 터질 조각에 있으면 가까운 쪽으로 넘어가고, 아니면 방금 터진 조각으로 넘어갈 수 있게 뒤쪽 경계 가까이에서 기다린다
func refuge(p: Vector3) -> Vector3:
	if _next(p) == INF:
		return Vector3.INF
	var part := _part(p)
	var inside := part - floorf(part)
	var move := 0.0
	if _struck(p, _done):
		move = 1.3 - inside if inside > 0.75 else -(inside + 0.3)
	elif inside > 0.4:
		move = 0.3 - inside
	else:
		return Vector3.INF
	var off := Vector3(p.x - foe.position.x, 0, p.z - foe.position.z).rotated(Vector3.UP, _way * move * PART)
	return Arena.clamp_point(foe.position + off, 0.6)
