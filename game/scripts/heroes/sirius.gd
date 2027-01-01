class_name Sirius
extends Hero
## 시리우스: 때릴 때마다 외상을 달아 두고, 붙잡아 던지고, 강제 집행으로 한 명에게서 모두 받아 낸다. 막지 않고 받아친다.
## 외상은 유물의 '채무'와 다른 것이다. 외상에는 이자가 붙고, 받으러 갈 때까지 터지지 않는다

const DEBT_RATE := 0.45
const DEBT_MAX := 130.0
## 1초마다 붙는 이자
const INTEREST := 0.05
## 막을 수 없는 공격을 받아쳤을 때 그래도 입는 피해의 비율
const ENDURE := 0.5
const PUNCH := 16.0
const RUSH := 6.5
const TOSS := 7.0
const TOSS_SPEED := 20.0
## 강제 집행: 고른 적을 가로지르며 때린다. 외상이 RAID_DEBT만큼 쌓일 때마다 한 번 더 때린다
const RAID_REACH := 9.0
const RAID_HITS := 6
const RAID_DEBT := 16.0
const RAID_BEAT := 0.12
const RAID_HIT := 13.0
const RAID_LAST := 30.0
const RAID_GRAZE := 0.4
## 쓰러뜨리고 다음 적에게 이어 갈 수 있는 수(조기 상환)
const RAID_CHAIN := 2
## 평타가 쫓아가는 거리와 각도
const HUNT := 3.6
const HUNT_ANGLE := 80.0
const SHOVE := 0.55
const REPAIR := 2.5
## 즉시 청구: 받아친 뒤 이 시간 안에 좌클릭
const CLAIM := 0.55

var claim_time: float = 0.0
var claim_amount: float = 0.0
var claim_from: Enemy = null
var out_time: float = 0.0
var _claiming: bool = false
var _grabbed: Enemy = null
## 던져진 적: {enemy, dir, left, hit}
var _tossed: Array[Dictionary] = []
## 집행 중: {foe, left, turn, time, from, chain}
var raid: Dictionary = {}
var _chase: float = 0.0
## 지금 E를 쓰면 고를 적의 발밑 표시
var _aim: MeshInstance3D


func color() -> Color:
	return Color(0.3, 0.33, 0.45)


func e_color() -> Color:
	return Color(1.0, 0.72, 0.2, 0.55)


func immune() -> Array[String]:
	return ["venom", "hangover", "weak"]


## 음식과 약은 기계 몸에 잘 듣지 않는다
func heal(amount: float) -> void:
	super(amount * _m("machine_heal", 0.65))


## 수리 부품은 그대로 든다
func repair(amount: float) -> void:
	var before := hp
	hp = clampf(hp + _m("repair", amount), 0.0, max_hp())
	_glow_heal(hp - before)


func _reset_own() -> void:
	claim_time = 0.0
	claim_from = null
	out_time = 0.0
	_claiming = false
	_grabbed = null
	_tossed.clear()
	raid = {}
	_chase = 0.0


# --- 좌클릭: 독촉. 앞으로 곧게 내지르고, 가까운 적을 쫓아가며 조금씩 밀어낸다 ---

func attacks() -> Array:
	return [
		{"windup": 0.06, "active": 0.07, "recovery": 0.08, "damage": 10.0, "range": 2.2, "angle": 76.0, "step": 0.35 + _chase, "kind": "slash"},
		{"windup": 0.06, "active": 0.07, "recovery": 0.08, "damage": 10.0, "range": 2.2, "angle": 76.0, "step": 0.35 + _chase, "kind": "slash"},
		{"windup": 0.15, "active": 0.09, "recovery": 0.19, "damage": 25.0, "range": 2.7, "angle": 96.0, "step": 0.7 + _chase, "kind": "heavy"},
	]


func first_step() -> int:
	return 3 if claim_time > 0.0 else super()


func foreseen() -> Array[StringName]:
	return [&"_chase", &"raid", &"leap_target", &"leap_speed"]


func foresee_e() -> void:
	var foe := quarry()
	if foe == null:
		return
	raid = {"chain": 0, "foe": foe, "left": raid_hits(foe), "time": 0.0, "turn": atan2(foe.position.x - position.x, foe.position.z - position.z)}
	_aim_raid(foe)
	_enter(State.LEAP)


