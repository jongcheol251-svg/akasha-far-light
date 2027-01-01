class_name Terrain
extends Node3D
## 방의 지형: 기둥(충격파와 광선을 막음), 물, 쇳물, 움직이는 틈. 기획은 studio/design/terrain.md
## 조각(patch): 물과 쇳물은 {type: water|lava, at, radius}, 물길과 갈라진 틈은 {type: water|gap, at, poly: 테두리}, 틈은 {type: gap, at, size(반 크기 Vector2), axis, travel, period, offset}
## 웅덩이에 shift(초)가 있으면 그때마다 다른 자리로 옮긴다. 옮기기 WARN초 전부터 새 자리를 보여 준다
## 싸우는 동안에만 위험하다. 조각이 없는 훈련실에서는 아무 일도 하지 않는다.

const PILLAR_HITS := 3
## 보스가 세울 수 있는 만큼 세웠을 때의 기둥 수
const RAISE_MOST := 5
const COLLAPSE_DAMAGE := 25.0
const COLLAPSE_REACH := 1.8
const CRASH_STUN := 1.2
const LAVA_DAMAGE := 5.0
const LAVA_BEAT := 0.4
const FALL_DAMAGE := 12.0
const FALL_GRACE := 0.3
## 떨어졌다가 돌아온 뒤 이만큼은 맞지 않고, 틈으로 걸어 들어가지도 않는다
const FALL_SAFE := 2.5
const FALL_FOE := 0.6
const FALL_STUN := 1.0
## 발이 가장자리에서 이만큼 안으로 들어가야 닿은 것으로 본다
const EDGE := 0.2
## 모험가에게는 너그럽다. 몸의 가운데가 이만큼 안으로 들어가야 밟은 것이고, 이만큼 서 있어야 다치기 시작한다
const TOE := 0.42
const STAND := 0.35
## 무너지고 남은 둥근 바닥에서 기둥과 가장자리 사이에 비워 둘 폭. 이보다 좁으면 기둥도 함께 무너진다(보스와 사람이 끼지 않게)
const AISLE := 2.4
const WARN := 1.6
const COLORS := {"water": Color(0.2, 0.5, 0.95, 0.5), "lava": Color(1.0, 0.32, 0.05, 0.9), "gap": Color(0.0, 0.0, 0.02, 1.0)}

var game: Game
var patches: Array[Dictionary] = []
var clock: float = 0.0
## 모험가 id → 마지막으로 안전했던 자리와, 틈 위에 떠 있은 시간
var _safe: Dictionary = {}
var _pillars: Array[Dictionary] = []
var _fall: Dictionary = {}
## 모험가 id → 용암 위에 서 있은 시간
var _stood: Dictionary = {}
## 대상 id → 쇳물에 다시 닿을 때까지, 최근 밀쳐진 시간, 돌아가는 방향
var _burn: Dictionary = {}
var _pushed: Dictionary = {}
var _side: Dictionary = {}
var rng := RandomNumberGenerator.new()
## 옮겨 다니는 웅덩이: {parts: 조각 2개, left, next(새 자리 2개), marks(예고 표시)}
var _pools: Array[Dictionary] = []
## 지역의 움직이는 장치(scripts/gimmicks/)
var gimmicks: Array[Gimmick] = []


