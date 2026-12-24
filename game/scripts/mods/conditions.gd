class_name Conditions
extends RefCounted
## 보정의 조건(when). 모두 만족해야 한다. 필요한 대상이 ctx에 없으면 거짓이다.


static func passes(when: Dictionary, ctx: Dictionary) -> bool:
	for key: String in when:
		if not _check(key, when[key], ctx):
			return false
	return true


static func _check(key: String, want: Variant, ctx: Dictionary) -> bool:
	var target: Enemy = ctx["target"] if ctx.get("target") is Enemy else null
	var game: Game = target.game if target != null else ctx.get("game")
	match key:
		"slot":
			return ctx.get("slot", "") == want
		"tag":
			return ctx.has("hit") and (ctx["hit"] as Combat.Hit).tags.has(want)
		"back":
			return target != null and (_behind(target, ctx) == want)
		"undamaged":
			return target != null and (target.hp >= target.max_hp and target.armor >= target.max_armor) == want
		"armored":
			return target != null and (target.armor > 0.0) == want
		"boss":
			return target != null and target.is_boss == want
		"elite":
			return target != null and target.elite == want
		"kind":
			return target != null and target.kind == want
		"foe_hp_below":
			return target != null and target.hp / target.max_hp < want
		"statuses_min":
			return target != null and target.statuses.size() >= want
		"status":
			return target != null and target.statuses.has(want)
		"far":
			return target != null and Shapes.flat_distance(target.position, game.lisha.position) >= want
		"near":
			return target != null and Shapes.flat_distance(target.position, game.lisha.position) <= want
		"status_stacks":
			return target != null and target.statuses.has(want[0]) and target.statuses[want[0]]["stacks"] >= want[1]
		"target_in_mist":
			return target != null and _in_mist(game, target.position) == want
		"slots":
			return ctx.get("slot", "") in want
		"room":
			return ctx.get("kind", "") in want
		"applied":
			return ctx.get("status", "") == want
		"relic_id":
			return ctx.get("id", "") == want
	if game == null:
		return false
	var lisha := game.lisha
	match key:
		"no_revives":
			var has: bool = game.host != null and "state" in game.host and game.host.get("state").revives > 0
			return (not has) == want
		"attacker_near":
			var foe: Variant = ctx.get("attacker")
			return is_instance_valid(foe) and foe is Enemy and Shapes.flat_distance(foe.position, lisha.position) <= want
		"afflicted_min":
			return game.enemies.filter(func(e: Enemy) -> bool: return not e.dead and not e.statuses.is_empty()).size() >= want
		"all_chilled":
			var alive := game.enemies.filter(func(e: Enemy) -> bool: return not e.dead and e.targetable)
			return (not alive.is_empty() and alive.all(func(e: Enemy) -> bool: return e.statuses.has("chill"))) == want
		"in_mist":
			return _in_mist(game, lisha.position) == want
		"hp_below":
			return lisha.hp / lisha.max_hp() < want
		"hp_above":
			return lisha.hp / lisha.max_hp() >= want
		"over_min":
			return lisha.over >= want
		"shield_out":
			return (not game.shield.in_hand()) == want
		"e_active":
			return (lisha.e_time > 0.0) == want
		"in_fight":
			return (game.phase == Game.Phase.FIGHT) == want
		"in_boss":
			return game.enemies.any(func(e: Enemy) -> bool: return e.is_boss) == want
	push_error("모르는 조건: " + key)
	return false


static func _in_mist(game: Game, at: Vector3) -> bool:
	return game.zones.any(func(z: Zone) -> bool: return z.spec.has("mist") and Shapes.flat_distance(z.position, at) <= z.radius)


static func _behind(target: Enemy, ctx: Dictionary) -> bool:
	var from := Shapes.flat_dir(target.position, ctx.get("source", target.position), target.heading())
	return target.heading().dot(from) < -0.2