## 강제 집행의 다음 자리까지 앞서 본다. 되돌릴 수 있게 기록은 복사해서 고친다
func foresee_leap(delta: float) -> void:
	super(delta)
	if raid.is_empty() or not is_instance_valid(raid["foe"]):
		return
	raid = raid.duplicate()
	raid["time"] += delta
	if raid["time"] < RAID_BEAT - Balance.EPS:
		return
	raid["time"] = 0.0
	raid["left"] -= 1
	if raid["left"] <= 0:
		raid = {}
		_enter(State.LEAP_RECOVER)
		return
	raid["turn"] += 2.4
	_aim_raid(raid["foe"])


func _lock_on() -> void:
	_chase = 0.0
	var best: Enemy = null
	var least := HUNT
	for enemy in foes_in(position, HUNT):
		var gap := Shapes.flat_distance(position, enemy.position) - enemy.radius
		if gap < least and facing.angle_to(Shapes.flat_dir(position, enemy.position, facing)) <= deg_to_rad(HUNT_ANGLE):
			least = gap
			best = enemy
	if best == null:
		return
	facing = Shapes.flat_dir(position, best.position, facing)
	_chase = clampf(least - radius - 1.0, 0.0, 1.5)


func swing_sound() -> String:
	return "swing_fist_big" if attack_step == 3 else "swing_fist"


func _show_swing(data: Dictionary) -> void:
	var heavy := attack_step == 3
	# 오른손, 왼손을 번갈아 내지르고 세 번째는 큰 주먹을 꽂는다. 때리는 범위(attacks)는 그대로다
	var hand := -1.0 if attack_step == 2 else 1.0
	var side := facing.cross(Vector3.UP) * (0.0 if heavy else 0.24 * hand)
	var reach := _m("attack_range", data["range"])
	var wide := reach * sin(deg_to_rad(_m("attack_angle", data["angle"])) * 0.5)
	# 맞을 상대가 있으면 그 앞면에서 멈춘다
	var stop := reach
	for enemy in foes_in(position, reach):
		if facing.angle_to(Shapes.flat_dir(position, enemy.position, facing)) < deg_to_rad(40.0):
			stop = minf(stop, maxf(Shapes.flat_distance(position, enemy.position) - enemy.radius * 0.5, 1.1))
	game.feedback.fist(position + side, facing, stop, wide * (0.9 if heavy else 0.6), hand, heavy, tone())


func _start(action: StringName) -> void:
	if action == &"attack" and claim_time > 0.0:
		_claiming = true
		if is_instance_valid(claim_from) and not claim_from.dead:
			game.input.cursor = claim_from.position
			game.input.lift = Vector3.ZERO
	super(action)


func _strike_began(data: Dictionary) -> void:
	super(data)
	if not _claiming:
		return
	_claiming = false
	claim_time = 0.0
	perfect()
	var target: Enemy = claim_from if is_instance_valid(claim_from) and not claim_from.dead else nearest_foe(position, 5.0)
	if target != null:
		add_debt(target, maxf(claim_amount, 10.0) * _m("claim_rate", 2.0))


func landed_hit(hit: Combat.Hit, enemy: Enemy, dealt: float) -> void:
	if hit.tags.has("status") or hit.tags.has("e") or dealt <= 0.0:
		return
	if hit.tags.has("attack") and not enemy.dead and not enemy.immovable and enemy.armor <= 0.0:
		var shove := _m("knockback", SHOVE) * (1.6 if hit.tags.has("step3") else 1.0)
		if shove > enemy.pushed():
			enemy.push(facing, shove)
	var rate := _m("debt_rate", DEBT_RATE)
	if hit.tags.has("effect"):
		rate *= 0.4
	if not enemy.dead:
		add_debt(enemy, dealt * rate)
	else:
		_pass_on(enemy)


## 공동 명의: 동료가 때린 것도 조금은 외상으로 달린다
func mate_landed(_hit: Combat.Hit, enemy: Enemy, dealt: float) -> void:
	if has("sirius_joint") and not enemy.dead:
		add_debt(enemy, dealt * 0.15)


## 못 받은 외상은 옆 사람에게 넘어간다
func _pass_on(enemy: Enemy) -> void:
	if not has("sirius_heir") or debt_of(enemy) <= 0.0:
		return
	var heir := nearest_foe(enemy.position, 6.0, [enemy])
	if heir != null:
		add_debt(heir, debt_of(enemy))
		game.feedback.line(enemy.position, heir.position, Color(1.0, 0.8, 0.3), "cord")


