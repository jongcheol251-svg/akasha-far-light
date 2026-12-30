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
## 흔들리는 나무와 덤불(_flush에 이름을 준 더미)
var _woods: Array[Node3D] = []
var _swaying: bool = false
## 지금까지 이어 붙인 난간의 수
var _rails: int = 0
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


## 맵 부품(map_parts.gd)을 쓰는 지역의 이름. 없으면 빈 말
func region() -> String:
	return ""


## 장치의 겉모습. 없으면 원래 상자를 빛나게만 한다
func dress(prop: Prop) -> Node3D:
	if region() == "":
		return null
	match prop.data.get("role", ""):
		"fountain":
			return MapParts.node(region(), MapParts.HEALER[region()]) if MapParts.HEALER.has(region()) else null
		"vending":
			return MapParts.node("starfall", "prop_vending_a")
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
	var parts: Array = MapParts.PILLAR[region()]
	var node := MapParts.node(region(), parts[rng.randi() % parts.size()])
	# 뒤에 선 사람을 덜 가리게 조금 낮춘다
	node.scale = Vector3(radius / MapParts.PILLAR_WIDE, 0.8, radius / MapParts.PILLAR_WIDE)
	parent.add_child(node)


## 방 밖의 것들이 흔들린다. 모아 그린 더미를 바닥에서부터 기울인다
func sway(power: float) -> void:
	if power <= 0.0 and not _swaying:
		return
	_swaying = power > 0.0
	var clock := Time.get_ticks_msec() * 0.001
	for node in _woods:
		var lean := Vector3(sin(clock * 21.0), 0, cos(clock * 17.0)) * 0.05 * power
		node.basis = Basis(Vector3.RIGHT, Vector3(lean.x, 1.0, lean.z), Vector3.BACK)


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
	var node := MeshInstance3D.new()
	node.mesh = Forms.block(size)
	node.material_override = m
	node.position = at
	node.rotation.y = turn
	(parent if parent != null else self).add_child(node)
	return node


## 만들어 둔 모양 하나를 놓는다
func _form(mesh: Mesh, at: Vector3, size: Vector3, m: Material, turn: float = 0.0, parent: Node3D = null) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = m
	node.position = at
	node.rotation.y = turn
	node.scale = size
	(parent if parent != null else self).add_child(node)
	return node


## 바닥에서 bottom만큼 위에 놓인 원기둥. 여섯 모 이하는 각을 살리고, 그보다 많으면 둥글게 만든다
func _drum(parent: Node3D, radius: float, high: float, bottom: float, m: Material, sides: int = 10, top: float = -1.0) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = Forms.drum(radius, radius if top < 0.0 else top, high, sides if sides <= 6 else maxi(sides, 20))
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
	_heap(Forms.unit_block(size), Transform3D(Basis(Vector3.UP, turn) * Basis(Vector3.RIGHT, lean) * Basis.from_scale(size), at), m)


## 같은 모양과 재질끼리 모아 두었다가 _flush에서 한꺼번에 그린다. shade가 거짓이면 그림자를 만들지 않는다
func _heap(mesh: Mesh, place: Transform3D, m: Material, shade: bool = true) -> void:
	var key := [mesh, m, shade]
	if not _piles.has(key):
		_piles[key] = [] as Array[Transform3D]
	(_piles[key] as Array[Transform3D]).append(place)


## 맵 부품 하나를 모아 그릴 더미에 넣는다
func _part(part: String, at: Vector3, size: Vector3 = Vector3.ONE, turn: float = 0.0, shade: bool = true) -> void:
	_heap(MapParts.mesh(region(), part), _put(at, size, turn), null, shade)


## 한 변(_side의 노드)을 따라 2m짜리 난간을 이어 붙인다. every개마다 하나는 fancy로 하고 그 자리들을 돌려준다
## 카메라 쪽의 변은 사람을 가리지 않게 낮춘다. skip에 걸린 자리는 비운다
func _rail(node: Node3D, length: float, away: float, off: float, plain: String, fancy: String, every: int, skip: Callable = Callable()) -> Array[Vector3]:
	var out: Array[Vector3] = []
	var count := maxi(roundi(length / 2.0), 1)
	var low := node.basis.z.z * away > 0.3
	for i in count:
		var place := node.transform * Transform3D(Basis(Vector3.UP, PI if away > 0.0 else 0.0), Vector3((i + 0.5) / count * length - length * 0.5, 0, off * away))
		if skip.is_valid() and skip.call(place.origin):
			continue
		_rails += 1
		var marked := _rails % every == 0
		_heap(MapParts.mesh(region(), fancy if marked else plain), place.scaled_local(Vector3(length / count * 0.5, 0.55 if low else 0.85, 1.0)), null)
		if marked:
			out.append(place.origin)
	return out


static func _put(at: Vector3, size: Vector3, turn: float = 0.0, lean: float = 0.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, turn) * Basis(Vector3.RIGHT, lean) * Basis.from_scale(size), at)


