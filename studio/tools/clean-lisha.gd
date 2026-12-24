extends SceneTree
## 리샤 표정 그림의 오른쪽 머리카락 옆에 남은 반투명한 어두운 조각을 지운다. 원본은 그대로 두고 게임용 사본에 쓴다.
## 실행: Godot --headless --script studio/tools/clean-lisha.gd -- <원본 폴더> <저장 폴더>

const AREA := Rect2i(715, 190, 309, 370)


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	for file in DirAccess.get_files_at(args[0]):
		if not file.ends_with(".png"):
			continue
		var image := Image.load_from_file(args[0] + "/" + file)
		var count := 0
		for x in range(AREA.position.x, AREA.end.x):
			for y in range(AREA.position.y, AREA.end.y):
				var c := image.get_pixel(x, y)
				# 머리카락과 외곽선은 불투명하거나 붉다. 조각은 반투명한 어두운 갈색이다
				if c.a > 0.0 and (c.a < 0.35 or (c.a < 0.95 and c.v < 0.3 and absf(c.r - c.b) < 0.11)):
					image.set_pixel(x, y, Color(0, 0, 0, 0))
					count += 1
		image.save_png(args[1] + "/" + file)
		print(file, " ", count)
	quit()
