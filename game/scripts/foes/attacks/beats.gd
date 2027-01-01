extends FoeAttack
## 박자에 맞춰 바닥의 무늬를 차례로 친다. 다음에 칠 무늬도 옅게 미리 보이므로, 지금 비는 곳에서 다음에 비는 곳으로 옮겨 다닌다.
## sets(무늬 묶음들. 하나를 골라 친다), beat(다음 박까지), home(방 가운데로 가서 친다), face(모험가를 보는 쪽이 무늬의 앞이다. 무늬가 굳을 때까지 따라 돈다), strike(터지는 모습)
## teach(미리 들려주기): 예고하는 동안 칠 차례를 옅게 한 번 보여 준 뒤, 그 차례대로 빠르게 친다. pull(끌어당기는 빠르기): 치는 동안 가운데로 끌려간다
## rewind(teach와 함께): 들려준 차례를 거꾸로 친다
## aloft: 치는 동안 떠올라 있어, 가운데에 선 몸이 길을 막지 않는다
## 무늬: ["disc", 안, 밖], ["checker", 칸, 짝(0이나 1)], ["half", 각도], ["fans", 개수, 폭, 각도, 길이], ["gap", 폭, 각도](그 쐐기만 안전), ["rift", 각도, 반폭](가운데를 지나는 틈만 안전), ["hole", 안, 개수, 폭, 각도](가운데와 부챗살). 각도와 폭은 도

const KINDS := {"disc": 0, "checker": 1, "half": 2, "fans": 3, "gap": 4, "rift": 5, "hole": 6}

var _calls: Array = []
var _done: int = 0
var _turn: float = 0.0
var _middle: Vector3 = Vector3.ZERO
var _from: Vector3 = Vector3.ZERO
var _skin: ShaderMaterial
## 지금 들려주는 차례와, 가운데에 떠 있는 검은 구멍
var _told: int = -1
var _core: Node3D = null
## 안전한 자리의 양옆에 서는 것(게걸음의 집게, 틈을 벌리는 손)과 장단을 치는 큰북. 그림이 있을 때만 나온다
var _flank: Array[Node3D] = []
var _drum: Node3D = null
const FLANKS := {"gap": ["ohsone", "prop_crab_claw"], "rift": ["outer", "prop_void_hand"]}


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
	if spec.get("rewind", false):
		_calls = _calls.duplicate()
		_calls.reverse()
	_done = 0
	_from = foe.position
	_middle = (foe as Boss).awake_home() if spec.get("home", false) and foe is Boss else foe.position
	_middle.y = 0.0
	_turn = game.fight_rng.randf() * TAU
	_told = -1
	foe.hollow = spec.get("aloft", false)
	if spec.has("cry"):
		HazardCry.shout(game, spec["cry"][0], color(1.0).lightened(0.3), spec["cry"][1])
	if spec.has("pull") and Look.can_draw():
		_core = Hole.make(game, _middle)
	_clear_props()
	if Look.can_draw() and spec.has("teach"):
		_drum = MapParts.extra("akitsu", "prop_war_drum")
		if _drum != null:
			game.add_child(_drum)
			# 몸에 가리지 않게 옆에 놓고, 북면을 조금 안쪽으로 돌린다
			_drum.position = _middle + Vector3(-2.9, 0, 0.2)
			_drum.rotation.y = 0.35
	aim()


func aim() -> void:
	if spec.get("home", false):
		foe.position = foe.game.terrain.push_out(Shapes.clamp_room(_from.lerp(Vector3(_middle.x, foe.position.y, _middle.z), smoothstep(0.0, 0.6, foe.attack_time)), foe.radius), foe.radius)
	if spec.get("face", false):
		_turn = Shapes.yaw(Shapes.flat_dir(_middle, foe.game.hero.position, foe.attack_dir))


func stop() -> void:
	super()
	if is_instance_valid(_core) and (foe.attack != Enemy.Attack.ACTIVE or _done >= _calls.size()):
		_core.queue_free()
		_core = null
	if foe.attack != Enemy.Attack.ACTIVE or _done >= _calls.size():
		_clear_props()


func quit() -> void:
	super()
	foe.hollow = false
	if is_instance_valid(_core):
		_core.queue_free()
	_core = null
	_clear_props()


