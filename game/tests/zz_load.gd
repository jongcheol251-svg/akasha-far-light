extends SceneTree
## 스크립트를 모두 불러와 막히는 것만 말한다
func _init() -> void:
	var todo := ["res://scripts", "res://tests"]
	while not todo.is_empty():
		var dir: String = todo.pop_back()
		for d in DirAccess.get_directories_at(dir): todo.append(dir + "/" + d)
		for f in DirAccess.get_files_at(dir):
			if f.ends_with(".gd"):
				var s: Variant = load(dir + "/" + f)
				if s == null or not (s as GDScript).can_instantiate(): print("LOADFAIL ", dir, "/", f)
	quit()
