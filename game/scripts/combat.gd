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
	var crit: bool = false
	## 이 피해를 키운 것 → 배율의 로그(결산의 장부)
	var lifts: Dictionary = {}
	## 모험가를 다치게 한 것 [이름, 공격]
	var cause: Array = []


## 피해가 속한 칸. tags에 들어 있는 이름으로 찾는다
const SLOTS: Array[String] = ["attack", "q", "magic", "dash", "e", "call"]

const WET_LIGHTNING := 1.3
const WET_FIRE := 0.5

var game: Game


func _init(owner_game: Game) -> void:
	game = owner_game


## after(결과)는 모험가가 맞은 결과가 정해졌을 때 부른다. 인터넷이 느린 사람의 결과는 조금 뒤에 정해지고("late"), 그때까지 온 막기와 대쉬를 받아 준다
func apply(target: Actor, amount: float, kind: String, source: Vector3, attacker: Object = null, tags: Array[String] = [], after: Callable = Callable()) -> String:
	var hit := Hit.new()
	hit.target = target
	hit.amount = amount
	hit.kind = kind
	hit.source = source
	hit.attacker = attacker
	hit.tags = tags
	if target is Hero:
		var who := game.seat_of(target as Hero)
		hit.cause = Harm.label(game.cause, attacker, tags)
		if who.slack > 0.0 and not tags.has("status") and not _answered(who.hero):
			who.late.append({"hit": hit, "left": who.slack, "after": after})
			return "late"
		return _land(who, hit, after)
	return _apply_to_enemy(hit)


func _land(who: Seat, hit: Hit, after: Callable) -> String:
	var was := game.seat
	game.take(who)
	var painter := game.feedback.by
	var from: Variant = game.cause
	game.cause = hit.cause
	game.feedback.by = game.seat
	var result := _apply_to_hero(hit)
	if after.is_valid():
		after.call(result)
	game.cause = from
	game.feedback.by = painter
	game.take(was)
	return result


## 지금 막거나 피하고 있는가(또는 이미 쓰러졌는가)
func _answered(hero: Hero) -> bool:
	return hero.dead or hero.invuln > Balance.EPS or hero.dash.invuln > Balance.EPS or hero.is_blocking()


## 미뤄 둔 타격: 그사이에 막거나 피했으면 바로, 아니면 때가 다 되어 맞는다
func tick_late(who: Seat, delta: float) -> void:
	for item: Dictionary in who.late.duplicate():
		item["left"] -= delta
		if item["left"] > Balance.EPS and not _answered(who.hero):
			continue
		who.late.erase(item)
		var hit: Hit = item["hit"]
		# 때린 적이 그사이에 쓰러져 사라졌을 수 있다
		if not is_instance_valid(hit.attacker) or (hit.attacker is Node and (hit.attacker as Node).is_queued_for_deletion()):
			hit.attacker = null
		_land(who, hit, item["after"])


func _apply_to_enemy(hit: Hit) -> String:
	var enemy := hit.target as Enemy
	if enemy.dead or not enemy.targetable:
		return "ignored"
	var data: Dictionary = Balance.FEEDBACK[hit.kind]
	var push: float = data["push"]
	var watched := game.is_watched()
	var ctx := {}
	var before := enemy.hp + enemy.armor + enemy.barrier
	var armored := enemy.armor > 0.0
	if watched:
		ctx = _boost(hit, enemy)
		push = game.mods.stat("knockback", push, ctx)
	enemy.striker = game.seat
	enemy.receive(hit)
	enemy.start_flash(Color.WHITE, Balance.FLASH_ENEMY)
	# 약한 타격이 방금의 큰 밀침을 덮어쓰지 않는다
	if not enemy.immovable and not armored and push > enemy.pushed():
		enemy.push(Shapes.flat_dir(hit.source, enemy.position, Vector3.FORWARD), push)
	var stop: float = data["hitstop"]
	game.sfx.play(data["sound"])
	if enemy.dead:
		stop += Balance.KILL_HITSTOP
		game.sfx.play("kill")
		game.feedback.plainly(game.feedback.burst.bind(enemy.position, enemy.radius))
	_stop(enemy, stop)
	_stop(hit.attacker, stop)
	game.feedback.shake(data["shake"], data["shake_time"])
	var dealt := maxf(before - enemy.hp - enemy.armor - enemy.barrier, 0.0)
	game.hero.landed_hit(hit, enemy, dealt)
	if game.seats.size() > 1 and dealt > 0.0 and not (hit.tags.has("status") or hit.tags.has("effect")):
		var striker := game.hero
		for mate in striker.mates():
			striker.for_mate(mate, mate.mate_landed.bind(hit, enemy, dealt))
	game.numbers.add(enemy, dealt, hit, ledger_key(hit), game.seat == game.me)
	if watched:
		if game.host != null and dealt > 0.0:
			game.host.share(ledger_key(hit), dealt, hit.lifts)
		ctx["dealt"] = dealt
		# light: 연사하는 탄. 몇 발에 한 번만 유물을 부른다
		if not hit.tags.has("light"):
			game.event("effect_hit" if hit.tags.has("effect") else "hit", ctx)
			if hit.tags.has("attack") and not hit.tags.has("effect"):
				game.hero.press_on(enemy)
		if hit.crit:
			if game.host != null:
				game.host.pop_crit(enemy, dealt)
			game.event("crit", ctx)
		if enemy.dead:
			game.event("kill", ctx)
	return "hit"