func build(list: Array, new_seed: int = 0, devices: Array = []) -> void:
	rng.seed = new_seed
	_pools.clear()
	for child in get_children():
		child.queue_free()
	patches.clear()
	gimmicks.clear()
	_pillars.clear()
	_burn.clear()
	_pushed.clear()
	_side.clear()
	clock = 0.0
	_fall.clear()
	_stood.clear()
	_safe.clear()
	for pillar in Arena.pillars:
		_stand(pillar)
	for spec: Dictionary in list:
		var patch := spec.duplicate()
		patch["home"] = patch["at"]
		var color: Color = COLORS[patch["type"]]
		var node: MeshInstance3D
		if patch["type"] == "gap" and patch.has("poly"):
			node = Shapes.instance(_sheet(patch["poly"]), Shapes.material(color, true))
			for loop in Geometry2D.offset_polygon(patch["poly"], 0.12):
				node.add_child(Shapes.instance(_sheet(loop), Shapes.material(Color(0.6, 0.45, 1.0), true), Vector3(0, -0.005, 0)))
		elif patch["type"] == "gap":
			node = Shapes.instance(BoxMesh.new(), Shapes.material(color, true))
			(node.mesh as BoxMesh).size = Vector3(patch["size"].x * 2.0, 0.02, patch["size"].y * 2.0)
			var rim := Shapes.instance(BoxMesh.new(), Shapes.material(Color(0.6, 0.45, 1.0), true), Vector3(0, -0.005, 0))
			(rim.mesh as BoxMesh).size = Vector3(patch["size"].x * 2.0 + 0.24, 0.01, patch["size"].y * 2.0 + 0.24)
			node.add_child(rim)
		elif patch.has("poly"):
			node = Shapes.instance(_sheet(patch["poly"]), Look.flat(color))
			Look.calm(node)
		else:
			node = Shapes.sector(patch["radius"], 360.0, color)
			if patch["type"] == "lava" and Look.can_draw():
				_heat(node, patch["radius"])
				patch["hot"] = true
			if patch["type"] == "water":
				Look.calm(node)
		node.position = Vector3(0, 0.02, 0) if patch.has("poly") else Vector3(patch["at"].x, 0.02, patch["at"].z)
		add_child(node)
		if patch["type"] == "gap" and not patch.has("poly") and Look.can_draw():
			# 새까만 네모로는 구멍인 줄 알 수 없다. 찢어진 틈과 오가는 길로 보여 준다
			node.mesh = null
			node.get_child(0).visible = false
			var tear := Tear.new()
			node.add_child(tear)
			tear.setup(patch["size"], patch["home"], patch["axis"], float(patch["travel"]))
		patch["node"] = node
		patches.append(patch)
		if patch.get("shift", 0.0) > 0.0:
			var same := _pools.filter(func(p: Dictionary) -> bool: return p["parts"][0]["pool"] == patch["pool"])
			if same.is_empty():
				_pools.append({"parts": [patch], "left": float(patch["shift"]), "next": [], "marks": []})
			else:
				same[0]["parts"].append(patch)
	for spec: Dictionary in devices:
		add_gimmick(spec)


func add_gimmick(spec: Dictionary) -> Gimmick:
	var out := Gimmick.make(game, spec)
	# 적이 던진 별은 그 적의 공격이다
	out.cause = Harm.label(game.cause) if game.cause is Enemy else [Harm.PLACES.get(spec["type"], "함정"), ""]
	add_child(out)
	out.build()
	gimmicks.append(out)
	return out


func _stand(pillar: Vector3) -> Node3D:
	var node := Node3D.new()
	node.position = Vector3(pillar.x, 0, pillar.z)
	var mesh := Shapes.cylinder(pillar.y, 1.4, Color(0.48, 0.51, 0.57), Vector3(0, 0.7, 0))
	node.add_child(mesh)
	add_child(node)
	_pillars.append({"node": node, "mesh": mesh, "hits": 0})
	return node


## 싸우는 도중에 기둥이 하나 선다. 그 자리에 있던 사람과 적은 옆으로 밀려난다
func raise(at: Vector3, size: float) -> void:
	if Arena.pillars.size() >= RAISE_MOST:
		return
	Arena.pillars.append(Vector3(at.x, size, at.z))
	var node := _stand(Arena.pillars[-1])
	for who in game.seats:
		who.hero.position = Shapes.clamp_room(who.hero.position, who.hero.radius)
	for enemy: Enemy in game.enemies:
		if enemy.targetable and not enemy.dead:
			enemy.position = Shapes.clamp_room(enemy.position, enemy.radius)
	if game.stage != null and game.stage.active:
		game.stage._dress_pillars()
	node.scale.y = 0.05
	node.create_tween().tween_property(node, "scale:y", 1.0, 0.18)
	game.sfx.play("break")


