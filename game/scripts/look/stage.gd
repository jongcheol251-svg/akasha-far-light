class_name Stage
extends Node3D
## 2.5D 화면의 총괄. Game의 상태를 읽어 겉모습만 바꾸고 규칙은 건드리지 않는다. 화면이 없는 시험에서는 만들지 않는다.
## 배경을 만든 지역(SETS)에서만 켜진다. 배경은 StageSet을 이어받아 만든다.

const SETS := {"starfall": preload("res://scripts/look/starfall_set.gd"), "ohsone": preload("res://scripts/look/ohsone_set.gd"),
	"mutulus": preload("res://scripts/look/mutulus_set.gd"),
	"akitsu": preload("res://scripts/look/akitsu_set.gd"), "outer": preload("res://scripts/look/outer_set.gd"),
	"ship": preload("res://scripts/look/ship_set.gd"), "harbor": preload("res://scripts/look/harbor_set.gd"), "cosmos": preload("res://scripts/look/cosmos_set.gd"),
	"training": preload("res://scripts/look/training_set.gd")}
const GRID := 16.0
const MAX_BURSTS := 20
var game: Game
## 지금 2.5D로 보이는가
var active: bool = false
var theme: String = ""
var _set: StageSet = null
var _dots: Dictionary = {}
var _seen: Array[Dictionary] = []
var _bursts: Array[CPUParticles3D] = []
var _plain: Environment
var _lens: CameraAttributesPractical


func setup(owner_game: Game) -> void:
	game = owner_game
	_plain = game.world.environment
	_lens = CameraAttributesPractical.new()
	_lens.dof_blur_far_enabled = true
	_lens.dof_blur_near_enabled = true
	_lens.dof_blur_amount = 0.07


## 방이 바뀔 때마다
func open_room() -> void:
	_seen.clear()
	for id: int in _dots.keys():
		if not is_instance_valid(_dots[id]):
			_dots.erase(id)
	if _set != null:
		_set.queue_free()
		_set = null
	theme = ""
	if game.host is RunDirector:
		var id: String = Regions.ALL[(game.host as RunDirector).state.region]["id"]
		theme = id if SETS.has(id) else ""
		# 균열 너머는 어느 지역에서 들어가도 같은 우주다
		if (game.host as RunDirector).state.room.get("kind", "") == "link":
			theme = "cosmos"
	elif game.host is Home:
		theme = (game.host as Home).side()
	elif game.host is Training:
		theme = "training"
	apply()
	if active:
		Warmup.play(game, theme)


## 설정(F2, F3)이 바뀌었거나 방이 바뀌었다
func apply() -> void:
	active = Look.on and theme != ""
	if active and _set == null:
		_set = SETS[theme].new()
		_set.game = game
		add_child(_set)
		_set.build()
	if _set != null:
		_set.visible = active
		_set.set_process(active)
	game.room_root.visible = not active
	game.world.environment = _set.night() if active else _plain
	var moon: Array = _set.moon() if active else [Vector3(-60, 30, 0), Color.WHITE, 1.0]
	game.sun.rotation_degrees = moon[0]
	game.sun.light_color = moon[1]
	game.sun.light_energy = moon[2]
	game.sun.shadow_enabled = active
	game.sun.directional_shadow_max_distance = 55.0
	game.sun.shadow_blur = 0.6
	RenderingServer.global_shader_parameter_set("dot_grid", GRID if active else 0.0)
	var rig := game.camera_rig
	rig.set_pitch(Look.pitch if active else Balance.CAMERA_PITCH)
	rig.camera.attributes = _lens if active and not Look.light else null
	if active and Look.light:
		game.world.environment.ssao_enabled = false
	# 싸우는 자리는 또렷하고 그 앞뒤만 흐리다
	_lens.dof_blur_far_distance = Balance.CAMERA_DISTANCE + 9.0
	_lens.dof_blur_far_transition = 12.0
	_lens.dof_blur_near_distance = Balance.CAMERA_DISTANCE - 7.5
	_lens.dof_blur_near_transition = 3.0
	for id: int in _dots.keys():
		var dot: Variant = _dots[id]
		if is_instance_valid(dot):
			(dot as DotActor).show_dots(active)
			var worn := (dot as DotActor).actor.get_node_or_null("status_look") as Node3D
			if worn != null:
				worn.visible = active
	for who in game.seats:
		who.shield._disc.visible = true
	for prop in game.props:
		if prop.has_meta("plain"):
			for node: Node3D in prop.get_meta("plain"):
				node.visible = not active
			(prop.get_meta("skin") as Node3D).visible = active
	_dress_pillars()
	# 물길은 배경이 직접 그린다
	for patch in game.terrain.patches:
		if patch.has("poly"):
			patch["drawn"] = active
			(patch["node"] as Node3D).visible = not active
		elif patch["type"] == "water":
			Look.tint(patch["node"], _set.water() if active else Terrain.COLORS["water"])


