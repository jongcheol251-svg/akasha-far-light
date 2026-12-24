class_name IronFloor
extends RefCounted
## 아키츠의 싸우는 바닥: 제련소의 두꺼운 철판. 못을 박은 들보가 격자로 지나고 그 사이를 닳은 판과 쇠살이 메운다.
## 8m마다 되풀이되며 1m가 32픽셀이다. 쇳물과 헷갈리지 않게 붉은 기를 빼고 자줏빛으로 어둡게 칠한다.

const SIZE := 256
const BAY := 128
const BEAM := 20
const IRON := Color(0.34, 0.32, 0.37)
const SEAM := Color(0.08, 0.06, 0.11)
const RUST := Color(0.35, 0.22, 0.24)

static var _made: StandardMaterial3D


static func material() -> StandardMaterial3D:
	if _made != null:
		return _made
	var color := Image.create_empty(SIZE, SIZE, false, Image.FORMAT_RGB8)
	var height := Image.create_empty(SIZE, SIZE, false, Image.FORMAT_RGB8)
	var grain := FastNoiseLite.new()
	grain.seed = 17
	grain.frequency = 0.05
	for y in SIZE:
		for x in SIZE:
			@warning_ignore("integer_division")
			var bay := Vector2i(x / BAY, y / BAY)
			var item := _bay(x % BAY, y % BAY, bay.x + bay.y * 2, grain.get_noise_2d(x, y) * 0.5 + 0.5)
			color.set_pixel(x, y, item[0])
			height.set_pixel(x, y, Color(item[1], item[1], item[1]))
	height.bump_map_to_normal_map(2.6)
	color.generate_mipmaps()
	height.generate_mipmaps()
	_made = StandardMaterial3D.new()
	_made.albedo_texture = ImageTexture.create_from_image(color)
	_made.normal_enabled = true
	_made.normal_texture = ImageTexture.create_from_image(height)
	_made.metallic = 0.3
	_made.metallic_specular = 0.35
	_made.roughness = 0.6
	_made.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS_ANISOTROPIC
	_made.uv1_triplanar = true
	_made.uv1_world_triplanar = true
	_made.uv1_scale = Vector3.ONE / 8.0
	return _made


## 4m 한 칸. 왼쪽과 위에 들보가 지난다. 돌려주는 값: [색, 높이]
static func _bay(x: int, y: int, kind: int, rough: float) -> Array:
	if x < BEAM or y < BEAM:
		var across := y if y < BEAM and not x < BEAM else x
		var along := x if y < BEAM and not x < BEAM else y
		var base := IRON.lightened(0.07).darkened(rough * 0.12)
		if across == 0 or across == BEAM - 1:
			return [SEAM, 0.1]
		if across == 1 or across == BEAM - 2:
			return [base.lightened(0.12) if across == 1 else base.darkened(0.25), 0.9]
		# 못머리
		var nail := Vector2(across % 10 - 5, along % 16 - 8).length()
		if nail < 2.4 and absi(across - BEAM / 2) > 2:
			return [base.lightened(0.22) if across % 10 < 5 and along % 16 < 8 else base.darkened(0.12), 1.0]
		return [base, 0.85]
	var px := x - BEAM
	var py := y - BEAM
	var wide := BAY - BEAM
	var c := IRON.darkened(0.12 + rough * 0.14)
	if rough > 0.62:
		c = c.lerp(RUST, 0.4)
	if kind == 1:
		# 쇠살: 긴 틈이 나란하다
		var side := mini(mini(px, wide - 1 - px), mini(py, wide - 1 - py))
		if side > 10 and side <= 12:
			return [SEAM, 0.2]
		if side > 12:
			return [SEAM.lightened(0.02), 0.15] if py % 6 < 3 else [IRON.darkened(0.05), 0.75]
		return [c, 0.65]
	# 나뉜 판: 칸마다 이음새의 자리가 다르다
	var cut_x: int = [54, 0, 36, 72][kind]
	var cut_y: int = [54, 0, 72, 36][kind]
	if px == cut_x or py == cut_y:
		return [SEAM, 0.15]
	if px == cut_x + 1 or py == cut_y + 1:
		return [c.lightened(0.12), 0.7]
	var part := (1 if px > cut_x else 0) + (2 if py > cut_y else 0)
	c = c.darkened(0.05 * part) if kind != 2 else c.lightened(0.03 * part)
	if part == kind:
		# 미끄럼 방지 돌기
		var cx := px % 10
		var cy := py % 10
		var flip := (px / 10 + py / 10) % 2 == 0
		if (cx == cy if flip else cx == 9 - cy) and cx > 2 and cx < 7:
			return [c.lightened(0.15), 0.85]
	return [c, 0.65]
