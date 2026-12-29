extends SceneTree
## 새로 만든 곡(WAV)을 게임이 읽는 파일로 바꾼다. 소리는 그대로 두고 저장하는 방식만 바꿔(QOA) 크기가 다섯에 하나로 준다.
## 실행: godot --headless --path game --script res://tools/bake_music.gd -- <WAV 폴더>


func _init() -> void:
	var folder := OS.get_cmdline_user_args()[0]
	var total := 0
	for file in DirAccess.get_files_at(folder):
		if not file.ends_with(".wav"):
			continue
		var stream := AudioStreamWAV.load_from_file(folder.path_join(file), {"compress/mode": 2, "edit/trim": false, "edit/normalize": false})
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_begin = 0
		stream.loop_end = roundi(stream.get_length() * stream.mix_rate)
		var path := "res://assets/music/%s.res" % file.get_basename()
		var failed := ResourceSaver.save(stream, path)
		var size := FileAccess.get_file_as_bytes(path).size()
		total += size
		print("%-18s %5.1f초 %s %5.2f MB %s" % [file.get_basename(), stream.get_length(), "넓은 소리" if stream.stereo else "한쪽 소리", size / 1048576.0, "" if failed == OK else "저장 실패"])
	print("모두 %.1f MB" % (total / 1048576.0))
	quit()
