class_name StageSet
extends Node3D
## 지역 하나의 2.5D 배경. 방의 모양은 그대로 쓰고 겉모습만 바꾼다. 싸우는 바닥 위에는 걸리는 것을 놓지 않는다(장식은 clutter.gd).
## 지역마다 build()와 아래의 빛, 문, 기둥을 바꿔 쓰고 Stage.SETS에 더한다.

static var _mats: Dictionary = {}
static var _noise: ImageTexture
static var _soft: GradientTexture2D
var game: Game
var _floor: RoomFloor
var _piles: Dictionary = {}
var _rng := RandomNumberGenerator.new()


## 직사각형 방도 테두리로 바꿔 같은 방법으로 만든다
static func floor_of() -> RoomFloor:
	if Arena.floor != null:
		return Arena.floor
	var h := Arena.half
	var c := Arena.cut
	var points: Array = [Vector2(-h.x, -h.y), Vector2(h.x, -h.y), Vector2(h.x, h.y), Vector2(-h.x, h.y)]
	if c > 0.0:
		points = [Vector2(-h.x + c, -h.y), Vector2(h.x - c, -h.y), Vector2(h.x, -h.y + c), Vector2(h.x, h.y - c),
			Vector2(h.x - c, h.y), Vector2(-h.x + c, h.y), Vector2(-h.x, h.y - c), Vector2(-h.x, -h.y + c)]
	return RoomFloor.make({"outer": points, "doors": [Vector2(-5.5, -h.y), Vector2(0, -h.y), Vector2(5.5, -h.y)], "center": Vector2.ZERO, "start": Vector2.ZERO})


func build() -> void:
	_floor = floor_of()
	_rng.seed = hash([_floor.half, _floor.area])


# --- 지역마다 다른 것 ---

func night() -> Environment:
	return dusk(Color.BLACK, Color.WHITE, Color.BLACK)


## 장치의 겉모습. 없으면 원래 상자를 빛나게만 한다
func dress(_prop: Prop) -> Node3D:
	return null


## 해(달)의 방향, 색, 세기
func moon() -> Array:
	return [Vector3(-52, 34, 0), Color(0.7, 0.75, 1.0), 0.7]


## 문의 가운데 판
func gate(_open: bool) -> Material:
	return flat(Color.GRAY)


## 문틀
func frame() -> StandardMaterial3D:
	return flat(Color.GRAY)


## 몸을 숨기거나 돌진을 유인하는 기둥. 지역마다 다르게 생겼다. parent의 원점이 바닥이고, 밑동의 반지름(radius)이 부딪히는 넓이다
func pillar(parent: Node3D, radius: float, rng: RandomNumberGenerator) -> void:
	_drum(parent, radius, 1.4, 0.0, frame(), 12)
	rng.randi()


## 웅덩이의 물빛
func water() -> Color:
	return Terrain.COLORS["water"]


static func dusk(back: Color, ambient: Color, fog: Color) -> Environment:
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = back
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = ambient
	e.ambient_light_energy = 0.6
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_exposure = 1.15
	e.tonemap_white = 2.2
	e.glow_enabled = true
	e.glow_intensity = 0.5
	e.glow_bloom = 0.03
	e.ssao_enabled = true
	e.ssao_intensity = 2.4
	e.fog_enabled = true
	e.fog_light_color = fog
	e.fog_density = 0.004
	e.fog_height = -7.0
	e.fog_height_density = 0.08
	e.adjustment_enabled = true
	e.adjustment_saturation = 1.12
	e.adjustment_contrast = 1.05
	return e


# --- 만들기 ---

func _box(size: Vector3, at: Vector3, m: Material, turn: float = 0.0, parent: Node3D = null) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = m
	node.position = at
	node.rotation.y = turn
	(parent if parent != null else self).add_child(node)
	return node


## 바닥에서 bottom만큼 위에 놓인 원기둥. 각이 지게 만들어 도트와 어울린다
func _drum(parent: Node3D, radius: float, high: float, bottom: float, m: Material, sides: int = 10, top: float = -1.0) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.bottom_radius = radius
	mesh.top_radius = radius if top < 0.0 else top
	mesh.height = high
	mesh.radial_segments = sides
	mesh.rings = 1
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = m
	node.position.y = bottom + high * 0.5
	parent.add_child(node)
	return node


## 무늬는 같고 더 밝은 재질. 기둥은 몸을 숨기는 곳이라 바닥보다 눈에 띄어야 한다
static func bright(m: StandardMaterial3D, tint: Color) -> StandardMaterial3D:
	var key := "bright%d%s" % [m.get_instance_id(), tint]
	if not _mats.has(key):
		var out: StandardMaterial3D = m.duplicate()
		out.albedo_color = tint
		_mats[key] = out
	return _mats[key]


## 재질마다 모아 두었다가 _flush에서 한꺼번에 그리는 상자. 나무와 건물처럼 많은 것에 쓴다
func _pile(size: Vector3, at: Vector3, m: Material, turn: float = 0.0, lean: float = 0.0) -> void:
	if not _piles.has(m):
		_piles[m] = [] as Array[Transform3D]
	(_piles[m] as Array[Transform3D]).append(Transform3D(Basis(Vector3.UP, turn) * Basis(Vector3.RIGHT, lean) * Basis.from_scale(size), at))


