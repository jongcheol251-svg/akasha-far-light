class_name Boden
extends Hero
## 보든: 쏘면 의혹이 붙고, 드론을 남기고 물러나며 적들을 카메라에 포착하고, 생방송으로 결론을 터뜨린다. 화제가 되면 시청자가 후원한다.
## 기획: studio/design/boden.md. 자막과 채팅 글은 scripts/data/boden_lines.gd

const MAGAZINE := 24.0
const RELOAD := 1.0
## 방패 없이 스스로 갈아 끼우는 시간
const SLOW_RELOAD := 1.9
const RANGE := 10.0
const DOUBT_HITS := 6
const DOUBT_MAX := 3
const DOUBT_TIME := 9.0
const RIDE := 5.0
## 현장 중계: 드론이 남은 자리에 터지는 원, 피해, 드론이 뜨고 나서 터지기까지
const SHOT_RADIUS := 3.6
const SHOT_DAMAGE := 24.0
const SHOT_WAIT := 0.14
const LINKS := 5
const LINK_TIME := 6.0
const SHARE := 0.25
const SHARE_HOT := 0.4
const E_RADIUS := 7.0
const E_DAMAGE := 34.0
const E_DOUBT := 24.0
## 편집점: 재장전 막대에서 밝은 칸
const CUT := [0.55, 0.78]

## 화제성이 이만큼이면 '술렁', '실시간 1위'
const WARM := 40.0
const HOT := 80.0
## 후원이 들어오는 간격(초): 술렁일 때, 실시간 1위일 때
const TIP_WARM := 9.0
const TIP_HOT := 6.5
## 처음의 시청자, 전투를 잘 마쳤을 때 느는 수, 후원이 가장 커지는 시청자 수
const VIEWERS := 37
const VIEWS := {"perfect": 60, "close": 45}
const FAMOUS := 900.0

## 설정: 채팅창
static var chat_on: bool = true

var ammo: float = MAGAZINE
var reload: float = 0.0
var heat: float = 0.0
var last_skill: String = ""
var idle: float = 0.0
var sharp: int = 0
var second_ride: float = 0.0
var links: Dictionary = {}
var lines := BodenLines.new()
var _shot_count: int = 0
var _again_left: float = 0.0
var _threads: Array[MeshInstance3D] = []
var _drone: Node3D
## 터지기를 기다리는 촬영: {at, left}. 없으면 비어 있다
var _filming: Dictionary = {}
var _tip: float = 0.0
## 드론이 찍은 자리에 잠깐 떠 있는다(보이기만 한다)
var _perch: Vector3 = Vector3.ZERO
var _perch_time: float = 0.0


func color() -> Color:
	return Color(0.75, 0.6, 0.35)


func _build() -> void:
	_drone = Node3D.new()
	_drone.add_child(Shapes.box(Vector3(0.5, 0.16, 0.4), Color(0.9, 0.92, 0.95)))
	for side: float in [-1.0, 1.0]:
		_drone.add_child(Shapes.box(Vector3(0.5, 0.05, 0.14), Color(0.4, 0.9, 1.0), Vector3(side * 0.45, 0.12, 0)))
	var eye := Shapes.sphere(0.1, Color(1.0, 0.2, 0.2), Vector3(0, -0.02, 0.22))
	_drone.add_child(eye)
	_drone.top_level = true
	add_child(_drone)


func _reset_own() -> void:
	ammo = magazine()
	reload = 0.0
	heat = 0.0
	last_skill = ""
	idle = 0.0
	sharp = 0
	second_ride = 0.0
	_shot_count = 0
	_filming = {}
	_tip = 0.0
	_cut_all()


func ready_for_fight() -> void:
	super()
	_reset_own()


func _carry() -> Array[StringName]:
	return [&"heat"]


# --- 좌클릭: 집요한 취재 ---

func magazine() -> float:
	return _m("magazine", MAGAZINE)


func attacks() -> Array:
	return [{"windup": 0.015, "active": 0.02, "recovery": 0.085 * _m("fire_gap", 1.0), "damage": 5.6, "range": RANGE, "angle": 6.0, "step": 0.0, "kind": "shot"}]


func attack_speed() -> float:
	return 4.0


func _may_attack() -> bool:
	return ammo >= 1.0


