class_name Challenger
extends Boss
## 챌린지 보스(data/challengers.gd). 도트가 없는 동안에는 움직이는 임시 몸(look/giant.gd)을 입는다. sidle: 옆으로 걷는다

var giant: Giant = null


func build() -> void:
	super()
	if Look.can_draw() and DotActor.sheet_for(kind, data) == "" and Giant.FIGURES.has(kind):
		giant = Giant.make(kind, self)
		body.add_child(giant)


## 합체를 풀고 셋이 따로 나간 동안 겉옷을 벗는다
func shed(on: bool) -> void:
	if giant != null:
		giant.shed(on)


## 게는 옆으로 걸으며 다가온다
func walk(dir: Vector3, delta: float) -> void:
	if not data.get("sidle", false) or dir == Vector3.ZERO:
		super(dir, delta)
		return
	var way := 1.0 if fmod(game.stats["time"], 3.2) < 1.6 else -1.0
	super((dir * 0.55 + Vector3(-dir.z, 0, dir.x) * way * 0.85).normalized() * dir.length(), delta)


func _awake_turn() -> void:
	super()
	if giant != null:
		giant.awaken(bar)
