class_name Downfall
extends Node3D
## 적이 쓰러지는 모습. 규칙에서는 이미 사라진 적의 그림만 남겨, 맞은 쪽으로 넘어가며 흩어지게 한다.
## 기계는 튀어 올라 불꽃을 튀기며 부서지고, 나머지는 주저앉으며 빛의 조각이 되어 떠오른다

const TIME := 0.62
## 한꺼번에 많이 쓰러져도 이만큼만 그린다
const MOST := 14

static var _alive: int = 0

var _dot: DotActor
var _info: Dictionary
var _machine: bool
var _push: Vector3
var _clock: float = 0.0
var _side: float = 1.0
var _sparked: bool = false
var _stage: Stage


static func play(stage: Stage, info: Dictionary, tone: Color, machine: bool, push: Vector3) -> void:
	if _alive >= MOST:
		return
	var out := Downfall.new()
	out._stage = stage
	out._info = info
	out._machine = machine
	out._push = push
	out._side = -signf(push.x) if absf(push.x) > 0.05 else 1.0
	out._dot = DotActor.ghost(info)
	out._dot.tune("burn", Color(1.0, 0.6, 0.2) if machine else tone.lerp(Color(1.0, 0.95, 0.85), 0.55))
	out._dot.tune("rise", 0.0 if machine else 1.0)
	out.add_child(out._dot)
	stage.add_child(out)


func _enter_tree() -> void:
	_alive += 1


func _exit_tree() -> void:
	_alive -= 1


func _process(delta: float) -> void:
	if _stage.game.paused:
		return
	_clock += minf(delta, 0.05)
	var t := _clock / TIME
	if t >= 1.0:
		queue_free()
		return
	var camera := _stage.game.camera_rig.camera
	var wide: Vector3 = _info["scale"]
	var at: Vector3 = _info["at"]
	var slide := 1.0 - pow(1.0 - t, 2.5)
	var lean := 0.0
	var up := 0.0
	var squash := 1.0
	if _machine:
		up = sin(minf(t * 1.5, 1.0) * PI) * 0.55
		lean = _side * slide * 1.25
		if t > 0.45 and not _sparked:
			_sparked = true
			_stage.game.feedback.plainly(_stage.game.feedback.spark.bind(at + _push * 0.8 + Vector3(0, 0.6, 0), Color(1.0, 0.7, 0.3)))
	else:
		lean = _side * smoothstep(0.0, 0.7, t) * 0.55
		squash = 1.0 - smoothstep(0.1, 1.0, t) * 0.25
	_dot.global_basis = camera.global_basis * Basis.from_scale(wide * Vector3(1.0 / sqrt(squash), squash, 1.0)) * Basis(Vector3.BACK, lean)
	_dot.global_position = at + _push * slide * (1.3 if _machine else 0.55) + Vector3(0, up, 0) + camera.global_basis.y * float(_info["middle"]) * wide.y * squash * (1.0 - absf(lean) * 0.3)
	_dot.tune("flash", Color(1.0, 1.0, 1.0, 0.85 * (1.0 - smoothstep(0.0, 0.16, t))) if Actor.flash_enabled else Color(0, 0, 0, 0))
	_dot.tune("gone", smoothstep(0.38 if _machine else 0.24, 1.0, t) * 1.02)