func swing_sound() -> String:
	return ""


func _show_swing(_data: Dictionary) -> void:
	pass


func _strike_began(data: Dictionary) -> void:
	_fire_bullet(data["damage"])


func _strike(_data: Dictionary) -> void:
	pass


func _fire_bullet(damage: float) -> void:
	ammo -= 1.0
	_shot_count += 1
	reload = 0.0
	game.sfx.play("gun")
	var tags: Array = ["attack", "step1"]
	# 몇 발에 한 번만 유물을 부른다
	if _shot_count % 4 != 0 and not has("boden_probe"):
		tags.append("light")
	var extra := 1 if sharp > 0 else 0
	sharp = maxi(sharp - 1, 0)
	if has("boden_last") and ammo < 6.0:
		extra += 1
	var spread := deg_to_rad(sin(_shot_count * 2.4) * 2.2)
	shoot(position + facing * 0.5, facing.rotated(Vector3.UP, spread), {"speed": 34.0, "range": _m("attack_range", RANGE), "size": 0.16, "damage": damage, "kind": "shot", "tags": tags,
		"color": Color(1.0, 0.85, 0.4), "hit": _interview.bind(1 + extra)})


## 맞을 때마다 취재가 쌓이고, 여섯 번이면 의혹이 하나 붙는다
func _interview(enemy: Enemy, weight: int) -> void:
	_used("attack")
	var mark: Dictionary = enemy.marks.get_or_add("doubt", {"count": 0, "hits": 0, "time": 0.0})
	mark["time"] = DOUBT_TIME
	mark["hits"] += DOUBT_HITS if has("boden_probe") else weight
	if mark["count"] >= DOUBT_MAX and has("boden_spread") and mark["hits"] >= DOUBT_HITS:
		mark["hits"] = 0
		var other := nearest_foe(enemy.position, 5.0, [enemy])
		if other != null:
			add_doubt(other)
			game.feedback.line(enemy.position, other.position, Color(1.0, 0.85, 0.3), "cord")
	elif mark["hits"] >= DOUBT_HITS:
		mark["hits"] = 0
		add_doubt(enemy)


func add_doubt(enemy: Enemy, amount: int = 1) -> void:
	if enemy.dead:
		return
	var mark: Dictionary = enemy.marks.get_or_add("doubt", {"count": 0, "hits": 0, "time": 0.0})
	mark["time"] = DOUBT_TIME
	var before: int = mark["count"]
	mark["count"] = mini(before + amount, DOUBT_MAX)
	if mark["count"] == DOUBT_MAX:
		enemy.tell = 0.85
		if before < DOUBT_MAX:
			Status.add(game, enemy, "marked", 0.0)
			lines.say("doubt")


## 합동 취재: 이미 의혹이 붙은 적이면 동료의 타격도 취재로 친다
func mate_landed(_hit: Combat.Hit, enemy: Enemy, _dealt: float) -> void:
	if not has("boden_joint") or enemy.dead or doubts(enemy) <= 0:
		return
	var mark: Dictionary = enemy.marks["doubt"]
	mark["time"] = DOUBT_TIME
	mark["hits"] += 1
	if mark["hits"] >= DOUBT_HITS and mark["count"] < DOUBT_MAX:
		mark["hits"] = 0
		add_doubt(enemy)


func doubts(enemy: Enemy) -> int:
	return enemy.marks.get("doubt", {}).get("count", 0)


# --- 우클릭: 노코멘트 ---

func guard_speed() -> float:
	return 3.4 if has("boden_door") else Balance.BLOCK_MOVE_SPEED


func _reload_time() -> float:
	return _m("reload_time", RELOAD) * (0.8 if heat >= WARM else 1.0)


func clock() -> Array:
	return [reload if state == State.GUARD_HOLD else 0.0, cut_window()[0]]


func foreseen() -> Array[StringName]:
	return [&"reload"]


func foresee(delta: float) -> void:
	_run_reload(delta)
	reload = minf(reload, 0.99)


func _tick_reload(delta: float) -> void:
	_run_reload(delta)
	if reload >= 1.0:
		_loaded()


