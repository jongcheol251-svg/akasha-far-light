class_name CosmosSet
extends OuterSet
## 먼 빛의 유물을 만나는 곳. 공간의 균열 너머, 우주 한가운데에 놓인 유리 바닥이다. 어느 지역에서 들어와도 같다.

const VIOLET := Color(0.72, 0.52, 1.0)
const COMETS := 5

var _comets: Array[Dictionary] = []


func night() -> Environment:
	var e := dusk(Color(0.012, 0.008, 0.045), Color(0.66, 0.6, 0.95), Color(0.1, 0.05, 0.2))
	e.ambient_light_energy = 0.85
	e.fog_enabled = false
	e.glow_intensity = 0.8
	return e


func moon() -> Array:
	return [Vector3(-58, -24, 0), Color(0.86, 0.8, 1.0), 0.8]


func gate(open: bool) -> Material:
	return light(Color(0.78, 0.66, 1.0), 1.0) if open else frame()


func rim() -> Material:
	return light(VIOLET, 0.9)


func build() -> void:
	_floor = StageSet.floor_of()
	_rng.seed = 77
	var deck := MeshInstance3D.new()
	deck.mesh = _floor.mesh(true)
	var glass := ShaderMaterial.new()
	glass.shader = preload("res://scripts/look/cosmos_floor.gdshader")
	deck.material_override = glass
	add_child(deck)
	_sky()
	var spare := LAMP_EVERY * 0.5
	for i in _floor.outer.size():
		spare = _edge(_floor.outer[i], _floor.outer[(i + 1) % _floor.outer.size()], spare)
	_planets()
	_shards()
	_sparks(Color(0.86, 0.78, 1.0), 1.8, 90, Vector3(0, -1.0, 0), Vector3(_floor.half.x + 7.0, 4.0, _floor.half.y + 7.0), 0.5)
	for i in COMETS:
		var node := Node3D.new()
		add_child(node)
		_box(Vector3(0.16, 0.16, 0.16), Vector3.ZERO, light(Color(1.0, 0.96, 0.9), 2.2), 0.0, node)
		for k in 7:
			_box(Vector3(0.5, 0.1 - k * 0.011, 0.1 - k * 0.011), Vector3(-0.35 - k * 0.46, 0, 0), light(VIOLET.lerp(Color(0.3, 0.4, 1.0), k / 7.0), 1.6 - k * 0.2), 0.0, node)
		_comets.append({"node": node, "wait": i * 0.9, "time": 0.0, "from": Vector3.ZERO})


func _sky() -> void:
	var m := ShaderMaterial.new()
	m.shader = preload("res://scripts/look/cosmos.gdshader")
	m.set_shader_parameter("noise", noise())
	var plane := PlaneMesh.new()
	plane.size = Vector2(300, 260)
	var node := Shapes.instance(plane, m, Vector3(0, -16.0, -20))
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


## 둘레는 가는 빛의 선과 떠 있는 조각뿐이다
func _edge(a: Vector2, b: Vector2, spare: float) -> float:
	var length := a.distance_to(b)
	var along := (b - a) / length
	var middle := (a + b) * 0.5
	_box(Vector3(length + 0.06, 0.07, 0.1), Vector3(middle.x, 0.0, middle.y), light(VIOLET, 1.5), -along.angle())
	var out := Vector2(along.y, -along.x)
	if _floor.contains(Vector3(middle.x + out.x * 0.3, 0, middle.y + out.y * 0.3), 0.0, true):
		out = -out
	while spare < length:
		var p := a + along * spare
		if not _floor.doors.any(func(d: Vector2) -> bool: return d.distance_to(p) < 2.4):
			_crystal(p + out * 0.9)
		spare += LAMP_EVERY
	return spare - length


