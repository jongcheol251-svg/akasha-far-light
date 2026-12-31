extends FoeAttack
## 박자에 맞춰 바닥의 무늬를 차례로 친다. 다음에 칠 무늬도 옅게 미리 보이므로, 지금 비는 곳에서 다음에 비는 곳으로 옮겨 다닌다.
## sets(무늬 묶음들. 하나를 골라 친다), beat(다음 박까지), home(방 가운데로 가서 친다), face(모험가를 보는 쪽이 무늬의 앞이다. 무늬가 굳을 때까지 따라 돈다), strike(터지는 모습)
## 무늬: ["disc", 안, 밖], ["checker", 칸, 짝(0이나 1)], ["half", 각도], ["fans", 개수, 폭, 각도, 길이]. 각도와 폭은 도

const KINDS := {"disc": 0, "checker": 1, "half": 2, "fans": 3}

var _calls: Array = []
var _done: int = 0
var _turn: float = 0.0
var _middle: Vector3 = Vector3.ZERO
var _from: Vector3 = Vector3.ZERO
var _skin: ShaderMaterial


func build() -> void:
	_skin = ShaderMaterial.new()
	_skin.shader = load("res://scripts/look/beats.gdshader")
	_skin.set_shader_parameter("tint", color(1.0))
	add_mark(Shapes.instance(PlaneMesh.new(), _skin))


func begin() -> void:
	var game := foe.game
	if Arena.floor != null:
		marks[0].mesh = Arena.floor.mesh()
	else:
		(marks[0].mesh as PlaneMesh).size = Arena.half * 2.0
	var sets: Array = spec["sets"]
	_calls = sets[game.fight_rng.randi_range(0, sets.size() - 1)]
	_done = 0
	_from = foe.position
	_middle = (foe as Boss).awake_home() if spec.get("home", false) and foe is Boss else foe.position
	_middle.y = 0.0
	_turn = game.fight_rng.randf() * TAU
	aim()


func aim() -> void:
	if spec.get("home", false):
		foe.position = foe.game.terrain.push_out(Shapes.clamp_room(_from.lerp(Vector3(_middle.x, foe.position.y, _middle.z), smoothstep(0.0, 0.6, foe.attack_time)), foe.radius), foe.radius)
	if spec.get("face", false):
		_turn = Shapes.yaw(Shapes.flat_dir(_middle, foe.game.hero.position, foe.attack_dir))


func _beat() -> float:
	return float(spec["beat"]) * foe.pace


func active() -> float:
	return super.active() + _beat() * (_calls.size() - 1)


## 바닥은 스스로 빛난다
func cue(on: bool) -> void:
	super(on)
	marks[0].material_overlay = null
	_skin.set_shader_parameter("hot", 1.0 if on else 0.0)


static func args_of(shape: Array) -> Vector4:
	match shape[0]:
		"half":
			return Vector4(deg_to_rad(shape[1]), 0, 0, 0)
		"fans":
			return Vector4(shape[1], deg_to_rad(float(shape[2]) * 0.5), deg_to_rad(shape[3]), shape[4])
	return Vector4(shape[1], shape[2], 0, 0)


func _lay(i: int, progress: float) -> void:
	marks[0].position = Vector3(-foe.position.x, 0.045 - foe.position.y, -foe.position.z)
	_skin.set_shader_parameter("middle", Vector2(_middle.x, _middle.z))
	_skin.set_shader_parameter("turn", _turn)
	for side in 2:
		var at := i + side
		var front := "" if side == 0 else "next_"
		_skin.set_shader_parameter(front + "kind", KINDS[_calls[at][0]] if at < _calls.size() else -1)
		if at < _calls.size():
			_skin.set_shader_parameter(front + "args", args_of(_calls[at]))
	_skin.set_shader_parameter("progress", progress)


func place_marks(progress: float) -> void:
	_lay(0, progress)


static func within(shape: Array, middle: Vector3, turn: float, p: Vector3) -> bool:
	var to := Vector2(p.x - middle.x, p.z - middle.z)
	var a := args_of(shape)
	match shape[0]:
		"disc":
			return to.length() >= a.x and to.length() <= a.y
		"checker":
			var cell := (Vector2(to.x * cos(turn) - to.y * sin(turn), to.x * sin(turn) + to.y * cos(turn)) / a.x).floor()
			return posmod(int(cell.x + cell.y), 2) == int(a.y)
		"half":
			return to.dot(Vector2(sin(turn + a.x), cos(turn + a.x))) >= 0.0
	var share := TAU / a.x
	return to.length() <= a.w and absf(fposmod(atan2(to.x, to.y) - turn - a.z + share * 0.5, share) - share * 0.5) <= a.y


func _in(i: int, p: Vector3) -> bool:
	return within(_calls[i], _middle, _turn, p)


func fire() -> void:
	_strike()


func during(_delta: float) -> void:
	if _done >= _calls.size():
		return
	var left := _beat() * _done - foe.attack_time
	marks[0].visible = true
	_lay(_done, 1.0 - clampf(left / _beat(), 0.0, 1.0))
	cue(left <= cue_lead() * foe.pace)
	if left <= Balance.EPS:
		_strike()


func _strike() -> void:
	stop()
	var game := foe.game
	var now := _done
	_done += 1
	game.each(func() -> void:
		if _in(now, game.hero.position):
			hurt(_middle))
	game.feedback.shake(0.26, 0.2)
	game.sfx.play("shock")
	StrikeLine.fill(game, func(at: Vector3) -> bool: return _in(now, at), StrikeLine.style_of(foe, spec))


func _wait() -> float:
	return windup() - foe.attack_time if foe.attack == Enemy.Attack.WINDUP else _beat() * _done - foe.attack_time


func lands_in() -> float:
	return _wait() if _done < _calls.size() and _in(_done, foe.game.hero.position) else INF


func refuge(p: Vector3) -> Vector3:
	if _done >= _calls.size() or _wait() > 1.7 * foe.pace:
		return Vector3.INF
	return clear_spot(p, func(at: Vector3) -> bool: return _in(_done, at))
