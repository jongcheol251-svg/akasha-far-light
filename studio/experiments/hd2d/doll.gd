class_name Doll
extends Node3D
## 도형으로 만든 간단한 인형. 작은 해상도로 찍어 도트로 바꾼다(실제 그림이 아니라 방법의 시험)

var parts: Dictionary = {}


static func mat(color: Color, glow: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.9
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = glow
	return m


func add(title: String, mesh: Mesh, color: Color, at: Vector3, rot: Vector3 = Vector3.ZERO, parent: Node3D = null, glow: float = 0.0) -> Node3D:
	var pivot := Node3D.new()
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = mat(color, glow)
	pivot.add_child(node)
	pivot.position = at
	pivot.rotation_degrees = rot
	(parent if parent != null else self).add_child(pivot)
	parts[title] = pivot
	return pivot


static func box(size: Vector3) -> BoxMesh:
	var m := BoxMesh.new()
	m.size = size
	return m


static func ball(radius: float, tall: float = 2.0) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = radius
	m.height = radius * tall
	return m


func make_lisha() -> void:
	var hair := Color(0.86, 0.23, 0.42)
	var black := Color(0.17, 0.16, 0.22)
	var pink := Color(1.0, 0.15, 0.45)
	var skin := Color(1.0, 0.82, 0.74)
	add("leg_l", box(Vector3(0.17, 0.42, 0.2)), black, Vector3(-0.13, 0.22, 0))
	add("leg_r", box(Vector3(0.17, 0.42, 0.2)), black, Vector3(0.13, 0.22, 0))
	var body := add("body", box(Vector3(0.46, 0.46, 0.32)), black, Vector3(0, 0.66, 0))
	add("chest", box(Vector3(0.3, 0.2, 0.06)), Color(0.55, 0.53, 0.62), Vector3(0, 0.08, 0.16), Vector3.ZERO, body)
	add("belt", box(Vector3(0.48, 0.06, 0.34)), pink, Vector3(0, -0.12, 0), Vector3.ZERO, body, 1.0)
	add("skirt", box(Vector3(0.56, 0.14, 0.42)), black.lightened(0.08), Vector3(0, -0.22, 0), Vector3.ZERO, body)
	var head := add("head", ball(0.31, 1.9), skin, Vector3(0, 0.5, 0.02), Vector3.ZERO, body)
	add("hair", ball(0.35, 1.9), hair, Vector3(0, 0.05, -0.06), Vector3.ZERO, head)
	add("bangs", box(Vector3(0.5, 0.13, 0.12)), hair, Vector3(0, 0.15, 0.25), Vector3(-12, 0, 0), head)
	add("side_l", box(Vector3(0.1, 0.42, 0.16)), hair, Vector3(-0.29, -0.06, 0.12), Vector3.ZERO, head)
	add("side_r", box(Vector3(0.1, 0.42, 0.16)), hair, Vector3(0.29, -0.06, 0.12), Vector3.ZERO, head)
	add("eye_l", box(Vector3(0.08, 0.12, 0.03)), Color(0.75, 0.05, 0.2), Vector3(-0.12, -0.02, 0.31), Vector3.ZERO, head, 0.4)
	add("eye_r", box(Vector3(0.08, 0.12, 0.03)), Color(0.75, 0.05, 0.2), Vector3(0.12, -0.02, 0.31), Vector3.ZERO, head, 0.4)
	add("horn", box(Vector3(0.14, 0.2, 0.1)), black, Vector3(-0.27, 0.26, 0.0), Vector3(0, 0, 25), head)
	var tail := add("tail", box(Vector3(0.34, 0.85, 0.12)), hair.darkened(0.12), Vector3(0, -0.36, -0.36), Vector3(14, 0, 0), head)
	add("tail2", box(Vector3(0.22, 0.3, 0.1)), hair.darkened(0.25), Vector3(0, -0.5, -0.03), Vector3.ZERO, tail)
	var arm_r := add("arm_r", box(Vector3(0.13, 0.36, 0.15)), black.lightened(0.1), Vector3(0.31, 0.02, 0.03), Vector3.ZERO, body)
	add("blade", box(Vector3(0.12, 0.05, 1.05)), Color(0.93, 0.93, 1.0), Vector3(0, -0.18, 0.6), Vector3.ZERO, arm_r, 0.25)
	add("guard", box(Vector3(0.34, 0.08, 0.12)), pink, Vector3(0, -0.18, 0.1), Vector3.ZERO, arm_r, 0.6)
	var arm_l := add("arm_l", box(Vector3(0.13, 0.36, 0.15)), black.lightened(0.1), Vector3(-0.31, 0.02, 0.03), Vector3.ZERO, body)
	add("shield", box(Vector3(0.1, 0.72, 0.52)), black.lightened(0.05), Vector3(-0.12, -0.06, 0.08), Vector3.ZERO, arm_l)
	add("mark", box(Vector3(0.03, 0.4, 0.1)), pink, Vector3(-0.18, -0.06, 0.08), Vector3.ZERO, arm_l, 1.0)


func make_robot() -> void:
	var grey := Color(0.62, 0.65, 0.72)
	add("leg_l", box(Vector3(0.2, 0.3, 0.3)), grey.darkened(0.45), Vector3(-0.22, 0.15, 0))
	add("leg_r", box(Vector3(0.2, 0.3, 0.3)), grey.darkened(0.45), Vector3(0.22, 0.15, 0))
	var body := add("body", box(Vector3(0.72, 0.6, 0.58)), grey, Vector3(0, 0.62, 0))
	add("stripe", box(Vector3(0.74, 0.1, 0.6)), Color(1.0, 0.62, 0.1), Vector3(0, -0.12, 0), Vector3.ZERO, body)
	var head := add("head", box(Vector3(0.44, 0.28, 0.4)), grey.lightened(0.15), Vector3(0, 0.45, 0.04), Vector3.ZERO, body)
	add("eye", box(Vector3(0.3, 0.1, 0.05)), Color(1.0, 0.25, 0.12), Vector3(0, 0.0, 0.21), Vector3.ZERO, head, 2.0)
	add("arm_r", box(Vector3(0.16, 0.55, 0.2)), grey.darkened(0.3), Vector3(0.46, -0.08, 0.05), Vector3.ZERO, body)
	add("arm_l", box(Vector3(0.16, 0.55, 0.2)), grey.darkened(0.3), Vector3(-0.46, -0.08, 0.05), Vector3.ZERO, body)


## 동작 이름과 0~1의 시간
func pose(action: String, t: float) -> void:
	var swing := sin(t * TAU)
	parts["body"].rotation_degrees = Vector3.ZERO
	parts["leg_l"].rotation_degrees.x = 0.0
	parts["leg_r"].rotation_degrees.x = 0.0
	parts["arm_r"].rotation_degrees = Vector3(12, 0, 0)
	parts["arm_l"].rotation_degrees = Vector3.ZERO
	match action:
		"run":
			parts["leg_l"].rotation_degrees.x = swing * 42.0
			parts["leg_r"].rotation_degrees.x = -swing * 42.0
			parts["body"].rotation_degrees.x = 12.0
			parts["arm_r"].rotation_degrees.x = 40.0 + swing * 25.0
		"attack":
			parts["body"].rotation_degrees = Vector3(10, lerpf(-60.0, 65.0, t), 0)
			parts["arm_r"].rotation_degrees = Vector3(-55, lerpf(-40.0, 40.0, t), 0)
			parts["leg_l"].rotation_degrees.x = -25.0
			parts["leg_r"].rotation_degrees.x = 25.0