## 밟으면 다치는 용암의 겉모습
static func _heat(node: MeshInstance3D, wide: float, tone: Color = Color(0, 0, 0, 0)) -> void:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://scripts/look/lava.gdshader")
	mat.set_shader_parameter("noise", StageSet.noise())
	mat.set_shader_parameter("radius", wide)
	mat.set_shader_parameter("tone", tone)
	node.material_override = mat
	var sparks := Plume.cubes(node, clampi(int(wide * wide * 2.5), 5, 16), 1.1, wide * 0.7, Color(1.0, 0.6, 0.15), 1.0, 2.2, 0.09)
	sparks.gravity = Vector3(0, -0.6, 0)
	sparks.name = "sparks"


static func _sheet(loop: PackedVector2Array) -> ArrayMesh:
	var floor := RoomFloor.new()
	floor.outer = loop
	return floor.mesh()


## 바닥의 한 곳이 무너져 틈이 된다
func crumble(piece: PackedVector2Array) -> void:
	var was: PackedVector2Array = Arena.floor.rifts[Arena.floor.rift_in(piece)] if Arena.floor.rift_in(piece) >= 0 else PackedVector2Array()
	var now := Arena.floor.rifts[Arena.floor.crumble(piece)]
	for enemy: Enemy in game.enemies:
		enemy.forget_route()
	for patch in patches:
		if patch["type"] == "gap" and patch.has("poly") and patch["poly"] == was:
			patch["poly"] = now
			(patch["node"] as MeshInstance3D).mesh = _sheet(now)
			return


## 남은 둥근 바닥의 테두리에서 문이 서는 곳까지
const DOOR_IN := 1.8

## 둥근 바닥만 남기고 바깥이 모두 무너진다. 바깥에 있던 것은 안으로 옮기거나 함께 사라진다
func collapse() -> void:
	var floor := Arena.floor
	if floor == null or floor.island <= 0.0:
		return
	if game.stage != null and game.stage.active:
		game.stage.shatter()
	floor.shrink()
	for device in gimmicks.duplicate():
		if device.spec["type"] == "crumble":
			gimmicks.erase(device)
			device.queue_free()
	for patch in patches.duplicate():
		if patch["type"] == "gap" or Vector2(patch["at"].x, patch["at"].z).length() > floor.island:
			patches.erase(patch)
			(patch["node"] as Node3D).queue_free()
	for i in range(_pillars.size() - 1, -1, -1):
		if Vector2(Arena.pillars[i].x, Arena.pillars[i].z).length() > floor.island - Arena.pillars[i].y - AISLE:
			(_pillars[i]["node"] as Node3D).queue_free()
			_pillars.remove_at(i)
			Arena.pillars.remove_at(i)
	# 바깥에 서 있던 문과 장치도 남은 바닥으로 옮긴다. 문은 숨었다가 이긴 뒤에 나타난다
	var outside := game.props.filter(func(prop: Prop) -> bool: return Vector2(prop.position.x, prop.position.z).length() > floor.island - DOOR_IN)
	for i in outside.size():
		var prop: Prop = outside[i]
		var at := Vector2(0, -(floor.island - DOOR_IN)).rotated((i - (outside.size() - 1) * 0.5) * 0.7)
		prop.position = Arena.clamp_point(Vector3(at.x, 0, at.y), 1.3)
		if prop.data.get("role", "") == "door":
			prop.rotation.y = 0.0
			prop.visible = prop.enabled
	for enemy: Enemy in game.enemies:
		enemy.position = floor.clamp_point(enemy.position, enemy.radius)
		enemy.forget_route()
	for seat: Seat in game.seats:
		var hero := seat.hero
		hero.position = floor.clamp_point(hero.position, 0.6)
	game.feedback.shake(1.0, 1.2)
	game.sfx.play("shock")
	game.sfx.play("break")


func active() -> bool:
	return game.phase == Game.Phase.FIGHT


# --- 기둥 ---