func _run_reload(delta: float) -> void:
	if ammo >= magazine():
		reload = 0.0
		return
	var by_shield := state in [State.GUARD_WINDUP, State.GUARD_HOLD] and not has("boden_door")
	if by_shield:
		reload += delta / _reload_time()
	elif ammo < 1.0 or has("boden_door") and state == State.FREE and idle > 0.25:
		reload += delta / (SLOW_RELOAD * (0.7 if has("boden_door") else 1.0))
	elif state != State.GUARD_RECOVER:
		reload = 0.0


func _loaded() -> void:
	reload = 0.0
	ammo = magazine()
	game.sfx.play("catch")
	if has("boden_blur"):
		invuln = maxf(invuln, 0.5)


func cut_window() -> Array:
	var middle: float = (CUT[0] + CUT[1]) * 0.5
	var half := timing((CUT[1] - CUT[0]) * 0.5)
	return [middle - half, minf(middle + half, 0.97)]


## 편집점: 밝은 칸에서 우클릭을 놓으면 바로 장전된다
func _leave() -> void:
	if state == State.GUARD_HOLD and not game.input.is_held(&"guard") and reload > 0.0:
		var span := cut_window()
		if reload >= span[0] and reload <= span[1]:
			_loaded()
			sharp = 6
			add_heat(8.0)
			perfect()
	super()


func _blocked(hit: Combat.Hit) -> void:
	_used("guard")
	var foe := hit.attacker as Enemy
	if foe != null:
		add_doubt(foe)
	if has("boden_return") and hit.tags.has("projectile"):
		var back := foe if foe != null else nearest_foe(position)
		if back != null:
			shoot(position, Shapes.flat_dir(position, back.position, facing), {"speed": 26.0, "range": 16.0, "damage": 22.0, "kind": "slash", "tags": ["attack"], "color": Color(1.0, 0.4, 0.3), "homing": 240.0})


# --- Q: 현장 중계 ---

## 바라보던 쪽을 본 채 뒤로 물러나고, 서 있던 자리에는 드론이 남아 찍는다
func _fire_q() -> void:
	var dir := facing
	if second_ride <= 0.0:
		q_cooldown = _m("throw_cooldown", 5.5)
		second_ride = 2.5 if has("boden_twin") else 0.0
	else:
		second_ride = 0.0
	game.sfx.play("swish")
	game.event("throw", {"pos": position, "dir": dir})
	_shoot_now()
	_filming = {"at": position, "left": SHOT_WAIT}
	var from := position
	leap_to(position - dir * _m("throw_range", RIDE), 0.0, 19.0, false)
	facing = dir
	game.feedback.along("streak", from, leap_target, 0.9, Color(1.0, 0.75, 0.4))


## 드론 두 대: 짧은 시간 안에 한 번 더 쓸 수 있다
func q_ready() -> bool:
	return second_ride > 0.0 or super()


func _landed(_blocker: Enemy) -> void:
	pass


## 드론의 플래시: 원 안의 적을 때리고 카메라에 포착한다. 포착된 적은 서로의 피해를 나눠 받는다
func _shoot_now() -> void:
	if _filming.is_empty():
		return
	var at: Vector3 = _filming["at"]
	_filming = {}
	_perch = at
	_perch_time = 0.9
	var most := int(_m("link_max", LINKS))
	game.sfx.play("zap")
	game.feedback.shockwave(at, SHOT_RADIUS, Color(1.0, 0.95, 0.85))
	game.feedback.flash(at + Vector3(0, 1.4, 0), Color(1.0, 1.0, 0.95))
	game.feedback.bloom("petals", at, SHOT_RADIUS, Color(1.0, 0.97, 0.88))
	game.feedback.shake(0.16, 0.16)
	var count := 0
	for enemy in blast(at, SHOT_RADIUS, SHOT_DAMAGE, "slash", ["q"]):
		if enemy.dead or count >= most:
			continue
		links[enemy] = _m("link_time", _m("hover_time", LINK_TIME))
		add_doubt(enemy)
		count += 1
	_used("q")
	if count >= 3:
		add_heat(16.0)
	if count > 0:
		lines.say("link")


func is_out() -> bool:
	return not links.is_empty()


func away_point() -> Vector3:
	return Vector3(_drone.global_position.x, 0, _drone.global_position.z)


