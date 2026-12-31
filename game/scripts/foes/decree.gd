class_name Decree
extends Node3D
## 살아 있는 칙령 하나. 명마다 다른 공격이 함께 오고, 누가 어기면(sinners) 명은 거기서 끝나고 심문관이 벌을 내린다(judge.gd).
## near: 곁에 머물러라 + 사방에서 병사들이 나타나 가운데로 쏜다. far: 다가오지 마라 + 심문관이 겹겹의 탄을 뿌린다.
## hush: 공격하지 마라 + 심문관의 여느 공격이 이어진다. purge: 하늘에서 궤도 레이저가 내려와 뒤쫓는다(지킬 명 없이 피하기만 한다)

const GOLD := Color(1.0, 0.8, 0.3)
const RULES := {
	"near": {"say": "내 곁에 머물지어다.", "note": "금빛 원 안에 머무르세요"},
	"far": {"say": "내게 가까이함을 허락하지 아니하리라.", "note": "금빛 원 밖으로 물러나세요"},
	"hush": {"say": "폭력을 금하노라.", "note": "공격과 Q, E를 쓰지 마세요"},
	"purge": {"say": "정화될지어다.", "note": "멈추지 말고 달리세요"},
}
## 병사가 겨누는 시간, 병사가 겨누는 자리가 심문관에게서 벗어나는 거리
const AIM := 0.6
const SPREAD := 3.2
## 궤도 레이저: 나타나는 거리, 내려오기까지, 크기, 쫓는 빠르기, 다시 맞기까지
const DROP := 5.0
const FALL := 1.0
const COLUMN := 1.15
const CHASE := 4.1
const AGAIN := 0.75
## 명이 막 살아났을 때 이미 휘두르던 손은 봐준다(초)
const GRACE := 0.25
## 벗어났다가 돌아오면 센 시간이 이만큼 빨리 줄어든다
const BACK := 2.0
## 어느 쪽으로 가야 하는지 바닥을 흐르는 화살표: 갈래, 한 갈래의 수, 사이, 1초에 흐르는 거리
const ARMS := 14
const EACH := 4
const APART := 1.7
const FLOW := 2.4

var judge: Judge
var spec: Dictionary = {}
var rule: String = ""
## 명을 알린 뒤 살피기 시작했는가
var live: bool = false
var time: float = 0.0
var span: float = 1.0
var _warn: float = 1.0
var _warned: float = 0.0
var _shots: int = 0
## 사람마다 지금까지 공격한 횟수와, 자리를 벗어나 있은 시간
var _deeds: Dictionary = {}
var _strayed: Dictionary = {}
## 명을 어긴 사람들
var sinners: Array[Hero] = []
var _marks: Array[MeshInstance3D] = []
var _arrows: MultiMeshInstance3D
var _clock: float = 0.0
## 병사 {at, aim, fires(다음에 쏠 때), actor, line}
var squad: Array[Dictionary] = []
## 궤도 레이저 {at, seat, speed, wait, again{hero: 초}, node}
var columns: Array[Dictionary] = []


static func proclaim(owner: Judge, new_rule: String, new_spec: Dictionary, warn: float) -> Decree:
	var out := Decree.new()
	out.judge = owner
	out.rule = new_rule
	out.spec = new_spec
	out._warn = maxf(warn, 0.1)
	out.span = new_spec["each"]
	owner.game.add_child(out)
	out._announce()
	return out


