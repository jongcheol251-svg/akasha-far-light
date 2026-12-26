extends Foe
## 자귀뿌리: 쓰러지면 소리낭이 부풀었다가 터진다. 가까이 있으면 다치고, 다른 적은 기절한다

const FUSE := 1.1
const REACH := 2.4
const DAMAGE := 10.0
const STUN := 1.5


func receive(hit: Combat.Hit) -> void:
	var was_dead := dead
	super.receive(hit)
	if not dead or was_dead or game.phase != Game.Phase.FIGHT:
		return
	game.add_zone(position, {"radius": REACH, "damage": DAMAGE, "delay": FUSE, "warn": FUSE, "lisha": true, "foes": true, "stun": STUN, "color": Color(0.65, 0.2, 1.0), "tags": ["unblockable", "trap"]})