func _cut_all() -> void:
	links.clear()
	for thread in _threads:
		thread.queue_free()
	_threads.clear()


## 엮인 적은 서로가 받은 피해를 나눠 받는다. 나눠 받은 피해는 다시 실을 타지 않는다
func landed_hit(hit: Combat.Hit, enemy: Enemy, dealt: float) -> void:
	if enemy.dead and dealt > 0.0 and lines.rng.randf() < 0.3:
		lines.say("kill")
	if hit.tags.has("thread") or hit.tags.has("status") or dealt <= 0.0 or not links.has(enemy):
		return
	var share := dealt * _m("link_share", SHARE_HOT if heat >= HOT else SHARE)
	var others: Array = links.keys().filter(func(e: Variant) -> bool: return is_instance_valid(e) and e != enemy and not e.dead)
	# 혼자면 드론이 두 번째 연결 대상이 되어 되돌려 준다
	if others.is_empty():
		others = [enemy] if not enemy.dead else []
	for other: Enemy in others:
		game.combat.apply(other, share, "effect", enemy.position, null, ["status", "effect", "thread"])


# --- E: 긴급 생방송 ---

func e_over() -> float:
	return 25.0


func _fire_e() -> void:
	var hit: Array[Enemy] = []
	for enemy: Variant in links.keys():
		if is_instance_valid(enemy) and not enemy.dead:
			hit.append(enemy)
	var linked := hit.size()
	for enemy in foes_in(position, _m("e_radius", E_RADIUS)):
		if not hit.has(enemy):
			hit.append(enemy)
	lines.conclude(hit)
	game.sfx.play("shock")
	game.feedback.shake(0.35, 0.35)
	game.feedback.shockwave(position, _m("e_radius", E_RADIUS), tone())
	# 충격 결론: 호외가 사방으로 흩날린다
	game.feedback.bloom("petals", position, _m("e_radius", E_RADIUS), Color(1.0, 0.97, 0.88), [], 0.75)
	game.feedback.bloom("splash", position, 3.0, Color(1.0, 0.32, 0.25))
	var many := 1.0 + 0.2 * maxi(linked - 1, 0)
	var killed := 0
	for enemy in hit:
		var damage := (E_DAMAGE + _m("e_doubt", E_DOUBT) * doubts(enemy)) * many
		enemy.marks.erase("doubt")
		enemy.tell = 1.0
		game.combat.apply(enemy, damage, "shock", position, self, ["e"])
		if enemy.dead:
			killed += 1
		elif has("boden_fix"):
			game.combat.apply(enemy, damage * 0.5, "shock", position, self, ["e"])
		if not enemy.dead and enemy.tags.has("machine"):
			enemy.stun = maxf(enemy.stun, 1.2)
	hitstop = 0.1
	_used("e")
	if heat >= HOT:
		heat = WARM
	add_heat(10.0 * killed)
	_spend_e(_m("e_radius", E_RADIUS))
	if has("boden_part2") and hit.size() >= 3:
		e_cooldown *= 0.7
	if has("boden_cheer") and not hit.is_empty():
		for mate in mates():
			for_mate(mate, mate.set_boon.bind("boden_cheer", [{"stat": "attack_speed", "add": 0.06 * mini(hit.size(), 4) + 0.06}], 6.0))
			hand_over(mate, "시청자 응원 쇄도")


# --- 시청자와 후원 ---

## 이번 탐사 동안 모은 시청자. 판의 기록에 남아 구역을 옮겨도 이어진다
func viewers() -> int:
	return int(game.host.state.record.get("viewers", VIEWERS)) if game.host is RunDirector else VIEWERS


func own_gift(amount: int) -> void:
	if game.host is RunDirector:
		game.host.state.record["viewers"] = viewers() + amount
		lines.gained(amount)


## 시청자가 많을수록 후원이 커진다(0~1)
func fame() -> float:
	return clampf(sqrt(maxf(viewers() - VIEWERS, 0.0) / FAMOUS), 0.0, 1.0)


func fight_over(feat: String, boss: bool) -> void:
	var more: int = VIEWS.get(feat, 0) * (2 if boss else 1)
	if more <= 0:
		return
	var record: Dictionary = game.host.state.record
	record["viewers"] = viewers() + more
	lines.gained(more)
	lines.say("end")