func _announce() -> void:
	if rule in ["near", "far"]:
		var size: float = spec[rule]
		_marks.append(Shapes.sector(size, 360.0, Color(GOLD, 0.95), size - 0.14))
		# 서야 하는 원은 옅게 채우고, 벗어나야 하는 원은 다른 예고처럼 빗금으로 채운다
		_marks.append(Shapes.sector(size, 360.0, Color(GOLD, 0.2)) if rule == "near" else Warn.area(size, 360.0, GOLD, false))
		for i in _marks.size():
			add_child(_marks[i])
			_marks[i].position.y = 0.06 + 0.01 * i
		if Look.can_draw():
			_arrows = _chevrons()
			add_child(_arrows)
	_follow()
	if rule == "near":
		_call_squad()
	var words: Dictionary = RULES[rule]
	var item := {"title": words["say"], "note": Keys.say(words["note"]), "tone": GOLD, "sign": "order", "left": left}
	if rule in ["near", "far"]:
		# 지키고 있으면 판이 흔들리지 않는다
		item["inside"] = func() -> bool: return is_instance_valid(judge) and not breaks(judge.game.me.hero)
	HazardCry.hold(judge.game, "decree", item)
	judge.game.sfx.play("warn")


## 남은 시간의 비율
func left() -> float:
	return 1.0 if not live else clampf(1.0 - time / span, 0.0, 1.0)


func start() -> void:
	live = true
	time = 0.0
	if rule == "purge":
		judge.game.each(_drop)


func over() -> bool:
	return live and time >= span


func close() -> void:
	HazardCry.release(judge.game, "decree")
	for man in squad:
		if man["actor"] != null:
			judge.game.feedback.plainly(judge.game.feedback.shockwave.bind(man["at"], 1.0, GOLD))
	queue_free()


func _follow() -> void:
	position = Vector3(judge.position.x, 0, judge.position.z)


func tick(delta: float) -> void:
	_follow()
	if not live:
		_warned += delta
		for i in _marks.size():
			_marks[i].scale = Vector3.ONE * (0.6 + 0.4 * clampf(_warned / 0.25, 0.0, 1.0))
		return
	time += delta
	match rule:
		"hush":
			judge.game.each(_listen)
		"near", "far":
			judge.game.each(_watch.bind(delta))
	match rule:
		"near":
			_march(delta)
		"far":
			_storm()
		"purge":
			_burn(delta)


# --- 명을 어겼는가 ---

## 공격을 금하는 명: 스스로 공격하거나 Q, E를 쓴 그 순간에 안다
func _listen() -> void:
	var hero := judge.game.hero
	var had: int = _deeds.get(hero, hero.deeds)
	_deeds[hero] = hero.deeds
	if not hero.dead and hero.deeds != had and time > GRACE:
		sinners.append(hero)


## 자리를 지키는 명: 벗어나 있은 시간이 beat초를 채우면 어긴 것이다. 잠깐 넘나드는 것은 괜찮고, 돌아오면 그 시간이 되돌아간다
func _watch(delta: float) -> void:
	var hero := judge.game.hero
	var was := float(_strayed.get(hero, 0.0))
	_strayed[hero] = 0.0 if hero.dead else was + delta if breaks(hero) else maxf(was - delta * BACK, 0.0)
	if was <= 0.0 and _strayed[hero] > 0.0 and judge.game.seat == judge.game.me:
		judge.game.sfx.play("cue")
	if _strayed[hero] >= float(spec["beat"]):
		sinners.append(hero)


## 자리를 지키는 명을 지금 어기고 있는가. 공격을 금하는 명은 _listen이 본다
func breaks(hero: Hero) -> bool:
	match rule:
		"near":
			return Shapes.flat_distance(judge.position, hero.position) > float(spec["near"])
		"far":
			return Shapes.flat_distance(judge.position, hero.position) < float(spec["far"])
	return false


# --- 곁에 머물러라: 병사들의 일제 사격 ---