## 충격파를 막았거나 돌진에 부딪혔다. 금이 가다 무너진다
func hit_pillar(index: int) -> void:
	if index < 0 or index >= _pillars.size():
		return
	var pillar := _pillars[index]
	pillar["hits"] += 1
	var mesh: MeshInstance3D = pillar["mesh"]
	# 2.5D에서는 재질에 곱하는 색이라 더 밝다
	var base: Color = mesh.get_meta("tint", Color(0.48, 0.51, 0.57))
	(mesh.material_override as StandardMaterial3D).albedo_color = base.lerp(Color(0.75, 0.3, 0.15) * (base.r / 0.48), pillar["hits"] / float(PILLAR_HITS))
	mesh.rotation_degrees.z = 4.0 * pillar["hits"]
	game.sfx.play("break")
	if game.stage != null:
		game.stage.crack_pillar(pillar)
	if pillar["hits"] < PILLAR_HITS:
		return
	var at: Vector3 = (pillar["node"] as Node3D).position
	var reach := Arena.pillars[index].y + COLLAPSE_REACH
	(pillar["node"] as Node3D).queue_free()
	_pillars.remove_at(index)
	Arena.pillars.remove_at(index)
	game.feedback.plainly(game.feedback.shockwave.bind(at, reach))
	var tags: Array[String] = ["effect", "collapse"]
	for enemy: Enemy in game.enemies.duplicate():
		if enemy.targetable and Shapes.flat_distance(at, enemy.position) <= reach + enemy.radius:
			game.combat.apply(enemy, COLLAPSE_DAMAGE, "effect", at, null, tags)


## 금이 갈 틈도 없이 한 번에 무너진다(도끼잡이의 돌진과 망치)
func break_pillar(index: int) -> void:
	if index < 0 or index >= _pillars.size():
		return
	_pillars[index]["hits"] = PILLAR_HITS - 1
	hit_pillar(index)


# --- 조각의 모양 ---

func inside(patch: Dictionary, p: Vector3, margin: float = 0.0) -> bool:
	if patch.has("poly"):
		return RoomFloor.depth(patch["poly"], p) > -margin
	if patch["type"] == "gap":
		return absf(p.x - patch["at"].x) < patch["size"].x + margin and absf(p.z - patch["at"].z) < patch["size"].y + margin
	return Shapes.flat_distance(p, patch["at"]) < patch["radius"] + margin


## 가장자리에서 바깥을 향하는 방향
func outward(patch: Dictionary, p: Vector3) -> Vector3:
	if patch.has("poly"):
		var at := Vector2(p.x, p.z)
		var out := RoomFloor._nearest(at, [patch["poly"]]) - at
		if not RoomFloor.holds(at, patch["poly"]):
			out = -out
		return Vector3(out.x, 0, out.y).normalized() if out.length() > 0.001 else Vector3.RIGHT
	var d := Vector3(p.x - patch["at"].x, 0, p.z - patch["at"].z)
	if patch["type"] != "gap":
		return d.normalized() if d.length() > 0.01 else Vector3.RIGHT
	var size: Vector2 = patch["size"]
	var over := Vector3(d.x - clampf(d.x, -size.x, size.x), 0, d.z - clampf(d.z, -size.y, size.y))
	if over.length() > 0.001:
		return over.normalized()
	# 안쪽이면 가까운 변으로
	if size.x - absf(d.x) < size.y - absf(d.z):
		return Vector3(1.0 if d.x >= 0.0 else -1.0, 0, 0)
	return Vector3(0, 0, 1.0 if d.z >= 0.0 else -1.0)


func push_out(p: Vector3, margin: float) -> Vector3:
	for patch in patches:
		if patch["type"] == "water" or not inside(patch, p, margin):
			continue
		if patch.has("poly"):
			p = Arena.floor.clamp_point(p, margin + 0.02, true)
		elif patch["type"] == "gap":
			var side := outward(patch, p)
			if absf(side.x) >= absf(side.z):
				p.x = patch["at"].x + signf(side.x) * (patch["size"].x + margin)
			else:
				p.z = patch["at"].z + signf(side.z) * (patch["size"].y + margin)
		else:
			var center: Vector3 = patch["at"]
			var out: Vector3 = outward(patch, p) * (float(patch["radius"]) + margin)
			p = Vector3(center.x + out.x, p.y, center.z + out.z)
		p = Shapes.clamp_room(p, maxf(margin, 0.5))
	return p