func add_debt(enemy: Enemy, amount: float) -> void:
	var mark: Dictionary = enemy.marks.get_or_add("bill", {"sum": 0.0})
	mark["sum"] = minf(mark["sum"] + amount, _m("debt_cap", DEBT_MAX))


func debt_of(enemy: Enemy) -> float:
	return enemy.marks.get("bill", {}).get("sum", 0.0)


# --- 우클릭: 받아치기 ---

func guard_speed() -> float:
	return 2.8


## 막을 수 없는 공격도 받아치지만, 절반은 맞는다
func _stops(_hit: Combat.Hit) -> bool:
	return true


func _block(hit: Combat.Hit) -> Dictionary:
	if not hit.tags.has("unblockable"):
		return super(hit)
	var lost := hit.amount * ENDURE
	var absorbed := minf(over, lost)
	over -= absorbed
	hp = maxf(hp - (lost - absorbed), 0.0)
	game.stats["taken"] += lost
	_check_death()
	return {"result": "blocked", "dealt": lost}


func _blocked(hit: Combat.Hit) -> void:
	claim_time = timing(CLAIM)
	claim_amount = hit.amount
	claim_from = hit.attacker as Enemy
	var wide := has("sirius_fine")
	var reach := 3.8 if wide else 2.6
	game.feedback.thrust(position, facing, 2.6, 1.6, tone())
	game.feedback.bloom("splash", position, reach, Color(1.0, 0.8, 0.3))
	blast(position, reach, _m("punch", PUNCH) + (12.0 if wide else 0.0), "heavy", ["magic"])
	if claim_from != null and not claim_from.dead:
		add_debt(claim_from, hit.amount)
	if has("sirius_plate"):
		set_boon("sirius_plate", [{"stat": "damage_taken", "mul": 0.7}], 4.0)


# --- Q: 방문 수금 ---

func _fire_q() -> void:
	q_cooldown = _m("throw_cooldown", 5.5)
	_grabbed = null
	game.sfx.play("swish")
	game.event("throw", {"pos": position, "dir": facing})
	leap_to(position + facing * _m("throw_range", RUSH), 14.0, 22.0)


func _grazed(enemy: Enemy) -> void:
	if _grabbed != null or enemy.dead:
		return
	if enemy.immovable or enemy.armor > 0.0 or enemy.is_boss:
		# 붙잡을 수 없으면 그 자리에서 후려친다
		add_debt(enemy, 22.0)
		if state == State.LEAP:
			game.combat.apply(enemy, _m("slam_hit", 20.0), "heavy", position, self, ["q", "slam"])
			leap_target = position
		return
	_grabbed = enemy
	enemy.cancel_attack(0.6)
	leap_target = position


func _landed(_blocker: Enemy) -> void:
	out_time = _m("hover_time", 3.0)
	if _grabbed == null or not is_instance_valid(_grabbed) or _grabbed.dead:
		_grabbed = null
		return
	_face_cursor()
	_grabbed.stun = maxf(_grabbed.stun, 0.9)
	_tossed.append({"enemy": _grabbed, "dir": facing, "left": _m("toss_range", TOSS), "hit": [_grabbed]})
	game.sfx.play("throw")
	_grabbed = null


func is_out() -> bool:
	return out_time > 0.0


func away_point() -> Vector3:
	return _tossed[0]["enemy"].position if not _tossed.is_empty() and is_instance_valid(_tossed[0]["enemy"]) else position


func _tick_tossed(delta: float) -> void:
	for item: Dictionary in _tossed.duplicate():
		var enemy: Variant = item["enemy"]
		if not is_instance_valid(enemy) or enemy.dead:
			_tossed.erase(item)
			continue
		var step := minf(TOSS_SPEED * delta, item["left"])
		var want: Vector3 = enemy.position + item["dir"] * step
		var got := Shapes.clamp_room(want, enemy.radius)
		var wall := Shapes.flat_distance(want, got) > 0.03
		enemy.position = got
		item["left"] -= step
		for other: Enemy in foes_in(got, enemy.radius + 0.4):
			if item["hit"].has(other):
				continue
			item["hit"].append(other)
			game.combat.apply(other, _m("toss_damage", 26.0), "heavy", got - item["dir"], self, ["q", "throw"])
			if has("sirius_group") and not other.dead:
				other.stun = maxf(other.stun, 1.0)
		if wall or item["left"] <= Balance.EPS:
			_tossed.erase(item)
			game.combat.apply(enemy, _m("toss_damage", 26.0) * (1.6 if wall else 1.0), "heavy", got - item["dir"], self, ["q", "throw"])
			game.event("catch", {"pos": got})
			if has("sirius_crash"):
				blast(got, 3.0, 24.0, "shock", ["q", "throw"])