func _call_squad() -> void:
	var game := judge.game
	var many := int(spec["squad"])
	var turn := game.fight_rng.randf() * TAU
	for i in many:
		var way := turn + TAU * i / many
		var at := Shapes.clamp_room(position + Vector3(sin(way), 0, cos(way)) * 9.5, 0.7)
		var man := {"at": at, "aim": position, "fires": 0.5 + (0.0 if i % 2 == 0 else float(spec["gun"]) * 0.5), "actor": null, "line": null, "seen": false}
		var line := Warn.strip(0.3, Color(1.0, 0.1, 0.1), false)
		line.top_level = true
		line.visible = false
		add_child(line)
		man["line"] = line
		if Look.can_draw():
			SpawnMark.arrive(game, at, false)
			var actor := DotActor.still("trooper" if DotSheets.ALL.has("trooper") else "inquisitor")
			add_child(actor)
			if not DotSheets.ALL.has("trooper"):
				actor.tune("flash", Color(0.35, 0.42, 0.55, 0.45))
			man["actor"] = actor
		squad.append(man)


func _march(_delta: float) -> void:
	var game := judge.game
	for man in squad:
		var wait: float = float(man["fires"]) - time
		var line: MeshInstance3D = man["line"]
		if wait <= AIM and not man["seen"]:
			man["seen"] = true
			var turn := game.fight_rng.randf() * TAU
			man["aim"] = position + Vector3(sin(turn), 0, cos(turn)) * SPREAD * sqrt(game.fight_rng.randf())
		line.visible = man["seen"]
		if line.visible:
			var dir := Shapes.flat_dir(man["at"], man["aim"], Vector3.FORWARD)
			line.global_position = man["at"] + dir * 3.5 + Vector3(0, 0.06, 0)
			line.rotation.y = Shapes.yaw(dir)
			line.scale = Vector3(1, 1, 7.0)
		if wait <= Balance.EPS:
			man["seen"] = false
			man["fires"] = float(man["fires"]) + float(spec["gun"])
			FoeShot.scatter(judge.attacks[int(spec["squad_shot"])], man["at"], Shapes.flat_dir(man["at"], man["aim"], Vector3.FORWARD))
			game.feedback.spark(man["at"] + Vector3(0, 0.9, 0), GOLD)


# --- 가까이하지 마라: 겹겹의 탄막 ---

func _storm() -> void:
	var gap: float = spec["storm"]
	while time >= 0.3 + gap * _shots and time < span - 0.4:
		var gun: FoeAttack = judge.attacks[int(spec["storm_shot"])]
		FoeShot.scatter(gun, judge.position, judge.attack_dir, deg_to_rad(11.0) * _shots)
		_shots += 1
		judge.game.sfx.play("swish")


# --- 정화될지어다: 궤도 레이저 ---

func _drop() -> void:
	var game := judge.game
	if game.hero.dead:
		return
	var turn := game.fight_rng.randf() * TAU
	for i in int(spec["columns"]):
		var way := turn + PI * i
		var node := Node3D.new()
		add_child(node)
		node.top_level = true
		var ring := Warn.area(COLUMN, 360.0, Color(0.65, 0.2, 1.0), false)
		ring.position.y = 0.08
		node.add_child(ring)
		if Look.can_draw():
			node.add_child(_light(COLUMN * 0.85, Color(1.0, 0.72, 0.3, 0.3)))
			node.add_child(_light(COLUMN * 0.34, Color(1.0, 0.97, 0.85, 0.85)))
			var sparks := Spray.make(node, 26, 0.45, Vector3(COLUMN * 0.7, 0.1, COLUMN * 0.7), Color(1.0, 0.75, 0.35, 0.9), 0.3, Vector3.UP, 1.5, 4.5, -3.0, true)
			sparks.emitting = true
		var at := Shapes.clamp_room(game.hero.position + Vector3(sin(way), 0, cos(way)) * DROP, 0.6)
		node.global_position = at
		columns.append({"at": at, "seat": game.seat, "speed": CHASE * (1.0 - 0.2 * i), "wait": FALL + 0.35 * i, "again": {}, "node": node})
		_shape(columns[-1])


static func _light(radius: float, color: Color) -> MeshInstance3D:
	var out := Shapes.cylinder(radius, 14.0, color, Vector3(0, 7.0, 0))
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	paint.albedo_color = color
	out.material_override = paint
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return out


