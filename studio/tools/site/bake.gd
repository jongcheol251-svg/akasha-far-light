extends SceneTree
## 소개 페이지(studio/site)에 쓸 그림, 음악, 모험가 자료를 게임에서 꺼낸다. 찍어 둔 화면은 인자로 받은 폴더에서 읽는다.
## 실행: Godot --headless --path game --script <이 파일> -- <studio/site 폴더> [찍어 둔 화면 폴더]

## 앞을 볼 때와 등을 돌렸을 때의 칸
const FRONT := 0
const BACK := 4
var out: String


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	out = a[0]
	for dir: String in ["img/hero", "img/face", "img/dot", "img/skill", "img/shot", "audio"]:
		DirAccess.make_dir_recursive_absolute(out.path_join(dir))
	var data := []
	for id: String in Heroes.ALL:
		data.append(_hero(id))
	var file := FileAccess.open(out.path_join("heroes.js"), FileAccess.WRITE)
	file.store_string("// studio/tools/site/bake.gd가 게임 자료(heroes.gd)에서 만든다. 손으로 고치지 않는다\nwindow.HEROES = " + JSON.stringify(data, " ", false) + ";\n")
	var song := load("res://assets/music/ship.res") as AudioStreamWAV
	print("ship 형식 %d, %d Hz, 스테레오 %s, %.1f초, %d 바이트, 머리 %s" % [song.format, song.mix_rate, song.stereo, song.get_length(), song.data.size(), song.data.slice(0, 4).get_string_from_ascii()])
	FileAccess.open(out.path_join("audio/ship.qoa"), FileAccess.WRITE).store_buffer(song.data)
	if a.size() > 1:
		for name: String in DirAccess.get_files_at(a[1]):
			if name.get_extension() in ["jpg", "png"]:
				var shot := Image.load_from_file(a[1].path_join(name))
				shot.save_webp(out.path_join("img/shot/%s.webp" % name.get_basename()), true, 0.86)
	quit()


func _hero(id: String) -> Dictionary:
	var hero: Dictionary = Heroes.ALL[id]
	var art := _pixels("res://assets/portraits/%s/%s.png" % [id, Portraits.OWN[id]])
	art.save_webp(out.path_join("img/hero/%s.webp" % id), true, 0.88)
	var used := art.get_used_rect()
	var side := mini(roundi(art.get_width() * 0.6), used.size.x)
	var face := art.get_region(Rect2i(clampi(used.get_center().x - side / 2, 0, art.get_width() - side), used.position.y, side, side))
	face.resize(192, 192, Image.INTERPOLATE_LANCZOS)
	face.save_webp(out.path_join("img/face/%s.webp" % id), true, 0.85)
	# 서 있는 모습을 가로로 잇는다. 윗줄은 앞모습, 아랫줄은 뒷모습. 빈 가장자리는 잘라 낸다
	var sheet := "lisha" if id == "lisha" else "hero_" + id
	var info: Dictionary = DotSheets.ALL[sheet]
	var cell: Vector2i = info["cell"]
	var dots := _pixels("res://assets/dots/%s.png" % sheet)
	var row: Array = info["rows"]["idle"]
	var area := Rect2i()
	for turn: int in [FRONT, BACK]:
		for i in int(row[1]):
			var part := dots.get_region(Rect2i(Vector2i(turn, int(row[0]) + i) * cell, cell)).get_used_rect()
			area = part if area.size == Vector2i.ZERO else area.merge(part)
	var strip := Image.create(area.size.x * int(row[1]), area.size.y * 2, false, Image.FORMAT_RGBA8)
	for line in 2:
		for i in int(row[1]):
			strip.blit_rect(dots, Rect2i(Vector2i([FRONT, BACK][line], int(row[0]) + i) * cell + area.position, area.size), Vector2i(i, line) * area.size)
	strip.save_png(out.path_join("img/dot/%s.png" % id))
	for skill: Array in hero["skills"]:
		_pixels("res://assets/icons/%s_%s.png" % [id, skill[0]]).save_png(out.path_join("img/skill/%s_%s.png" % [id, skill[0]]))
	return {"id": id, "name": hero["name"], "title": hero["title"], "line": hero["line"], "level": hero["level"], "color": "#" + Portraits.color(id).to_html(false),
		"timing": hero["timing"], "frames": row[1], "cell": [area.size.x, area.size.y], "middle": cell.x / 2 - area.position.x, "skills": hero["skills"].map(func(s: Array) -> Array: return [s[0], s[1], s[2], s[3]])}


func _pixels(path: String) -> Image:
	var image := (load(path) as Texture2D).get_image()
	if image.is_compressed():
		image.decompress()
	image.convert(Image.FORMAT_RGBA8)
	return image
