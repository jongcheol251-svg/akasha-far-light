extends Zone
## 유물이 까는 장판: 움직이고(move), 적을 쫓고(seek), 끌어당기고(pull), 맞힐수록 세진다(ramp)

const SEEK_SPEED := 3.0
const PULL_SPEED := 2.0
## 자주 때리는 장판도 이펙트는 이만큼 띄워 그린다
const SHOW_GAP := 0.35

var _shown: float = 0.0


func tick(delta: float) -> void:
	var move: Vector3 = spec.get("move", Vector3.ZERO)
	if spec.get("seek", false):
		var best: Enemy = null
		for enemy: Enemy in game.enemies:
			if enemy.targetable and not enemy.dead and (best == null or Shapes.flat_distance(position, enemy.position) < Shapes.flat_distance(position, best.position)):
				best = enemy
		if best != null:
			move = Shapes.flat_dir(position, best.position, Vector3.FORWARD) * SEEK_SPEED
	position += move * delta
	if spec.get("follow", false):
		position = by.hero.position
	if spec.get("pull", false):
		for enemy: Enemy in game.enemies:
			var distance := Shapes.flat_distance(position, enemy.position)
			if enemy.targetable and not enemy.immovable and enemy.armor <= 0.0 and distance <= radius + 1.5 and distance > 0.2:
				enemy.position = Shapes.clamp_room(enemy.position + Shapes.flat_dir(enemy.position, position, Vector3.FORWARD) * PULL_SPEED * delta, enemy.radius)
	super.tick(delta)
	if done and spec.has("wave"):
		_burst()


## 사라질 때 이는 물결: 둘레의 적을 때리고 밀쳐 낸다
func _burst() -> void:
	var shover: ModEffect = Mods._effect("shove")
	var reach := radius + 1.0
	RelicFx.area(game.feedback, spec.get("line", ""), position, reach, Vector3.BACK, 360.0, true)
	for enemy in shover.enemies_in(game, position, reach):
		shover.strike(game, enemy, spec["wave"], position, "", "wave")
		shover.shove(game, enemy, position, 2.4)


func _pulse() -> void:
	super._pulse()
	_shown -= float(spec["interval"])
	if _shown <= 0.0:
		_shown = SHOW_GAP
		RelicFx.pulse(game.feedback, spec.get("line", ""), spec.get("kind", ""), position, radius, spec.get("way", Vector3.BACK))
	spec["damage"] += spec.get("ramp", 0.0)
