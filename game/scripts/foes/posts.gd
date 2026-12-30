class_name Posts
extends MultiMeshInstance3D
## glow가 0보다 크면 그늘 없이 제 색으로 빛난다.
## 같은 모양 여럿을 한꺼번에 옮기는 묶음(물의 벽, 통나무, 빛의 창살). 자리는 방의 좌표다

const GONE := Vector3(0, -50, 0)


static func make(mesh: Mesh, count: int, glow: float = 0.0) -> Posts:
	var out := Posts.new()
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_colors = true
	multi.mesh = mesh
	multi.instance_count = count
	out.multimesh = multi
	var mat := Shapes.material(Color.WHITE)
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	if glow > 0.0:
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	Shapes.keep(mat)
	out.material_override = mat
	out.top_level = true
	out.clear()
	return out


func clear(from: int = 0) -> void:
	for i in range(from, multimesh.instance_count):
		hide_one(i)


func hide_one(i: int) -> void:
	multimesh.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * 0.001), GONE))


func put(i: int, at: Vector3, size: Vector3 = Vector3.ONE, turn: float = 0.0) -> void:
	multimesh.set_instance_transform(i, Transform3D(Basis(Vector3.UP, turn).scaled_local(size), at))


func put_basis(i: int, basis: Basis, at: Vector3) -> void:
	multimesh.set_instance_transform(i, Transform3D(basis, at))


func paint(i: int, color: Color) -> void:
	multimesh.set_instance_color(i, color)