func _flush(parent: Node3D = null, woods: bool = false) -> void:
	for key: Array in _piles:
		var node := _crowd(_piles[key], key[0], key[1], key[2])
		(parent if parent != null else self).add_child(node)
		if woods:
			_woods.append(node)
	_piles.clear()


static func _crowd(places: Array[Transform3D], mesh: Mesh, m: Material, shade: bool = true) -> MultiMeshInstance3D:
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = mesh
	multi.instance_count = places.size()
	for i in places.size():
		multi.set_instance_transform(i, places[i])
	var node := MultiMeshInstance3D.new()
	node.multimesh = multi
	node.material_override = m
	if not shade:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node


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


## 움직이는 것의 무늬를 그 물건에 붙인다. 바닥과 벽의 재질은 이웃한 판의 무늬가 이어지도록 세계 좌표에 그려지는데,
## 움직이는 물건에 그대로 쓰면 무늬는 제자리에 남고 물건만 미끄러진다. 움직이는 것은 만든 뒤 반드시 이것을 부른다
static func carry(node: Node) -> void:
	if node is MeshInstance3D:
		var piece := node as MeshInstance3D
		if piece.material_override != null:
			piece.material_override = _bound(piece.material_override, piece.scale)
		elif piece.mesh != null:
			for i in piece.mesh.get_surface_count():
				var now := piece.get_active_material(i)
				if now != _bound(now, piece.scale):
					piece.set_surface_override_material(i, _bound(now, piece.scale))
	elif node is MultiMeshInstance3D and (node as MultiMeshInstance3D).multimesh != null:
		# 한꺼번에 그리는 조각들은 재질이 하나다
		var many := node as MultiMeshInstance3D
		var worn := many.material_override if many.material_override != null else many.multimesh.mesh.surface_get_material(0)
		if worn != null and _bound(worn, Vector3.ONE) != worn:
			many.material_override = _bound(worn, Vector3.ONE)
	for child in node.get_children():
		carry(child)


## 같은 재질에서 무늬만 물건을 따라가게 한 것. 늘여 놓은 물건도 무늬의 크기는 그대로다
static func _bound(from: Material, size: Vector3) -> Material:
	var m := from as StandardMaterial3D
	if m == null or not m.uv1_world_triplanar:
		return from
	var key := "bound%d%s" % [m.get_instance_id(), size.snappedf(0.01)]
	if not _mats.has(key):
		var out := m.duplicate() as StandardMaterial3D
		out.uv1_world_triplanar = false
		out.uv1_scale = m.uv1_scale * size
		_mats[key] = out
	return _mats[key]


## 칠한 철판: 이음새가 옅고 도트의 얼룩이 있다
static func painted(color: Color, seed_value: int) -> StandardMaterial3D:
	var key := "paint%s" % color
	if not _mats.has(key):
		_mats[key] = _tiles(color, color.darkened(0.3), 2, seed_value, false)
	return _mats[key]


## 세로로 결이 난 재질: 나무껍질과 깎아지른 바위. stretch가 클수록 결이 촘촘하다
static func _grain(base: Color, deep: Color, seed_value: int, stretch: int, tile: float) -> StandardMaterial3D:
	var maker := FastNoiseLite.new()
	maker.seed = seed_value
	maker.frequency = 0.03
	maker.fractal_octaves = 4
	var size := 128
	var spots := maker.get_seamless_image(size, size)
	var color := Image.create_empty(size, size, false, Image.FORMAT_RGB8)
	var height := Image.create_empty(size, size, false, Image.FORMAT_RGB8)
	for y in size:
		for x in size:
			var v := spots.get_pixel((x * stretch) % size, y).r
			# 색은 다섯 단계로 끊어 도트처럼 보이게 한다
			color.set_pixel(x, y, deep.lerp(base, roundf(smoothstep(0.25, 0.72, v) * 5.0) / 5.0))
			height.set_pixel(x, y, Color(v, v, v))
	height.bump_map_to_normal_map(3.4)
	color.generate_mipmaps()
	height.generate_mipmaps()
	var m := StandardMaterial3D.new()
	m.albedo_texture = ImageTexture.create_from_image(color)
	m.normal_enabled = true
	m.normal_texture = ImageTexture.create_from_image(height)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS_ANISOTROPIC
	m.roughness = 0.85
	m.metallic_specular = 0.2
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE / tile
	return m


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


## 포도처럼 알이 뭉친 작은 송이. at은 꼭지의 자리
func _grapes(at: Vector3, size: float) -> void:
	var count := 0
	for layer: Array in [[5, 0.12, 0.0], [4, 0.095, -0.09], [3, 0.06, -0.17], [1, 0.0, -0.24]]:
		for i in int(layer[0]):
			var way := i * TAU / float(layer[0]) + float(layer[2]) * 8.0
			var paint := light(Color(0.66, 0.36, 0.95), 0.7) if count % 4 == 0 else flat(Color(0.46, 0.2, 0.66))
			_heap(Forms.blob(0, 0.0, 10), _put(at + Vector3(cos(way) * float(layer[1]), layer[2], sin(way) * float(layer[1])) * size, Vector3.ONE * 0.068 * size), paint)
			count += 1
