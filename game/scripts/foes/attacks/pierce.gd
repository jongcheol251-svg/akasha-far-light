extends FoeAttack
## 방 밖의 나무 기둥이 맵 전체를 꿰뚫는다(trunk_spear.gd). count(한 번에 몇 개), beat(다음 것까지), width(반폭), step(나란한 기둥 사이).
## 하나는 사람의 자리를 지나고, 나머지는 그와 나란해서 사이에 언제나 설 자리가 남는다

var _sent: int = 0


func build() -> void:
	add_mark(Shapes.sector(foe.radius + 0.7, 360.0, Color(color(1.0), 0.7), foe.radius + 0.35))


func place_marks(progress: float) -> void:
	marks[0].scale = Vector3(progress, 1, progress)


func active() -> float:
	return float(spec.get("beat", 0.9)) * foe.pace * (int(spec.get("waves", 1)) - 1) + 0.1


func fire() -> void:
	stop()
	_sent = 0
	_send()


func burst() -> void:
	_send()


func during(_delta: float) -> void:
	if _sent < int(spec.get("waves", 1)) and foe.attack_time >= float(spec.get("beat", 0.9)) * foe.pace * _sent - Balance.EPS:
		_send()


func _send() -> void:
	_sent += 1
	var game := foe.game
	var rng := game.fight_rng
	var way := rng.randf() * TAU
	var dir := Vector3(sin(way), 0, cos(way))
	var side := Vector3(-dir.z, 0, dir.x)
	var turn := 1.0 if rng.randf() < 0.5 else -1.0
	for i in int(spec.get("count", 1)):
		var trunk := TrunkSpear.new()
		trunk.through = Vector3(game.hero.position.x, 0, game.hero.position.z) + side * turn * float(spec.get("step", 5.0)) * (ceili(i * 0.5) * (1 if i % 2 else -1))
		trunk.dir = dir
		trunk.half = spec.get("width", 1.15)
		trunk.damage = float(spec["damage"]) * foe.power
		trunk.attacker = foe
		game.add_child(trunk)
		trunk.setup(game, Vector3.ZERO)
		game.rings.append(trunk)
	game.sfx.play("warn")
