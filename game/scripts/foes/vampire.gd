extends Foe
## 처음 쓰러지면 data["ghost"](박쥐, 별씨앗)를 남긴다. 되살아난 뒤에는 다시 변하지 않는다

var revived: bool = false


func receive(hit: Combat.Hit) -> void:
	var was_dead := dead
	super.receive(hit)
	if dead and not was_dead and not revived:
		game.spawn_enemy(data["ghost"], position)
