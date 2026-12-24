class_name AltarFloor
extends RefCounted
## 외우주의 싸우는 바닥: 떠 있는 제단의 검푸른 돌판. 반듯한 판 사이에 별자리를 새긴 둥근 판이 드문드문 있다.
## 8m마다 되풀이되며 1m가 32픽셀이다. 빛나는 선은 가장자리에만 두고 바닥은 조용하게 둔다.

const SIZE := 256
const CELL := 64
const STONE := Color(0.28, 0.29, 0.37)
const SEAM := Color(0.05, 0.05, 0.12)
const INLAY := Color(0.42, 0.45, 0.6)

static var _made: StandardMaterial3D


static func material() -> StandardMaterial3D:
	if _made != null:
		return _made
	var color := Image.create_empty(SIZE, SIZE, false, Image.FORMAT_RGB8)
	var height := Image.create_empty(SIZE, SIZE, false, Image.FORMAT_RGB8)
	var grain := FastNoiseLite.new()
	grain.seed = 21
	grain.frequency = 0.05
	var wear := FastNoiseLite.new()
	wear.seed = 5
	wear.frequency = 0.022
	for y in SIZE:
		for x in SIZE:
			var rough := grain.get_noise_2d(x, y) * 0.5 + 0.5
			var old := wear.get_noise_2d(x, y) * 0.5 + 0.5
			var item := _at(x, y, rough, old)
			color.set_pixel(x, y, item[0])
			height.set_pixel(x, y, Color(item[1], item[1], item[1]))
	height.bump_map_to_normal_map(2.4)
	color.generate_mipmaps()
	height.generate_mipmaps()
	_made = StandardMaterial3D.new()
	_made.albedo_texture = ImageTexture.create_from_image(color)
	_made.normal_enabled = true
	_made.normal_texture = ImageTexture.create_from_image(height)
	_made.metallic_specular = 0.3
	_made.roughness = 0.65
	_made.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS_ANISOTROPIC
	_made.uv1_triplanar = true
	_made.uv1_world_triplanar = true
	_made.uv1_scale = Vector3.ONE / 8.0
	return _made


## [색, 높이]
static func _at(x: int, y: int, rough: float, old: float) -> Array:
	# 가운데 4m의 둥근 판
	var from := Vector2(x - 128, y - 128)
	var r := from.length()
	if r < 62.0:
		var c := STONE.lightened(0.03).darkened(rough * 0.18)
		if r > 60.0:
			return [SEAM, 0.1]
		if (r > 52.0 and r < 53.5) or (r > 30.0 and r < 31.2):
			return [c.darkened(0.35), 0.4]
		# 여덟 갈래의 별
		var turn := absf(wrapf(from.angle(), -PI / 8.0, PI / 8.0))
		if r > 5.0 and r < 30.0 and turn * r < (30.0 - r) * 0.16:
			return [c.lerp(INLAY, 0.35 if old < 0.62 else 0.1), 0.6]
		# 바깥 띠의 눈금
		if r > 53.5 and int((from.angle() + PI) * 24.0 / TAU * 4.0) % 4 == 0:
			return [c.darkened(0.25), 0.45]
		return [c, 0.72]
	@warning_ignore("integer_division")
	var row := y / CELL
	@warning_ignore("integer_division")
	var column := x / CELL
	# 칸을 하나로 두거나 둘로 나눈다
	var luck := hash([column, row, 4]) % 4
	var w := CELL if luck != 1 else CELL >> 1
	var h := CELL if luck != 2 else CELL >> 1
	var px := x % w
	var py := y % h
	@warning_ignore("integer_division")
	var tone := hash([x / w, y / h, luck]) % 100 / 100.0
	var side := mini(mini(px, w - 1 - px), mini(py, h - 1 - py))
	var base := STONE.darkened(tone * 0.14 + rough * 0.17)
	var chip := 1 + int(rough * 3.2 * old)
	if side < chip:
		return [SEAM, 0.12]
	if side == chip:
		return [base.lightened(0.1), 0.72]
	if luck == 3 and side == 9:
		return [base.darkened(0.3), 0.45]
	return [base, 0.68 + rough * 0.1]
