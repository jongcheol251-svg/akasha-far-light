extends SceneTree
## 기본 동작 43장의 자세 값을 JSON으로 적는다. doll.json의 poses에 고쳐 넣을 때 본보기로 쓴다.
## 실행: Godot --headless --path game --script res://tools/export_poses.gd -- 저장할파일.json

func _initialize() -> void:
	var out := {"rest": _plain(FineHero.REST), "poses": {}}
	var bake: GDScript = load("res://tools/bake_dots.gd")
	var hero := FineHero.new()
	for action: Array in bake.FINE:
		out["poses"][action[0]] = range(action[1]).map(func(n: int) -> Dictionary: return _plain(hero.frame(action[0], n, action[1])))
	hero.free()
	var file := FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.WRITE)
	file.store_string(JSON.stringify(out, "", false))
	file.close()
	quit()


func _plain(pose: Dictionary) -> Dictionary:
	var out := {}
	for key: String in pose:
		var v: Variant = pose[key]
		out[key] = [snappedf(v.x, 0.01), snappedf(v.y, 0.01), snappedf(v.z, 0.01)] if v is Vector3 else (snappedf(v, 0.01) if v is float else v)
	return out
