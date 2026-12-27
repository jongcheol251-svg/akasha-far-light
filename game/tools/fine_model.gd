class_name FineModel
extends FineHero
## 다른 도구로 만든 3D 파일(GLB)과 설명(JSON)으로 세우는 인형. 약속은 studio/modeling/README.md에 있다.
## GLB 안의 물체 이름은 '관절__재질__묶음'이다. 묶음은 없어도 되고, 재질이 없으면 물체에 입힌 재질의 이름을 쓴다. 부위는 STAND의 자세(모든 각도 0)로 만들어 둔다

## 만든 사람이 고쳐야 할 것. preview_fine.gd가 보여 준다
static var faults: Dictionary = {}
static var _meshes: Dictionary = {}

var folder: String = ""
var _info: Dictionary = {}


## 인형 하나를 고른다. 이름이면 tools의 코드, 폴더면 그 안의 doll.gd, 없으면 doll.glb와 doll.json
static func doll(where: String) -> FineDoll:
	if not where.contains("/"):
		return (load("res://tools/%s.gd" % where) as GDScript).new()
	var folder_at := where if where.is_absolute_path() else ProjectSettings.globalize_path("res://").path_join("..").path_join(where).simplify_path()
	var code := folder_at.path_join("doll.gd")
	if FileAccess.file_exists(code):
		var kind := load(code) as GDScript
		return kind.new() if kind != null and kind.can_instantiate() else null
	return open(folder_at)


static func open(where: String) -> FineModel:
	var out := FineModel.new()
	out.folder = where
	if not _meshes.has(where):
		_meshes[where] = _read(where)
	out._info = _meshes[where]["info"]
	out.tall = int(out._info.get("ratio", 3)) == 4
	return out


static func _fault(text: String) -> void:
	faults[text] = true


## [{joint, tone, mesh, at}] 과 설명
static func _read(where: String) -> Dictionary:
	var text := FileAccess.get_file_as_string(where.path_join("doll.json"))
	var info: Variant = JSON.parse_string(text)
	if not info is Dictionary:
		_fault("doll.json을 읽을 수 없다")
		info = {}
	for key: String in ["colors", "tones"]:
		if not info.has(key):
			_fault("doll.json에 %s가 없다" % key)
	var parts: Array = []
	var spots: Dictionary = TALL if int(info.get("ratio", 3)) == 4 else STAND
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	if doc.append_from_file(where.path_join("doll.glb"), state) != OK:
		_fault("doll.glb를 읽을 수 없다")
		return {"info": info, "parts": parts}
	var scene := doc.generate_scene(state)
	for node: Node in scene.find_children("*", "", true, false):
		var mesh: Mesh = null
		if node is ImporterMeshInstance3D:
			mesh = (node as ImporterMeshInstance3D).mesh.get_mesh()
		elif node is MeshInstance3D:
			mesh = (node as MeshInstance3D).mesh
		if mesh == null:
			continue
		var words := String(node.name).split("__")
		words[0] = _bare(words[0], spots)
		if not spots.has(words[0]):
			_fault("이름의 앞부분이 관절 이름이 아니다: %s" % node.name)
			continue
		var at := Transform3D.IDENTITY
		var up: Node = node
		while up is Node3D:
			at = (up as Node3D).transform * at
			up = up.get_parent()
		if at.basis.determinant() <= 0.0:
			_fault("뒤집힌(음수 크기) 물체다. 크기를 적용해서 내보낸다: %s" % node.name)
		at = Transform3D(Basis.IDENTITY, -spots[words[0]]) * at
		for i in mesh.get_surface_count():
			var skin := mesh.surface_get_material(i)
			var tone := _bare(words[1] if words.size() > 1 else (skin.resource_name if skin != null else ""), info.get("tones", {}))
			if not info.get("tones", {}).has(tone):
				_fault("doll.json의 tones에 없는 재질이다: 물체 %s, 재질 '%s'" % [node.name, tone])
				continue
			var one := ArrayMesh.new()
			one.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, mesh.surface_get_arrays(i))
			parts.append({"joint": words[0], "tone": tone, "mesh": one, "at": at, "group": words[0] + (words[2] if words.size() > 2 else tone)})
	scene.free()
	if parts.is_empty():
		_fault("쓸 수 있는 물체가 하나도 없다")
	return {"info": info, "parts": parts}


