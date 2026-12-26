extends Boss
## 블러드팩의 두 사람. 단계가 바뀌면 support 중 하나가 열리고, 짝이 쓰러지면 성나서 빨라지고 alone의 공격이 열린다

const RAGE_PACE := 1.12

var support: int = -1
var raging: bool = false


func _shift(spec: Dictionary) -> void:
	super._shift(spec)
	if data.has("support") and support < 0:
		var choices: Array = data["support"]
		support = choices[game.fight_rng.randi_range(0, choices.size() - 1)]
		attacks[support].enabled = true


func behave(delta: float) -> void:
	if not raging and attack == Attack.NONE and shifting <= 0.0 and _bereft():
		_rage()
	super.behave(delta)


## 함께 들어온 짝이 쓰러졌는가
func _bereft() -> bool:
	var mate := game.enemies.filter(func(e: Enemy) -> bool: return e.kind == data["mate"])
	if not mate.is_empty():
		_paired = true
	return _paired and mate.all(func(e: Enemy) -> bool: return e.dead)


var _paired: bool = false


func _rage() -> void:
	raging = true
	pace *= RAGE_PACE
	for i: int in data.get("alone", []):
		attacks[i].enabled = true
	shifting = SHIFT_TIME
	targetable = false
	excite(1.0e6)
	hype = 0.0
	_spur.visible = true
	game.feedback.plainly(game.feedback.shockwave.bind(position, 4.0))
	game.sfx.play("shock")
	game.event_world("boss_phase", {"target": self, "phase": next_phase, "bar": bar, "pos": position})
