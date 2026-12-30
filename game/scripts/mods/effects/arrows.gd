extends ModEffect
## 가까운 적에게 날아가는 것(백하의 유물은 검, 루이의 유물은 벼락, 체셔의 유물은 카드, 이스카제나의 유물은 영혼). count, damage/hit, crit, other(맞은 적은 제외), slot
## 적이 count보다 적으면 같은 적에게 나눠 보낸다(other는 제외). row면 한 번에 하지 않고 한 자루씩 차례로 보낸다

const WAIT := 0.35
const BEAT := 0.12


func run(mods: Mods, entry: Dictionary, spec: Dictionary, ctx: Dictionary) -> void:
	var game: Game = ctx["game"]
	var skip: Array = [ctx.get("target")] if spec.get("other", false) else []
	var count := int(num(spec, "count", entry, 1.0) * power_of(spec, ctx))
	var done: Array = skip.duplicate()
	if spec.get("row", false):
		var rain := SwordRain.new()
		game.add_child(rain)
		rain.setup(game, game.hero.position, {"count": count, "wait": WAIT, "interval": BEAT, "line": look_of(entry, spec)})
		rain.shoot = func(_i: int, from: Vector3) -> void: _send(game, mods, entry, spec, from, skip, done, 1.6)
		game.zones.append(rain)
		return
	for i in count:
		if not _send(game, mods, entry, spec, game.hero.position, skip, done):
			return


func _send(game: Game, mods: Mods, entry: Dictionary, spec: Dictionary, from: Vector3, skip: Array, done: Array, high: float = 0.9) -> bool:
	var at := game.hero.position
	var target := nearest(game, at, done)
	if target == null:
		done.assign(skip)
		target = nearest(game, at, done)
	if target == null:
		return false
	done.append(target)
	var amount := damage_of(spec, entry)
	var chance := num(spec, "crit", entry)
	var crit := chance > 0.0 and mods.rng.randf() < chance
	if crit:
		amount *= mods.stat("crit_damage", Mods.CRIT, {"target": target})
	if look_of(entry, spec) == "edge":
		RelicFx.sword(game.feedback, from, target.position, high)
	else:
		RelicFx.dart(game.feedback, look_of(entry, spec), from, target.position)
	# 카드로 날아간 것에는 card가 붙는다(카드에 맞았을 때의 효과가 찾는다)
	strike(game, target, amount, at, spec.get("slot", ""), "arrow card" if look_of(entry, spec) == "cards" else "arrow")
	if crit and game.host != null:
		game.host.pop_crit(target, amount)
	return true