# --- E: 강제 집행 ---

func e_area() -> bool:
	return false


func e_over() -> float:
	return 14.0


## 집행할 적: 닿는 곳에서 커서에 가장 가까운 적
func quarry() -> Enemy:
	var best: Enemy = null
	for enemy in foes_in(position, RAID_REACH):
		if best == null or Shapes.flat_distance(game.input.point, enemy.position) < Shapes.flat_distance(game.input.point, best.position):
			best = enemy
	return best


func raid_hits(enemy: Enemy) -> int:
	return RAID_HITS + int(debt_of(enemy) / RAID_DEBT) + (2 if has("sirius_keep") else 0)


func _can_start(action: StringName) -> bool:
	return super(action) and (action != &"skill_e" or quarry() != null)


func _fire_e() -> void:
	var foe := quarry()
	if foe == null:
		# 준비하는 사이에 고를 적이 사라졌다
		e_cooldown = 1.0
		return
	game.sfx.play("shock")
	game.feedback.bloom("petals", position, 2.4, Color(1.0, 0.82, 0.25), [], 0.6)
	raid = {"chain": 0}
	hit_list.clear()
	knock_time = 0.0
	_charge_at(foe)
	_enter(State.LEAP)


func _charge_at(foe: Enemy) -> void:
	raid.merge({"foe": foe, "left": raid_hits(foe), "time": 0.0, "turn": atan2(foe.position.x - position.x, foe.position.z - position.z)}, true)
	game.feedback.line(position, foe.position, Color(1.0, 0.82, 0.3), "cord")
	_aim_raid(foe)


## 적을 사이에 두고 반대편으로 달려갈 자리를 잡는다
func _aim_raid(foe: Enemy) -> void:
	raid["from"] = position
	var out := Vector3(sin(raid["turn"]), 0, cos(raid["turn"]))
	leap_target = Vector3(foe.position.x, 0, foe.position.z) + out * (foe.radius + 1.8)
	leap_speed = Shapes.flat_distance(position, leap_target) / RAID_BEAT + 1.0
	facing = Shapes.flat_dir(position, foe.position, facing)


## 집행하는 동안에는 무엇에도 다치지 않는다
func receive(hit: Combat.Hit) -> Dictionary:
	return {"result": "ignored", "dealt": 0.0} if not raid.is_empty() else super(hit)


func _leap(delta: float) -> void:
	if raid.is_empty():
		super(delta)
		return
	var foe: Variant = raid["foe"]
	if not is_instance_valid(foe) or foe.dead or not foe.targetable:
		_raid_over(is_instance_valid(foe) and foe.dead)
		return
	position = Arena.clamp_air(position.move_toward(leap_target, leap_speed * delta), radius, true)
	raid["time"] += delta
	if raid["time"] < RAID_BEAT - Balance.EPS:
		return
	raid["time"] = 0.0
	raid["left"] -= 1
	var last: bool = raid["left"] <= 0
	_cut(foe, raid["from"], last)
	if foe.dead:
		_repaid(foe)
	elif last:
		_raid_over(false)
	else:
		raid["turn"] += 2.4
		_aim_raid(foe)


## 가로지르는 한 번. 길목의 다른 적도 조금 다친다
func _cut(foe: Enemy, from: Vector3, last: bool) -> void:
	var tint := Color(1.0, 0.82, 0.3)
	var amount := RAID_LAST if last else RAID_HIT
	game.feedback.along("streak", from, position, 1.1 if last else 0.7, tint, [], 0.3)
	game.feedback.spark(foe.position, tint)
	for other: Enemy in game.enemies.duplicate():
		if other == foe or other.dead or not other.targetable:
			continue
		var near := Geometry3D.get_closest_point_to_segment(other.position, from, position)
		if Shapes.flat_distance(near, other.position) <= _m("e_radius", 0.9) + other.radius:
			game.combat.apply(other, amount * RAID_GRAZE, "slash", from, self, ["e"])
	if not foe.immovable and foe.armor <= 0.0:
		foe.stun = maxf(foe.stun, 0.3)
	if last:
		game.feedback.shockwave(foe.position, 2.6, tint)
		game.feedback.shake(0.3, 0.25)
	game.combat.apply(foe, amount, "heavy" if last else "slash", from, self, ["e"])
	# 멈추지 않고 이어 달린다. 묵직한 멈춤은 마지막 한 번만
	if not last:
		hitstop = 0.0


