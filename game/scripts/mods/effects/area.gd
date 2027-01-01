extends ModEffect
## 원이나 앞쪽 부채꼴. damage(그대로), hit(고정 피해), radius, angle, at(target/shield), slot, tag,
## lost(체력을 모두 잃었을 때 늘어나는 비율), status, power(고정 피해), stacks, push(밀쳐냄), crit(치명타 확률), size(반지름 배율의 수치 이름), color


func run(mods: Mods, entry: Dictionary, spec: Dictionary, ctx: Dictionary) -> void:
	var game: Game = ctx["game"]
	var at: Vector3 = game.hero.position
	if spec.get("at", "") == "target":
		var target := ctx.get("target") as Enemy
		at = target.position if target != null else ctx.get("pos", at)
	elif spec.get("at", "") == "shield":
		# 꽂힌 검처럼 나가 있는 것이 여럿이면 자리마다 터진다
		if game.hero.is_out():
			for spot in game.hero.away_points():
				_burst(mods, entry, spec, ctx, spot)
		return
	_burst(mods, entry, spec, ctx, at)


func _burst(mods: Mods, entry: Dictionary, spec: Dictionary, ctx: Dictionary, at: Vector3) -> void:
	var game: Game = ctx["game"]
	var facing := aim_of(game, spec, ctx)
	var radius := num(spec, "radius", entry, 3.0)
	if spec.has("size"):
		radius = mods.stat(spec["size"], radius)
	var angle := num(spec, "angle", entry, 360.0)
	var line := look_of(entry, spec)
	var chance := num(spec, "crit", entry)
	var struck := enemies_in(game, at, radius, facing, angle)
	if radius <= 18.0:
		RelicFx.area(game.feedback, line, at, radius, facing, angle, spec.get("slot", "") == "call")
	else:
		# 방 전체에 걸리는 효과는 맞은 적마다 보인다
		for enemy in struck:
			RelicFx.area(game.feedback, line, enemy.position, enemy.radius + 0.6)
	# 막기 반격은 멀리서 쏜 적에게도 뻗어 가 닿는다
	if spec.get("slot", "") == "magic" and ctx.get("attacker") is Enemy:
		var far: Enemy = ctx["attacker"]
		if is_instance_valid(far) and not far.dead and far.targetable and not struck.has(far):
			RelicFx.dart(game.feedback, line, at, far.position)
			RelicFx.area(game.feedback, line, far.position, far.radius + 0.5)
			struck.append(far)
	for enemy in struck:
		var amount := damage_of(spec, entry) * (1.0 + num(spec, "lost", entry) * clampf(1.0 - game.hero.hp / game.hero.max_hp(), 0.0, 1.0))
		var crit := chance > 0.0 and mods.rng.randf() < chance
		if crit:
			amount *= mods.stat("crit_damage", Mods.CRIT, {"target": enemy})
		if amount > 0.0:
			strike(game, enemy, amount, at, spec.get("slot", ""), spec.get("tag", ""))
		if crit:
			if game.host != null:
				game.host.pop_crit(enemy, amount)
			game.event("crit", {"target": enemy, "pos": enemy.position, "dealt": amount, "slot": spec.get("slot", "")})
		if spec.has("status"):
			Status.add(game, enemy, spec["status"], flat(spec, "power", entry), int(num(spec, "stacks", entry, 1.0)), spec.get("slot", "") == "call")
		if spec.has("push"):
			shove(game, enemy, game.hero.position if at == game.hero.position else at, num(spec, "push", entry))