# --- 적의 걸음 ---

## 위험한 곳을 돌아가는 방향. 이미 들어가 있으면 가장 가까운 밖으로
func steer(who: Enemy, dir: Vector3) -> Vector3:
	if patches.is_empty() or not active():
		return dir
	for patch in patches:
		if patch["type"] == "water":
			continue
		# 갈라진 틈은 길 찾기가 돌아간다
		if patch.has("poly") and not inside(patch, who.position):
			continue
		var out := outward(patch, who.position)
		if inside(patch, who.position):
			return out * dir.length()
		if not inside(patch, who.position, who.radius + 0.4) or dir.normalized().dot(out) > -0.1:
			continue
		var id := who.get_instance_id()
		var memory: Dictionary = _side.get(id, {})
		var along := out.rotated(Vector3.UP, PI * 0.5)
		# 한 번 정한 쪽으로 잠시 계속 돈다(좌우로 떨지 않게)
		if memory.is_empty() or memory["until"] < clock:
			memory = {"sign": 1.0 if along.dot(dir) >= 0.0 else -1.0}
		memory["until"] = clock + 1.0
		_side[id] = memory
		return along * float(memory["sign"]) * dir.length()
	return dir


func keep(from: Vector3, next: Vector3) -> Vector3:
	if patches.is_empty() or not active():
		return next
	for patch in patches:
		if patch["type"] != "water" and inside(patch, next) and not inside(patch, from):
			if patch.has("poly"):
				# 틈의 가장자리를 따라 미끄러진다
				next = Arena.floor.clamp_point(next, 0.02, true)
				continue
			return from
	return next


# --- 자리 옮기기 ---

## 기둥과 다른 지형을 피한 무작위 자리. dry면 얕은 물길도 피한다. 못 찾으면 있던 자리
func free_spot(radius: float, now: Vector3, skip: Array = [], dry: bool = true) -> Vector3:
	var blocked: Array[Vector3] = Arena.pillars.duplicate()
	for patch in patches:
		if not patch in skip and not patch.has("poly"):
			var reach: float = patch["size"].length() if patch["type"] == "gap" else patch["radius"]
			blocked.append(Vector3(patch["at"].x, reach, patch["at"].z))
	var at := TerrainMaker.spot(blocked, Arena.half, Arena.cut, radius, rng, 0.2, Arena.floor, 0.3, dry)
	return now if at == TerrainMaker.NOWHERE else at


func _tick_pools(delta: float) -> void:
	for pool in _pools:
		var parts: Array = pool["parts"]
		pool["left"] -= delta
		if pool["left"] <= WARN and pool["next"].is_empty():
			var size: float = parts[0]["size"]
			var now: Vector3 = (parts[0]["at"] + parts[1]["at"]) * 0.5
			var at := free_spot(size * 1.275, now, parts)
			pool["next"] = [parts[0]["at"], parts[1]["at"]] if at == now else TerrainMaker.pool_parts(at, size, rng.randf_range(0.0, TAU))
			for i in 2:
				var mark := Shapes.sector(parts[i]["radius"], 360.0, Color(COLORS[parts[i]["type"]], 0.3))
				mark.position = Vector3(pool["next"][i].x, 0.03, pool["next"][i].z)
				add_child(mark)
				pool["marks"].append(mark)
		if pool["left"] > 0.0:
			continue
		for i in 2:
			parts[i]["at"] = pool["next"][i]
			(parts[i]["node"] as Node3D).position = Vector3(parts[i]["at"].x, 0.02, parts[i]["at"].z)
			(pool["marks"][i] as Node3D).queue_free()
		pool["left"] += float(parts[0]["shift"])
		pool["next"] = []
		pool["marks"] = []