func _clear_props() -> void:
	for item in _flank + [_drum]:
		if is_instance_valid(item):
			item.queue_free()
	_flank.clear()
	_drum = null


## 쐐기의 두 가장자리, 틈의 두 끝에 선다. 다음 자리로는 미끄러져 간다
func _set_flank(call: Array) -> void:
	var what: Array = FLANKS.get(call[0], [])
	if what.is_empty() or not Look.can_draw():
		return
	if _flank.is_empty():
		for i in 2:
			var made := MapParts.extra(what[0], what[1])
			if made == null:
				return
			foe.game.add_child(made)
			made.position = _middle
			if i == 1:
				made.scale.x = -1.0
			_flank.append(made)
	var a := args_of(call)
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var way := _turn + (a.y + side * a.x if call[0] == "gap" else a.x + (PI if i == 1 else 0.0))
		var goal := _middle + Vector3(sin(way), 0, cos(way)) * (4.2 if call[0] == "gap" else 6.0)
		_flank[i].position = _flank[i].position.lerp(goal, 0.2)
		_flank[i].rotation.y = lerp_angle(_flank[i].rotation.y, Shapes.yaw(Shapes.flat_dir(goal, _middle, Vector3.BACK)), 0.2)


## 끌려간다. 대쉬하거나 뛰는 동안에는 벗어난다
func _drag(delta: float) -> void:
	var game := foe.game
	game.each(func() -> void:
		var hero := game.hero
		if hero.dead or hero.state in [Hero.State.DASH, Hero.State.LEAP] or hero.dash.invuln > Balance.EPS or Shapes.flat_distance(hero.position, _middle) < 0.4:
			return
		hero.position = Shapes.clamp_room(hero.position + Shapes.flat_dir(hero.position, _middle, Vector3.ZERO) * float(spec["pull"]) * delta, hero.radius))


func windup() -> float:
	return super.windup() + (float(spec["teach"]) * foe.pace * _calls.size() if spec.has("teach") else 0.0)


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
		"gap":
			return Vector4(deg_to_rad(float(shape[1]) * 0.5), deg_to_rad(shape[2]), 0, 0)
		"rift":
			return Vector4(deg_to_rad(shape[1]), shape[2], 0, 0)
		"hole":
			return Vector4(shape[1], shape[2], deg_to_rad(float(shape[3]) * 0.5), deg_to_rad(shape[4]))
		"fans":
			return Vector4(shape[1], deg_to_rad(float(shape[2]) * 0.5), deg_to_rad(shape[3]), shape[4])
	return Vector4(shape[1], shape[2], 0, 0)


func _lay(i: int, progress: float) -> void:
	marks[0].position = Vector3(-foe.position.x, 0.045 - foe.position.y, -foe.position.z)
	_skin.set_shader_parameter("middle", Vector2(_middle.x, _middle.z))
	_skin.set_shader_parameter("turn", _turn)
	_set_flank(_calls[i])
	for side in 2:
		var at := i + side
		var front := "" if side == 0 else "next_"
		_skin.set_shader_parameter(front + "kind", KINDS[_calls[at][0]] if at < _calls.size() else -1)
		if at < _calls.size():
			_skin.set_shader_parameter(front + "args", args_of(_calls[at]))
	_skin.set_shader_parameter("progress", progress)


func place_marks(progress: float) -> void:
	if spec.has("teach"):
		# 앞쪽 시간에는 칠 차례를 한 번 들려준다
		var span := float(spec["teach"]) * foe.pace
		var at := int(foe.attack_time / span)
		if foe.attack == Enemy.Attack.WINDUP and at < _calls.size():
			_lay(_calls.size() - 1 - at if spec.get("rewind", false) else at, 0.0)
			_skin.set_shader_parameter("next_kind", -1)
			if at != _told:
				_told = at
				foe.game.sfx.play("cue")
				_thump()
			return
		progress = clampf((foe.attack_time - span * _calls.size()) / maxf(windup() - span * _calls.size(), 0.1), 0.0, 1.0)
	_lay(0, progress)
	_float()


