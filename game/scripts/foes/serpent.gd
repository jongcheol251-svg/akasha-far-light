extends Boss
## 신비술사. 부른 머리는 방 둘레에 고르게 솟는다


func call_in(kinds: Dictionary, _aside: float = 0.0) -> Array[Enemy]:
	var names: Array[String] = []
	for title: String in kinds:
		for i in int(kinds[title]):
			names.append(title)
	var out: Array[Enemy] = []
	for i in names.size():
		var turn := TAU * i / names.size()
		var at := Vector3(sin(turn) * Arena.half.x * 0.6, 0, cos(turn) * Arena.half.y * 0.6)
		var head := game.spawn_enemy(names[i], Shapes.clamp_room(at, 0.8))
		head.caller = self
		head.cooldown = 1.0 + 0.3 * i
		out.append(head)
	return out