## 같은 이름에 도구가 붙이는 번호(head.001, head_001, head2)를 뗀다
static func _bare(word: String, known: Dictionary) -> String:
	if known.has(word):
		return word
	var best := ""
	for key: String in known:
		if key.length() > best.length() and word.begins_with(key) and word.substr(key.length()).lstrip("._0123456789") == "":
			best = key
	return best if best != "" else word


static func _vec(value: Variant) -> Variant:
	return Vector3(value[0], value[1], value[2]) if value is Array and value.size() == 3 and not value[0] is Dictionary else value


func _palette() -> void:
	colors.resize(32)
	colors.fill(Color.MAGENTA)
	var own: Dictionary = _info.get("colors", {})
	for key: String in own:
		colors[int(key)] = Color.html(own[key])
	tones = _info.get("tones", {})
	for pair: Array in [["deeper", deeper], ["weights", weights]]:
		for key: String in _info.get(pair[0], {}):
			pair[1][int(key)] = _info[pair[0]][key]


func rest() -> Dictionary:
	return _poses("rest", _info.get("rest", {}))


func _poses(title: String, from: Dictionary) -> Dictionary:
	var out := {}
	for key: String in from:
		if REST.has(key):
			out[key] = _vec(from[key])
		else:
			_fault("%s에 없는 관절 이름: %s" % [title, key])
	return out


## doll.json의 poses에 적은 동작은 기본 동작 대신 그것을 쓴다
func frame(action: String, n: int, count: int) -> Dictionary:
	var own: Array = _info.get("poses", {}).get(action, [])
	if own.is_empty():
		return super(action, n, count)
	if own.size() != count:
		_fault("poses의 %s는 %d장이어야 한다(지금 %d장)" % [action, count, own.size()])
		return super(action, n, count)
	return _poses("poses의 " + action, own[n])


func _dress(_variant: Variant) -> void:
	var groups := {}
	for item: Dictionary in _meshes[folder]["parts"]:
		if not groups.has(item["group"]):
			part()
			groups[item["group"]] = _part
		var kept := _part
		_part = groups[item["group"]]
		put(item["mesh"], item["tone"], joints[item["joint"]], Vector3.ZERO, Vector3.ZERO, float(_info.get("light", {}).get(item["tone"], 0.0))).transform = item["at"]
		_part = kept
	for lock: Dictionary in _info.get("strands", []):
		if tones.has(lock.get("tone", "")):
			_strand(joints["head"], _vec(lock["from"]) if lock.has("from") else (TallHero.skull(lock["yaw"], lock["down"]) if tall else _skull(lock["yaw"], lock["down"])), _vec(lock["way"]), lock["length"], lock["radius"], lock["tone"], lock.get("wave", 0.03), lock.get("phase", 0.0), lock.get("out", 0.0))
		else:
			_fault("strands에 tones에 없는 재질: %s" % lock.get("tone", ""))
	var eye: Dictionary = _info.get("eyes", {})
	if eye.is_empty():
		_fault("doll.json에 eyes가 없다")
		return
	eyes(int(eye["lid"]), int(eye["dark"]), int(eye["iris"]), _vec(eye["at"]) if eye.has("at") else Vector3.INF)
	# 뺨의 표시나 입처럼 얼굴에 직접 찍는 점
	for mark: Dictionary in _info.get("marks", []):
		var spot := joint("mark", _vec(mark["at"]), joints["head"])
		spot.rotation_degrees.y = mark.get("yaw", 0.0)
		stamps.append({"node": spot, "least": 0.4, "deep": 0.05, "dots": mark["dots"]})