## 바닥의 한 곳이 무너져 내린다
func drop(piece: PackedVector2Array) -> void:
	if _set is OuterSet:
		(_set as OuterSet).drop(piece)


## 둥근 바닥만 남기고 모두 떨어진다
func shatter() -> void:
	if _set is OuterSet:
		(_set as OuterSet).shatter()


## 떨어져 나간 바닥 조각들을 옮긴다
func set_adrift(offsets: Array[Vector2]) -> void:
	if _set is OuterSet:
		(_set as OuterSet).set_adrift(offsets)


func _process(delta: float) -> void:
	Veil.dress(game)
	if not active:
		return
	var camera := game.camera_rig.camera
	_lens.dof_blur_far_distance = Balance.CAMERA_DISTANCE * game.camera_rig.wide + 9.0
	_lens.dof_blur_near_distance = Balance.CAMERA_DISTANCE * game.camera_rig.wide - 7.5
	for who in game.seats:
		_follow(who.hero, who.hero._body, who.hero.sheet(), delta, camera)
		who.shield._disc.visible = not who.shield.in_hand()
		(_dots[who.hero.get_instance_id()] as DotActor).use_sheet(who.hero.sheet())
		StatusLook.tend(who.hero, delta)
		HeroMark.tend(game, who)
		Aura.tend(game, who)
	for enemy in game.enemies:
		var sheet := DotActor.sheet_of(enemy)
		if sheet != "" and not enemy.dead:
			_follow(enemy, enemy.body, sheet, delta, camera)
		if not enemy.has_meta("seen"):
			enemy.set_meta("seen", true)
			_seen.append({"enemy": enemy, "at": enemy.position, "flash": false, "color": _color(enemy)})
	for item: Dictionary in _seen.duplicate():
		var enemy: Variant = item["enemy"]
		if not is_instance_valid(enemy) or enemy.dead:
			_seen.erase(item)
			if item.has("shot") and not item.get("boss", false):
				Downfall.play(self, item["shot"], item["color"], item["machine"], item["push"])
			_burst(item["at"], item["color"], 26, 4.5)
			continue
		item["at"] = enemy.position
		var dot: Variant = _dots.get(enemy.get_instance_id())
		if is_instance_valid(dot):
			item["shot"] = (dot as DotActor).shot()
			item["machine"] = enemy.tags.has("machine")
			item["push"] = Shapes.flat_dir(enemy.striker.hero.position if enemy.striker != null else game.me.hero.position, enemy.position, Vector3.BACK)
			# 마지막 보스는 따로 쓰러지는 장면이 있다
			item["boss"] = enemy.is_boss and game.host is RunDirector and not game.enemies.any(func(e: Enemy) -> bool: return e != enemy and e.is_boss and not e.dead)
		var hit: bool = enemy.flash > 0.0
		if hit and not item["flash"]:
			_burst(enemy.position, Color(1.0, 0.8, 0.45), 7, 3.2)
			# 맞은 쪽(카메라 앞)에 빛살
			var by: Seat = enemy.striker if enemy.striker != null else game.me
			game.feedback.owned(by, game.feedback.spark.bind(enemy.position + Vector3(0, 0.9, 0.35), by.hero.tone()))
		item["flash"] = hit
		StatusLook.tend(enemy, delta)
		EliteAura.tend(enemy)
	for shot in game.projectiles:
		_shine(shot, 1.8)
	for prop in game.props:
		_dress_prop(prop, camera)


