extends "res://scripts/foes/attacks/verse.gd"
## 공허의 손: 하늘의 틈에서 거대한 손이 내려온다. slam은 손바닥으로 모험가를 짓누르고, rake는 다섯 손가락으로 방을 나란히 긁는다.
## moves(차례), beat(다음 손까지), ahead(미리 보이는 시간), palm(손바닥의 반지름), claw(발톱 자국의 반폭), apart(자국 사이)

const TONE := Color(0.72, 0.45, 1.0)

var _done: int = 0


func length() -> float:
	return float(spec["beat"]) * ((spec["moves"] as Array).size() - 1) + 0.1


func compose() -> void:
	_done = 0


func write(t: float) -> void:
	var moves: Array = spec["moves"]
	while _done < moves.size():
		var hit := float(spec["lead"]) + float(spec["beat"]) * _done
		var show := maxf(hit - float(spec["ahead"]), 0.0)
		if t < show:
			return
		var at := prey(_done)
		if moves[_done] == "slam":
			disc(at, spec["palm"], t, hit, {"prop": _hand, "from": Vector3(0, 9.0, -2.0), "stand": 0.5})
		else:
			var dir := way(spin())
			var side := Vector3(dir.z, 0, -dir.x)
			for i in 5:
				var ends := across(at + side * float(spec["apart"]) * (i - 2), dir)
				if Shapes.flat_distance(Arena.clamp_walls(at + side * float(spec["apart"]) * (i - 2), 0.0), at + side * float(spec["apart"]) * (i - 2)) < 0.1:
					strip(ends[0], ends[1], spec["claw"], t, hit, {"end": ends[1], "lead": i == 2})
		_done += 1


static func _hand() -> Node3D:
	var made := MapParts.extra("outer", "prop_void_hand")
	if made == null:
		return Shapes.sphere(1.2, Color(0.3, 0.2, 0.5))
	var out := Node3D.new()
	made.rotation.x = PI * 0.5
	made.scale = Vector3.ONE * 1.7
	out.add_child(made)
	return out


func landed(note: Dictionary) -> void:
	var game := foe.game
	if note["shape"] == "strip":
		StrikeLine.strike(game, note["at"], note["end"], spec["claw"], "cut", TONE, 1.5)
		if note["lead"]:
			game.feedback.shake(0.34, 0.2)
			game.sfx.play("slash")
			if Look.can_draw():
				var hand := _hand()
				game.add_child(hand)
				hand.position = note["at"] + Vector3(0, 1.2, 0)
				hand.rotation.y = Shapes.yaw(note["dir"])
				var go := hand.create_tween()
				go.tween_property(hand, "position", note["end"] + Vector3(0, 1.2, 0), 0.16)
				go.tween_property(hand, "scale", Vector3.ONE * 0.05, 0.14)
				go.tween_callback(hand.queue_free)
		return
	game.feedback.shake(0.42, 0.26)
	game.sfx.play("shock")
	if Look.can_draw():
		game.feedback.plainly(game.feedback.shockwave.bind(note["at"], note["wide"], TONE))
		Plume.scatter(game, note["at"] + Vector3(0, 0.3, 0), 30, 1.4, TONE, 7.0, 0.22)
