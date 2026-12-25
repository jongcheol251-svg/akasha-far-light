class_name MetalWall
extends RefCounted
## 스타폴 시티의 건물 벽: 세로 골판, 큰 철판, 환기 덮개, 배관을 짜 맞춘 금속 외벽.
## 4m마다 되풀이되며 1m가 32픽셀이다. 싸우는 바닥보다 어둡고 보랏빛이 돌아 뒤로 물러나 보인다.

const SIZE := 128
const CELL := 32
const STEEL := Color(0.27, 0.25, 0.36)
const DARK := Color(0.07, 0.06, 0.12)
## 칸으로 나눈 자리와 종류: x, y, 너비, 높이(칸), 종류
const LAYOUT := [
	[0, 0, 2, 2, "plate"], [2, 0, 1, 3, "rib"], [3, 0, 1, 1, "vent"], [3, 1, 1, 2, "pipe"],
	[0, 2, 1, 2, "rib"], [1, 2, 1, 1, "vent"], [1, 3, 3, 1, "plate"],
]

static var _made: StandardMaterial3D


static func material() -> StandardMaterial3D:
	if _made != null:
		return _made
	var color := Image.create_empty(SIZE, SIZE, false, Image.FORMAT_RGB8)
	var height := Image.create_empty(SIZE, SIZE, false, Image.FORMAT_RGB8)
	var glow := Image.create_empty(SIZE, SIZE, false, Image.FORMAT_RGB8)
	for item: Array in LAYOUT:
		_panel(color, height, glow, Rect2i(item[0] * CELL, item[1] * CELL, item[2] * CELL, item[3] * CELL), item[4])
	height.bump_map_to_normal_map(2.4)
	for image: Image in [color, height, glow]:
		image.generate_mipmaps()
	_made = StandardMaterial3D.new()
	_made.albedo_texture = ImageTexture.create_from_image(color)
	_made.normal_enabled = true
	_made.normal_texture = ImageTexture.create_from_image(height)
	_made.emission_enabled = true
	_made.emission_texture = ImageTexture.create_from_image(glow)
	_made.emission_energy_multiplier = 0.9
	_made.metallic = 0.4
	_made.metallic_specular = 0.45
	_made.roughness = 0.48
	_made.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS_ANISOTROPIC
	_made.uv1_triplanar = true
	_made.uv1_world_triplanar = true
	_made.uv1_scale = Vector3.ONE * CELL / SIZE
	return _made


static func _panel(color: Image, height: Image, glow: Image, rect: Rect2i, kind: String) -> void:
	var shade := hash([rect.position, kind]) % 100 / 100.0
	var base := STEEL.lightened(shade * 0.08).darkened((1.0 - shade) * 0.1)
	var w := rect.size.x
	var h := rect.size.y
	for y in h:
		for x in w:
			var side := mini(mini(x, w - 1 - x), mini(y, h - 1 - y))
			# 위에서 흘러내린 얼룩
			var streak := hash([(rect.position.x + x) >> 1, 7]) % 100 / 100.0
			var c := base.darkened(0.1 * streak * (1.0 - float(y) / h))
			var up := 0.7
			if side == 0:
				c = DARK
				up = 0.1
			elif y == 1 or x == 1:
				c = base.lightened(0.15)
			elif y == h - 2 or x == w - 2:
				c = base.darkened(0.3)
			elif side == 4 and (x + y) % 8 == 0 and kind == "plate":
				# 나사못
				c = base.lightened(0.3)
				up = 1.0
			elif side > 2:
				match kind:
					"rib":
						var part := x % 6
						c = base.lightened(0.12) if part == 0 else (base.darkened(0.32) if part >= 4 else c)
						up = 0.25 if part >= 4 else 0.8
					"vent":
						var part := y % 5
						c = DARK.lightened(0.04) if part < 2 else (base.lightened(0.14) if part == 2 else base)
						up = 0.15 if part < 2 else 0.85
					"pipe":
						var part := (x - 6) % 8
						if x >= 6 and x < 22:
							c = base.lightened(0.22) if part == 2 else (base.darkened(0.38) if part >= 6 else base.darkened(0.12 * absi(part - 2) / 2.0))
							up = 1.0 - 0.15 * absi(part - 3)
							if y % 20 < 3:
								c = base.lightened(0.08)
						else:
							c = base.darkened(0.25)
							up = 0.4
			color.set_pixel(rect.position.x + x, rect.position.y + y, c)
			height.set_pixel(rect.position.x + x, rect.position.y + y, Color(up, up, up))
			glow.set_pixel(rect.position.x + x, rect.position.y + y, Color.BLACK)
	if kind == "plate" and w > h:
		# 점검등 하나
		for i in 4:
			var at := rect.position + Vector2i(w - 14 + i % 2, h / 2 - 1 + i / 2)
			color.set_pixelv(at, Color(1.0, 0.72, 0.38))
			glow.set_pixelv(at, Color(1.0, 0.62, 0.28))
