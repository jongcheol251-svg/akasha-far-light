extends SceneTree
## 밑그림(studio/art/icons/*.svg)을 둥근 도트 아이콘으로 굽는다.
## 실행: Godot --headless --path game --script res://tools/bake_icons.gd
## 결과: assets/icons/이름.png(원판까지 그린 완성), glyph/이름.png(그림만), disc/계열.png(유물 계열 색의 원판), ring.png, wipe.png(남은 대기를 덮는 그림 24장)
## 32칸으로 찍고 6배로 키워 저장한다. 어떤 크기로 보여도 칸의 경계가 흐려지지 않는다.

const CELLS := 32
const FINE := 8
const ZOOM := 6
const INK := Color(0.09, 0.055, 0.15)
const GOLD := [Color(1.0, 0.91, 0.66), Color(0.87, 0.7, 0.4), Color(0.52, 0.36, 0.24)]
## 모험가의 바탕색(위, 아래). make-icons.py의 COLORS와 같다
const DISCS := {
	"lisha": ["#b8324a", "#3a1030"], "boden": ["#d9803a", "#40200f"], "sirius": ["#8d97b8", "#22263c"], "bryn": ["#7b3fa8", "#200d33"], "baekha": ["#2f62a8", "#0d1836"],
	"rubelia": ["#a83a56", "#33101c"], "louis": ["#2f8a9c", "#0e2433"], "robin": ["#5b8f3c", "#14290f"], "florain": ["#cf8a2a", "#3a2008"], "cheshire": ["#4a5fd0", "#10163a"], "iskazena": ["#c23a5a", "#350a18"], "common": ["#4d5a78", "#171b2a"],
}
const BAYER := [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5]
const WIPES := 24


func _initialize() -> void:
	var from := ProjectSettings.globalize_path("res://").path_join("../studio/art/icons")
	for folder: String in ["glyph", "disc"]:
		DirAccess.make_dir_recursive_absolute("res://assets/icons/" + folder)
	var count := 0
	for file in DirAccess.get_files_at(from):
		if not file.ends_with(".svg"):
			continue
		var title := file.get_basename()
		var glyph := _glyph(FileAccess.get_file_as_string(from.path_join(file)), 6.2 if title.begins_with("line_") else 12.6)
		if title.begins_with("line_"):
			var line: Color = Relics.LINES.get(title.trim_prefix("line_"), {"color": Portraits.color("louis")})["color"]
			_save(_glyph(FileAccess.get_file_as_string(from.path_join(file)), 11.5), "glyph/" + title)
			_save(_over(_disc(line.darkened(0.35), line.darkened(0.75), 8.5, false), glyph), title)
			_save(_disc(line.darkened(0.28).lerp(Color(0.2, 0.15, 0.4), 0.15), line.darkened(0.8).lerp(Color(0.08, 0.05, 0.2), 0.4), 16.0, true), "disc/" + title.trim_prefix("line_"))
		elif title.begins_with("mark_"):
			_save(glyph, "glyph/" + title)
		else:
			var tones: Array = DISCS[title.get_slice("_", 0)]
			_save(glyph, "glyph/" + title)
			_save(_over(_disc(Color(tones[0]), Color(tones[1]), 16.0, true), glyph), title)
		count += 1
	_save_wipes()
	_save_ring()
	print("%d icons" % count)
	quit()


func _save(small: Image, title: String) -> void:
	var image := small.duplicate() as Image
	image.resize(image.get_width() * ZOOM, image.get_height() * ZOOM, Image.INTERPOLATE_NEAREST)
	image.save_png("res://assets/icons/%s.png" % title)


# --- 그림 ---

## 그림을 원 안에 꼭 맞게 옮기고 줄여서 칸마다 가장 많은 색 하나를 고른다
func _glyph(svg: String, reach: float) -> Image:
	var rough := Image.new()
	rough.load_svg_from_string(svg, 2.0)
	var box := rough.get_used_rect()
	var middle := Vector2(box.position) + Vector2(box.size) * 0.5
	var far := 1.0
	for y in range(box.position.y, box.end.y, 2):
		for x in range(box.position.x, box.end.x, 2):
			if rough.get_pixel(x, y).a > 0.5:
				far = maxf(far, middle.distance_to(Vector2(x, y)))
	# 밑그림 한 칸은 4단위
	var size := reach * 4.0 / (far * 0.5)
	var shift := Vector2(64, 64) - middle * 0.5 * size
	var fitted := svg.replace('<g id="glyph">', '<g transform="translate(%f %f) scale(%f)">' % [shift.x, shift.y, size]).replace('width="128" height="128"', 'width="256" height="256"')
	var fine := Image.new()
	fine.load_svg_from_string(fitted, 1.0)
	var out := Image.create_empty(CELLS, CELLS, false, Image.FORMAT_RGBA8)
	for y in CELLS:
		for x in CELLS:
			var votes := {}
			var filled := 0
			for v in FINE:
				for u in FINE:
					var c := fine.get_pixel(x * FINE + u, y * FINE + v)
					if c.a > 0.5:
						filled += 1
						var key := (Color(c, 1.0) * 1.0).to_html(false)
						votes[key] = int(votes.get(key, 0)) + 1
			if filled < FINE * FINE * 0.42:
				continue
			var best := ""
			for key: String in votes:
				if best == "" or votes[key] > votes[best]:
					best = key
			out.set_pixel(x, y, Color(best))
	return _shaded(out)


