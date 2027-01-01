class_name Wraith
extends Node3D
## 기술에 나오는 허깨비들. 도트 그림을 크게 비쳐 보이게 세우거나, 귀면과 바위와 밤의 눈을 조각으로 짠다. 보이기만 한다

var action := "idle"
var size: float = 1.0
var high: float = 0.0
var _dot: DotActor
var _clock: float = 0.0


static func sheet(game: Game, title: String, big: float, tone: Color, veil: float, tint: float = 0.55) -> Wraith:
	var out := Wraith.new()
	out.size = big
	out._dot = DotActor.still(title)
	out._dot.tune("flash", Color(tone, tint))
	out._dot.tune("veil", veil)
	out.add_child(out._dot)
	game.add_child(out)
	return out


func _process(delta: float) -> void:
	_clock += delta
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	_dot.place(global_position, global_rotation.y, action, int(_clock / (0.16 if action == "run" else 0.3)), camera, 0.9 * size)
	_dot.global_basis = camera.global_basis.scaled(Vector3.ONE * size)
	_dot.global_position = global_position + camera.global_basis.y * _dot._middle * size + Vector3(0, high, 0)


func leave(time: float = 0.35) -> void:
	var go := create_tween()
	go.tween_method(func(v: float) -> void: _dot.tune("gone", v), 0.0, 1.0, time)
	go.tween_callback(queue_free)


static func lit(tone: Color, power: float = 2.0) -> Material:
	return StageSet.light(tone, power)