## 피해 = 기본 × (1 + 더하기 합) × 곱하기들 × (치명타 3) × 받는 쪽 보정. 보정이 없으면 기본 그대로다
func _boost(hit: Hit, enemy: Enemy) -> Dictionary:
	var slot := ""
	for item in SLOTS:
		if hit.tags.has(item):
			slot = item
			break
	var ctx := {"target": enemy, "hit": hit, "slot": slot, "pos": enemy.position, "source": hit.source, "attacker": hit.attacker}
	var mods := game.mods
	if hit.tags.has("status"):
		return ctx
	var names: Array[String] = ["effect_damage" if hit.tags.has("effect") else "damage"]
	if slot != "":
		names.append(slot + "_damage")
	hit.amount = mods.stat_of(names, hit.amount, ctx)
	_lift(hit, mods.lifts(names, ctx))
	if enemy.armor > 0.0:
		hit.amount = mods.stat("armor_damage", hit.amount, ctx)
	var chance := 0.0 if hit.tags.has("effect") else mods.stat_of(["crit", slot + "_crit"], 0.0, ctx)
	if chance > 0.0 and mods.rng.randf() < chance:
		hit.crit = true
		hit.amount *= mods.stat("crit_damage", Mods.CRIT, ctx)
		_lift(hit, mods.lifts(["crit", slot + "_crit"], ctx, "flat"), log(Mods.CRIT))
		_lift(hit, mods.lifts(["crit_damage"], ctx))
	if not enemy.statuses.is_empty():
		hit.amount *= Status.factor(enemy, "taken")
		if enemy.statuses.has("wet"):
			hit.amount *= WET_LIGHTNING if hit.tags.has("lightning") else (WET_FIRE if hit.tags.has("fire") else 1.0)
	return ctx


## 피해를 키운 것들을 적어 둔다. power가 있으면 그 세기를 몫대로 나눈다
func _lift(hit: Hit, by: Dictionary, power: float = -1.0) -> void:
	if by.is_empty():
		return
	var sum := 0.0
	for key: String in by:
		sum += by[key]
	var strength := power if power >= 0.0 else log(1.0 + sum)
	for key: String in by:
		hit.lifts[key] = float(hit.lifts.get(key, 0.0)) + strength * by[key] / sum


## 장부의 열쇠. 유물이 스스로 낸 피해는 그 유물, 나머지는 쓴 기술
func ledger_key(hit: Hit) -> String:
	if game.credit != "":
		return game.credit
	for item in SLOTS:
		if hit.tags.has(item):
			return "slot:" + item
	return "slot:etc"


func _apply_to_hero(hit: Hit) -> String:
	var lisha := game.hero
	# 안전지대 안에서는 무엇에도 다치지 않는다
	if game.shelters.covers(lisha.position):
		return "ignored"
	var watched := game.is_watched()
	var ctx := {}
	if watched:
		ctx = {"hit": hit, "attacker": hit.attacker, "source": hit.source, "pos": lisha.position}
		var foe := hit.attacker as Enemy
		if foe != null:
			hit.amount *= foe.power
			if not foe.statuses.is_empty():
				hit.amount *= Status.factor(foe, "dealt")
		if hit.tags.has("fire") and lisha.statuses.has("wet"):
			hit.amount *= WET_FIRE
		hit.amount = game.mods.stat("damage_taken", game.world_stat("enemy_damage", hit.amount, ctx) * game.crowd("hurt"), ctx)
	var guarding := lisha.is_blocking()
	var before := lisha.hp
	var harm := game.seat.harm
	harm.sync(before, lisha.max_hp())
	var outcome := lisha.receive(hit)
	if harm.struck(lisha, hit.cause, before) and not lisha.dead and game.host != null:
		game.host.saved(harm.ended["cause"])
	var result: String = outcome["result"]
	if watched and result == "hit" and guarding and hit.tags.has("unblockable"):
		game.event("unguarded", ctx)
	# 회피와 무효는 때린 쪽에서 맞힌 것으로 센다(같은 공격이 다시 판정되지 않는다)
	if result == "ignored" or result == "dodged":
		return result
	if watched:
		ctx["amount"] = hit.amount
		ctx["dealt"] = outcome["dealt"]
		if hit.tags.has("status"):
			game.stats["taken"] += outcome["dealt"]
			game.event("hurt", ctx)
			return result
	var key := "block" if result == "blocked" else "hurt"
	var data: Dictionary = Balance.FEEDBACK[key]
	if result == "blocked":
		game.stats["blocked"] += hit.amount
		var attacker := hit.attacker as Enemy
		# 막기 기술이 이미 더 세게 밀어냈으면(물막, 물 방벽, 가시 울타리) 덮어쓰지 않는다
		if attacker != null and hit.tags.has("melee") and not attacker.immovable and attacker.pushed() < data["push"]:
			attacker.push(Shapes.flat_dir(lisha.position, attacker.position, lisha.facing), data["push"])
	else:
		game.stats["taken"] += outcome["dealt"]
		lisha.push(Shapes.flat_dir(hit.source, lisha.position, -lisha.facing), data["push"])
		lisha.start_flash(Color(1.0, 0.0, 0.0), Balance.FLASH_LISHA)
	_stop(lisha, data["hitstop"])
	_stop(hit.attacker, data["hitstop"])
	game.feedback.shake(data["shake"], data["shake_time"])
	# 박자를 맞춘 순간에는 그 소리만 또렷하게 들린다
	if result != "blocked" or not game.sfx.fresh("perfect_" + lisha.id):
		game.sfx.play(data["sound"])
	if watched:
		game.event("guard" if result == "blocked" else "hurt", ctx)
	return result


func _stop(who: Object, time: float) -> void:
	if who != null and is_instance_valid(who):
		who.set("hitstop", maxf(who.get("hitstop"), time))