## 보이기만 한다
func _float() -> void:
	if foe.hollow and foe.body != null:
		foe.body.position.y = lerpf(foe.body.position.y, 1.1, 0.1)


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
		"gap":
			return absf(wrapf(atan2(to.x, to.y) - turn - a.y, -PI, PI)) > a.x
		"rift":
			return absf(to.dot(Vector2(cos(turn + a.x), -sin(turn + a.x)))) > a.y
		"hole":
			var part := TAU / a.y
			return to.length() <= a.x or absf(fposmod(atan2(to.x, to.y) - turn - a.w + part * 0.5, part) - part * 0.5) <= a.z
	var share := TAU / a.x
	return to.length() <= a.w and absf(fposmod(atan2(to.x, to.y) - turn - a.z + share * 0.5, share) - share * 0.5) <= a.y


func _in(i: int, p: Vector3) -> bool:
	return within(_calls[i], _middle, _turn, p)


func fire() -> void:
	_strike()


func during(delta: float) -> void:
	if spec.has("pull"):
		_drag(delta)
	if _done >= _calls.size():
		return
	var left := _beat() * _done - foe.attack_time
	marks[0].visible = true
	_lay(_done, 1.0 - clampf(left / _beat(), 0.0, 1.0))
	_float()
	cue(left <= cue_lead() * foe.pace)
	if left <= Balance.EPS:
		_strike()


func _strike() -> void:
	stop()
	var game := foe.game
	var now := _done
	_done += 1
	if _done >= _calls.size():
		foe.hollow = false
	game.each(func() -> void:
		if _in(now, game.hero.position):
			hurt(_middle))
	game.feedback.shake(0.26, 0.2)
	game.sfx.play("shock")
	_thump()
	StrikeLine.fill(game, func(at: Vector3) -> bool: return _in(now, at), StrikeLine.style_of(foe, spec))


func _thump() -> void:
	if is_instance_valid(_drum):
		_drum.scale = Vector3(1.18, 0.88, 1.18)
		_drum.create_tween().tween_property(_drum, "scale", Vector3.ONE, 0.18)


func _wait() -> float:
	return windup() - foe.attack_time if foe.attack == Enemy.Attack.WINDUP else _beat() * _done - foe.attack_time


func beat_no() -> int:
	return _done


func lands_in() -> float:
	return _wait() if _done < _calls.size() and _in(_done, foe.game.hero.position) else INF


func refuge(p: Vector3) -> Vector3:
	if _done >= _calls.size() or _wait() > 1.7 * foe.pace:
		return Vector3.INF
	return clear_spot(p, func(at: Vector3) -> bool: return _in(_done, at))


## 가운데에 벌어진 검은 구멍. 보이기만 한다
class Hole extends Node3D:
	var _clock: float = 0.0
	var _hoops: Array[Node3D] = []

	static func make(game: Game, at: Vector3) -> Hole:
		var out := Hole.new()
		game.add_child(out)
		out.position = Vector3(at.x, 1.5, at.z)
		var made := MapParts.extra("outer", "prop_black_hole")
		if made != null:
			out.add_child(made)
			for i in 2:
				out._hoops.append(made.find_child("hoop_%d" % (i + 1), true, false))
		else:
			out.add_child(Shapes.sphere(1.0, Color(0.02, 0.0, 0.05)))
		for i in (0 if made != null else 2):
			var ring := TorusMesh.new()
			ring.inner_radius = 1.25 + 0.4 * i
			ring.outer_radius = 1.38 + 0.44 * i
			var hoop := Shapes.instance(ring, StageSet.light(Color(0.66, 0.36, 1.0), 2.6 - 0.8 * i))
			hoop.rotation_degrees = Vector3(18 + 40 * i, 0, 12 - 30 * i)
			out.add_child(hoop)
			out._hoops.append(hoop)
		var dust := Plume.cubes(out, 60, 0.9, 6.5, Color(0.7, 0.45, 1.0), 0.1, 0.4, 0.15)
		dust.gravity = Vector3.ZERO
		dust.radial_accel_min = -16.0
		dust.radial_accel_max = -11.0
		return out

	func _process(delta: float) -> void:
		_clock += delta
		scale = Vector3.ONE * smoothstep(0.0, 0.8, _clock) * (1.0 + 0.05 * sin(_clock * 5.0))
		for i in _hoops.size():
			_hoops[i].rotate_y(delta * (3.0 + 2.0 * i))
