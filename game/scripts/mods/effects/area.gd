extends ModEffect
## 원이나 앞쪽 부채꼴. damage(그대로), hit(고정 피해), radius, angle, at(target/shield), slot, tag,
## status, power(고정 피해), stacks, push(밀쳐냄), crit(치명타 확률), size(반지름 배율의 수치 이름), color


func run(mods: Mods, entry: Dictionary, spec: Dictionary, ctx: Dictionary) -> void:
	var game: Game = ctx["game"]
	var at: Vector3 = game.hero.position
	if spec.get("at", "") == "target":
		var target := ctx.get("target") as Enemy
		at = target.position if target != null else ctx.get("pos", at)
	elif spec.get("at", "") == "shield":
		if not game.hero.is_out():
			return
		at = game.hero.away_point()
	var facing := aim_of(game, spec, ctx)
	var radius := num(spec, "radius", entry, 3.0)
	if spec.has("size"):
		radius = mods.stat(spec["size"], radius)
	var angle := num(spec, "angle", entry, 360.0)
	game.feedback.area(at, radius, color_of(entry, spec), facing, angle)
	var chance := num(spec, "crit", entry)
	var struck := enemies_in(game, at, radius, facing, angle)
	# 막기 반격은 멀리서 쏜 적에게도 뻗어 가 닿는다
	if spec.get("slot", "") == "magic" and ctx.get("attacker") is Enemy:
		var far: Enemy = ctx["attacker"]
		if is_instance_valid(far) and not far.dead and far.targetable and not struck.has(far):
			game.feedback.line(at, far.position, color_of(entry, spec), "cord")
			game.feedback.area(far.position, far.radius + 0.5, color_of(entry, spec))
			struck.append(far)
	for enemy in struck:
		var amount := damage_of(spec, entry)
		var crit := chance > 0.0 and mods.rng.randf() < chance
		if crit:
			amount *= mods.stat("crit_damage", Mods.CRIT, {"target": enemy})
		if amount > 0.0:
			strike(game, enemy, amount, at, spec.get("slot", ""), spec.get("tag", ""))
		if crit:
			game.event("crit", {"target": enemy, "pos": enemy.position, "dealt": amount, "slot": spec.get("slot", "")})
		if spec.has("status"):
			Status.add(game, enemy, spec["status"], flat(spec, "power", entry), int(num(spec, "stacks", entry, 1.0)))
		if spec.has("push"):
			shove(game, enemy, game.hero.position if at == game.hero.position else at, num(spec, "push", entry))
