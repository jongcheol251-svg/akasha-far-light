extends "res://scripts/foes/attacks/verse.gd"
## 괴(怪): 허공에 거대한 귀면이 떠올라, 모험가를 꿰뚫는 길을 물어뜯으며 날아간다. 지나간 길에는 도깨비불이 남아 방이 점점 좁아진다.
## count(물어뜯는 횟수), beat(다음까지), width(반폭), over(모험가를 지나쳐 더 가는 거리), fire(도깨비불이 남는 시간)

const TONE := Color(1.0, 0.42, 0.16)

var _bites: int = 0
var _at: Vector3 = Vector3.ZERO
var _head: Node3D = null


func length() -> float:
	return float(spec["beat"]) * (int(spec["count"]) - 1) + 0.2


func compose() -> void:
	_bites = 0
	_at = Shapes.clamp_room(foe.position + Shapes.flat_dir(foe.position, prey(), Vector3.BACK) * 1.6, 1.0)
	_at.y = 0.0
	if Look.can_draw():
		_head = Wraith.mask(TONE)
		foe.game.add_child(_head)
		_head.position = _at + Vector3(0, 0.3, 0)
		_head.scale = Vector3.ONE * 0.1
		_head.create_tween().tween_property(_head, "scale", Vector3.ONE * 1.25, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func write(t: float) -> void:
	var beat: float = spec["beat"]
	var lead: float = spec["lead"]
	while _bites < int(spec["count"]) and t >= (0.0 if _bites == 0 else lead + beat * (_bites - 1) + 0.04):
		var goal := prey(_bites)
		var dir := Shapes.flat_dir(_at, goal, Vector3.BACK)
		var end := wall_at(_at, dir, Shapes.flat_distance(_at, goal) + float(spec["over"]))
		if Shapes.flat_distance(_at, end) < 3.0:
			end = wall_at(_at, dir, 3.0)
		strip(_at, end, spec["width"], t, lead + beat * _bites, {"end": end})
		_at = end
		_bites += 1
	if is_instance_valid(_head) and not notes.is_empty() and not notes[-1].get("done", false):
		var left := float(notes[-1]["hit"]) - t
		_head.rotation.y = lerp_angle(_head.rotation.y, Shapes.yaw(notes[-1]["dir"]), 0.25)
		(_head.get_node("jaw") as Node3D).rotation.x = lerpf(0.75, 0.0, clampf(left / 0.6, 0.0, 1.0))
		_head.position.y = 0.3 + 0.12 * sin(t * 9.0)


func landed(note: Dictionary) -> void:
	var game := foe.game
	game.feedback.shake(0.34, 0.22)
	game.sfx.play("heavy")
	var steps := maxi(int(float(note["long"]) / 1.8), 1)
	for i in steps + 1:
		game.add_zone(note["at"] + note["dir"] * float(note["long"]) * i / steps, {"radius": 0.8, "damage": float(spec["damage"]) * 0.3, "delay": 0.3, "time": spec["fire"], "interval": 0.5, "lisha": true, "tags": ["melee"], "color": TONE, "attacker": foe})
	if not Look.can_draw():
		return
	StrikeLine.strike(game, note["at"], note["end"], spec["width"], "shell", TONE, 1.1)
	if is_instance_valid(_head):
		(_head.get_node("jaw") as Node3D).rotation.x = 0.0
		_head.create_tween().tween_property(_head, "position", Vector3(note["end"].x, 0.3, note["end"].z), 0.13)
	Plume.scatter(game, note["end"] + Vector3(0, 0.8, 0), 26, 0.8, TONE, 7.0, 0.2)


func _wipe() -> void:
	super()
	if is_instance_valid(_head):
		Plume.scatter(foe.game, _head.position + Vector3(0, 1.0, 0), 30, 0.9, TONE, 4.0, 0.2)
		_head.queue_free()
	_head = null
