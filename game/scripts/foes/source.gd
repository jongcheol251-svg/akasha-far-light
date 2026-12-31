class_name Source
extends Boss
## 빛의 근원. 막대 자료의 trio: 셋으로 갈라져 사라졌다가, 세 갈래(shard.gd)가 모두 쓰러지면 다시 하나가 된다.
## 갈라질 때와 다시 하나가 될 때는 컷신이 나온다(막대 자료의 awaken과 scene). collapse: 그 장면에서 둥근 바닥만 남기고 바깥이 무너지는 때(초)
## shield: 그 막대를 시작할 때 두르는 보호막. 깨지면 잠시 비틀거린다

const SPREAD := 5.0
const DIZZY := 1.6
## 바닥이 무너지기 전에 바깥에 있던 사람을 안으로 데려오는 빠르기
const PULL := 16.0

var _shielded: bool = false


## 셋으로 갈라져 있어 이 몸은 전장에 없다
func absent() -> bool:
	return bars[bar].has("trio")


func receive(hit: Combat.Hit) -> void:
	if absent():
		hit.amount = 0.0
		return
	super.receive(hit)


func _shift(spec: Dictionary) -> void:
	super._shift(spec)
	if spec.has("shield"):
		barrier = max_hp * float(spec["shield"])
		_shielded = true


## 빛이 터지는 순간 셋으로 갈라진다
func _awake_turn() -> void:
	if absent():
		_scatter(bars[bar]["trio"])


func _tick_awaken(delta: float) -> void:
	var before := float(_awake_spec["awaken"]) - awaken
	super._tick_awaken(delta)
	var when: float = _awake_spec.get("collapse", 0.0)
	var now := float(_awake_spec["awaken"]) - awaken
	if when <= 0.0 or Arena.floor == null or Arena.floor.island <= 0.0:
		return
	if now < when:
		for seat: Seat in game.seats:
			var hero := seat.hero
			var flat := Vector2(hero.position.x, hero.position.z)
			if flat.length() > Arena.floor.island - 1.2:
				flat = flat.move_toward(Vector2.ZERO, PULL * delta)
				hero.position = Vector3(flat.x, hero.position.y, flat.y)
	elif before < when:
		game.terrain.collapse()


func _scatter(kinds: Array) -> void:
	game.clear_hostile()
	var middle := awake_home()
	Plume.scatter(game, position + Vector3(0, 1.4, 0), 60, 1.2, Color(1.0, 0.88, 0.5), 8.0, 0.22)
	position = middle
	visible = false
	wards.clear()
	for i in kinds.size():
		var way := TAU * i / kinds.size() + PI
		var shard := game.spawn_enemy(kinds[i], Shapes.clamp_room(middle + Vector3(sin(way), 0, cos(way)) * SPREAD, 1.0)) as Shard
		shard.caller = self
		# 컷신이 끝날 때까지는 서로 건드리지 못한다
		shard.shifting = awaken
		shard.targetable = false
		shard.cooldown = awaken + 0.9 + 0.8 * i
		SpawnMark.arrive(game, shard.position, false)
		wards.append(shard)


func tick(delta: float) -> void:
	if absent() and not dead and awaken <= 0.0:
		shifting = maxf(shifting - delta, 0.0)
		wards = wards.filter(func(e: Variant) -> bool: return is_instance_valid(e) and not e.dead)
		targetable = false
		if wards.is_empty() and shifting <= 0.0:
			visible = true
			game.clear_hostile()
			next_bar()
		return
	super.tick(delta)
	if _shielded and barrier <= 0.0 and not dead:
		_shielded = false
		cancel_attack(1.0)
		stun = maxf(stun, DIZZY)
		game.sfx.play("break")
		game.feedback.shake(0.4, 0.3)
