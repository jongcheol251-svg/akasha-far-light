extends "res://scripts/foes/attacks/torii.gd"
## 삼기 출격: 합체를 풀고 세 기체가 길의 끝에 차례로 떠올라, 모험가가 선 곳을 지나는 길을 하나씩 훑고 지나간다.
## 값은 도리이 행렬과 같다. 출격하는 동안 몸통만 남아 그대로 때릴 수 있다

const TONES: Array[Color] = [Color(0.95, 0.24, 0.2), Color(0.28, 0.56, 1.0), Color(0.3, 0.85, 0.42)]
## 합체를 푼 세 기체: 가슴과 날개, 두 팔, 두 다리
const SHEETS: Array[String] = ["trinity_wing", "trinity_arm", "trinity_leg"]
const HOVER := 0.35


## 떠 있는 기체 하나
class Flyer extends Node3D:
	var action := "windup"
	var _dot: DotActor
	var _clock: float = 0.0

	static func make(sheet: String) -> Flyer:
		var out := Flyer.new()
		out._dot = DotActor.still(sheet)
		out.add_child(out._dot)
		return out

	func _process(delta: float) -> void:
		_clock += delta
		var camera := get_viewport().get_camera_3d()
		if camera != null:
			_dot.place(global_position, global_rotation.y, action, mini(int(_clock / 0.13), 2) if action == "windup" else int(_clock / 0.07), camera, 1.6)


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
	var flying := _gates.size() % 2 == 0
	@warning_ignore("integer_division")
	var out: Node3D = Flyer.make(SHEETS[(_gates.size() / 2) % 3]) if flying else Shapes.sector(0.7, 360.0, Color(tone, 0.8), 0.45)
	foe.game.add_child(out)
	out.position = Vector3(at.x, HOVER if flying else 0.08, at.z)
	out.rotation.y = Shapes.yaw(dir)
	foe.game.feedback.puff(out.position, 1.3, tone.lightened(0.3))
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
	(ship as Flyer).action = "strike"
	var fly := ship.create_tween()
	fly.tween_property(ship, "position", Vector3(road[1].x, HOVER, road[1].z) + road[2] * 6.0, 0.3)
	fly.tween_callback(ship.queue_free)
