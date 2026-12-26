class_name LightShafts
extends Node3D
## 몸에서 새어 나오는 빛줄기 묶음. 보스가 쓰러질 때와 각성할 때 쓴다. power로 길이와 밝기를 정한다

var _rays: Array[MeshInstance3D] = []
var _mat: StandardMaterial3D
var _clock: float = 0.0
var power: float = 0.0
## 지금까지 터져 나온 줄기의 수
var open: int = 0


static func make(count: int, tone: Color, reach: float, seed_value: int) -> LightShafts:
	var out := LightShafts.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	out._mat = StandardMaterial3D.new()
	out._mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	out._mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	out._mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	out._mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	out._mat.vertex_color_use_as_albedo = true
	out._mat.disable_fog = true
	out._mat.no_depth_test = true
	for i in count:
		var wide := rng.randf_range(0.18, 0.5)
		var far := reach * rng.randf_range(0.65, 1.2)
		var made := SurfaceTool.new()
		made.begin(Mesh.PRIMITIVE_TRIANGLES)
		for corner: Array in [[Vector3(0, 0, 0), 0.95], [Vector3(-wide, far, 0), 0.0], [Vector3(wide, far, 0), 0.0]]:
			made.set_color(Color(tone.lerp(Color.WHITE, 0.45), corner[1]))
			made.add_vertex(corner[0])
		var node := MeshInstance3D.new()
		node.mesh = made.commit()
		node.material_override = out._mat
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.set_meta("way", TAU * i / count + rng.randf_range(-0.25, 0.25))
		node.set_meta("spin", rng.randf_range(-0.35, 0.35))
		out._rays.append(node)
		out.add_child(node)
	return out


func show_at(at: Vector3, camera: Camera3D, delta: float) -> void:
	_clock += delta
	global_transform = Transform3D(camera.global_basis, at)
	for i in _rays.size():
		var ray := _rays[i]
		ray.visible = i < open and power > 0.01
		ray.rotation.z = float(ray.get_meta("way")) + _clock * float(ray.get_meta("spin"))
		ray.scale = Vector3(1.0 + 0.25 * sin(_clock * 9.0 + i * 2.0), power, 1.0)
	_mat.albedo_color = Color(1, 1, 1, clampf(power, 0.0, 1.0))
