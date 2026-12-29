extends SceneTree
## 켤 때와 불러오는 동안 보이는 그림(assets/boot.png)을 다시 만든다(창이 필요하므로 --headless 없이).
## 실행: Godot_v4.8-stable_win64_console.exe --path game --script res://tools/bake_boot.gd

var page: SubViewport


func _initialize() -> void:
	_run()


func _words(text: String, size: int, color: Color, at: Rect2, side: HorizontalAlignment) -> void:
	var label := Label.new()
	label.text = text
	label.add_theme_font_override("font", Chart.serif())
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.horizontal_alignment = side
	label.position = at.position
	label.size = at.size
	page.add_child(label)


func _run() -> void:
	page = SubViewport.new()
	page.size = Vector2i(1920, 1080)
	page.size_2d_override = Vector2i(1280, 720)
	page.size_2d_override_stretch = true
	page.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(page)
	var sky := Chart.NightSky.new()
	page.add_child(sky)
	_words("AKASHA", 72, Chart.TITLE, Rect2(76, 56, 600, 90), HORIZONTAL_ALIGNMENT_LEFT)
	_words("먼 빛의 항로", 24, Chart.TEXT, Rect2(82, 148, 600, 40), HORIZONTAL_ALIGNMENT_LEFT)
	_words("불러오는 중", 30, Chart.TITLE, Rect2(604, 590, 600, 44), HORIZONTAL_ALIGNMENT_RIGHT)
	for i in 5:
		await process_frame
	var shot := page.get_texture().get_image()
	shot.convert(Image.FORMAT_RGB8)
	shot.save_png("res://assets/boot.png")
	print(shot.get_size())
	quit()