static func _piece(on: Node3D, box: Vector3, at: Vector3, mat: Material, turn: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = box
	var out := Shapes.instance(mesh, mat, at)
	out.rotation = turn
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	on.add_child(out)
	return out


## 허공에 뜬 귀면. +Z를 본다. 턱(jaw)이 열리고 닫힌다
static func mask(tone: Color) -> Node3D:
	var out := Node3D.new()
	var skin := lit(tone.darkened(0.35), 0.7)
	var dark := lit(tone.darkened(0.75), 0.5)
	var bone := lit(Color(1.0, 0.94, 0.8), 1.1)
	var eye := lit(Color(1.0, 0.85, 0.3), 3.4)
	_piece(out, Vector3(1.9, 1.15, 1.2), Vector3(0, 1.35, 0), skin)
	_piece(out, Vector3(1.5, 0.35, 1.25), Vector3(0, 2.05, -0.05), skin)
	_piece(out, Vector3(2.25, 0.5, 0.9), Vector3(0, 1.05, -0.1), skin)
	_piece(out, Vector3(0.42, 0.5, 0.4), Vector3(0, 1.15, 0.7), skin)
	for side: float in [-1.0, 1.0]:
		_piece(out, Vector3(0.72, 0.2, 0.3), Vector3(0.48 * side, 1.78, 0.62), dark, Vector3(0, 0, 0.42 * side))
		_piece(out, Vector3(0.46, 0.2, 0.2), Vector3(0.46 * side, 1.5, 0.62), eye, Vector3(0, 0, 0.25 * side))
		_piece(out, Vector3(0.34, 0.6, 0.34), Vector3(0.62 * side, 2.4, 0.1), bone, Vector3(0, 0, -0.3 * side))
		_piece(out, Vector3(0.2, 0.55, 0.2), Vector3(0.84 * side, 2.82, 0.1), bone, Vector3(0, 0, -0.55 * side))
		for k in 3:
			_piece(out, Vector3(0.3, 0.9 - 0.18 * k, 0.3), Vector3((1.1 + 0.16 * k) * side, 1.9 - 0.42 * k, -0.45), lit(Color(0.96, 0.95, 1.0), 0.8), Vector3(-0.5, 0, -0.5 * side))
	for i in 5:
		_piece(out, Vector3(0.2, 0.34 if i in [0, 4] else 0.22, 0.2), Vector3(-0.6 + 0.3 * i, 0.68, 0.5), bone)
	var jaw := Node3D.new()
	jaw.name = "jaw"
	jaw.position = Vector3(0, 0.75, -0.5)
	_piece(jaw, Vector3(1.55, 0.35, 1.15), Vector3(0, -0.32, 0.5), skin)
	_piece(jaw, Vector3(1.2, 0.12, 0.9), Vector3(0, -0.12, 0.5), dark)
	for i in 5:
		_piece(jaw, Vector3(0.2, 0.42 if i in [0, 4] else 0.2, 0.2), Vector3(-0.58 + 0.29 * i, 0.0, 0.95), bone)
	out.add_child(jaw)
	return out


## 산에서 뽑아낸 바위
static func boulder(radius: float) -> Node3D:
	var out := Node3D.new()
	for i in 4:
		var mesh := SphereMesh.new()
		mesh.radial_segments = 6
		mesh.rings = 3
		mesh.radius = radius * (1.0 if i == 0 else 0.62)
		mesh.height = mesh.radius * 1.8
		var chunk := Shapes.instance(mesh, Shapes.material(Color(0.46, 0.34, 0.3).darkened(0.12 * i)), Vector3(sin(i * 2.1), 0.35 * cos(i * 1.7), cos(i * 2.1)) * radius * (0.0 if i == 0 else 0.5))
		chunk.rotation = Vector3(i * 1.3, i * 0.9, i * 0.4)
		out.add_child(chunk)
	for i in 3:
		_piece(out, Vector3(radius * 0.16, radius * 1.3, radius * 0.16), Vector3(sin(i * 2.1 + 0.6), 0.1, cos(i * 2.1 + 0.6)) * radius * 0.78, lit(Color(1.0, 0.42, 0.12), 2.2), Vector3(0.4 * i, 0, 0.5 - 0.5 * i))
	return out


## 어둠 속의 두 눈. +Z를 본다
static func eyes(tone: Color) -> Node3D:
	var out := Node3D.new()
	for side: float in [-1.0, 1.0]:
		_piece(out, Vector3(1.25, 0.5, 0.2), Vector3(0.95 * side, 2.2, 0), lit(tone, 3.6), Vector3(0, 0, 0.28 * side))
		_piece(out, Vector3(0.2, 0.52, 0.26), Vector3(0.9 * side, 2.2, 0.03), lit(Color(0.12, 0.0, 0.05), 0.2), Vector3(0, 0, 0.28 * side))
	return out


## 바닥에 까는 길. 점들을 잇는 납작한 띠
static func ribbon(points: PackedVector3Array, half: float, tone: Color, taper: float = 0.0) -> MeshInstance3D:
	var spots := PackedVector3Array()
	var order := PackedInt32Array()
	for i in points.size():
		var go := (points[mini(i + 1, points.size() - 1)] - points[maxi(i - 1, 0)]).normalized()
		var side := Vector3(go.z, 0, -go.x) * half * lerpf(1.0, 1.0 - taper, 1.0 - clampf(i / 6.0, 0.0, 1.0))
		spots.append(points[i] + side)
		spots.append(points[i] - side)
		if i > 0:
			order.append_array([i * 2 - 2, i * 2 - 1, i * 2, i * 2, i * 2 - 1, i * 2 + 1])
	var parts := []
	parts.resize(Mesh.ARRAY_MAX)
	parts[Mesh.ARRAY_VERTEX] = spots
	parts[Mesh.ARRAY_INDEX] = order
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, parts)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_color = tone
	var out := MeshInstance3D.new()
	out.mesh = mesh
	out.material_override = mat
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return out


## 밤이 내려앉는다. 가운데보다 가장자리가 어둡다
static func dusk(game: Game, tone: Color) -> TextureRect:
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	ramp.colors = PackedColorArray([Color(tone, 0.12), Color(tone, 0.42), Color(tone, 0.86)])
	var art := GradientTexture2D.new()
	art.gradient = ramp
	art.fill = GradientTexture2D.FILL_RADIAL
	art.fill_from = Vector2(0.5, 0.5)
	art.fill_to = Vector2(1.0, 0.95)
	var out := TextureRect.new()
	out.texture = art
	out.set_anchors_preset(Control.PRESET_FULL_RECT)
	out.mouse_filter = Control.MOUSE_FILTER_IGNORE
	out.modulate.a = 0.0
	game.hud.add_child(out)
	game.hud.move_child(out, 0)
	out.create_tween().tween_property(out, "modulate:a", 1.0, 0.4)
	return out


static func dawn(shade: Variant) -> void:
	if is_instance_valid(shade):
		var go: Tween = shade.create_tween()
		go.tween_property(shade, "modulate:a", 0.0, 0.35)
		go.tween_callback(shade.queue_free)
