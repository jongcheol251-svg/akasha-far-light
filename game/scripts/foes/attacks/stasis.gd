extends "res://scripts/foes/attacks/verse.gd"
## 멈춘 시간: 사방으로 뿌린 어둠이 허공에서 한꺼번에 멎는다. 멎은 동안 다시 날아갈 길이 가늘게 보이고, 시간이 풀리면 그 길로 쏟아진다.
## arms, volley, twist, speed(뿌리는 빠르기), flow(뿌리는 시간), still(멎어 있는 시간), rush(다시 날아가는 빠르기), fly(다시 나는 시간), rounds, size

const TONE := Color(0.75, 0.5, 1.0)
const COLD := Color(0.85, 0.95, 1.0)

## {from, dir, born, stop, at, aim, go, node, line}
var _motes: Array[Dictionary] = []
var _shot: int = 0
var _begun: int = 0
var _turn: float = 0.0


func _span() -> float:
	return float(spec["flow"]) + 0.35 + float(spec["still"]) + float(spec["fly"])


func length() -> float:
	return _span() * int(spec["rounds"])


func compose() -> void:
	_drop_all()
	_shot = 0
	_begun = 0
	_turn = spin()
	# 어둠이 모이는 자리. 뿌리기 시작하는 순간 둘레가 터진다
	disc(foe.position, 2.2, 0.0, float(spec["lead"]))


func write(t: float) -> void:
	var volley := int(spec["volley"])
	while _shot < volley * int(spec["rounds"]):
		@warning_ignore("integer_division")
		var turn := _shot / volley
		var start := float(spec["lead"]) + _span() * turn
		var born := start + float(spec["flow"]) * (_shot % volley) / volley
		if t < born:
			break
		if turn >= _begun:
			_begun = turn + 1
			foe.game.sfx.play("ring")
		for i in int(spec["arms"]):
			var dir := way(_turn + TAU * i / int(spec["arms"]) + deg_to_rad(float(spec["twist"])) * _shot * (1.0 if turn % 2 == 0 else -1.0))
			_motes.append({"from": Vector3(foe.position.x, 0, foe.position.z), "dir": dir, "born": born, "stop": start + float(spec["flow"]) + 0.35, "n": _motes.size()})
		_shot += 1
	for mote in _motes:
		if not mote.has("aim") and t >= float(mote["stop"]):
			mote["at"] = _where(mote, mote["stop"])
			mote["go"] = float(mote["stop"]) + float(spec["still"])
			# 셋 가운데 하나는 모험가를, 나머지는 그 둘레를 겨눈다
			var n: int = mote["n"]
			var goal := prey(n) + way(n * 2.4) * (0.0 if n % 3 == 0 else 2.2 + 2.6 * fposmod(n * 0.618, 1.0))
			mote["aim"] = Shapes.flat_dir(mote["at"], goal, mote["dir"])
			if n % int(spec["arms"]) == 0 and foe.game.feedback.calm("stasis", 0.5):
				foe.game.sfx.play("cue")
				foe.game.feedback.shake(0.2, 0.15)
		_show(mote, t)
	_motes = _motes.filter(func(mote: Dictionary) -> bool:
		var gone: bool = mote.get("hit", false) or mote.has("go") and t > float(mote["go"]) + float(spec["fly"]) or Arena.outside(_where(mote, t))
		if gone:
			_drop(mote)
		return not gone)


func _where(mote: Dictionary, when: float) -> Vector3:
	if mote.has("aim"):
		return mote["at"] + mote["aim"] * float(spec["rush"]) * maxf(when - float(mote["go"]), 0.0)
	var gone := clampf(when, mote["born"], mote["stop"]) - float(mote["born"])
	var whole := float(mote["stop"]) - float(mote["born"])
	# 멎기 직전에 느려진다
	return mote["from"] + mote["dir"] * float(spec["speed"]) * (gone if gone < whole - 0.3 else whole - 0.3 + (gone - whole + 0.3) * 0.5) + mote["dir"] * 1.0


func burns(p: Vector3, room: float, when: float) -> bool:
	var reach := float(spec["size"]) + room
	for mote in _motes:
		if Shapes.flat_distance(_where(mote, when), p) < reach:
			return true
	return false


func touched() -> void:
	super()
	var hero := foe.game.hero
	for mote in _motes:
		if Shapes.flat_distance(_where(mote, now()), hero.position) < float(spec["size"]) + hero.radius:
			mote["hit"] = true


func _show(mote: Dictionary, t: float) -> void:
	if not Look.can_draw():
		return
	if not mote.has("node"):
		mote["node"] = _ball()
		foe.game.add_child(mote["node"])
	var ball: MeshInstance3D = mote["node"]
	ball.position = _where(mote, t) + Vector3(0, 0.75, 0)
	var frozen: bool = mote.has("aim") and t < float(mote["go"])
	if frozen != mote.get("cold", false):
		mote["cold"] = frozen
		ball.material_override = _skin(frozen)
		if frozen:
			mote["line"] = _ray(mote)
		elif is_instance_valid(mote.get("line")):
			mote["line"].queue_free()
	if frozen:
		ball.scale = Vector3.ONE * (1.0 + 0.25 * smoothstep(0.4, 0.0, float(mote["go"]) - t))


func _ray(mote: Dictionary) -> MeshInstance3D:
	if not _stock.has("ray"):
		var mesh := BoxMesh.new()
		mesh.size = Vector3(0.09, 0.02, 4.5)
		_stock["ray"] = [mesh, Shapes.material(Color(0.85, 0.7, 1.0, 0.5), true)]
	var out := Shapes.instance(_stock["ray"][0], _stock["ray"][1])
	foe.game.add_child(out)
	out.position = mote["at"] + mote["aim"] * 2.5 + Vector3(0, 0.07, 0)
	out.rotation.y = Shapes.yaw(mote["aim"])
	return out


func _skin(cold: bool) -> Material:
	var key := "cold" if cold else "warm"
	if not _stock.has(key):
		_stock[key] = Wraith.lit(COLD if cold else TONE, 2.6)
	return _stock[key]


func _ball() -> MeshInstance3D:
	if not _stock.has("mote"):
		var mesh := SphereMesh.new()
		mesh.radius = 0.3
		mesh.height = 0.6
		mesh.radial_segments = 8
		mesh.rings = 4
		_stock["mote"] = mesh
	return Shapes.instance(_stock["mote"], _skin(false))


func _drop(mote: Dictionary) -> void:
	for key: String in ["node", "line"]:
		if is_instance_valid(mote.get(key)):
			mote[key].queue_free()


func _drop_all() -> void:
	for mote in _motes:
		_drop(mote)
	_motes.clear()


func _wipe() -> void:
	super()
	_drop_all()