## 뒤쪽 하늘의 고리 달린 행성과 작은 달들
func _planets() -> void:
	var back := -_floor.half.y
	for item: Array in [[Vector3(-_floor.half.x * 0.62, 0.5, back - 9.0), 3.6, Color(0.5, 0.36, 0.85), true], [Vector3(_floor.half.x * 0.7, -1.0, back - 7.0), 1.7, Color(0.3, 0.62, 0.86), false],
			[Vector3(_floor.half.x + 5.5, -4.0, 2.0), 1.2, Color(0.9, 0.55, 0.62), false], [Vector3(-_floor.half.x - 6.0, -5.0, 5.0), 2.0, Color(0.36, 0.42, 0.8), true]]:
		var node := Node3D.new()
		node.position = item[0]
		add_child(node)
		var size: float = item[1]
		# 층층이 다른 색의 납작한 원판을 쌓아 도트처럼 각진 공을 만든다
		for k in 13:
			var up := (k - 6) / 6.5
			var disc := CylinderMesh.new()
			disc.top_radius = size * sqrt(1.0 - up * up)
			disc.bottom_radius = disc.top_radius
			disc.height = size / 6.5
			disc.radial_segments = 20
			disc.rings = 0
			var tone: Color = item[2]
			node.add_child(Shapes.instance(disc, light(tone.lightened(0.18) if k % 3 == 0 else tone.darkened(0.1 + 0.05 * (6 - k)) if k < 6 else tone, 0.55), Vector3(0, up * size, 0)))
		if item[3]:
			var ring := TorusMesh.new()
			ring.inner_radius = size * 1.45
			ring.outer_radius = size * 1.85
			ring.rings = 40
			ring.ring_segments = 4
			var band := Shapes.instance(ring, light(Color(0.95, 0.85, 1.0), 0.8), Vector3.ZERO)
			band.scale.y = 0.12
			node.add_child(band)
			node.rotation.z = 0.38
			node.rotation.x = 0.25
		_drift.append({"node": node, "y": node.position.y, "shift": size, "axis": Vector3.UP, "speed": 0.06})


## 바닥 둘레에 떠 있는 부서진 공간의 조각
func _shards() -> void:
	for i in 34:
		var turn := _rng.randf() * TAU
		var far := _rng.randf_range(1.15, 1.7)
		var at := Vector3(sin(turn) * _floor.half.x * far, _rng.randf_range(-3.0, 1.6), cos(turn) * _floor.half.y * far)
		if at.z > _floor.half.y:
			at.y = _rng.randf_range(-6.0, -3.5)
		var body := SphereMesh.new()
		body.radius = 0.5
		body.height = 1.5
		body.radial_segments = 4
		body.rings = 1
		var node := Shapes.instance(body, light(VIOLET.lerp(STAR, _rng.randf()), _rng.randf_range(0.35, 0.9)), at)
		node.scale = Vector3.ONE * _rng.randf_range(0.25, 0.8)
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
		_drift.append({"node": node, "y": at.y, "shift": _rng.randf() * TAU, "axis": Vector3(_rng.randf() - 0.5, 1, 0).normalized(), "speed": _rng.randf_range(0.2, 0.7)})


func _process(delta: float) -> void:
	super(delta)
	for item in _comets:
		var node: Node3D = item["node"]
		item["wait"] -= delta
		node.visible = item["wait"] <= 0.0
		if not node.visible:
			continue
		if item["time"] <= 0.0:
			item["from"] = Vector3(randf_range(-26, 8), randf_range(-7.0, -4.0), randf_range(-24, 4))
		item["time"] += delta
		node.position = item["from"] + Vector3(17.0, 0, 7.0) * float(item["time"])
		node.rotation.y = -0.39
		if item["time"] > 1.5:
			item["time"] = 0.0
			item["wait"] = randf_range(1.0, 4.0)


## 먼 빛: 가운데에 떠 있는 별
func dress(prop: Prop) -> Node3D:
	if prop.data.get("role", "") != "far":
		return null
	var out := Node3D.new()
	var star := Node3D.new()
	star.position.y = 1.35
	out.add_child(star)
	for i in 3:
		for up: float in [1.0, -1.0]:
			var cone := CylinderMesh.new()
			cone.top_radius = 0.0
			cone.bottom_radius = 0.2
			cone.height = 0.95 if i == 0 else 0.6
			cone.radial_segments = 4
			var ray := Shapes.instance(cone, light(Color(1.0, 0.95, 1.0) if i == 0 else VIOLET, 1.9), Vector3.ZERO)
			ray.rotation = [Vector3(0 if up > 0 else PI, 0, 0), Vector3(0, 0, PI * 0.5 * up), Vector3(PI * 0.5 * up, 0, 0)][i]
			ray.position = ray.basis.y * cone.height * 0.5
			star.add_child(ray)
	_drift.append({"node": star, "y": 1.35, "shift": 0.0, "axis": Vector3.UP, "speed": 0.9})
	var swirl := Plume.cubes(out, 40, 1.8, 1.5, VIOLET, 0.5, 1.1, 0.09)
	swirl.gravity = Vector3.ZERO
	swirl.orbit_velocity_min = 0.0
	_lamp(prop.position + Vector3(0, 1.6, 0.8), VIOLET, 3.2, 9.0)
	return out
