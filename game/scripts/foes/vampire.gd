extends Foe
## 처음 쓰러지면 박쥐가 되어 달아난다. 되살아난 뒤에는 다시 변하지 않는다

var revived: bool = false


func receive(hit: Combat.Hit) -> void:
	var was_dead := dead
	super.receive(hit)
	if dead and not was_dead and not revived:
		game.spawn_enemy("vamp_bat", position)
