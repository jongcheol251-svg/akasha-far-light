class_name Shapes
extends RefCounted
## 임시 도형 생성. 로컬 +Z가 앞 방향이다.


## 종류마다 하나씩 살려 둔다. 같은 종류가 하나도 없으면 엔진이 그 셰이더를 버리고 매번 새로 만드느라 멈춘다
static var _alive: Dictionary = {}


static func material(color: Color, unshaded: bool = false) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	if color.a < 1.0:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if unshaded:
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	keep(mat)
	return mat


## 이 재질과 같은 종류를 하나 살려 둔다. 재질의 성질을 바꿨거나 따로 만들었으면 다시 부른다
static func keep(mat: StandardMaterial3D) -> void:
	var key := [mat.transparency, mat.shading_mode, mat.cull_mode, mat.blend_mode, mat.emission_enabled, mat.vertex_color_use_as_albedo, mat.vertex_color_is_srgb]
	if not _alive.has(key):
		_alive[key] = mat.duplicate()
		(_alive[key] as StandardMaterial3D).get_rid()


static func instance(mesh: Mesh, mat: Material, offset: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = mat
	node.position = offset
	return node


static func box(size: Vector3, color: Color, offset: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return instance(mesh, material(color), offset)


static func cylinder(radius: float, height: float, color: Color, offset: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	return instance(mesh, material(color), offset)


static func capsule(radius: float, height: float, color: Color, offset: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mesh := CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = height
	return instance(mesh, material(color), offset)


static func sphere(radius: float, color: Color, offset: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	return instance(mesh, material(color), offset)


## 바닥에 눕는 부채꼴(360이면 원). inner > 0이면 고리.
static func sector(radius: float, angle_deg: float, color: Color, inner: float = 0.0) -> MeshInstance3D:
	return instance(sector_mesh(radius, angle_deg, inner), Look.flat(color), Vector3(0, 0.03, 0))


## shade: 그리지 않을 방향들(x는 각도, y는 반폭, 라디안)
static func sector_mesh(radius: float, angle_deg: float, inner: float = 0.0, shade: Array[Vector2] = []) -> ArrayMesh:
	var verts := PackedVector3Array()
	var steps := 40 if shade.is_empty() else 90
	var half := deg_to_rad(angle_deg) * 0.5
	# 화면이 있으면 조금 넉넉하게 만들고 정확한 모양은 셰이더(look/dots.gdshader)가 자른다
	var bounds := Vector3(radius, inner, half)
	if Look.can_draw():
		radius += 0.15
		inner = maxf(inner - 0.15, 0.0)
		half = minf(half + 0.12, PI)
	for i in steps:
		var a := -half + 2.0 * half * float(i) / steps
		var b := -half + 2.0 * half * float(i + 1) / steps
		if shade.any(func(s: Vector2) -> bool: return absf(angle_difference((a + b) * 0.5, s.x)) < s.y):
			continue
		var da := Vector3(sin(a), 0, cos(a))
		var db := Vector3(sin(b), 0, cos(b))
		verts.append_array([da * inner, da * radius, db * radius, da * inner, db * radius, db * inner])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	if Look.can_draw():
		var uv := PackedVector2Array()
		var uv2 := PackedVector2Array()
		uv.resize(verts.size())
		uv2.resize(verts.size())
		uv.fill(Vector2(bounds.z, 0))
		uv2.fill(Vector2(bounds.x, bounds.y))
		arrays[Mesh.ARRAY_TEX_UV] = uv
		arrays[Mesh.ARRAY_TEX_UV2] = uv2
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


static func rainbow_disc(radius: float) -> MeshInstance3D:
	if Look.can_draw():
		var holder := MeshInstance3D.new()
		holder.add_child(Voxel.solid("shield", [snappedf(radius, 0.05)]))
		Voxel.trail(holder, Color(1.0, 0.75, 0.95), 0.11, 16, 0.25)
		return holder
	var verts := PackedVector3Array()
	var colors := PackedColorArray()
	var steps := 24
	for i in steps:
		var a := TAU * i / steps
		var b := TAU * (i + 1) / steps
		var color := Color.from_hsv(float(i) / steps, 0.85, 1.0)
		verts.append_array([Vector3.ZERO, Vector3(sin(a), 0, cos(a)) * radius, Vector3(sin(b), 0, cos(b)) * radius])
		colors.append_array([Color.WHITE, color, color])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_COLOR] = colors
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var mat := material(Color.WHITE, true)
	mat.vertex_color_use_as_albedo = true
	return instance(mesh, mat)


static func flat_dir(from: Vector3, to: Vector3, fallback: Vector3) -> Vector3:
	var d := to - from
	d.y = 0.0
	if d.length() < Balance.EPS:
		return fallback
	return d.normalized()


static func yaw(dir: Vector3) -> float:
	return atan2(dir.x, dir.z)


static func flat_distance(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


static func clamp_room(p: Vector3, inset: float) -> Vector3:
	return Arena.clamp_point(p, inset)