func _flush(parent: Node3D = null) -> void:
	for m: Material in _piles:
		(parent if parent != null else self).add_child(RoomView._many(_piles[m], m))
	_piles.clear()


## 테두리 모양의 얇은 바닥
func _sheet(points: Array, height: float, m: Material, parent: Node3D = null) -> void:
	var node := MeshInstance3D.new()
	node.mesh = Terrain._sheet(RoomFloor._loop(points, false))
	node.position.y = height
	node.material_override = m
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	(parent if parent != null else self).add_child(node)


func _liquid(edges: PackedVector4Array, shallow: bool) -> ShaderMaterial:
	var count := edges.size()
	edges.resize(64)
	var m := ShaderMaterial.new()
	m.shader = preload("res://scripts/look/sea.gdshader")
	m.set_shader_parameter("edges", edges)
	m.set_shader_parameter("count", mini(count, 64))
	m.set_shader_parameter("noise", noise())
	m.set_shader_parameter("shallow", 1.0 if shallow else 0.0)
	return m


func _lamp(at: Vector3, color: Color, energy: float, reach: float) -> OmniLight3D:
	var lamp := OmniLight3D.new()
	lamp.position = at
	lamp.light_color = color
	lamp.light_energy = energy
	lamp.omni_range = reach
	lamp.light_specular = 0.15
	add_child(lamp)
	return lamp


## 테두리의 한 변을 만들 노드. 변의 가운데에 놓고 x가 변을 따라간다. 돌려주는 값: [노드, 바깥 방향(z의 부호), 바깥 방향]
func _side(a: Vector2, b: Vector2) -> Array:
	var along := (b - a).normalized()
	var out := Vector2(along.y, -along.x)
	var middle := (a + b) * 0.5
	if _floor.contains(Vector3(middle.x + out.x * 0.3, 0, middle.y + out.y * 0.3)):
		out = -out
	var node := Node3D.new()
	node.position = Vector3(middle.x, 0, middle.y)
	node.rotation.y = -along.angle()
	add_child(node)
	return [node, signf(node.basis.z.x * out.x + node.basis.z.z * out.y), out]


## 떠오르는 작은 빛 조각
func _sparks(color: Color, power: float, amount: int, at: Vector3, box: Vector3, speed: float) -> void:
	var out := CPUParticles3D.new()
	var cube := BoxMesh.new()
	cube.size = Vector3.ONE * 0.07
	cube.material = light(color, power)
	out.mesh = cube
	out.amount = amount
	out.lifetime = 6.0
	out.preprocess = 6.0
	out.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	out.emission_box_extents = box
	out.direction = Vector3.UP
	out.spread = 25.0
	out.gravity = Vector3.ZERO
	out.initial_velocity_min = speed * 0.4
	out.initial_velocity_max = speed
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	out.position = at
	add_child(out)


## 비스듬히 내려오는 빛줄기
func _shafts(tone: Color = Color(0, 0, 0, 0)) -> void:
	for i in 6:
		var m := ShaderMaterial.new()
		m.shader = preload("res://scripts/look/shaft.gdshader")
		m.set_shader_parameter("shift", i * 1.7)
		m.set_shader_parameter("power", 0.17 if i < 4 else 0.1)
		if tone.a > 0.0:
			m.set_shader_parameter("tint", tone)
		var quad := QuadMesh.new()
		quad.size = Vector2(_rng.randf_range(4.0, 7.0), 20.0)
		var node := Shapes.instance(quad, m, Vector3((i - 2.5) * _floor.half.x * 0.62, 5.5, -_floor.half.y - 6.5 + (i % 2) * 3.0))
		node.rotation_degrees = Vector3(0, 0, -24)
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)


func _fall(size: Vector2, at: Vector3, turn: float, speed: float, parent: Node3D = null, colors: Array = []) -> void:
	var m := ShaderMaterial.new()
	m.shader = preload("res://scripts/look/fall.gdshader")
	m.set_shader_parameter("noise", noise())
	m.set_shader_parameter("size", size)
	m.set_shader_parameter("speed", speed)
	if not colors.is_empty():
		m.set_shader_parameter("deep", colors[0])
		m.set_shader_parameter("bright", colors[1])
	var quad := QuadMesh.new()
	quad.size = size
	var node := Shapes.instance(quad, m, at)
	node.rotation.y = turn
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	(parent if parent != null else self).add_child(node)


