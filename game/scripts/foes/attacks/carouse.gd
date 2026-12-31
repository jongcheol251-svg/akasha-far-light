extends FoeAttack
## 술 마시기: 커다란 술잔을 비우며 체력을 되찾는다. 마시는 동안 넉넉히 때리면 술잔이 깨지고 비틀거린다.
## hold(마시는 시간), heal(되찾는 체력의 비율), limit(이만큼의 체력을 깎으면 깨진다), stagger(비틀거리는 시간)

const TONE := Color(1.0, 0.72, 0.3)

var _last: float = 0.0
var _taken: float = 0.0
var _cup: Node3D = null


func build() -> void:
	add_mark(Shapes.sector(1.0, 360.0, Color(TONE, 0.8), 0.9))


func begin() -> void:
	_last = foe.hp
	_taken = 0.0
	HazardCry.shout(foe.game, "술판", TONE, "다 마시기 전에 때려서 술잔을 깨뜨리세요")
	if Look.can_draw():
		_cup = Node3D.new()
		foe.add_child(_cup)
		_cup.position = Vector3(0, foe.radius * 2.2 + 1.6, 0.6)
		_cup.add_child(Shapes.cylinder(0.75, 0.24, Color(0.75, 0.16, 0.12)))
		_cup.add_child(Shapes.cylinder(0.62, 0.05, Color(1.0, 0.9, 0.6), Vector3(0, 0.13, 0)))


## 막거나 피할 것이 없으므로 예고 표시는 남은 시간이다
func place_marks(progress: float) -> void:
	var size := foe.radius + 0.6 + 1.6 * (1.0 - progress)
	marks[0].scale = Vector3(size, 1, size)
	marks[0].position.y = 0.06


func active() -> float:
	return float(spec["hold"])


func fire() -> void:
	_last = foe.hp


func during(delta: float) -> void:
	_taken += maxf(_last - foe.hp, 0.0)
	if _taken >= foe.max_hp * float(spec["limit"]):
		_shatter()
		return
	foe.hp = minf(foe.hp + foe.max_hp * float(spec["heal"]) * delta / active(), foe.max_hp)
	_last = foe.hp
	show_mark(foe.attack_time / active())
	if Look.can_draw() and foe.game.feedback.calm("carouse", 0.35):
		Plume.scatter(foe.game, foe.position + Vector3(0, 2.6, 0), 8, 0.5, Color(0.5, 1.0, 0.55), 2.5, 0.14)
		foe.game.sfx.play("heal")


func _shatter() -> void:
	var game := foe.game
	game.sfx.play("break")
	game.feedback.shake(0.3, 0.25)
	Plume.scatter(game, foe.position + Vector3(0, 2.6, 0), 40, 0.7, TONE, 6.0, 0.2)
	foe.cancel_attack(1.0)
	foe.stun = maxf(foe.stun, float(spec["stagger"]))


func stop() -> void:
	super()
	if is_instance_valid(_cup):
		_cup.queue_free()
	_cup = null
