class_name MetalFloor
extends RefCounted
## 스타폴 시티의 싸우는 바닥: 금속 판, 미끄럼 방지 판, 격자 환기구, 점검 해치를 짜 맞춘 기계 바닥.
## 8m마다 되풀이되며 1m가 32픽셀이다. 위험 표시가 먼저 보이도록 어둡고 색이 적다.

const SIZE := 256
const CELL := 32
const COUNT := 8
const STEEL := Color(0.32, 0.35, 0.42)
const DARK := Color(0.07, 0.08, 0.12)

static var _made: StandardMaterial3D
static var _color: Image
static var _height: Image
static var _glow: Image


static func material() -> StandardMaterial3D:
	if _made != null:
		return _made
	_color = Image.create_empty(SIZE, SIZE, false, Image.FORMAT_RGB8)
	_height = Image.create_empty(SIZE, SIZE, false, Image.FORMAT_RGB8)
	_glow = Image.create_empty(SIZE, SIZE, false, Image.FORMAT_RGB8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	for item: Array in _layout(rng):
		_panel(item[0], item[1], rng)
	_height.bump_map_to_normal_map(2.6)
	for image: Image in [_color, _height, _glow]:
		image.generate_mipmaps()
	_made = StandardMaterial3D.new()
	_made.albedo_texture = ImageTexture.create_from_image(_color)
	_made.normal_enabled = true
	_made.normal_texture = ImageTexture.create_from_image(_height)
	_made.emission_enabled = true
	_made.emission_texture = ImageTexture.create_from_image(_glow)
	_made.emission_energy_multiplier = 0.55
	_made.metallic = 0.35
	_made.metallic_specular = 0.4
	_made.roughness = 0.5
	_made.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS_ANISOTROPIC
	_made.uv1_triplanar = true
	_made.uv1_world_triplanar = true
	_made.uv1_scale = Vector3.ONE / COUNT
	_color = null
	_height = null
	_glow = null
	return _made


## 크기가 다른 판을 빈틈없이 놓는다. 벽돌처럼 줄이 어긋나 반복되지 않게 큰 판부터 채운다
static func _layout(rng: RandomNumberGenerator) -> Array:
	var used: Dictionary = {}
	var out: Array = []
	for y in COUNT:
		for x in COUNT:
			if used.has(Vector2i(x, y)):
				continue
			var sizes: Array = [Vector2i(4, 2), Vector2i(3, 3), Vector2i(2, 4), Vector2i(3, 2), Vector2i(2, 2), Vector2i(2, 2), Vector2i(2, 1), Vector2i(1, 2)]
			var turn := rng.randi_range(0, 4)
			var size := Vector2i.ONE
			for i in sizes.size():
				var want: Vector2i = sizes[(i + turn) % sizes.size()] if i + turn < sizes.size() else sizes[i]
				if _fits(used, Vector2i(x, y), want):
					size = want
					break
			for j in size.y:
				for i in size.x:
					used[Vector2i(x + i, y + j)] = true
			var kind := "plate"
			var luck := rng.randf()
			if size.x * size.y <= 2:
				kind = "grate" if luck < 0.6 else "hatch"
			elif luck < 0.2:
				kind = "tread"
			elif luck < 0.36:
				kind = "duct"
			elif luck < 0.5 and size == Vector2i(2, 2):
				kind = "hatch"
			out.append([Rect2i(Vector2i(x, y) * CELL, size * CELL), kind])
	return out


static func _fits(used: Dictionary, at: Vector2i, size: Vector2i) -> bool:
	if at.x + size.x > COUNT or at.y + size.y > COUNT:
		return false
	for j in size.y:
		for i in size.x:
			if used.has(at + Vector2i(i, j)):
				return false
	return true


static func _dot(x: int, y: int, color: Color, height: float) -> void:
	_color.set_pixel(x, y, color)
	_height.set_pixel(x, y, Color(height, height, height))


static func _panel(rect: Rect2i, kind: String, rng: RandomNumberGenerator) -> void:
	var base := STEEL.lightened(rng.randf() * 0.07).darkened(rng.randf() * 0.12)
	var w := rect.size.x
	var h := rect.size.y
	for y in h:
		for x in w:
			var side := mini(mini(x, w - 1 - x), mini(y, h - 1 - y))
			# 가로로 길게 긁힌 쇠의 결
			var grain := hash([rect.position.y + y, (rect.position.x + x) >> 4]) % 100 / 100.0
			var color := base.darkened(grain * 0.08)
			var height := 0.72
			if side == 0:
				color = DARK
				height = 0.1
			elif x == 1 or y == 1:
				color = base.lightened(0.16)
			elif x == w - 2 or y == h - 2:
				color = base.darkened(0.28)
			elif side > 5:
				match kind:
					"tread":
						# 엇갈린 짧은 돌기
						var cx := x % 8
						var cy := y % 8
						var flip := ((x >> 3) + (y >> 3)) % 2 == 0
						if (cx if flip else 7 - cx) == cy and cx > 1 and cx < 6:
							color = base.lightened(0.17)
							height = 0.95
					"grate":
						var along := y if w >= h else x
						if along % 4 < 2:
							color = DARK.lightened(0.03)
							height = 0.2
						else:
							color = base.lightened(0.06)
					"hatch":
						if side == 6 or side == 7:
							color = DARK.lightened(0.06)
							height = 0.3
						elif side > 7:
							color = base.lightened(0.05).darkened(grain * 0.08)
							height = 0.85
					"duct":
						# 판 가운데를 지나는 전선관 세 줄
						var across := (y - h / 2) if w >= h else (x - w / 2)
						if absi(across) <= 8:
							var part := posmod(across + 8, 6)
							color = DARK.lightened(0.05) if part == 5 else base.darkened(0.3).lightened(0.12 if part == 1 else 0.0)
							height = 0.2 if part == 5 else 0.5 + 0.1 * (2 - absi(part - 2))
					_:
						if side == 9 and w > 64 and h > 32:
							color = base.darkened(0.2)
							height = 0.5
			_dot(rect.position.x + x, rect.position.y + y, color, height)
	# 네 귀의 나사
	for corner: Vector2i in [Vector2i(3, 3), Vector2i(w - 5, 3), Vector2i(3, h - 5), Vector2i(w - 5, h - 5)]:
		for j in 2:
			for i in 2:
				_dot(rect.position.x + corner.x + i, rect.position.y + corner.y + j, base.lightened(0.3) if i + j == 0 else base.darkened(0.35), 0.95 if i + j == 0 else 0.6)
	if kind == "hatch":
		# 손잡이와 작은 상태등
		var middle := rect.position + rect.size / 2
		for i in range(-5, 5):
			_dot(middle.x + i, middle.y, base.lightened(0.25), 1.0)
			_dot(middle.x + i, middle.y + 1, DARK, 0.3)
		for i in 3:
			_glow.set_pixel(rect.position.x + 11 + i, rect.position.y + 11, Color(0.3, 0.75, 0.9))
			_color.set_pixel(rect.position.x + 11 + i, rect.position.y + 11, Color(0.2, 0.5, 0.6))
	elif kind == "plate" and w >= 64 and h >= 64:
		# 판 번호 대신 짧은 눈금. 읽을 글자는 넣지 않는다
		for i in 4:
			for j in (5 if i % 2 == 0 else 3):
				_color.set_pixel(rect.position.x + w - 14 - i * 3, rect.position.y + h - 9 - j, base.lightened(0.24))