func _follow(actor: Actor, body: Node3D, sheet: String, delta: float, camera: Camera3D) -> void:
	var id := actor.get_instance_id()
	if not is_instance_valid(_dots.get(id)):
		var dot := DotActor.new()
		dot.setup(actor, body, sheet)
		_dots[id] = dot
	(_dots[id] as DotActor).use_sheet(sheet)
	(_dots[id] as DotActor).refresh(delta, camera)


func _color(enemy: Enemy) -> Color:
	return enemy._painted[0][1] if not enemy._painted.is_empty() else Color(0.7, 0.7, 0.8)


## 문은 빛나는 관문으로, 인물은 도트로 바꾼다. 나머지는 스스로 빛나게만 한다
func _dress_prop(prop: Prop, camera: Camera3D) -> void:
	var door: bool = prop.data.get("role", "") in ["door", "spent"]
	if not prop.has_meta("skin"):
		var plain := prop.get_children()
		var person := plain.size() == 1 and plain[0] is MeshInstance3D and (plain[0] as MeshInstance3D).mesh is CapsuleMesh
		var made: Node3D = null if door or person else (Crack.new() if prop.data.get("role", "") == "link" else _set.dress(prop))
		if made == null and not door and not person:
			made = Trinket.device(prop)
		var console := made != null
		if not door and not person and not console:
			_shine(prop, 0.45)
			return
		var skin := Node3D.new()
		prop.add_child(skin)
		if door:
			_make_gate(skin)
		elif console:
			skin.add_child(made)
		else:
			# "보든 · 모험단"처럼 뒤에 붙은 말은 뺀다
			var known: Variant = Texts.NAMES.find_key(prop.label.get_slice(" · ", 0))
			var sheet := "hero_%s" % known if known != null and DotSheets.ALL.has("hero_%s" % known) else "lisha" if known == "lisha" else "hero_sirius" if prop.label.contains("시리우스") else ("bryn" if known == "bryn" else ("cook" if prop.label.contains("요리사") else ("navigator" if prop.label.contains("항해사") else "traveller")))
			skin.add_child(DotActor.still(sheet))
			if prop.data.get("role", "") == "shop":
				skin.add_child(Stall.make(false))
			elif prop.data.get("role", "") == "garden":
				var vine := GrapeVine.make(false)
				vine.position = Vector3(1.5, 0, -0.7)
				skin.add_child(vine)
		for node: Node3D in plain:
			node.visible = false
		prop.set_meta("plain", plain)
		prop.set_meta("skin", skin)
	var skin: Node3D = prop.get_meta("skin")
	if door:
		# 열린 문만 빛난다
		(skin.get_node("light") as OmniLight3D).visible = prop.enabled
		(skin.get_node("panel") as MeshInstance3D).material_override = _set.gate(prop.enabled)
		for leaf in skin.find_children("Panel*", "MeshInstance3D", true, false):
			# 미닫이는 열리면 문틀 속으로 들어간다
			(leaf as MeshInstance3D).visible = not prop.enabled
	else:
		if skin.get_child(0) is DotActor:
			(skin.get_child(0) as DotActor).stand(prop.global_position, camera)


## 방 밖의 나무가 흔들리는 세기 0~1(gimmicks/wrath.gd)
func sway(power: float) -> void:
	if _set != null:
		_set.sway(power)


func _make_gate(skin: Node3D) -> void:
	var metal := _set.frame()
	var parts: Array = [["post_l", Vector3(0.34, 2.5, 0.5), Vector3(-1.25, 1.25, 0)], ["post_r", Vector3(0.34, 2.5, 0.5), Vector3(1.25, 1.25, 0)],
			["top", Vector3(3.0, 0.36, 0.6), Vector3(0, 2.6, 0)], ["step", Vector3(2.7, 0.06, 0.9), Vector3(0, 0.03, 0.5)], ["panel", Vector3(2.2, 2.42, 0.12), Vector3(0, 1.21, -0.06)]]
	if _set.region() != "":
		# 문틀은 지역의 부품이고 빛나는 판만 남긴다
		var whole := MapParts.scene(_set.region(), MapParts.DOOR[_set.region()])
		whole.name = "frame"
		whole.scale = Vector3.ONE * 0.92
		skin.add_child(whole)
		parts = parts.slice(4)
	for item: Array in parts:
		var mesh := BoxMesh.new()
		mesh.size = item[1]
		var node := Shapes.instance(mesh, metal, item[2])
		node.name = item[0]
		skin.add_child(node)
	var lamp := OmniLight3D.new()
	lamp.name = "light"
	lamp.light_color = Color(1.0, 0.75, 0.4)
	lamp.light_energy = 2.4
	lamp.omni_range = 5.0
	lamp.position = Vector3(0, 1.4, 1.2)
	skin.add_child(lamp)