## 내려오기 전에는 바닥의 원과 가는 빛줄기만 보인다
func _shape(item: Dictionary) -> void:
	var node: Node3D = item["node"]
	node.global_position = item["at"]
	var grown := 1.0 if item["wait"] <= 0.0 else 0.12
	for i in range(1, mini(node.get_child_count(), 3)):
		(node.get_child(i) as Node3D).scale = Vector3(grown, 1, grown)


func _burn(delta: float) -> void:
	var game := judge.game
	for item in columns:
		var was: float = item["wait"]
		item["wait"] = was - delta
		if was > 0.0 and item["wait"] <= 0.0:
			game.sfx.play("zap")
			game.feedback.shake(0.18, 0.25)
		var prey: Hero = (item["seat"] as Seat).hero
		if prey.dead and not game.standing().is_empty():
			item["seat"] = game.standing()[0]
			prey = game.standing()[0].hero
		if item["wait"] <= 0.0:
			item["at"] = (item["at"] as Vector3).move_toward(Vector3(prey.position.x, 0, prey.position.z), float(item["speed"]) * delta)
		_shape(item)
		for hero: Hero in item["again"].keys():
			item["again"][hero] -= delta
		if item["wait"] <= 0.0:
			game.each(_scorch.bind(item))


func _scorch(item: Dictionary) -> void:
	var hero := judge.game.hero
	if hero.dead or float(item["again"].get(hero, 0.0)) > 0.0 or Shapes.flat_distance(hero.position, item["at"]) > COLUMN + hero.radius:
		return
	if judge.game.combat.apply(hero, float(spec["damage"]) * float(spec["scorch"]), "hurt", item["at"], judge, ["melee", "unblockable"] as Array[String]) != "ignored":
		item["again"][hero] = AGAIN


# --- 자동 플레이가 읽는 것 ---

## p에 선 사람이 옮겨 설 자리. 괜찮으면 INF
func refuge(p: Vector3) -> Vector3:
	var far := Shapes.flat_distance(judge.position, p)
	if rule == "near" and far > float(spec["near"]) - 0.5:
		return judge.position
	if rule == "far" and far < float(spec["far"]) + 0.4:
		return Arena.clamp_point(p + Shapes.flat_dir(judge.position, p, Vector3.BACK) * 3.0, 0.5)
	if rule == "purge":
		for item in columns:
			if Shapes.flat_distance(item["at"], p) < COLUMN + 2.6:
				# 벽에 몰리지 않게 방의 가운데를 돌며 달아난다
				var away := Shapes.flat_dir(item["at"], p, Vector3.RIGHT)
				var side := away.rotated(Vector3.UP, PI * 0.5)
				if side.dot(Shapes.flat_dir(p, judge.position, side)) < 0.0:
					side = -side
				return Arena.clamp_point(p + (away + side * 0.8).normalized() * 3.0, 0.6)
	return Vector3.INF


# --- 화면 ---

## 곁에 머물라는 명은 심문관 쪽으로, 다가오지 말라는 명은 바깥으로 흐른다
static func _chevrons() -> MultiMeshInstance3D:
	var mesh := ArrayMesh.new()
	var parts := []
	parts.resize(Mesh.ARRAY_MAX)
	# 앞(+Z)이 뾰족한 갈매기꼴
	parts[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(0, 0, 0.42), Vector3(0.62, 0, -0.2), Vector3(0.62, 0, -0.56), Vector3(0, 0, 0.06), Vector3(-0.62, 0, -0.2), Vector3(-0.62, 0, -0.56)])
	parts[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3, 0, 3, 5, 0, 5, 4])
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, parts)
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	paint.vertex_color_use_as_albedo = true
	paint.render_priority = 3
	mesh.surface_set_material(0, paint)
	var out := MultiMeshInstance3D.new()
	out.multimesh = MultiMesh.new()
	out.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	out.multimesh.use_colors = true
	out.multimesh.mesh = mesh
	out.multimesh.instance_count = ARMS * EACH
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	out.position.y = 0.1
	return out