## 채무 상환: 집행하던 적이 쓰러졌다
func _repaid(foe: Enemy) -> void:
	say("채무 상환!", Color(1.0, 0.85, 0.35))
	game.sfx.play("catch")
	game.feedback.fall(foe.position, Color(1.0, 0.85, 0.35))
	repair(REPAIR)
	_pass_on(foe)
	raid["paid"] = true
	var heir := nearest_foe(position, RAID_REACH, [foe]) if has("sirius_early") and raid["chain"] < RAID_CHAIN else null
	if heir == null:
		_raid_over(true)
		return
	raid["chain"] += 1
	_charge_at(heir)


func _raid_over(paid: bool) -> void:
	paid = paid or raid.get("paid", false)
	var foe: Variant = raid["foe"]
	if is_instance_valid(foe) and not foe.dead and raid["left"] <= 0 and foe.marks.has("bill"):
		foe.marks["bill"]["sum"] *= _m("collect_keep", 0.0)
	raid = {}
	position = Shapes.clamp_room(position, radius)
	invuln = maxf(invuln, 0.4)
	_enter(State.LEAP_RECOVER)
	_spend_e(3.0)
	if paid:
		e_cooldown = 0.0
	if has("sirius_dividend"):
		for mate in mates():
			for_mate(mate, func() -> void:
				mate.gain_over(5.0)
				if paid:
					mate.heal(2.0))
			hand_over(mate, "배당금")


func pose() -> Array:
	if raid.is_empty():
		return super()
	var action: String = "smash" if raid["left"] <= 1 else ["slash_a", "slash_b"][int(raid["left"]) % 2]
	return [action, maxi(DotActor.frames(sheet(), action) - 3, 1)]


func _build() -> void:
	super()
	_aim = Shapes.sector(1.0, 360.0, Color(1.0, 0.8, 0.3, 0.8), 0.86)
	_aim.top_level = true
	_aim.visible = false
	add_child(_aim)


func _show_quarry() -> void:
	var foe: Enemy = null
	if game.phase == Game.Phase.FIGHT and not dead and e_cooldown <= 0.0 and raid.is_empty() and game.seat_of(self) == game.me:
		foe = quarry()
	_aim.visible = foe != null
	if foe != null:
		_aim.global_position = Vector3(foe.position.x, 0.04, foe.position.z)
		_aim.scale = Vector3.ONE * (foe.radius + 0.35)


func _tick_own(delta: float) -> void:
	_show_quarry()
	claim_time = maxf(claim_time - delta, 0.0)
	out_time = maxf(out_time - delta, 0.0)


func _tick_props(delta: float) -> void:
	_tick_tossed(delta)
	for enemy: Enemy in game.enemies:
		if enemy.marks.has("bill"):
			enemy.marks["bill"]["sum"] = minf(enemy.marks["bill"]["sum"] * (1.0 + _m("interest", INTEREST) * delta), _m("debt_cap", DEBT_MAX))


# --- 화면 ---

func mark_of(enemy: Enemy) -> String:
	var owed := debt_of(enemy)
	return "외상 %d" % roundi(owed) if owed >= 1.0 else ""


func slots() -> Array[Dictionary]:
	var out := super()
	out[0].merge({"name": "독촉", "bright": claim_time > 0.0}, true)
	out[1]["name"] = "받아치기"
	out[2]["name"] = "방문 수금"
	out[3]["name"] = "강제 집행"
	return out


func gauge() -> Dictionary:
	var foe: Enemy = quarry() if raid.is_empty() else null
	var hits: int = raid["left"] if not raid.is_empty() else raid_hits(foe) if foe != null else 0
	var most := float(RAID_HITS + int(_m("debt_cap", DEBT_MAX) / RAID_DEBT))
	return {"value": float(hits), "max": most, "color": Color(1.0, 0.78, 0.3), "text": "강제 집행  %d번" % hits if hits > 0 else "집행할 적이 없음"}


func guide() -> Array[String]:
	return ["좌클릭  독촉 (가까운 적을 쫓아가 때립니다. 때릴수록 외상이 쌓입니다)", "우클릭  받아치기 (금빛 고리가 조여 올 때 누르면 공격을 흘리고 되받아칩니다)", "Q  달려가 붙잡아 던지기", "E  강제 집행 (한 명을 골라 쌓인 외상만큼 여러 번 때립니다)"]
