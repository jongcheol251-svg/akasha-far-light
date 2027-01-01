class_name Challenger
extends Boss
## 챌린지 보스(data/challengers.gd). sidle: 옆으로 걷는다. bare: 몸의 일부를 떼어 내보낸 동안의 그림

const AURAS := {"trinity": Color(1.0, 0.75, 0.3), "emperor_crab": Color(0.5, 0.9, 1.0), "forest_stag": Color(0.7, 0.95, 1.0), "oni_boss": Color(1.0, 0.45, 0.2), "void_god": Color(0.7, 0.45, 1.0)}

## 일부를 내보내기 전의 그림
var _whole: String = ""

## 합체를 풀고 셋이 따로 나간 동안 뼈대만 남는다
func shed(on: bool) -> void:
	if not data.has("bare") or on == (_whole != ""):
		return
	data = data.duplicate()
	if on:
		_whole = data.get("sheet", kind)
		data["sheet"] = data["bare"]
	else:
		data["sheet"] = _whole
		_whole = ""
	if Look.can_draw() and not dead:
		Plume.cubes(self, 20, 0.5, 1.6, AURAS[kind], 1.0, 2.6, 0.14)


## 게는 옆으로 걸으며 다가온다
func walk(dir: Vector3, delta: float) -> void:
	if gash > 0.0:
		return
	if not data.get("sidle", false) or dir == Vector3.ZERO:
		super(dir, delta)
		return
	var way := 1.0 if fmod(game.stats["time"], 3.2) < 1.6 else -1.0
	super((dir * 0.55 + Vector3(-dir.z, 0, dir.x) * way * 0.85).normalized() * dir.length(), delta)


func _awake_turn() -> void:
	super()
	if Look.can_draw():
		Plume.cubes(self, 34, 0.9, 1.6, AURAS[kind], 1.0, 3.4, 0.16).gravity = Vector3(0, 1.6, 0)
