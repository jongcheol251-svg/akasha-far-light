class_name Herd
extends MultiMeshInstance3D
## 줄지어 달리는 떼의 도트 그림(새끼 게, 사슴의 혼). 판은 모두 카메라와 나란하다. 그림만 맡고 규칙과는 이어지지 않는다

## 한 번 달리는 그림이 한 바퀴 도는 거리
const STRIDE := {"crab_young": 1.3, "stag_ghost": 3.0}

var _sheet: String = ""
var _art: Texture2D
var _middle: float = 0.0
var _mat: ShaderMaterial


static func make(sheet: String, count: int) -> Herd:
	var out := Herd.new()
	out._sheet = sheet
	out._art = load("res://assets/dots/%s.png" % sheet)
	var info: Dictionary = DotSheets.ALL[sheet]
	out._middle = info["middle"]
	var quad := QuadMesh.new()
	quad.size = Vector2(info["cell"]) / float(info["per"])
	out._mat = ShaderMaterial.new()
	out._mat.shader = load("res://scripts/look/herd.gdshader")
	out._mat.set_shader_parameter("sheet", out._art)
	out._mat.set_shader_parameter("cell", Vector2(info["cell"]) / out._art.get_size())
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_custom_data = true
	multi.mesh = quad
	multi.instance_count = count
	out.multimesh = multi
	out.material_override = out._mat
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	out.top_level = true
	# 자리를 매번 옮기므로 화면 밖으로 잘못 걸러지지 않게 방 전체를 감싼다
	out.custom_aabb = AABB(Vector3(-60, -5, -60), Vector3(120, 15, 120))
	for i in count:
		out.hide_one(i)
	return out


func hide_one(i: int) -> void:
	multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Posts.GONE))


## ran: 지금까지 달린 거리
func put(i: int, at: Vector3, yaw: float, ran: float, size: float) -> void:
	var camera := get_viewport().get_camera_3d() if is_inside_tree() else null
	var face := camera.global_basis if camera != null else Basis.IDENTITY
	multimesh.set_instance_transform(i, Transform3D(face.scaled_local(Vector3.ONE * size), at + face.y * _middle * size))
	var rows: Array = DotSheets.ALL[_sheet]["rows"]["run"]
	var frame := int(ran / float(STRIDE.get(_sheet, 2.0)) * int(rows[1]))
	multimesh.set_instance_custom_data(i, Color(posmod(roundi(yaw / (TAU / 8.0)), 8), int(rows[0]) + posmod(frame, int(rows[1])), 0, 0))


## 곧 닿는다는 보랏빛
func cue(on: bool) -> void:
	_mat.set_shader_parameter("flash", Color(0.75, 0.35, 1.0, 0.45) if on else Color(0, 0, 0, 0))
