class_name Combat
extends RefCounted
## 모든 피해가 지나가는 한 경로. 분류(tags)와 대상의 분류를 여기서 볼 수 있다.


class Hit:
	var target: Actor
	var attacker: Object  # hitstop을 가진 때린 쪽(없으면 null)
	var amount: float
	var kind: String  # Balance.FEEDBACK의 키
	var source: Vector3  # 때린 방향의 기준점
	var tags: Array[String] = []


var game: Game


func _init(owner_game: Game) -> void:
	game = owner_game


func apply(target: Actor, amount: float, kind: String, source: Vector3, attacker: Object = null, tags: Array[String] = []) -> String:
	var hit := Hit.new()
	hit.target = target
	hit.amount = amount
	hit.kind = kind
	hit.source = source
	hit.attacker = attacker
	hit.tags = tags
	if target == game.lisha:
		return _apply_to_lisha(hit)
	return _apply_to_enemy(hit)


func _apply_to_enemy(hit: Hit) -> String:
	var enemy := hit.target as Enemy
	if enemy.dead or not enemy.targetable:
		return "ignored"
	var data: Dictionary = Balance.FEEDBACK[hit.kind]
	enemy.receive(hit)
	enemy.start_flash(Color.WHITE, Balance.FLASH_ENEMY)
	if not enemy.immovable:
		enemy.push(Shapes.flat_dir(hit.source, enemy.position, Vector3.FORWARD), data["push"])
	var stop: float = data["hitstop"]
	game.sfx.play(data["sound"])
	if enemy.dead:
		stop += Balance.KILL_HITSTOP
		game.sfx.play("kill")
		game.feedback.burst(enemy.position, enemy.radius)
	_stop(enemy, stop)
	_stop(hit.attacker, stop)
	game.feedback.shake(data["shake"], data["shake_time"])
	return "hit"


func _apply_to_lisha(hit: Hit) -> String:
	var lisha := game.lisha
	var outcome := lisha.receive(hit)
	var result: String = outcome["result"]
	if result == "ignored":
		return result
	var key := "block" if result == "blocked" else "hurt"
	var data: Dictionary = Balance.FEEDBACK[key]
	if result == "blocked":
		game.stats["blocked"] += hit.amount
		var attacker := hit.attacker as Enemy
		if attacker != null and hit.tags.has("melee") and not attacker.immovable:
			attacker.push(Shapes.flat_dir(lisha.position, attacker.position, lisha.facing), data["push"])
	else:
		game.stats["taken"] += outcome["dealt"]
		lisha.push(Shapes.flat_dir(hit.source, lisha.position, -lisha.facing), data["push"])
		lisha.start_flash(Color(1.0, 0.0, 0.0), Balance.FLASH_LISHA)
	_stop(lisha, data["hitstop"])
	_stop(hit.attacker, data["hitstop"])
	game.feedback.shake(data["shake"], data["shake_time"])
	game.sfx.play(data["sound"])
	return result


func _stop(who: Object, time: float) -> void:
	if who != null and is_instance_valid(who):
		who.set("hitstop", maxf(who.get("hitstop"), time))