## 화제가 되는 동안 후원이 들어온다. 싸우지 않고 버티면 들어오지 않는다
func _tick_tips(delta: float) -> void:
	if heat < WARM or idle > 3.0 or game.phase != Game.Phase.FIGHT or game.enemies.is_empty() or not game.host is RunDirector:
		return
	_tip += delta / (TIP_HOT if heat >= HOT else TIP_WARM)
	if _tip >= 1.0:
		_tip -= 1.0
		_donate()


## 크레딧은 언제나. 실시간 1위면 지원 게이지, 회복 구슬, 공격력 가운데 하나를 더 받는다
func _donate() -> void:
	var run := game.host as RunDirector
	var credits := roundi(2.0 + 4.0 * fame())
	run.state.credits += credits
	if game.seat == game.me:
		run.coins.append({"pos": position, "amount": credits, "left": RunDirector.COIN_TIME})
	var gifts: PackedStringArray = ["크레딧 %d" % credits]
	if heat >= HOT:
		var pool := ["orb", "power"]
		if run.can_call():
			pool.append("call")
		match pool[game.fight_rng.randi_range(0, pool.size() - 1)]:
			"call":
				run._charge(0.2 + 0.2 * fame())
				gifts.append("지원 게이지")
			"orb":
				var amount := 4.0 + 4.0 * fame()
				var way := Vector3.BACK.rotated(Vector3.UP, game.fight_rng.randf() * TAU)
				drop_treat(position + way * 2.4, Color(0.5, 1.0, 0.6), 10.0, func(who: Hero) -> void: who.heal(amount), false)
				gifts.append("회복 구슬")
			"power":
				var add := 0.12 + 0.12 * fame()
				set_boon("boden_tip", [{"stat": "damage", "add": add}], 6.0)
				gifts.append("공격력 +%d%%" % roundi(add * 100.0))
	lines.donate(gifts)
	if game.seat == game.me:
		game.sfx.play("bell")


# --- 화제성 ---

func add_heat(amount: float) -> void:
	heat = clampf(heat + amount * _m("heat_gain", 1.0), 0.0, 100.0)


## 직전과 다른 기술로 맞히면 크게 오르고, 같은 기술만 쓰면 조금만 오른다
func _used(skill: String) -> void:
	idle = 0.0
	if skill != last_skill:
		if last_skill != "":
			add_heat(7.0)
		last_skill = skill
	else:
		add_heat(0.25)


func _evaded(_hit: Combat.Hit) -> void:
	if idle > 0.0:
		add_heat(4.0)
		lines.say("dodge")


func _was_hurt(_hit: Combat.Hit, _dealt: float) -> void:
	lines.say("low" if hp < max_hp() * 0.3 else "hurt")
	if has("boden_noise"):
		add_heat(12.0)


func _m(stat: String, base: float) -> float:
	var out := super(stat, base)
	return out * 1.1 if stat == "move_speed" and game.phase == Game.Phase.FIGHT and heat >= WARM else out


func _tick_own(delta: float) -> void:
	idle += delta
	second_ride = maxf(second_ride - delta, 0.0)
	if idle > 3.0 and heat > 0.0 and game.phase == Game.Phase.FIGHT:
		heat = maxf(heat - 4.0 * delta * _m("heat_gain", 1.0), 0.0)
		lines.say("idle")
	_tick_tips(delta)
	_tick_reload(delta)
	_cue(clock()[0], clock()[1])
	if has("boden_peek") and is_blocking() and ammo >= 1.0 and game.input.is_held(&"attack"):
		_again_left -= delta
		if _again_left <= 0.0:
			_again_left = 0.24
			var kept := reload
			_fire_bullet(5.6)
			reload = kept