# --- 갱신 ---

func tick(delta: float) -> void:
	var on := active()
	for item: Gimmick in gimmicks.duplicate():
		# 적이 던진 별은 적이 남아 있는 동안 움직인다
		var live: bool = on or (item.spec.get("once", false) and not game.enemies.is_empty())
		game.cause = item.cause
		item.tick(delta, live)
		if item.spec.get("once", false) and (item.get("gone") or not live):
			gimmicks.erase(item)
			item.queue_free()
	game.cause = []
	if patches.is_empty() and not gimmicks.any(func(g: Gimmick) -> bool: return g.spec["type"] == "flood"):
		return
	if on:
		clock += delta
		_tick_pools(delta)
	for pool in _pools:
		for mark: Node3D in pool["marks"]:
			mark.visible = on
	for patch in patches:
		var node: MeshInstance3D = patch["node"]
		if patch["type"] == "gap" and patch.has("poly"):
			node.visible = on and not patch.get("drawn", false)
		elif patch["type"] == "gap":
			node.visible = on
			patch["at"] = patch["home"] + patch["axis"] * sin(TAU * clock / float(patch["period"]) + float(patch["offset"])) * float(patch["travel"])
			node.position = Vector3(patch["at"].x, 0.02, patch["at"].z)
		elif patch["type"] == "lava":
			if patch.get("hot", false):
				(node.material_override as ShaderMaterial).set_shader_parameter("live", 1.0 if on else 0.0)
				(node.get_node("sparks") as CPUParticles3D).emitting = on
				continue
			Look.tint(node, COLORS["lava"].darkened(0.12 + 0.12 * sin(clock * 3.0)) if on else Color(0.25, 0.14, 0.12, 0.8))
	game.each(_tick_lisha.bind(delta, on))
	for enemy: Enemy in game.enemies.duplicate():
		if enemy.targetable and not enemy.dead:
			_tick_enemy(enemy, delta, on)


## 밀물에 잠긴 자리인가
func flooded(p: Vector3) -> bool:
	return gimmicks.any(func(g: Gimmick) -> bool: return g.spec["type"] == "flood" and g.call("wet", p))


func _tick_lisha(delta: float, on: bool) -> void:
	var lisha := game.hero
	if lisha.dead:
		return
	var airborne := lisha.state in [Hero.State.DASH, Hero.State.LEAP] or lisha.dash.invuln > Balance.EPS
	var over_gap := false
	var near_gap := false
	var on_lava := {}
	var sea := flooded(lisha.position)
	for patch in patches:
		var touching := inside(patch, lisha.position, -EDGE if patch["type"] == "water" else -minf(TOE, _half_of(patch) * 0.6))
		match patch["type"]:
			"water":
				sea = sea or touching
			"lava":
				if touching:
					on_lava = patch
			"gap":
				over_gap = over_gap or touching
				near_gap = near_gap or inside(patch, lisha.position, 0.6)
	_scorch(lisha, on_lava if on and not airborne else {}, delta)
	if lisha.dead:
		return
	if sea and not airborne:
		if on:
			Status.sink(game, lisha, delta)
		else:
			Status.soak(lisha)
		if lisha.dead:
			return
	_cool(lisha, delta)
	var id := lisha.get_instance_id()
	if not on or not near_gap:
		_safe[id] = lisha.position
	if on and over_gap and not airborne and lisha.fall_safe > 0.0:
		# 가던 쪽을 계속 누르고 있어도 가장자리에서 멈춘다
		lisha.position = push_out(lisha.position, 0.02)
		_fall[id] = 0.0
		return
	if not on or not over_gap or airborne or lisha.dead:
		_fall[id] = 0.0
		return
	_fall[id] = float(_fall.get(id, 0.0)) + delta
	if _fall[id] < FALL_GRACE:
		return
	_fall[id] = 0.0
	game.feedback.burst(lisha.position, lisha.radius)
	var tags: Array[String] = ["status", "trap", "fall"]
	game.combat.apply(lisha, FALL_DAMAGE, "hurt", lisha.position, null, tags)
	if not lisha.dead:
		lisha.land(push_out(_safe.get(id, lisha.position), 0.7))
		lisha.fall_safe = FALL_SAFE
		lisha.invuln = maxf(lisha.invuln, FALL_SAFE)
		game.sfx.play("hurt")


