class_name StageSet
extends Node3D
## 지역 하나의 2.5D 배경. 방의 모양은 그대로 쓰고 겉모습만 바꾼다. 싸우는 바닥 위에는 아무것도 놓지 않는다.
## 지역마다 build()와 아래의 빛, 문, 기둥을 바꿔 쓰고 Stage.SETS에 더한다.

static var _mats: Dictionary = {}
var game: Game
var _floor: RoomFloor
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


## 해(달)의 방향, 색, 세기
func moon() -> Array:
	return [Vector3(-52, 34, 0), Color(0.7, 0.75, 1.0), 0.7]


## 문의 가운데 판
func gate(_open: bool) -> Material:
	return flat(Color.GRAY)


## 문틀과 기둥
func frame() -> StandardMaterial3D:
	return flat(Color.GRAY)


## 기둥 윗면의 둘레
func rim() -> Material:
	return light(Color.WHITE, 0.9)


## 기둥에 곱하는 색. 몸을 숨기는 곳이므로 바닥보다 밝게
func pillar_tint() -> Color:
	return Color(1.9, 1.85, 1.9)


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


func _lamp(at: Vector3, color: Color, energy: float, reach: float) -> OmniLight3D:
	var lamp := OmniLight3D.new()
	lamp.position = at
	lamp.light_color = color
	lamp.light_energy = energy
	lamp.omni_range = reach
	lamp.light_specular = 0.15
	add_child(lamp)
	return lamp


func _clear_behind(x: float, z: float, wide: float) -> bool:
	for i in range(-2, 3):
		for back: float in [0.0, 2.0, 4.0, 7.0]:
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
