extends ModEffect
## 보험 처리: 싸우는 동안 every초마다 맞은 것으로 치고, 맞아야(hurt) 발동하는 유물과 공명을 모두 부른다. 체력은 잃지 않는다.
## 가장 가까운 적이 때린 것으로 치며, 그 적에게 status(power)도 건다. reach 안에 적이 없으면 시간이 멈춘다.
## 맞은 셈으로 치는 것이라 진행자에게는 알리지 않는다(맞지 않고 깨는 목표는 그대로다). 사건의 sham으로 알아본다

## 맞은 셈 치는 피해와, 그 가운데 잃은 것으로 치는 체력
const AMOUNT := 10.0
const LOST := 4.0


func run(mods: Mods, entry: Dictionary, spec: Dictionary, ctx: Dictionary) -> void:
	var game: Game = ctx["game"]
	if game.hero.dead:
		return
	var foe := nearest(game, game.hero.position, [], num(spec, "reach", entry, 14.0))
	if foe == null:
		return
	var memory: Dictionary = entry["memory"]
	memory["wait"] = float(memory.get("wait", 0.0)) + float(ctx["delta"])
	if memory["wait"] < num(spec, "every", entry) - Balance.EPS:
		return
	memory["wait"] = 0.0
	if game.host != null:
		game.host.tally("uses", game.credit, 1.0)
	RelicFx.dart(game.feedback, look_of(entry, spec), game.hero.position, foe.position)
	Status.add(game, foe, spec["status"], flat(spec, "power", entry))
	mods.speak(entry, ctx)
	mods.emit("hurt", {"game": game, "attacker": foe, "source": foe.position, "pos": game.hero.position, "amount": AMOUNT, "dealt": LOST, "sham": true})