## 조각의 좁은 쪽 반폭
func _half_of(patch: Dictionary) -> float:
	if patch.has("poly"):
		return 1.0
	return minf(patch["size"].x, patch["size"].y) if patch["type"] == "gap" else float(patch["radius"])


## 스치기만 하면 다치지 않는다. 처음 닿으면 발이 지글거려 알리고, STAND초를 서 있으면 다치기 시작한다. 벗어나면 금세 식는다
func _scorch(hero: Hero, patch: Dictionary, delta: float) -> void:
	var id := hero.get_instance_id()
	var before: float = _stood.get(id, 0.0)
	if patch.is_empty():
		_stood[id] = maxf(before - delta * 2.0, 0.0)
		return
	_stood[id] = minf(before + delta, STAND + 0.1)
	if before <= Balance.EPS:
		game.sfx.play("sizzle")
		game.feedback.puff(hero.position, 0.7, Color(1.0, 0.7, 0.4))
	if _stood[id] >= STAND and _burns(hero, delta):
		var tags: Array[String] = ["status", "trap", "fire"]
		game.combat.apply(hero, LAVA_DAMAGE, "hurt", patch["at"], null, tags)


func _tick_enemy(enemy: Enemy, delta: float, on: bool) -> void:
	var id := enemy.get_instance_id()
	if enemy.knock_time > Balance.EPS:
		_pushed[id] = clock + 0.2
	var sea := flooded(enemy.position)
	for patch in patches:
		if not inside(patch, enemy.position, -EDGE):
			continue
		match patch["type"]:
			"water":
				sea = true
			"lava":
				if on and _burns(enemy, delta):
					var tags: Array[String] = ["effect", "trap", "fire"]
					game.combat.apply(enemy, game.world_stat("trap_damage", LAVA_DAMAGE), "effect", patch["at"], null, tags)
			"gap":
				if on:
					_over_gap(enemy, _pushed.get(id, -1.0) >= clock)
		if enemy.dead:
			return
	if sea:
		if on:
			Status.sink(game, enemy, delta, not enemy.is_boss and not (enemy is Foe and (enemy as Foe).data.get("swims", false)))
		else:
			Status.soak(enemy)
		if enemy.dead:
			return
	_cool(enemy, delta)


func _over_gap(enemy: Enemy, was_pushed: bool) -> void:
	var foe := enemy as Foe
	var heavy: bool = enemy.immovable or enemy.armor > 0.0 or enemy.is_boss or (foe != null and foe.data.get("mid_boss", false))
	if was_pushed and not heavy:
		_pushed.erase(enemy.get_instance_id())
		game.feedback.burst(enemy.position, enemy.radius)
		var tags: Array[String] = ["effect", "trap", "fall"]
		game.combat.apply(enemy, enemy.max_hp * FALL_FOE, "effect", enemy.position, null, tags)
		if enemy.dead:
			return
		enemy.knock_time = 0.0
		enemy.cancel_attack(0.5)
		enemy.stun = maxf(enemy.stun, FALL_STUN)
	elif enemy.attack == Enemy.Attack.ACTIVE:
		return  # 돌진이나 도약으로 지나가는 중
	enemy.position = push_out(enemy.position, enemy.radius)


func _burns(who: Actor, _delta: float) -> bool:
	var id := who.get_instance_id()
	if _burn.get(id, 0.0) > Balance.EPS:
		return false
	_burn[id] = LAVA_BEAT
	return true


func _cool(who: Actor, delta: float) -> void:
	var id := who.get_instance_id()
	if _burn.has(id):
		_burn[id] = maxf(_burn[id] - delta, 0.0)