func _mist(at: Vector3, wide: float, color: Color = Color(0.7, 0.92, 0.95, 0.13)) -> void:
	if _soft == null:
		_soft = GradientTexture2D.new()
		_soft.fill = GradientTexture2D.FILL_RADIAL
		_soft.fill_from = Vector2(0.5, 0.5)
		_soft.fill_to = Vector2(1.0, 0.5)
		_soft.gradient = Gradient.new()
		_soft.gradient.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
		_soft.width = 32
		_soft.height = 32
	var key := "mist%s" % color
	if not _mats.has(key):
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		m.albedo_texture = _soft
		m.albedo_color = color
		_mats[key] = m
	var out := CPUParticles3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(4.0, 2.6)
	quad.material = _mats[key]
	out.mesh = quad
	out.amount = 9
	out.lifetime = 5.0
	out.preprocess = 5.0
	out.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	out.emission_box_extents = Vector3(wide * 0.5, 0.2, 0.6)
	out.direction = Vector3(0, 0.4, 1)
	out.spread = 30.0
	out.gravity = Vector3.ZERO
	out.initial_velocity_min = 0.3
	out.initial_velocity_max = 0.7
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	out.position = at
	add_child(out)


## 뒤에 세운 것이 방의 다른 쪽을 가리지 않는가
func _clear_behind(x: float, z: float, wide: float, deep: float = 7.0) -> bool:
	for i in range(-2, 3):
		for back: float in [0.0, 2.0, 4.0, 7.0, deep]:
			if _floor.contains(Vector3(x + i * wide * 0.25, 0, z - back)):
				return false
	return true


# --- 재질: 한 번 만들어 계속 쓴다 ---

static func light(color: Color, power: float) -> StandardMaterial3D:
	var key := "light%s%.1f" % [color, power]
	if not _mats.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = color
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = power
		_mats[key] = m
	return _mats[key]


static func flat(color: Color) -> StandardMaterial3D:
	var key := "flat%s" % color
	if not _mats.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = color
		m.roughness = 0.5
		_mats[key] = m
	return _mats[key]


static func _tiles(base: Color, seam: Color, cells: int, seed_value: int, staggered: bool = true) -> StandardMaterial3D:
	var size := 128
	var noise := FastNoiseLite.new()
	noise.seed = seed_value
	noise.frequency = 0.06
	var color := Image.create_empty(size, size, false, Image.FORMAT_RGB8)
	var height := Image.create_empty(size, size, false, Image.FORMAT_RGB8)
	@warning_ignore("integer_division")
	var step := size / cells
	for y in size:
		for x in size:
			@warning_ignore("integer_division")
			var row := y / step
			@warning_ignore("integer_division")
			var cx := (x + (step / 2 if staggered and row % 2 == 1 else 0)) % size
			var joint := cx % step == 0 or y % step == 0
			@warning_ignore("integer_division")
			var tone := hash([cx / step, row, seed_value]) % 100 / 100.0
			var wear := noise.get_noise_2d(x, y) * 0.5 + 0.5
			var c := base.lightened(tone * 0.09).darkened(wear * 0.3)
			if joint:
				c = seam
			elif cx % step == 1 or y % step == 1:
				c = c.lightened(0.12)
			color.set_pixel(x, y, c)
			var h := 0.15 if joint else 0.75 + wear * 0.2
			height.set_pixel(x, y, Color(h, h, h))
	height.bump_map_to_normal_map(2.2)
	color.generate_mipmaps()
	height.generate_mipmaps()
	var m := StandardMaterial3D.new()
	m.albedo_texture = ImageTexture.create_from_image(color)
	m.normal_enabled = true
	m.normal_texture = ImageTexture.create_from_image(height)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS_ANISOTROPIC
	m.roughness = 0.6
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE * 0.25
	return m


## 칠한 철판: 이음새가 옅고 도트의 얼룩이 있다
static func painted(color: Color, seed_value: int) -> StandardMaterial3D:
	var key := "paint%s" % color
	if not _mats.has(key):
		_mats[key] = _tiles(color, color.darkened(0.3), 2, seed_value, false)
	return _mats[key]


## 풀밭과 모래: 세 가지 색이 얼룩진 도트. 8m마다 되풀이된다
static func _soil(a: Color, b: Color, c: Color, seed_value: int) -> StandardMaterial3D:
	var maker := FastNoiseLite.new()
	maker.seed = seed_value
	maker.frequency = 0.03
	maker.fractal_octaves = 4
	var spots := maker.get_seamless_image(256, 256)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var color := Image.create_empty(256, 256, false, Image.FORMAT_RGB8)
	for y in 256:
		for x in 256:
			var v := spots.get_pixel(x, y).r + rng.randf_range(-0.06, 0.06)
			color.set_pixel(x, y, a if v < 0.42 else (b if v < 0.6 else c))
	color.generate_mipmaps()
	var m := StandardMaterial3D.new()
	m.albedo_texture = ImageTexture.create_from_image(color)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS_ANISOTROPIC
	m.roughness = 0.9
	m.metallic_specular = 0.1
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE / 8.0
	return m


static func noise() -> ImageTexture:
	if _noise == null:
		var maker := FastNoiseLite.new()
		maker.seed = 3
		maker.frequency = 0.035
		maker.fractal_octaves = 3
		var image := maker.get_seamless_image(128, 128)
		image.generate_mipmaps()
		_noise = ImageTexture.create_from_image(image)
	return _noise