func _tick_props(delta: float) -> void:
	_tick_treats(delta)
	lines.base = viewers()
	lines.tick(delta, game)
	if not _filming.is_empty():
		_filming["left"] -= delta
		if _filming["left"] <= 0.0:
			_shoot_now()
	for enemy: Enemy in game.enemies:
		if not enemy.marks.has("doubt"):
			continue
		var mark: Dictionary = enemy.marks["doubt"]
		mark["time"] -= delta
		if mark["time"] <= 0.0:
			enemy.marks.erase("doubt")
			enemy.tell = 1.0
	for enemy: Variant in links.keys():
		if not is_instance_valid(enemy) or enemy.dead:
			links.erase(enemy)
			continue
		links[enemy] -= delta
		if links[enemy] <= 0.0:
			links.erase(enemy)
	_draw_threads()
	var goal := position + Vector3(0, 2.3, 0) - facing * 0.8
	_perch_time = maxf(_perch_time - delta, 0.0)
	if not _filming.is_empty() or _perch_time > 0.0:
		goal = (Vector3(_filming["at"]) if not _filming.is_empty() else _perch) + Vector3(0, 1.9, 0)
	elif not links.is_empty():
		var middle := Vector3.ZERO
		for enemy: Enemy in links:
			middle += enemy.position / links.size()
		goal = middle + Vector3(0, 2.6, 0)
	_drone.global_position = _drone.global_position.lerp(goal, minf(delta * 7.0, 1.0)) if _drone.global_position.distance_to(goal) < 15.0 else goal
	_drone.rotation.y = Shapes.yaw(facing)


## 빨간 실: 드론에서 엮인 적들로
func _draw_threads() -> void:
	while _threads.size() > links.size():
		_threads.pop_back().queue_free()
	while _threads.size() < links.size():
		var mesh := BoxMesh.new()
		mesh.size = Vector3(0.05, 0.05, 1.0)
		var node := Shapes.instance(mesh, Shapes.material(Color(1.0, 0.2, 0.2, 0.75), true))
		node.top_level = true
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
		_threads.append(node)
	var i := 0
	for enemy: Enemy in links:
		var from := _drone.global_position
		var to := enemy.position + Vector3(0, 0.9, 0)
		var node := _threads[i]
		node.global_position = (from + to) * 0.5
		if from.distance_to(to) > 0.05:
			node.look_at(to, Vector3.UP if absf((to - from).normalized().y) < 0.99 else Vector3.RIGHT)
		node.scale = Vector3(1, 1, maxf(from.distance_to(to), 0.05))
		i += 1


# --- 화면 ---

func mark_of(enemy: Enemy) -> String:
	return "?".repeat(doubts(enemy))


func slots() -> Array[Dictionary]:
	var out := super()
	out[0].merge({"name": "집요한 취재", "sub": "%d" % int(ammo), "off": ammo < 1.0}, true)
	out[1]["name"] = "노코멘트"
	out[2].merge({"name": "현장 중계", "bright": second_ride > 0.0, "active": is_out()}, true)
	if second_ride > 0.0:
		out[2]["left"] = 0.0
	out[3]["name"] = "긴급 생방송"
	return out


## 발밑의 탄창과 재장전 막대
func near() -> Array[Dictionary]:
	if reload <= 0.0:
		return [{"bar": ammo / magazine(), "color": Color(1.0, 0.85, 0.45), "text": ""}] if ammo < magazine() else []
	var out: Dictionary = {"bar": reload, "color": Color(0.95, 0.85, 0.6), "text": "재장전"}
	if state in [State.GUARD_WINDUP, State.GUARD_HOLD]:
		out.merge({"window": cut_window(), "text": "밝은 칸에서 우클릭 놓기"}, true)
	return [out]


func gauge() -> Dictionary:
	var title := "실시간 1위" if heat >= HOT else ("술렁" if heat >= WARM else "썰렁")
	return {"value": heat, "max": 100.0, "color": Color(1.0, 0.45, 0.35), "text": "화제성 · %s   시청자 %d명" % [title, viewers()], "marks": [WARM, HOT]}


func guide() -> Array[String]:
	return ["좌클릭  취재 (맞히면 의혹이 쌓입니다)", "우클릭  막으면서 재장전", "Q  뒤로 물러나고, 서 있던 자리에 남은 드론이 적을 때리고 포착", "E  긴급 생방송 (의혹을 터뜨립니다)"]


func draw_extra(hud: Hud, size: Vector2) -> void:
	if not game.host is Home:
		var run := game.host as RunDirector
		lines.draw(hud, size, chat_on, run.busy[0].end.y if run != null and not run.busy.is_empty() else 0.0)


func pose() -> Array:
	if state == State.LEAP:
		return ["leap", 0]
	return super()
