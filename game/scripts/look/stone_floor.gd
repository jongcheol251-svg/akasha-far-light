class_name StoneFloor
extends RefCounted
## 오숀의 싸우는 바닥: 오래된 신전의 넓은 돌판. 금이 가고 이음새에 이끼가 끼었다. 가끔 물결을 새긴 판이 있다.
## 8m마다 되풀이되며 1m가 32픽셀이다. 위험 표시가 먼저 보이도록 어둡고 색이 적다.

const SIZE := 256
const CELL := 32
const STONE := Color(0.35, 0.4, 0.41)
const SEAM := Color(0.07, 0.11, 0.12)
const MOSS := Color(0.16, 0.3, 0.24)

static var _made: StandardMaterial3D


static func material() -> StandardMaterial3D:
	if _made != null:
		return _made
	var color := Image.create_empty(SIZE, SIZE, false, Image.FORMAT_RGB8)
	var height := Image.create_empty(SIZE, SIZE, false, Image.FORMAT_RGB8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	var grain := FastNoiseLite.new()
	grain.seed = 4
	grain.frequency = 0.045
	var wear := FastNoiseLite.new()
	wear.seed = 9
	wear.frequency = 0.02
	# 줄마다 높이가 다르고 이음새가 어긋난 큰 판
	var y := 0
	for tall: int in [2, 3, 1, 2]:
		var x := 0
		var turn := rng.randi_range(0, SIZE - 1)
		while x < 8:
			var wide := mini([2, 3, 3, 4][rng.randi_range(0, 3)], 8 - x)
			if 8 - x - wide == 1:
				wide += 1
			_slab(color, height, Rect2i(x * CELL, y * CELL, wide * CELL, tall * CELL), turn, rng, grain, wear)
			x += wide
		y += tall
	height.bump_map_to_normal_map(2.4)
	color.generate_mipmaps()
	height.generate_mipmaps()
	_made = StandardMaterial3D.new()
	_made.albedo_texture = ImageTexture.create_from_image(color)
	_made.normal_enabled = true
	_made.normal_texture = ImageTexture.create_from_image(height)
	_made.metallic_specular = 0.25
	_made.roughness = 0.75
	_made.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS_ANISOTROPIC
	_made.uv1_triplanar = true
	_made.uv1_world_triplanar = true
	_made.uv1_scale = Vector3.ONE / 8.0
	return _made


static func _slab(color: Image, height: Image, rect: Rect2i, turn: int, rng: RandomNumberGenerator, grain: FastNoiseLite, wear: FastNoiseLite) -> void:
	var base := STONE.lightened(rng.randf() * 0.06).darkened(rng.randf() * 0.16)
	var w := rect.size.x
	var h := rect.size.y
	var carved := h >= 64 and rng.randf() < 0.3
	var level := 0.68 + rng.randf() * 0.1
	# 금: 한쪽 변에서 시작해 비틀거리며 지나간다
	var crack := {}
	if rng.randf() < 0.45:
		var at := Vector2(rng.randf_range(w * 0.2, w * 0.8), 0)
		var lean := rng.randf_range(-0.7, 0.7)
		for i in rng.randi_range(h / 2, h):
			at += Vector2(lean + rng.randf_range(-0.9, 0.9), 1)
			crack[Vector2i(at)] = true
	for y in h:
		for x in w:
			var side := mini(mini(x, w - 1 - x), mini(y, h - 1 - y))
			var spot := Vector2i((rect.position.x + x + turn) % SIZE, rect.position.y + y)
			var rough := grain.get_noise_2d(spot.x * 1.7, spot.y * 1.7) * 0.5 + 0.5
			var old := wear.get_noise_2d(spot.x, spot.y) * 0.5 + 0.5
			var c := base.darkened(rough * 0.16)
			var lift := level + rough * 0.1
			# 닳은 모서리: 이음새의 폭이 고르지 않다
			var chip := 1 + int(rough * 3.0 * old)
			if side < chip:
				c = SEAM.lerp(MOSS, 0.55 if old > 0.55 else 0.1)
				lift = 0.12
			elif side == chip:
				c = base.lightened(0.09)
			elif old > 0.58 and side < 7 and rough > 0.45:
				c = c.lerp(MOSS, 0.6)
			elif crack.has(Vector2i(x, y)):
				c = SEAM.lightened(0.05)
				lift = 0.25
			elif carved and side > 8:
				# 엎은 비늘처럼 겹친 물결 새김
				var cy := (y - 8) / 12
				var cx := posmod(x + (cy % 2) * 12, 24) - 12
				var r := Vector2(cx, (y - 8) % 12).length()
				if r > 10.0 and r < 11.6:
					c = base.darkened(0.3)
					lift = 0.45
			color.set_pixelv(spot, c)
			height.set_pixelv(spot, Color(lift, lift, lift))
