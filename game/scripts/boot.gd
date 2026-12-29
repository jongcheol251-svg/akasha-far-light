extends Node
## 가장 먼저 열리는 장면. 불러오는 화면부터 띄우고, 게임(app.tscn)은 뒤에서 읽는다.
## 여기서 다른 스크립트의 이름을 부르면 그것부터 읽느라 화면이 늦게 뜨므로 Loading 말고는 쓰지 않는다.

const APP := "res://scenes/app.tscn"
## 처음 쓰일 때 잠깐 멈추게 하는 작은 것들. 제목 화면이 뜬 뒤에 뒤에서 읽어 잡아 둔다. 뒤의 것부터 읽는다
const SMALL := ["res://scripts/foes/attacks", "res://scripts/foes", "res://scripts/gimmicks", "res://scripts/heroes", "res://scripts/ui/meta", "res://scripts/look"]


func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		_open(load(APP))
		return
	var cover := Loading.new()
	cover.held = true
	get_tree().root.add_child.call_deferred(cover)
	await get_tree().process_frame
	Loading.cover("", false)
	await get_tree().process_frame
	ResourceLoader.load_threaded_request(APP)
	while ResourceLoader.load_threaded_get_status(APP) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		await get_tree().process_frame
	_open(ResourceLoader.load_threaded_get(APP))
	cover.held = false
	var small: Array[String] = []
	for folder: String in SMALL:
		for file in ResourceLoader.list_directory(folder):
			if file.get_extension() in ["gd", "gdshader"]:
				small.append(folder + "/" + file)
	cover.later = small


func _open(pack: PackedScene) -> void:
	var app := pack.instantiate()
	get_tree().root.add_child.call_deferred(app)
	get_tree().set_deferred("current_scene", app)
	queue_free()
