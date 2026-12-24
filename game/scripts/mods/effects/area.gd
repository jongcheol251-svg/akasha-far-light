extends ModEffect
## 원이나 앞쪽 부채꼴. damage(그대로), hit(고정 피해), radius, angle, at(target/shield), slot, tag,
## status, power(고정 피해), stacks, push(밀쳐냄), crit(치명타 확률), size(반지름 배율의 수치 이름), color


func run(mods: Mods, entry: Dictionary, spec: Dictionary, ctx: Dictionary) -> void:
	var game: Game = ctx["game"]
	var at: Vector3 = game.lisha.position
	if spec.get("at", "") == "target":
		var target := ctx.get("target") as Enemy
		at = target.position if target != null else ctx.get("pos", at)
	elif spec.get("at", "") == "shield":
		if game.shield.in_hand():
			return
		at = Vector3(game.shield.position.x, 0, game.shield.position.z)
	var facing := game.lisha.facing
	var radius := num(spec, "radius", entry, 3.0)
	if spec.has("size"):
		radius = mods.stat(spec["size"], radius)
	var angle := num(spec, "angle", entry, 360.0)
	game.feedback.area(at, radius, color_of(entry, spec), facing, angle)
	var chance := num(spec, "crit", entry)
	for enemy in enemies_in(game, at, radius, facing, angle):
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
			shove(game, enemy, game.lisha.position if at == game.lisha.position else at, num(spec, "push", entry))
