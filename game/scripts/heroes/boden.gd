class_name Boden
extends Hero
## 보든: 쏘면 의혹이 붙고, 드론을 타고 지나가며 적들을 빨간 실로 엮고, 생방송으로 결론을 터뜨린다.
## 기획: studio/design/boden.md. 자막과 채팅 글은 scripts/data/boden_lines.gd

const MAGAZINE := 24.0
const RELOAD := 1.0
## 방패 없이 스스로 갈아 끼우는 시간
const SLOW_RELOAD := 1.9
const RANGE := 10.0
const DOUBT_HITS := 6
const DOUBT_MAX := 3
const DOUBT_TIME := 9.0
const RIDE := 6.0
const LINKS := 5
const LINK_TIME := 6.0
const SHARE := 0.25
const SHARE_HOT := 0.4
const E_RADIUS := 7.0
const E_DAMAGE := 34.0
const E_DOUBT := 24.0
## 편집점: 재장전 막대에서 밝은 칸
const CUT := [0.55, 0.78]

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
var _riding: Array[Enemy] = []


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
	_riding.clear()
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


func doubts(enemy: Enemy) -> int:
	return enemy.marks.get("doubt", {}).get("count", 0)


# --- 우클릭: 노코멘트 ---

func guard_speed() -> float:
	return 3.4 if has("boden_door") else Balance.BLOCK_MOVE_SPEED


func _reload_time() -> float:
	return _m("reload_time", RELOAD) * (0.8 if heat >= 40.0 else 1.0)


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


# --- Q: 현장 연결 ---

func _fire_q() -> void:
	var dir := facing
	_riding.clear()
	if second_ride <= 0.0:
		q_cooldown = _m("throw_cooldown", 5.5)
		second_ride = 2.5 if has("boden_twin") else 0.0
	else:
		second_ride = 0.0
	game.sfx.play("swish")
	game.event("throw", {"pos": position, "dir": dir})
	leap_to(position + dir * _m("throw_range", RIDE), 9.0, 19.0)


## 드론 두 대: 짧은 시간 안에 한 번 더 탈 수 있다
func q_ready() -> bool:
	return second_ride > 0.0 or super()


func _grazed(enemy: Enemy) -> void:
	_riding.append(enemy)


## 현장 연결: 드론이 지나간 하늘길과, 흘러내린 빨간 실
func _show_rush(from: Vector3, to: Vector3, width: float) -> void:
	game.feedback.along("streak", from, to, width, Color(1.0, 0.75, 0.4))
	game.feedback.line(from, to, Color(1.0, 0.25, 0.25), "cord")
	game.feedback.bloom("petals", to, 1.8, Color(1.0, 0.97, 0.88))


func _landed(_blocker: Enemy) -> void:
	# 스친 적이 적으면 가까운 적까지 실을 던진다
	_riding = _riding.filter(func(e: Variant) -> bool: return is_instance_valid(e) and not e.dead)
	var most := int(_m("link_max", LINKS))
	for i in range(_riding.size(), mini(3, most)):
		var other := nearest_foe(position, 4.5, _riding)
		if other == null:
			break
		_riding.append(other)
	var count := 0
	for enemy in _riding:
		if count >= most:
			continue
		links[enemy] = _m("link_time", _m("hover_time", LINK_TIME))
		add_doubt(enemy)
		count += 1
	_used("q")
	if count >= 3:
		add_heat(16.0)
	if count > 0:
		lines.say("link")
		game.sfx.play("zap")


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
	var share := dealt * _m("link_share", SHARE_HOT if heat >= 80.0 else SHARE)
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
	if heat >= 80.0:
		heat = 40.0
	add_heat(10.0 * killed)
	_spend_e(_m("e_radius", E_RADIUS))
	if has("boden_part2") and hit.size() >= 3:
		e_cooldown *= 0.7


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
	return out * 1.1 if stat == "move_speed" and game.phase == Game.Phase.FIGHT and heat >= 40.0 else out


func _tick_own(delta: float) -> void:
	idle += delta
	second_ride = maxf(second_ride - delta, 0.0)
	if idle > 3.0 and heat > 0.0 and game.phase == Game.Phase.FIGHT:
		heat = maxf(heat - 4.0 * delta * _m("heat_gain", 1.0), 0.0)
		lines.say("idle")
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
	lines.tick(delta, game)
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
	if state == State.LEAP:
		goal = position + Vector3(0, 1.9, 0)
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
	out[2].merge({"name": "현장 연결", "bright": second_ride > 0.0, "active": is_out()}, true)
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
	var title := "실시간 1위" if heat >= 80.0 else ("술렁" if heat >= 40.0 else "썰렁")
	return {"value": heat, "max": 100.0, "color": Color(1.0, 0.45, 0.35), "text": "화제성 · %s" % title, "marks": [40.0, 80.0]}


func guide() -> Array[String]:
	return ["좌클릭  취재 (맞히면 의혹이 쌓입니다)", "우클릭  막으면서 재장전", "Q  드론을 타고 지나가며 적을 실로 엮기", "E  긴급 생방송 (의혹을 터뜨립니다)"]


func draw_extra(hud: Hud, size: Vector2) -> void:
	if not game.host is Home:
		lines.draw(hud, size, chat_on)


func pose() -> Array:
	if state == State.LEAP:
		return ["leap", 0]
	return super()