## 밤에도 문의 색과 탄이 보이게 스스로 빛나게 한다
func _shine(node: Node3D, power: float) -> void:
	if node.has_meta("shine"):
		return
	node.set_meta("shine", true)
	for child in node.get_children():
		if child is MeshInstance3D and (child as MeshInstance3D).material_override is StandardMaterial3D:
			var mat: StandardMaterial3D = (child as MeshInstance3D).material_override
			mat.emission_enabled = true
			mat.emission = mat.albedo_color
			mat.emission_energy_multiplier = power
			Shapes.keep(mat)


## 입체 도트: 작은 정육면체 조각이 튀고 떨어진다
func _burst(at: Vector3, color: Color, amount: int, speed: float) -> void:
	_bursts = _bursts.filter(func(b: Variant) -> bool: return is_instance_valid(b))
	if _bursts.size() >= MAX_BURSTS:
		return
	var out := CPUParticles3D.new()
	var cube := BoxMesh.new()
	cube.size = Vector3.ONE * 0.13
	cube.material = StageSet.light(color.lerp(Color.WHITE, 0.25), 0.9)
	out.mesh = cube
	out.amount = amount
	out.one_shot = true
	out.explosiveness = 1.0
	out.lifetime = 0.55
	out.direction = Vector3.UP
	out.spread = 75.0
	out.gravity = Vector3(0, -14, 0)
	out.initial_velocity_min = speed * 0.5
	out.initial_velocity_max = speed
	out.scale_amount_min = 0.6
	out.scale_amount_max = 1.4
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	out.position = at + Vector3(0, 0.7, 0)
	add_child(out)
	out.emitting = true
	out.finished.connect(out.queue_free)
	_bursts.append(out)


func _dress_pillars() -> void:
	for pillar in game.terrain._pillars:
		var node := pillar["mesh"] as MeshInstance3D
		var skin := node.get_node_or_null("skin") as Node3D
		if active and skin == null:
			skin = Node3D.new()
			skin.name = "skin"
			skin.position.y = -0.7
			node.add_child(skin)
			var rng := RandomNumberGenerator.new()
			var at := (pillar["node"] as Node3D).position
			rng.seed = hash([roundi(at.x * 10.0), roundi(at.z * 10.0), theme])
			skin.rotation.y = rng.randf_range(-0.5, 0.5)
			_set.pillar(skin, (node.mesh as CylinderMesh).top_radius, rng)
		# 원래의 원기둥은 도형 화면에서만 보인다
		node.layers = 0 if active else 1
		if skin != null:
			skin.visible = active


## 돌진에 부딪힌 기둥: 달궈진 금이 번지고 조각이 튄다
func crack_pillar(pillar: Dictionary) -> void:
	var node := pillar["mesh"] as MeshInstance3D
	var skin := node.get_node_or_null("skin") as Node3D
	if not active or skin == null:
		return
	var wide := (node.mesh as CylinderMesh).top_radius
	for i in 9:
		var turn := randf() * TAU
		var strip := Shapes.instance(BoxMesh.new(), StageSet.light(Color(1.0, 0.45, 0.16), 1.6), Vector3(sin(turn) * wide * 0.9, randf_range(0.2, 1.2), cos(turn) * wide * 0.9))
		strip.scale = Vector3(0.05, randf_range(0.2, 0.45), 0.05)
		strip.rotation = Vector3(randf_range(-0.6, 0.6), turn, randf_range(-0.6, 0.6))
		skin.add_child(strip)
	Plume.scatter(game, (pillar["node"] as Node3D).position + Vector3(0, 0.8, 0), 14, 0.6, Color(0.6, 0.58, 0.62), 4.0, 0.16)
