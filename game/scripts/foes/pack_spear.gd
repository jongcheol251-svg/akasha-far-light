extends Boss
## 창잡이. 단계가 바뀌면 support 중 한 가지 지원 공격이 열린다

var support: int = -1


func _shift(spec: Dictionary) -> void:
	super._shift(spec)
	var choices: Array = data["support"]
	support = choices[game.fight_rng.randi_range(0, choices.size() - 1)]
	attacks[support].enabled = true
