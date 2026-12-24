class_name Doll
extends Node3D
## 도형으로 만든 임시 인형. bake_dots.gd가 작은 크기로 찍어 도트 그림으로 바꾼다. +Z가 앞이다.
## 게임을 하는 동안에는 쓰지 않는다. 새 인물은 make_이름()을 더하고 bake_dots.gd의 표에 한 줄 적는다.

const HAIR := Color(0.84, 0.2, 0.3)
const NAVY := Color(0.2, 0.19, 0.32)
const RED := Color(1.0, 0.12, 0.3)
const SKIN := Color(1.0, 0.84, 0.76)
const STEEL := Color(0.62, 0.66, 0.74)
const DARK := Color(0.2, 0.21, 0.28)

var parts: Dictionary = {}


static func mat(color: Color, glow: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.9
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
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


## 매달린 부위(팔, 다리): 위 끝을 축으로 돈다
func limb(title: String, size: Vector3, color: Color, at: Vector3, parent: Node3D = null) -> Node3D:
	var pivot := add(title, box(size), color, at, Vector3.ZERO, parent)
	(pivot.get_child(0) as Node3D).position.y = -size.y * 0.5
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


static func tube(low: float, high: float, tall: float) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.bottom_radius = low
	m.top_radius = high
	m.height = tall
	return m


# --- 리샤 (표정 그림의 색과 옷) ---

func make_lisha(shield: bool = true) -> void:
	limb("leg_l", Vector3(0.17, 0.5, 0.2), DARK, Vector3(-0.13, 0.5, 0))
	limb("leg_r", Vector3(0.17, 0.5, 0.2), DARK, Vector3(0.13, 0.5, 0))
	for side in ["l", "r"]:
		add("boot_" + side, box(Vector3(0.2, 0.2, 0.26)), NAVY.lightened(0.18), Vector3(0, -0.4, 0.02), Vector3.ZERO, parts["leg_" + side])
	var body := add("body", tube(0.24, 0.2, 0.46), NAVY, Vector3(0, 0.76, 0))
	add("coat", tube(0.34, 0.22, 0.34), NAVY.darkened(0.12), Vector3(0, -0.28, -0.02), Vector3.ZERO, body)
	add("coat_edge", tube(0.35, 0.335, 0.05), RED, Vector3(0, -0.43, -0.02), Vector3.ZERO, body, 0.5)
	add("emblem", box(Vector3(0.2, 0.18, 0.04)), Color(0.92, 0.92, 1.0), Vector3(0, 0.08, 0.2), Vector3(0, 0, 45), body)
	add("strap", box(Vector3(0.09, 0.5, 0.05)), Color(0.62, 0.36, 0.26), Vector3(0, 0.0, 0.215), Vector3(0, 0, 38), body)
	add("scarf", tube(0.15, 0.14, 0.12), Color(0.95, 0.93, 0.97), Vector3(0, 0.27, 0), Vector3.ZERO, body)
	var head := add("head", ball(0.28, 1.95), SKIN, Vector3(0, 0.54, 0.03), Vector3.ZERO, body)
	add("hair", ball(0.34, 1.95), HAIR, Vector3(0, 0.07, -0.08), Vector3.ZERO, head)
	add("bangs", box(Vector3(0.46, 0.13, 0.1)), HAIR.lightened(0.08), Vector3(0, 0.15, 0.24), Vector3(-14, 0, 0), head)
	add("bang_mid", box(Vector3(0.1, 0.16, 0.06)), HAIR.lightened(0.08), Vector3(0.02, 0.06, 0.285), Vector3(0, 0, 8), head)
	add("side_l", box(Vector3(0.1, 0.46, 0.14)), HAIR, Vector3(-0.27, -0.08, 0.13), Vector3(0, 0, -5), head)
	add("side_r", box(Vector3(0.1, 0.46, 0.14)), HAIR, Vector3(0.27, -0.08, 0.13), Vector3(0, 0, 5), head)
	add("eye_l", box(Vector3(0.075, 0.11, 0.03)), Color(0.7, 0.05, 0.16), Vector3(-0.115, -0.03, 0.275), Vector3.ZERO, head, 0.3)
	add("eye_r", box(Vector3(0.075, 0.11, 0.03)), Color(0.7, 0.05, 0.16), Vector3(0.115, -0.03, 0.275), Vector3.ZERO, head, 0.3)
	add("ahoge", box(Vector3(0.05, 0.26, 0.05)), HAIR.lightened(0.15), Vector3(0.06, 0.44, 0.0), Vector3(0, 0, -38), head)
	var tail := add("tail", box(Vector3(0.44, 0.5, 0.14)), HAIR.darkened(0.1), Vector3(0, -0.16, -0.3), Vector3(10, 0, 0), head)
	add("tail2", box(Vector3(0.36, 0.46, 0.12)), HAIR.darkened(0.2), Vector3(0, -0.42, -0.04), Vector3(6, 0, 0), tail)
	var arm_r := limb("arm_r", Vector3(0.13, 0.4, 0.15), NAVY.lightened(0.08), Vector3(0.29, 0.2, 0), body)
	add("pad_r", ball(0.14), NAVY.lightened(0.22), Vector3(0.02, 0.0, 0), Vector3.ZERO, arm_r)
	add("glove_r", box(Vector3(0.14, 0.12, 0.16)), DARK, Vector3(0, -0.4, 0), Vector3.ZERO, arm_r)
	add("blade", box(Vector3(0.05, 0.13, 1.05)), Color(0.94, 0.95, 1.0), Vector3(0, -0.42, 0.68), Vector3.ZERO, arm_r, 0.35)
	add("guard", box(Vector3(0.1, 0.32, 0.08)), RED, Vector3(0, -0.42, 0.14), Vector3.ZERO, arm_r, 0.5)
	var arm_l := limb("arm_l", Vector3(0.13, 0.4, 0.15), NAVY.lightened(0.08), Vector3(-0.29, 0.2, 0), body)
	add("pad_l", ball(0.17), NAVY.lightened(0.22), Vector3(-0.02, 0.0, 0), Vector3.ZERO, arm_l)
	add("pad_line", box(Vector3(0.05, 0.05, 0.3)), RED, Vector3(-0.13, 0.08, 0), Vector3.ZERO, arm_l, 0.5)
	if shield:
		# 방패의 겉면은 팔의 바깥쪽을 본다
		add("shield", box(Vector3(0.08, 0.74, 0.54)), Color(0.44, 0.4, 0.55), Vector3(-0.15, -0.26, 0.06), Vector3.ZERO, arm_l)
		add("shield_in", box(Vector3(0.04, 0.6, 0.4)), NAVY, Vector3(-0.19, -0.26, 0.06), Vector3.ZERO, arm_l)
		for i in 5:
			add("rainbow%d" % i, box(Vector3(0.03, 0.09, 0.3 - absf(i - 2.0) * 0.06)), Color.from_hsv(i * 0.17, 0.7, 1.0), Vector3(-0.22, -0.08 - i * 0.09, 0.06), Vector3.ZERO, arm_l, 0.8)


## [왼다리, 오른다리, 몸(x, y, z), 오른팔(x, y, z), 왼팔(x, y, z), 몸 높이]
func pose_lisha(action: String, n: int, count: int) -> void:
	var t := float(n) / count
	var swing := sin(t * TAU)
	var legs := Vector2.ZERO
	var body := Vector3.ZERO
	var right := Vector3(18, 0, 8)
	var left := Vector3(4, 0, -8)
	var lift := 0.0
	var hair := 0.0
	match action:
		"idle":
			lift = -0.03 * n
			hair = 3.0 * n
		"run":
			legs = Vector2(swing, -swing) * 48.0
			body = Vector3(16, swing * 9.0, 0)
			right = Vector3(38 - swing * 30.0, 0, 12)
			left = Vector3(-10 + swing * 26.0, 0, -12)
			lift = absf(cos(t * TAU)) * 0.07 - 0.04
			hair = 26.0 + absf(swing) * 8.0
		"slash_a", "slash_b":
			var side := 1.0 if action == "slash_a" else -1.0
			body = [Vector3(4, 62 * side, 0), Vector3(14, -20 * side, 0), Vector3(12, -58 * side, 0)][n]
			right = [Vector3(-62, 30 * side, 20), Vector3(-82, -10 * side, 0), Vector3(-66, -40 * side, 0)][n]
			left = Vector3(20, 0, -24)
			legs = [Vector2(-12, 14), Vector2(-34, 30), Vector2(-34, 34)][n]
			hair = [6.0, 24.0, 14.0][n]
		"smash":
			body = [Vector3(-16, 24, 0), Vector3(26, 0, 0), Vector3(30, -12, 0)][n]
			right = [Vector3(-165, 0, 10), Vector3(-85, 0, 0), Vector3(-48, 0, 0)][n]
			left = [Vector3(-40, 0, -30), Vector3(30, 0, -30), Vector3(24, 0, -20)][n]
			legs = [Vector2(-16, 18), Vector2(-44, 36), Vector2(-46, 38)][n]
			lift = [0.05, -0.05, -0.1][n]
			hair = [-8.0, 34.0, 18.0][n]
		"guard":
			body = Vector3(10, 62, 0)
			left = Vector3(-14, 0, -6)
			right = Vector3(30, 0, 20)
			legs = Vector2(-24, 24)
			lift = -0.08
		"throw":
			body = [Vector3(0, -55, 0), Vector3(16, 45, 0)][n]
			left = [Vector3(20, 0, -50), Vector3(-80, 0, -20)][n]
			legs = [Vector2(16, -14), Vector2(-34, 30)][n]
			hair = [4.0, 26.0][n]
		"dash":
			body = Vector3(38, 0, 0)
			right = Vector3(66, 0, 14)
			left = Vector3(56, 0, -14)
			legs = Vector2(-52, 46)
			lift = -0.12
			hair = 44.0
		"leap":
			body = Vector3(34, 0, 0)
			right = Vector3(-150, 0, 0)
			left = Vector3(-60, 0, -20)
			legs = Vector2(40, 62)
			lift = 0.3
			hair = 48.0
		"hurt":
			body = Vector3(-24, 16, 0)
			right = Vector3(-30, 0, 50)
			left = Vector3(-30, 0, -50)
			legs = Vector2(-26, 8)
			lift = -0.05
			hair = -14.0
		"burst":
			body = Vector3(-10, 0, 0)
			right = Vector3(-170, 0, 16)
			left = Vector3(-20, 0, -60)
			legs = Vector2(-10, 10)
			hair = 34.0
	parts["leg_l"].rotation_degrees.x = legs.x
	parts["leg_r"].rotation_degrees.x = legs.y
	parts["body"].rotation_degrees = body
	parts["body"].position.y = 0.76 + lift
	parts["arm_r"].rotation_degrees = right
	parts["arm_l"].rotation_degrees = left
	parts["tail"].rotation_degrees.x = 10.0 + hair
	for side in ["l", "r"]:
		parts["leg_" + side].position.y = 0.5 + minf(lift, 0.0) + maxf(lift - 0.1, 0.0)


# --- 서 있는 인물(임시) ---

func make_person(hair: Color, coat: Color, trim: Color, extra: String = "") -> void:
	for side: float in [-1.0, 1.0]:
		add("foot%d" % int(side), box(Vector3(0.18, 0.44, 0.22)), DARK, Vector3(0.13 * side, 0.22, 0))
	var body := add("torso", tube(0.3, 0.22, 0.62), coat, Vector3(0, 0.76, 0))
	add("hem", tube(0.32, 0.3, 0.07), trim, Vector3(0, -0.27, 0), Vector3.ZERO, body, 0.4)
	add("line", box(Vector3(0.07, 0.46, 0.05)), trim, Vector3(0, 0.02, 0.25), Vector3(-7, 0, 0), body, 0.4)
	add("collar", tube(0.21, 0.19, 0.16), coat.darkened(0.3), Vector3(0, 0.34, 0), Vector3.ZERO, body)
	for side: float in [-1.0, 1.0]:
		add("sleeve%d" % int(side), box(Vector3(0.14, 0.46, 0.17)), coat.lightened(0.1), Vector3(0.31 * side, 0.02, 0.02), Vector3(0, 0, 8 * side), body)
	var head := add("head", ball(0.27, 1.95), SKIN, Vector3(0, 0.6, 0.03), Vector3.ZERO, body)
	add("hair", ball(0.32, 1.95), hair, Vector3(0, 0.07, -0.07), Vector3.ZERO, head)
	add("bangs", box(Vector3(0.44, 0.13, 0.1)), hair.lightened(0.06), Vector3(0, 0.14, 0.23), Vector3(-14, 0, 0), head)
	for side: float in [-1.0, 1.0]:
		add("eye%d" % int(side), box(Vector3(0.07, 0.1, 0.03)), trim.darkened(0.25), Vector3(0.11 * side, -0.03, 0.265), Vector3.ZERO, head, 0.3)
		if extra == "bryn":
			add("ear%d" % int(side), box(Vector3(0.2, 0.07, 0.05)), SKIN, Vector3(0.34 * side, 0.02, -0.02), Vector3(0, 0, 24 * side), head)
	if extra == "cook":
		add("cap", tube(0.27, 0.31, 0.3), Color(0.96, 0.95, 0.92), Vector3(0, 0.36, -0.04), Vector3.ZERO, head)
		add("apron", box(Vector3(0.36, 0.42, 0.05)), Color(0.96, 0.95, 0.92), Vector3(0, -0.1, 0.27), Vector3(-7, 0, 0), body)
	if extra == "bryn":
		for i in 7:
			var a := i * TAU / 7.0
			add("thorn%d" % i, box(Vector3(0.05, 0.16, 0.05)), Color(0.34, 0.24, 0.42), Vector3(sin(a) * 0.3, 0.26, cos(a) * 0.3 - 0.04), Vector3(cos(a) * 30.0, 0, -sin(a) * 30.0), head)


func pose_person(_action: String, _n: int, _count: int) -> void:
	parts["torso"].position.y = 0.76 - 0.03 * _n


# --- 스타폴의 적 ---

func make_robot() -> void:
	for side: Array in [["l", -1.0], ["r", 1.0]]:
		limb("leg_" + side[0], Vector3(0.2, 0.34, 0.24), DARK, Vector3(0.2 * side[1], 0.36, 0))
		add("foot_" + side[0], box(Vector3(0.26, 0.12, 0.38)), STEEL.darkened(0.35), Vector3(0, -0.3, 0.06), Vector3.ZERO, parts["leg_" + side[0]])
	var body := add("body", box(Vector3(0.7, 0.56, 0.56)), STEEL, Vector3(0, 0.66, 0))
	add("stripe", box(Vector3(0.72, 0.1, 0.58)), Color(1.0, 0.62, 0.1), Vector3(0, -0.12, 0), Vector3.ZERO, body)
	add("vent", box(Vector3(0.4, 0.3, 0.12)), DARK, Vector3(0, 0.02, -0.32), Vector3.ZERO, body)
	var head := add("head", box(Vector3(0.46, 0.3, 0.42)), STEEL.lightened(0.2), Vector3(0, 0.44, 0.04), Vector3.ZERO, body)
	add("eye", box(Vector3(0.34, 0.11, 0.05)), Color(1.0, 0.25, 0.12), Vector3(0, 0, 0.22), Vector3.ZERO, head, 2.0)
	add("antenna", box(Vector3(0.04, 0.26, 0.04)), DARK, Vector3(0.16, 0.26, -0.08), Vector3.ZERO, head)
	for side: Array in [["l", -1.0], ["r", 1.0]]:
		var arm := limb("arm_" + side[0], Vector3(0.17, 0.5, 0.2), DARK.lightened(0.1), Vector3(0.46 * side[1], 0.18, 0), body)
		add("fist_" + side[0], box(Vector3(0.28, 0.26, 0.3)), STEEL.darkened(0.12), Vector3(0, -0.52, 0), Vector3.ZERO, arm)


func make_drone() -> void:
	var body := add("body", ball(0.36, 1.7), Color(1.0, 0.8, 0.16), Vector3(0, 1.0, 0))
	add("belt", tube(0.38, 0.38, 0.08), DARK, Vector3(0, 0, 0), Vector3.ZERO, body)
	add("lens", box(Vector3(0.24, 0.2, 0.12)), DARK, Vector3(0, 0.02, 0.33), Vector3.ZERO, body)
	add("eye", box(Vector3(0.14, 0.1, 0.05)), Color(1.0, 0.2, 0.1), Vector3(0, 0.02, 0.4), Vector3.ZERO, body, 2.0)
	add("gun", box(Vector3(0.1, 0.1, 0.42)), STEEL.darkened(0.3), Vector3(0, -0.22, 0.3), Vector3.ZERO, body)
	for side: float in [-1.0, 1.0]:
		add("wing%d" % int(side), box(Vector3(0.46, 0.05, 0.2)), STEEL, Vector3(0.54 * side, 0.12, -0.04), Vector3(0, 0, 14 * side), body)
		add("fan%d" % int(side), tube(0.2, 0.2, 0.05), Color(0.55, 0.9, 1.0), Vector3(0.72 * side, 0.2, -0.04), Vector3.ZERO, body, 0.8)


func make_pod() -> void:
	var body := add("body", tube(0.72, 0.56, 1.5), Color(0.24, 0.22, 0.32), Vector3(0, 0.85, 0))
	add("cap", tube(0.58, 0.26, 0.42), Color(0.34, 0.3, 0.44), Vector3(0, 0.95, 0), Vector3.ZERO, body)
	add("tip", ball(0.17), Color(0.75, 0.35, 1.0), Vector3(0, 1.2, 0), Vector3.ZERO, body, 1.8)
	add("ring", tube(0.76, 0.74, 0.12), Color(0.65, 0.25, 1.0), Vector3(0, -0.36, 0), Vector3.ZERO, body, 1.4)
	for i in 4:
		var turn := i * 90.0 + 45.0
		var away := Vector3(sin(deg_to_rad(turn)), 0, cos(deg_to_rad(turn)))
		add("claw%d" % i, box(Vector3(0.16, 0.9, 0.24)), STEEL.darkened(0.25), Vector3(0, 0.42, 0) + away * 0.84, Vector3(-16, turn, 0))
		add("window%d" % i, box(Vector3(0.2, 0.44, 0.06)), Color(0.65, 0.25, 1.0), Vector3(0, 0.22, 0) + Vector3(sin(i * TAU / 4), 0, cos(i * TAU / 4)) * 0.63, Vector3(-6, i * 90.0, 0), body, 1.2)


func make_sawbug() -> void:
	var body := add("body", ball(0.36, 1.3), Color(0.8, 0.42, 0.16), Vector3(0, 0.4, 0))
	add("shell", box(Vector3(0.5, 0.18, 0.62)), Color(0.55, 0.26, 0.1), Vector3(0, 0.12, -0.04), Vector3.ZERO, body)
	add("eye_l", box(Vector3(0.12, 0.1, 0.06)), Color(1.0, 0.9, 0.3), Vector3(-0.13, 0.06, 0.33), Vector3.ZERO, body, 1.5)
	add("eye_r", box(Vector3(0.12, 0.1, 0.06)), Color(1.0, 0.9, 0.3), Vector3(0.13, 0.06, 0.33), Vector3.ZERO, body, 1.5)
	add("arm", box(Vector3(0.08, 0.34, 0.1)), DARK, Vector3(0, 0.3, 0.0), Vector3.ZERO, body)
	var saw := add("saw", tube(0.34, 0.34, 0.06), Color(0.86, 0.88, 0.95), Vector3(0, 0.56, 0.08), Vector3(0, 0, 90), body, 0.2)
	add("hub", tube(0.12, 0.12, 0.09), Color(1.0, 0.4, 0.15), Vector3.ZERO, Vector3.ZERO, saw, 0.6)
	for i in 8:
		add("tooth%d" % i, box(Vector3(0.12, 0.05, 0.12)), Color(0.86, 0.88, 0.95), Vector3(sin(i * TAU / 8), 0, cos(i * TAU / 8)) * 0.35, Vector3(0, i * 45.0 + 45.0, 0), saw)
	for i in 6:
		var side := -1.0 if i < 3 else 1.0
		add("foot%d" % i, box(Vector3(0.34, 0.07, 0.07)), DARK, Vector3(0.4 * side, 0.16, (i % 3 - 1) * 0.24), Vector3(0, (i % 3 - 1) * -22.0 * side, 32.0 * -side))


func make_turret() -> void:
	add("base", tube(0.62, 0.5, 0.36), Color(0.2, 0.34, 0.42), Vector3(0, 0.18, 0))
	add("glow", tube(0.64, 0.63, 0.07), Color(0.2, 0.95, 0.9), Vector3(0, 0.12, 0), Vector3.ZERO, null, 1.2)
	var body := add("body", tube(0.26, 0.32, 0.4), DARK, Vector3(0, 0.5, 0))
	add("dome", ball(0.4, 1.6), Color(0.2, 0.66, 0.68), Vector3(0, 0.4, 0), Vector3.ZERO, body)
	add("eye", box(Vector3(0.2, 0.14, 0.08)), Color(1.0, 0.3, 0.15), Vector3(0, 0.52, 0.34), Vector3.ZERO, body, 2.0)
	add("barrel", box(Vector3(0.24, 0.22, 0.86)), STEEL, Vector3(0, 0.3, 0.58), Vector3.ZERO, body)
	add("muzzle", box(Vector3(0.32, 0.3, 0.16)), DARK, Vector3(0, 0.3, 1.0), Vector3.ZERO, body)


## 지즈 강습 기체: 새를 닮은 큰 기계. way 0 붉은(칼날), 1 푸른(고리), 2 초록(약통)
func make_raider(way: int) -> void:
	var main: Color = [Color(0.86, 0.2, 0.2), Color(0.24, 0.42, 0.95), Color(0.24, 0.66, 0.36)][way]
	var shine: Color = [Color(1.0, 0.7, 0.2), Color(0.45, 0.9, 1.0), Color(0.75, 1.0, 0.25)][way]
	for side: Array in [["l", -1.0], ["r", 1.0]]:
		var leg := limb("leg_" + side[0], Vector3(0.36, 0.9, 0.42), DARK, Vector3(0.5 * side[1], 0.95, 0))
		add("shin_" + side[0], box(Vector3(0.48, 0.42, 0.56)), main.darkened(0.25), Vector3(0, -0.5, 0.03), Vector3.ZERO, leg)
		add("claw_" + side[0], box(Vector3(0.5, 0.16, 0.86)), STEEL, Vector3(0, -0.86, 0.14), Vector3.ZERO, leg)
	var body := add("body", tube(0.52, 0.86, 1.1), main, Vector3(0, 1.45, 0))
	add("core", ball(0.27), shine, Vector3(0, 0.06, 0.66), Vector3.ZERO, body, 2.2)
	add("plate", box(Vector3(1.1, 0.24, 0.3)), main.lightened(0.18), Vector3(0, 0.42, 0.56), Vector3(-14, 0, 0), body)
	var head := add("head", ball(0.38, 1.8), DARK.lightened(0.1), Vector3(0, 0.84, 0.18), Vector3.ZERO, body)
	add("beak", tube(0.24, 0.02, 0.62), shine.darkened(0.15), Vector3(0, -0.06, 0.52), Vector3(98, 0, 0), head)
	add("crest", box(Vector3(0.1, 0.56, 0.6)), main.lightened(0.1), Vector3(0, 0.34, -0.12), Vector3(-24, 0, 0), head)
	for side: float in [-1.0, 1.0]:
		add("eye%d" % int(side), box(Vector3(0.1, 0.12, 0.24)), shine, Vector3(0.3 * side, 0.08, 0.2), Vector3.ZERO, head, 2.2)
		add("jet%d" % int(side), tube(0.2, 0.26, 0.6), DARK, Vector3(0.44 * side, 0.1, -0.7), Vector3(18, 0, 0), body)
	for side: Array in [["l", -1.0], ["r", 1.0]]:
		var arm := add("arm_" + side[0], ball(0.38), main.lightened(0.08), Vector3(1.0 * side[1], 0.34, 0), Vector3.ZERO, body)
		add("fore_" + side[0], box(Vector3(0.36, 0.86, 0.42)), DARK.lightened(0.06), Vector3(0.1 * side[1], -0.56, 0.06), Vector3.ZERO, arm)
		if way == 0:
			for i in 3:
				add("feather%s%d" % [side[0], i], box(Vector3(1.15 - i * 0.2, 0.09, 0.32)), main.darkened(0.1 + i * 0.12), Vector3(0.72 * side[1], 0.4 - i * 0.26, -0.36), Vector3(0, 14 * side[1], (24 - i * 16) * side[1]), arm)
			if side[1] > 0.0:
				add("sword", box(Vector3(0.13, 0.32, 1.9)), Color(1.0, 0.86, 0.5), Vector3(0.12, -0.98, 1.0), Vector3.ZERO, arm, 0.8)
		elif way == 1:
			add("cannon_" + side[0], tube(0.27, 0.22, 1.4), STEEL.lightened(0.1), Vector3(0.12 * side[1], 0.56, 0.1), Vector3(62, 0, 0), arm)
			add("mouth_" + side[0], tube(0.18, 0.18, 0.08), shine, Vector3(0.12 * side[1], 0.9, 0.74), Vector3(62, 0, 0), arm, 2.0)
		else:
			add("tank_" + side[0], ball(0.52), Color(0.62, 0.9, 0.24), Vector3(0.1 * side[1], 0.56, -0.24), Vector3.ZERO, arm, 0.5)
			add("lid_" + side[0], tube(0.3, 0.3, 0.14), DARK, Vector3(0.1 * side[1], 1.04, -0.24), Vector3.ZERO, arm)
	if way == 1:
		for i in 12:
			var a := i * TAU / 12.0
			add("halo%d" % i, box(Vector3(0.5, 0.1, 0.16)), shine, Vector3(sin(a) * 1.1, 1.62, cos(a) * 1.1), Vector3(0, rad_to_deg(a), 0), body, 1.4)


# --- 오숀의 적 ---

const SHELL := Color(0.86, 0.3, 0.26)
const SCALE := Color(0.14, 0.56, 0.52)
const GOLD := Color(0.95, 0.76, 0.32)


func make_crab() -> void:
	var body := add("body", ball(0.62, 1.05), SHELL, Vector3(0, 0.46, 0))
	add("shell", ball(0.5, 1.0), SHELL.darkened(0.22), Vector3(0, 0.14, -0.1), Vector3.ZERO, body)
	add("belly", box(Vector3(0.7, 0.14, 0.2)), Color(1.0, 0.76, 0.56), Vector3(0, -0.14, 0.5), Vector3.ZERO, body)
	# 오염으로 돋은 빛나는 혹
	for i in 4:
		add("lump%d" % i, ball(0.1 + 0.03 * (i % 2)), Color(0.5, 1.0, 0.62), Vector3([-0.3, 0.1, 0.34, -0.08][i], 0.32, [-0.1, -0.34, -0.06, 0.08][i]), Vector3.ZERO, body, 1.3)
	for side: Array in [["l", -1.0], ["r", 1.0]]:
		add("stalk_" + side[0], box(Vector3(0.05, 0.24, 0.05)), SHELL.darkened(0.3), Vector3(0.16 * side[1], 0.32, 0.4), Vector3.ZERO, body)
		add("eye_" + side[0], ball(0.08), Color(1.0, 0.95, 0.4), Vector3(0.16 * side[1], 0.48, 0.42), Vector3.ZERO, body, 1.4)
		var arm := add("arm_" + side[0], box(Vector3(0.18, 0.18, 0.5)), SHELL.darkened(0.12), Vector3(0.62 * side[1], 0.0, 0.42), Vector3(0, -14 * side[1], 0), body)
		add("claw_" + side[0], ball(0.27, 1.5), SHELL.lightened(0.14), Vector3(0.02 * side[1], 0.05, 0.42), Vector3.ZERO, arm)
		for k in 2:
			add("pinch_%s%d" % [side[0], k], box(Vector3(0.1, 0.16, 0.34)), Color(1.0, 0.86, 0.7), Vector3((k - 0.5) * 0.24, 0.05, 0.7), Vector3(0, (0.5 - k) * 34.0, 0), arm)
	for i in 6:
		var side := -1.0 if i < 3 else 1.0
		add("foot%d" % i, box(Vector3(0.62, 0.1, 0.1)), SHELL.darkened(0.34), Vector3(0.7 * side, 0.22, (i % 3 - 1) * 0.3 - 0.1), Vector3(0, (i % 3 - 1) * -22.0 * side, 30.0 * -side))


func make_corpse() -> void:
	var skin := Color(0.66, 0.82, 0.5)
	for side: Array in [["l", -1.0], ["r", 1.0]]:
		limb("leg_" + side[0], Vector3(0.2, 0.56, 0.22), Color(0.34, 0.4, 0.5), Vector3(0.15 * side[1], 0.58, 0))
	var body := add("body", tube(0.26, 0.31, 0.62), Color(0.6, 0.54, 0.44), Vector3(0, 0.9, 0))
	add("vest", box(Vector3(0.56, 0.34, 0.54)), Color(0.95, 0.56, 0.22), Vector3(0, 0.12, 0), Vector3.ZERO, body)
	add("weed", box(Vector3(0.12, 0.6, 0.06)), Color(0.18, 0.46, 0.28), Vector3(0.14, -0.06, 0.24), Vector3(0, 0, 16), body)
	add("weed2", box(Vector3(0.1, 0.5, 0.06)), Color(0.14, 0.4, 0.3), Vector3(-0.16, -0.02, -0.25), Vector3(0, 0, -12), body)
	var head := add("head", ball(0.26, 1.95), skin, Vector3(0.03, 0.5, 0.08), Vector3(8, 0, 10), body)
	add("scalp", ball(0.28, 1.5), Color(0.3, 0.4, 0.36), Vector3(0, 0.12, -0.07), Vector3.ZERO, head)
	for side: float in [-1.0, 1.0]:
		add("eye%d" % int(side), box(Vector3(0.09, 0.08, 0.04)), Color(0.75, 1.0, 0.5), Vector3(0.1 * side, -0.02, 0.24), Vector3.ZERO, head, 1.6)
	add("jaw", box(Vector3(0.2, 0.05, 0.04)), Color(0.15, 0.14, 0.14), Vector3(0, -0.14, 0.23), Vector3.ZERO, head)
	for side: Array in [["l", -1.0], ["r", 1.0]]:
		# 두 팔을 앞으로 늘어뜨린다
		var arm := add("reach_" + side[0], box(Vector3(0.15, 0.15, 0.62)), skin.darkened(0.1), Vector3(0.36 * side[1], 0.12, 0.3), Vector3(14, 0, 0), body)
		add("hand_" + side[0], box(Vector3(0.18, 0.1, 0.18)), skin.lightened(0.1), Vector3(0, 0, 0.36), Vector3.ZERO, arm)


func make_spirit() -> void:
	var glow := Color(0.5, 0.92, 1.0)
	var body := add("body", ball(0.36, 2.0), glow, Vector3(0, 1.16, 0), Vector3.ZERO, null, 0.55)
	add("core", ball(0.2), Color(0.95, 1.0, 1.0), Vector3(0, -0.02, 0.2), Vector3.ZERO, body, 1.0)
	add("veil", tube(0.1, 0.33, 0.62), glow.darkened(0.12), Vector3(0, -0.42, -0.04), Vector3(12, 0, 0), body, 0.45)
	add("wisp", tube(0.02, 0.12, 0.36), glow.darkened(0.25), Vector3(0, -0.8, -0.16), Vector3(26, 0, 0), body, 0.4)
	for side: float in [-1.0, 1.0]:
		add("eye%d" % int(side), box(Vector3(0.1, 0.16, 0.05)), Color(0.08, 0.16, 0.36), Vector3(0.13 * side, 0.06, 0.34), Vector3.ZERO, body)
		add("fin%d" % int(side), box(Vector3(0.4, 0.07, 0.2)), glow.lightened(0.3), Vector3(0.44 * side, 0.02, -0.08), Vector3(0, 24 * side, 28 * side), body, 0.7)
	add("flame", tube(0.17, 0.02, 0.44), glow.lightened(0.35), Vector3(0, 0.44, -0.08), Vector3(-18, 0, 0), body, 0.7)


## 요르문간드르 수색자: 자주색 외투에 머리 위로 도는 탐지 고리
func make_seeker() -> void:
	var coat := Color(0.62, 0.18, 0.46)
	var body := add("body", tube(0.42, 0.24, 1.0), coat, Vector3(0, 0.62, 0))
	add("hem", tube(0.44, 0.41, 0.09), GOLD, Vector3(0, -0.45, 0), Vector3.ZERO, body, 0.4)
	add("line", box(Vector3(0.1, 0.8, 0.06)), GOLD, Vector3(0, 0, 0.33), Vector3(-10, 0, 0), body, 0.3)
	add("shoulder", tube(0.38, 0.22, 0.26), coat.darkened(0.25), Vector3(0, 0.46, 0), Vector3.ZERO, body)
	var head := add("head", ball(0.27, 1.9), coat.darkened(0.35), Vector3(0, 0.78, 0.02), Vector3.ZERO, body)
	add("face", box(Vector3(0.32, 0.2, 0.08)), Color(0.08, 0.08, 0.14), Vector3(0, -0.02, 0.22), Vector3.ZERO, head)
	for side: Array in [["l", -1.0], ["r", 1.0]]:
		add("eye_" + side[0], box(Vector3(0.09, 0.06, 0.04)), Color(0.5, 0.95, 1.0), Vector3(0.08 * side[1], -0.02, 0.27), Vector3.ZERO, head, 2.0)
		var arm := limb("arm_" + side[0], Vector3(0.16, 0.5, 0.2), coat.lightened(0.1), Vector3(0.36 * side[1], 0.4, 0), body)
		add("palm_" + side[0], ball(0.11), Color(0.5, 0.95, 1.0), Vector3(0, -0.54, 0), Vector3.ZERO, arm, 1.4)
	add("orb", ball(0.16), Color(0.5, 0.95, 1.0), Vector3(0, 1.36, 0), Vector3.ZERO, body, 1.8)
	_hoop(body, 0.56, 1.36, Color(0.5, 0.95, 1.0), 10, 1.4)


func _hoop(parent: Node3D, reach: float, high: float, color: Color, count: int, glow: float) -> void:
	for i in count:
		var a := i * TAU / count
		add("hoop%d" % i, box(Vector3(TAU * reach / count * 0.72, 0.08, 0.1)), color, Vector3(sin(a) * reach, high, cos(a) * reach), Vector3(0, rad_to_deg(a), 0), parent, glow)


## 신비술사: 비늘 망토와 뱀 머리 두건, 금빛 지팡이. 발밑에 물 고리가 돈다
func make_mystic() -> void:
	var body := add("body", tube(0.95, 0.42, 2.0), SCALE.darkened(0.3), Vector3(0, 1.1, 0))
	for i in 3:
		add("scale%d" % i, tube(0.92 - i * 0.17, 0.8 - i * 0.17, 0.12), SCALE.lightened(0.1 * i), Vector3(0, -0.6 + i * 0.52, 0), Vector3.ZERO, body, 0.15)
	add("hem", tube(1.0, 0.95, 0.14), GOLD, Vector3(0, -0.92, 0), Vector3.ZERO, body, 0.5)
	add("sash", box(Vector3(0.26, 1.5, 0.1)), GOLD, Vector3(0, -0.08, 0.68), Vector3(-15, 0, 0), body, 0.35)
	add("shoulder", tube(0.82, 0.4, 0.42), SCALE, Vector3(0, 0.96, 0), Vector3.ZERO, body)
	var head := add("head", ball(0.36, 1.9), Color(0.86, 0.92, 0.86), Vector3(0, 1.46, 0.08), Vector3.ZERO, body)
	# 뒤로 넓게 펼친 두건
	add("hood", box(Vector3(1.1, 0.95, 0.16)), SCALE.lightened(0.08), Vector3(0, 0.12, -0.24), Vector3(-8, 0, 0), head)
	add("hood_top", ball(0.44, 1.7), SCALE.lightened(0.16), Vector3(0, 0.22, -0.12), Vector3.ZERO, head)
	add("hood_edge", box(Vector3(1.24, 0.12, 0.2)), GOLD, Vector3(0, 0.58, -0.3), Vector3(-8, 0, 0), head, 0.4)
	for side: Array in [["l", -1.0], ["r", 1.0]]:
		add("eye_" + side[0], box(Vector3(0.13, 0.08, 0.05)), Color(1.0, 0.85, 0.2), Vector3(0.14 * side[1], 0.0, 0.34), Vector3.ZERO, head, 2.0)
		add("fang_" + side[0], box(Vector3(0.09, 0.22, 0.09)), Color(1.0, 1.0, 0.9), Vector3(0.24 * side[1], 0.44, 0.26), Vector3.ZERO, head)
		var arm := limb("arm_" + side[0], Vector3(0.32, 1.0, 0.36), SCALE.darkened(0.12), Vector3(0.78 * side[1], 0.9, 0.1), body)
		add("cuff_" + side[0], box(Vector3(0.38, 0.14, 0.42)), GOLD, Vector3(0, -0.86, 0), Vector3.ZERO, arm, 0.4)
		add("palm_" + side[0], ball(0.17), Color(0.86, 0.92, 0.86), Vector3(0, -1.08, 0), Vector3.ZERO, arm)
	add("staff", box(Vector3(0.11, 3.0, 0.11)), GOLD.darkened(0.15), Vector3(0.1, -0.9, 0.24), Vector3.ZERO, parts["arm_r"], 0.2)
	add("gem", ball(0.26), Color(0.35, 0.95, 1.0), Vector3(0.1, 0.72, 0.24), Vector3.ZERO, parts["arm_r"], 2.0)
	_hoop(body, 1.5, -0.86, Color(0.35, 0.85, 1.0), 14, 1.1)


## 물에서 솟은 물뱀의 목과 머리
func make_serpent_head() -> void:
	for i in 10:
		var a := i * TAU / 10.0
		add("splash%d" % i, box(Vector3(0.36, 0.2 + 0.1 * (i % 2), 0.16)), Color(0.75, 0.95, 1.0), Vector3(sin(a) * 0.72, 0.1, cos(a) * 0.72), Vector3(0, rad_to_deg(a), 0), null, 0.4)
	add("neck", tube(0.52, 0.4, 0.8), SCALE.darkened(0.12), Vector3(0, 0.4, -0.12), Vector3(-8, 0, 0))
	var body := add("body", tube(0.42, 0.34, 0.9), SCALE, Vector3(0, 1.06, -0.12), Vector3.ZERO)
	add("belly", box(Vector3(0.4, 0.86, 0.12)), Color(0.86, 0.88, 0.6), Vector3(0, 0, 0.35), Vector3(-4, 0, 0), body)
	add("frill", box(Vector3(1.3, 0.66, 0.1)), Color(0.95, 0.5, 0.3), Vector3(0, 0.5, -0.1), Vector3(-10, 0, 0), body)
	var head := add("head", box(Vector3(0.72, 0.42, 0.86)), SCALE.lightened(0.12), Vector3(0, 0.66, 0.28), Vector3.ZERO, body)
	add("snout", box(Vector3(0.5, 0.28, 0.4)), SCALE.lightened(0.22), Vector3(0, -0.04, 0.54), Vector3.ZERO, head)
	add("jaw", box(Vector3(0.52, 0.12, 0.8)), Color(0.86, 0.88, 0.6), Vector3(0, -0.3, 0.22), Vector3(14, 0, 0), head)
	for side: float in [-1.0, 1.0]:
		add("eye%d" % int(side), box(Vector3(0.1, 0.16, 0.2)), Color(1.0, 0.85, 0.2), Vector3(0.35 * side, 0.1, 0.24), Vector3.ZERO, head, 1.8)
		add("fang%d" % int(side), box(Vector3(0.08, 0.24, 0.08)), Color(1.0, 1.0, 0.92), Vector3(0.2 * side, -0.22, 0.66), Vector3.ZERO, head)
		add("horn%d" % int(side), box(Vector3(0.1, 0.12, 0.5)), GOLD, Vector3(0.24 * side, 0.26, -0.44), Vector3(24, 0, 0), head)


## 적의 공통 동작: idle, run(4), windup, strike
func pose_foe(action: String, n: int, count: int) -> void:
	var t := float(n) / count
	var swing := sin(t * TAU)
	var home: Vector3 = parts["body"].get_meta("home", parts["body"].position)
	parts["body"].set_meta("home", home)
	parts["body"].position = home
	parts["body"].rotation_degrees = Vector3.ZERO
	var legs := 0.0
	var arms := Vector2.ZERO
	match action:
		"run":
			legs = swing * 34.0
			arms = Vector2(-swing, swing) * 26.0
			parts["body"].rotation_degrees = Vector3(8, 0, swing * 4.0)
			parts["body"].position.y = home.y + absf(cos(t * TAU)) * 0.06
		"windup":
			parts["body"].rotation_degrees = Vector3(-15, 0, 0)
			arms = Vector2(-140, -140)
		"strike":
			parts["body"].rotation_degrees = Vector3(24, 0, 0)
			parts["body"].position.z = home.z + 0.12
			arms = Vector2(-52, -52)
	for item: Array in [["leg_l", legs], ["leg_r", -legs], ["arm_l", arms.x], ["arm_r", arms.y]]:
		if parts.has(item[0]):
			parts[item[0]].rotation_degrees.x = item[1]
	if parts.has("saw"):
		parts["saw"].rotation_degrees = Vector3(n * 22.0 + (20.0 if action == "strike" else 0.0), 0, 90)
	for i in 6:
		if parts.has("foot%d" % i):
			var side := -1.0 if i < 3 else 1.0
			parts["foot%d" % i].rotation_degrees.y = (i % 3 - 1) * -22.0 * side + (swing * 20.0 * (1.0 if i % 2 == 0 else -1.0) if action == "run" else 0.0)
