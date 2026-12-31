class_name Source
extends Boss
## 빛의 근원. 막대 자료의 trio: 셋으로 갈라져 사라졌다가, 세 갈래(shard.gd)가 모두 쓰러지면 다시 하나가 된다.
## shield: 그 막대를 시작할 때 두르는 보호막. 깨지면 잠시 비틀거린다

const SPREAD := 5.0
const DIZZY := 1.6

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
	if spec.has("trio"):
		_scatter(spec["trio"])
	if spec.has("shield"):
		barrier = max_hp * float(spec["shield"])
		_shielded = true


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
		shard.cooldown = 1.4 + 0.8 * i
		SpawnMark.arrive(game, shard.position, false)
		wards.append(shard)


func tick(delta: float) -> void:
	if absent() and not dead:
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
		HazardCry.shout(game, "보호막이 깨졌습니다", Color(0.5, 0.95, 1.0), "비틀거리는 동안 공격하세요")
		game.sfx.play("break")
		game.feedback.shake(0.4, 0.3)