## 왼쪽 위에서 빛이 온다: 면마다 밝은 모서리와 어두운 모서리를 넣고 바깥에 짙은 외곽선을 두른다
func _shaded(flat: Image) -> Image:
	var out := flat.duplicate() as Image
	for y in CELLS:
		for x in CELLS:
			var c := flat.get_pixel(x, y)
			if c.a < 0.5:
				if [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN].any(func(d: Vector2i) -> bool: return _at(flat, Vector2i(x, y) + d).a > 0.5):
					out.set_pixel(x, y, INK)
				continue
			var lit := _apart(c, _at(flat, Vector2i(x, y - 1))) or _apart(c, _at(flat, Vector2i(x - 1, y)))
			var dark := _apart(c, _at(flat, Vector2i(x, y + 1))) or _apart(c, _at(flat, Vector2i(x + 1, y)))
			if lit and not dark:
				out.set_pixel(x, y, c.lerp(Color(1.0, 0.98, 0.9), 0.4))
			elif dark and not lit:
				out.set_pixel(x, y, c.darkened(0.12).lerp(Color(0.3, 0.2, 0.5), 0.3))
			elif x + y > CELLS + 3 and not lit:
				# 넓은 면의 오른쪽 아래는 한 단계 어둡다
				out.set_pixel(x, y, c.darkened(0.05).lerp(Color(0.42, 0.36, 0.68), 0.16))
	return out


func _at(image: Image, p: Vector2i) -> Color:
	return image.get_pixelv(p) if p.x >= 0 and p.y >= 0 and p.x < CELLS and p.y < CELLS else Color(0, 0, 0, 0)


func _apart(a: Color, b: Color) -> bool:
	return b.a < 0.5 or absf(a.r - b.r) + absf(a.g - b.g) + absf(a.b - b.b) > 0.18


# --- 원판 ---

## 위에서 아래로 어두워지는 구슬. 색 사이는 점을 섞어 잇고 둘레에는 금속 테를 두른다
func _disc(top: Color, low: Color, r: float, rim: bool) -> Image:
	var out := Image.create_empty(CELLS, CELLS, false, Image.FORMAT_RGBA8)
	var middle := Vector2.ONE * CELLS * 0.5
	for y in CELLS:
		for x in CELLS:
			var p := Vector2(x + 0.5, y + 0.5) - middle
			var far := p.length()
			if far > r:
				continue
			if far > r - 1.0:
				out.set_pixel(x, y, INK)
				continue
			var light := -(p.x * 0.45 + p.y * 0.9) / r
			if rim and far > r - 2.05:
				out.set_pixel(x, y, GOLD[0] if light > 0.45 else (GOLD[1] if light > -0.35 else GOLD[2]))
				continue
			if rim and far > r - 3.0:
				out.set_pixel(x, y, low.darkened(0.45))
				continue
			var level := clampf(0.5 + light * 0.62, 0.0, 1.0) * 6.0
			level = floorf(level + (BAYER[(y % 4) * 4 + x % 4] + 0.5) / 16.0) / 6.0
			out.set_pixel(x, y, low.lerp(top, level))
	return out


## 그림의 그림자를 한 칸 아래에 깔고 얹는다
func _over(disc: Image, glyph: Image) -> Image:
	var out := disc.duplicate() as Image
	for y in CELLS:
		for x in CELLS:
			if _at(glyph, Vector2i(x - 1, y - 1)).a > 0.5 and disc.get_pixel(x, y).a > 0.5:
				out.set_pixel(x, y, disc.get_pixel(x, y).darkened(0.45))
	for y in CELLS:
		for x in CELLS:
			var c := glyph.get_pixel(x, y)
			if c.a > 0.5:
				out.set_pixel(x, y, c)
	return out


## 쓸 수 있게 빛나는 칸의 테
func _save_ring() -> void:
	var out := Image.create_empty(CELLS, CELLS, false, Image.FORMAT_RGBA8)
	for y in CELLS:
		for x in CELLS:
			var far := (Vector2(x + 0.5, y + 0.5) - Vector2.ONE * CELLS * 0.5).length()
			if far <= 16.0 and far > 13.95:
				out.set_pixel(x, y, Color.WHITE)
	_save(out, "ring")


## 남은 대기: 위에서 시계 방향으로 걷히는 그늘. 가로로 WIPES장
func _save_wipes() -> void:
	var out := Image.create_empty(CELLS * WIPES, CELLS, false, Image.FORMAT_RGBA8)
	for i in WIPES:
		for y in CELLS:
			for x in CELLS:
				var p := Vector2(x + 0.5, y + 0.5) - Vector2.ONE * CELLS * 0.5
				if p.length() <= 14.0 and 1.0 - fposmod(atan2(p.x, -p.y), TAU) / TAU < float(i + 1) / WIPES:
					out.set_pixel(CELLS * i + x, y, Color(0.02, 0.03, 0.11, 0.7))
	_save(out, "wipe")