func _flow() -> void:
	var inward := rule == "near"
	var size: float = spec[rule]
	var wrong := breaks(judge.game.me.hero)
	var tone := Color(1.0, 0.42, 0.3) if wrong else GOLD
	# 들어오라는 화살표는 원의 바깥에서 안까지, 물러나라는 화살표는 몸에서 원의 바깥까지 흐른다
	var low := maxf(size - 2.6, 1.6) if inward else 1.4
	var span_ := APART * EACH
	for arm in ARMS:
		var turn := TAU * arm / ARMS
		var out_ := Vector3(sin(turn), 0, cos(turn))
		for i in EACH:
			var step := fposmod(i * APART + _clock * FLOW * (-1.0 if inward else 1.0), span_)
			var ink := sin(PI * step / span_) * (0.95 if wrong else 0.7)
			var n := arm * EACH + i
			_arrows.multimesh.set_instance_transform(n, Transform3D(Basis(Vector3.UP, turn + (PI if inward else 0.0)), out_ * (low + step)))
			_arrows.multimesh.set_instance_color(n, Color(tone, ink))


## 자리를 벗어나 있으면 원이 붉어지고, 봐주는 시간이 줄수록 빨리 깜박인다
func _redden() -> void:
	var gone := clampf(float(_strayed.get(judge.game.me.hero, 0.0)) / float(spec["beat"]), 0.0, 1.0)
	_marks[0].material_overlay = Look.flat(Color(1.0, 0.2, 0.12, (0.45 + 0.4 * gone) * (0.6 + 0.4 * sin(_clock * lerpf(10.0, 26.0, gone))))) if gone > 0.0 else null


func _process(delta: float) -> void:
	_clock += delta
	if _arrows != null and is_instance_valid(judge) and not judge.dead:
		_flow()
		_redden()
	if squad.is_empty() or not Look.can_draw() or judge == null or not is_instance_valid(judge):
		return
	for man in squad:
		var actor: DotActor = man["actor"]
		if actor == null:
			continue
		var wait: float = float(man["fires"]) - time
		var action := "windup" if live and wait < AIM else ("strike" if live and wait > float(spec["gun"]) - 0.25 else "idle")
		if DotActor.frames(actor._sheet, action) == 0:
			action = "idle"
		var frame := DotActor.idle_frame(actor._sheet) if action == "idle" else mini(int((AIM - wait) / AIM * 3.0) if action == "windup" else 1, 2)
		actor.place(man["at"], Shapes.yaw(Shapes.flat_dir(man["at"], man["aim"] if man["seen"] else position, Vector3.FORWARD)), action, maxi(frame, 0), judge.game.camera_rig.camera, 0.7)


## 심판의 빛이 떨어질 자리에 내려오는 빛기둥. 가늘게 내려와 차츰 굵어지고, 터질 때 활짝 퍼졌다가 사라진다
class Shaft extends Node3D:
	var zone: Zone
	var reach: float
	var _all: float
	var _outer: MeshInstance3D
	var _inner: MeshInstance3D

	func _init(owner_zone: Zone, radius: float) -> void:
		zone = owner_zone
		reach = radius
		_all = maxf(zone.delay, 0.1)
		_outer = Decree._light(radius * 0.8, Color(1.0, 0.72, 0.3, 0.34))
		_inner = Decree._light(radius * 0.34, Color(1.0, 0.97, 0.85, 0.85))
		add_child(_outer)
		add_child(_inner)
		_process(0.0)

	func _process(_delta: float) -> void:
		var near := 1.0 - clampf(zone.delay / _all, 0.0, 1.0)
		var wide := lerpf(0.16, 0.5, near * near) if near < 1.0 else 1.0
		_outer.scale = Vector3(wide, 1, wide)
		_inner.scale = Vector3(wide, 1, wide)
