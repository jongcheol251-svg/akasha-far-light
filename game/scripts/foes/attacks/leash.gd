extends FoeAttack
## 목줄: 둘레의 사람을 사슬로 묶어 끌어당기고, 원 밖으로 나가지 못하게 한다. 터지는 순간 대쉬하면 묶이지 않는다.
## range(묶는 거리), inner(묶인 뒤의 원), active(묶는 시간), pull(끄는 빠르기), snap(이만큼 체력을 깎으면 사슬이 끊어진다)

var _ring: MeshInstance3D
var _whole: float = 0.0
var _clink: float = 0.0


func build() -> void:
	add_area(spec["range"], 360.0)
	_ring = Shapes.sector(spec["inner"], 360.0, Color(1.0, 0.45, 0.3, 0.95), float(spec["inner"]) - 0.16)
	_ring.position.y = 0.08
	foe.add_child(_ring)


func place_marks(progress: float) -> void:
	marks[1].scale = Vector3(progress, 1, progress)


func fire() -> void:
	stop()
	_whole = foe.hp
	foe.game.each(func() -> void:
		if touches(foe.position, spec["range"]):
			hurt(foe.position))
	_ring.visible = true
	foe.game.sfx.play("break")


func stop() -> void:
	super()
	if _ring != null:
		_ring.visible = false
	for who in foe.game.seats:
		if is_instance_valid(who.hero):
			who.hero.statuses.erase("leash")


## 묶인 사람이 있는가
func holding() -> bool:
	return foe.game.standing().any(func(who: Seat) -> bool: return who.hero.statuses.has("leash"))


func during(delta: float) -> void:
	_clink -= delta
	foe.game.each(_haul.bind(delta))
	if _clink <= 0.0:
		_clink = 0.14
	if foe.hp < _whole - foe.max_hp * float(spec.get("snap", 0.06)):
		snap(1.4)


## 사슬이 끊어지며 묶은 쪽이 비틀거린다
func snap(stun: float) -> void:
	foe.game.feedback.burst(foe.position + Vector3(0, 1, 0), 1.6, Color(1.0, 0.6, 0.4))
	foe.game.sfx.play("break")
	foe.cancel_attack(spec.get("interval", 1.5))
	foe.stun = maxf(foe.stun, stun)


func _haul(delta: float) -> void:
	var hero := foe.game.hero
	if not hero.statuses.has("leash") or hero.dead:
		return
	var gap := Shapes.flat_distance(hero.position, foe.position)
	var inner: float = spec["inner"]
	if gap > inner:
		var to := Shapes.flat_dir(hero.position, foe.position, Vector3.FORWARD)
		hero.position = Shapes.clamp_room(hero.position + to * minf(gap - inner, float(spec.get("pull", 26.0)) * delta), hero.radius)
	if _clink <= 0.0:
		foe.game.feedback.line(foe.position, hero.position, Color(1.0, 0.5, 0.35), "cord")
