extends "res://scripts/foes/attacks/torii.gd"
## 삼기 출격: 합체를 풀고 세 기체가 길의 끝에 차례로 떠올라, 모험가가 선 곳을 지나는 길을 하나씩 훑고 지나간다.
## 값은 도리이 행렬과 같다. 출격하는 동안 몸통만 남아 그대로 때릴 수 있다

const TONES: Array[Color] = [Color(0.95, 0.24, 0.2), Color(0.28, 0.56, 1.0), Color(0.3, 0.85, 0.42)]


func begin() -> void:
	super()
	_shed(true)


func stop() -> void:
	super()
	_shed(false)


func _shed(on: bool) -> void:
	if foe.has_method("shed"):
		foe.call("shed", on)


## 시작하는 끝에는 기체가 떠오르고, 맞은편에는 표시등만 켜진다
func _gate(at: Vector3, dir: Vector3) -> Node3D:
	@warning_ignore("integer_division")
	var tone := TONES[(_gates.size() / 2) % 3]
	var out := craft(tone) if _gates.size() % 2 == 0 else Shapes.sector(0.7, 360.0, Color(tone, 0.8), 0.45)
	foe.game.add_child(out)
	out.position = Vector3(at.x, 1.3 if _gates.size() % 2 == 0 else 0.08, at.z)
	out.rotation.y = Shapes.yaw(dir)
	foe.game.feedback.puff(out.position, 1.3, tone.lightened(0.3))
	return out


static func craft(tone: Color) -> Node3D:
	var out := Node3D.new()
	var steel := StageSet.flat(Color(0.2, 0.22, 0.3))
	var skin := StageSet.flat(tone.darkened(0.2))
	for bit: Array in [[Vector3(0.7, 0.5, 2.2), Vector3.ZERO, skin], [Vector3(0.4, 0.3, 0.9), Vector3(0, 0.05, 1.4), steel], [Vector3(3.0, 0.14, 0.9), Vector3(0, 0.05, -0.3), skin], [Vector3(0.12, 0.7, 0.7), Vector3(-0.5, 0.4, -0.9), steel],
			[Vector3(0.12, 0.7, 0.7), Vector3(0.5, 0.4, -0.9), steel], [Vector3(0.3, 0.2, 0.5), Vector3(0, 0.32, 0.6), StageSet.light(Color(0.7, 0.95, 1.0), 1.8)], [Vector3(0.5, 0.3, 0.2), Vector3(0, 0, -1.2), StageSet.light(tone.lightened(0.4), 3.0)]]:
		out.add_child(_beam(bit))
	return out


func _sweep(road: Array) -> void:
	var game := foe.game
	var tone := TONES[_run % 3]
	StrikeLine.strike(game, road[0], road[1], spec["width"], "shell", tone, 1.1)
	game.feedback.sweep(road[0], road[1], spec["width"], tone.lightened(0.4))
	var ship: Node3D = _gates[_run * 2] if _run * 2 < _gates.size() else null
	if not is_instance_valid(ship):
		return
	_gates[_run * 2] = null
	var fly := ship.create_tween()
	fly.tween_property(ship, "position", Vector3(road[1].x, 1.3, road[1].z) + road[2] * 6.0, 0.3)
	fly.tween_callback(ship.queue_free)
