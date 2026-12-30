extends SceneTree
## 받은 그림(studio/art/inbox)을 게임의 자리로 옮긴다. 다른 아이콘과 같은 192픽셀이 되게 점을 그대로 키운다(유물 4배, 상징 3배).
## 먼저 check_art.gd를 통과해야 한다. 옮긴 뒤에는 --import를 한 번 돌린다.
## 실행: … --headless --path game --script res://tools/bring_art.gd -- 유물아이콘|상징 폴더(저장소에서의 자리나 전체 경로)

const PLACES := {"유물아이콘": "res://assets/icons/relic/", "상징": "res://assets/icons/link/"}
const Check := preload("res://tools/check_art.gd")


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 2 or not PLACES.has(args[0]):
		print("쓰는 법: -- 유물아이콘|상징 폴더")
		quit(2)
		return
	var folder := args[1] if args[1].is_absolute_path() else ProjectSettings.globalize_path("res://").path_join("..").path_join(args[1]).simplify_path()
	DirAccess.make_dir_recursive_absolute(PLACES[args[0]])
	var count := 0
	for file in DirAccess.get_files_at(folder):
		if not file.ends_with(".png") or file.begins_with("sheet") or file == "look.png":
			continue
		var art := Image.load_from_file(folder.path_join(file))
		if not Check.check(art, Check.KINDS[args[0]]).is_empty():
			print("규격에 맞지 않아 건너뜀: ", file)
			continue
		art.resize(192, 192, Image.INTERPOLATE_NEAREST)
		art.save_png(PLACES[args[0]] + file)
		count += 1
	print("옮김 %d장" % count)
	quit()
