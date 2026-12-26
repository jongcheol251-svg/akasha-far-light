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


# --- 정령: 오닉스(개), 페블스(곰), 볼트(여우) ---

func make_beast(tone: Color, shine: Color, kind: String) -> void:
	var big := 1.35 if kind == "bear" else 1.0
	for side: Array in [["l", -1.0], ["r", 1.0]]:
		limb("leg_" + side[0], Vector3(0.13, 0.32, 0.14) * big, tone.darkened(0.2), Vector3(0.14 * side[1], 0.32, 0.2) * big)
		limb("back_" + side[0], Vector3(0.13, 0.32, 0.14) * big, tone.darkened(0.25), Vector3(0.14 * side[1], 0.32, -0.22) * big)
	var body := add("body", box(Vector3(0.38, 0.32, 0.72) * big), tone, Vector3(0, 0.46, 0) * big, Vector3.ZERO, null, 0.35)
	add("belly", box(Vector3(0.24, 0.1, 0.6) * big), shine, Vector3(0, -0.13, 0.04) * big, Vector3.ZERO, body, 0.8)
	var head := add("head", box(Vector3(0.34, 0.32, 0.32) * big), tone.lightened(0.08), Vector3(0, 0.24, 0.44) * big, Vector3.ZERO, body, 0.35)
	add("snout", box(Vector3(0.17, 0.14, 0.2) * big), shine.lightened(0.2), Vector3(0, -0.07, 0.22) * big, Vector3.ZERO, head, 0.4)
	for side: float in [-1.0, 1.0]:
		add("eye%d" % int(side), box(Vector3(0.06, 0.09, 0.03) * big), Color.WHITE, Vector3(0.1 * side, 0.04, 0.17) * big, Vector3.ZERO, head, 1.5)
		if kind == "bear":
			add("ear%d" % int(side), ball(0.1), tone, Vector3(0.18 * side, 0.22, 0), Vector3.ZERO, head)
			add("rock%d" % int(side), box(Vector3(0.2, 0.2, 0.24)), shine, Vector3(0.2 * side, 0.2, -0.06 * side), Vector3(20, 30, 0), body, 0.2)
		else:
			add("ear%d" % int(side), tube(0.08, 0.01, 0.34 if kind == "fox" else 0.2), tone.lightened(0.15), Vector3(0.12 * side, 0.28, -0.02), Vector3(0, 0, -12 * side), head, 0.6)
	if kind != "bear":
		add("tail", ball(0.13, 3.6 if kind == "fox" else 2.8), shine, Vector3(0, 0.2, -0.5), Vector3(-52, 0, 0), body, 0.9)
	if kind == "fox":
		for i in 3:
			add("spark%d" % i, box(Vector3(0.05, 0.2, 0.05)), Color(1.0, 1.0, 0.6), Vector3(0.24 * (i - 1), 0.3, -0.1 * i), Vector3(0, 0, 30 * (i - 1)), body, 1.8)


# --- 나머지 모험가: 초상화의 색과 옷. 뼈대와 동작은 리샤와 같고 무기에 맞춰 팔만 다르다 ---

## 머리색, 겉옷, 테두리, 눈, 살색, 무기, 몸집, 덧붙이는 것
const LOOKS := {
	"boden": [Color(0.4, 0.26, 0.17), Color(0.27, 0.28, 0.3), Color(0.35, 0.7, 1.0), Color(0.2, 0.16, 0.14), Color(0.96, 0.76, 0.62), "gun", Vector2(1.28, 0.98), ["cap", "beard", "headset", "camo", "shield"]],
	"sirius": [Color(0.9, 0.93, 1.0), Color(0.25, 0.27, 0.36), Color(1.0, 0.6, 0.15), Color(1.0, 0.72, 0.15), SKIN, "fist", Vector2(1.02, 0.94), ["high_collar", "side_hair"]],
	"bryn": [Color(0.2, 0.2, 0.36), Color(0.36, 0.14, 0.48), Color(0.75, 0.4, 1.0), Color(0.72, 0.42, 0.2), Color(0.98, 0.82, 0.74), "scythe", Vector2(1.08, 1.06), ["thorns", "ears", "robe", "fur"]],
	"baekha": [Color(1.0, 0.56, 0.16), Color(0.24, 0.2, 0.24), Color(0.3, 0.7, 1.0), Color(0.3, 0.65, 1.0), Color(1.0, 0.6, 0.22), "sword", Vector2(1.0, 1.02), ["fox", "scarf"]],
	"rubelia": [Color(0.9, 0.16, 0.38), Color(0.24, 0.2, 0.28), Color(0.95, 0.78, 0.45), Color(0.85, 0.15, 0.4), SKIN, "sword", Vector2(0.94, 0.98), ["horns", "hood", "long_hair", "robe", "drake_tail"]],
	"louis": [Color(0.82, 0.8, 0.86), Color(0.16, 0.28, 0.7), Color(1.0, 0.8, 0.35), Color(0.3, 0.85, 0.25), SKIN, "great", Vector2(0.96, 0.96), ["goggles", "side_hair", "vest"]],
	"robin": [Color(0.92, 0.74, 0.42), Color(0.56, 0.35, 0.2), Color(0.8, 0.84, 0.88), Color(0.25, 0.5, 0.95), SKIN, "bow", Vector2(1.0, 1.02), ["cowl", "vest", "quiver"]],
	"florain": [Color(1.0, 0.52, 0.12), Color(0.24, 0.48, 0.2), Color(0.97, 0.93, 0.76), Color(0.3, 0.65, 0.2), SKIN, "longbow", Vector2(0.92, 0.98), ["ears", "braid", "apron", "robe", "long_hair", "quiver", "lid"]],
}


func make_hero(who: String) -> void:
	var look: Array = LOOKS[who]
	var hair: Color = look[0]
	var coat: Color = look[1]
	var trim: Color = look[2]
	var skin: Color = look[4]
	var weapon: String = look[5]
	var wide: float = look[6].x
	var more: Array = look[7]
	for side: Array in [["l", -1.0], ["r", 1.0]]:
		limb("leg_" + side[0], Vector3(0.18 * wide, 0.5, 0.2), DARK, Vector3(0.13 * side[1] * wide, 0.5, 0))
		add("boot_" + side[0], box(Vector3(0.21, 0.2, 0.27)), coat.lightened(0.12), Vector3(0, -0.4, 0.02), Vector3.ZERO, parts["leg_" + side[0]])
	var body := add("body", tube(0.25 * wide, 0.21 * wide, 0.46), coat, Vector3(0, 0.76, 0))
	var skirt := 0.44 if "robe" in more else 0.32
	add("coat", tube(0.36 * wide, 0.23 * wide, skirt), coat.darkened(0.12), Vector3(0, -0.12 - skirt * 0.5, -0.02), Vector3.ZERO, body)
	add("coat_edge", tube(0.37 * wide, 0.355 * wide, 0.05), trim, Vector3(0, -0.11 - skirt, -0.02), Vector3.ZERO, body, 0.35)
	add("line", box(Vector3(0.07, 0.42, 0.05)), trim.darkened(0.1), Vector3(0, 0.0, 0.215 * wide), Vector3.ZERO, body, 0.25)
	var head := add("head", ball(0.28, 1.95), skin, Vector3(0, 0.54, 0.03), Vector3.ZERO, body)
	add("hair", ball(0.335, 1.95), hair, Vector3(0, 0.07, -0.08), Vector3.ZERO, head)
	add("bangs", box(Vector3(0.46, 0.13, 0.1)), hair.lightened(0.08), Vector3(0, 0.15, 0.24), Vector3(-14, 0, 0), head)
	for side: float in [-1.0, 1.0]:
		add("eye%d" % int(side), box(Vector3(0.075, 0.11, 0.03)), look[3], Vector3(0.115 * side, -0.03, 0.275), Vector3.ZERO, head, 0.3)
	var tail := add("tail", box(Vector3(0.36, 0.3, 0.12)), hair.darkened(0.1), Vector3(0, -0.12, -0.28), Vector3(10, 0, 0), head)
	for side: Array in [["r", 1.0], ["l", -1.0]]:
		var arm := limb("arm_" + side[0], Vector3(0.14, 0.4, 0.16), coat.lightened(0.1), Vector3(0.29 * side[1] * wide, 0.2, 0), body)
		add("pad_" + side[0], ball(0.15), coat.lightened(0.2), Vector3(0.02 * side[1], 0, 0), Vector3.ZERO, arm)
		add("glove_" + side[0], box(Vector3(0.14, 0.12, 0.16)), DARK if weapon != "scythe" else skin, Vector3(0, -0.4, 0), Vector3.ZERO, arm)
	_hero_extras(more, hair, coat, trim, skin, body, head, tail)
	_hero_weapon(weapon)
	scale.y = look[6].y


func _hero_extras(more: Array, hair: Color, coat: Color, trim: Color, skin: Color, body: Node3D, head: Node3D, tail: Node3D) -> void:
	var gold := Color(1.0, 0.8, 0.35)
	for side: float in [-1.0, 1.0]:
		var n := int(side)
		if "side_hair" in more or "long_hair" in more:
			var drop := 0.72 if "long_hair" in more else 0.34
			add("side%d" % n, box(Vector3(0.11, drop, 0.15)), hair, Vector3(0.27 * side, 0.12 - drop * 0.5, 0.1), Vector3(0, 0, 5 * side), head)
		if "ears" in more:
			add("ear%d" % n, box(Vector3(0.24, 0.08, 0.05)), skin, Vector3(0.36 * side, 0.02, -0.02), Vector3(0, 0, 24 * side), head)
		if "fox" in more:
			add("ear%d" % n, tube(0.12, 0.02, 0.3), hair, Vector3(0.19 * side, 0.42, -0.04), Vector3(0, 0, -16 * side), head)
			add("inner%d" % n, tube(0.07, 0.01, 0.2), Color(1.0, 0.86, 0.76), Vector3(0.19 * side, 0.4, 0.04), Vector3(0, 0, -16 * side), head)
			add("cheek%d" % n, box(Vector3(0.12, 0.12, 0.08)), Color(1.0, 0.95, 0.88), Vector3(0.17 * side, -0.14, 0.19), Vector3.ZERO, head)
		if "horns" in more:
			add("horn%d" % n, tube(0.08, 0.06, 0.24), Color(1.0, 0.24, 0.4), Vector3(0.24 * side, 0.36, 0.02), Vector3(0, 0, -42 * side), head, 0.3)
			add("horn_tip%d" % n, tube(0.06, 0.01, 0.26), Color(1.0, 0.4, 0.5), Vector3(0.33 * side, 0.55, 0.02), Vector3(0, 0, 8 * side), head, 0.3)
		if "headset" in more:
			add("phone%d" % n, tube(0.09, 0.09, 0.08), DARK, Vector3(0.31 * side, 0.0, 0), Vector3(0, 0, 90), head)
		if "goggles" in more:
			add("goggle%d" % n, tube(0.1, 0.1, 0.08), Color(0.25, 0.5, 1.0), Vector3(0.12 * side, 0.25, 0.24), Vector3(62, 0, 0), head, 0.6)
		if "fur" in more:
			add("fur%d" % n, ball(0.21, 1.5), Color(0.4, 0.38, 0.48), Vector3(0.29 * side, 0.22, 0), Vector3.ZERO, body)
		if "camo" in more:
			add("patch%d" % n, box(Vector3(0.16, 0.12, 0.05)), Color(0.42, 0.38, 0.24), Vector3(0.14 * side, -0.05 * side, 0.27), Vector3.ZERO, body)
			add("lamp%d" % n, box(Vector3(0.09, 0.07, 0.05)), trim, Vector3(0.17 * side, 0.1, 0.28), Vector3.ZERO, body, 1.2)
	if "goggles" in more:
		add("band", tube(0.33, 0.33, 0.06), Color(0.4, 0.26, 0.16), Vector3(0, 0.22, -0.05), Vector3(-10, 0, 0), head)
	if "cap" in more:
		add("cap", ball(0.345, 1.5), Color(0.92, 0.3, 0.14), Vector3(0, 0.17, -0.06), Vector3.ZERO, head)
		add("peak", box(Vector3(0.4, 0.05, 0.26)), Color(0.8, 0.22, 0.1), Vector3(0, 0.18, 0.34), Vector3(14, 0, 0), head)
		add("logo", box(Vector3(0.2, 0.09, 0.03)), Color.WHITE, Vector3(0, 0.27, 0.25), Vector3(-24, 0, 0), head, 0.4)
	if "beard" in more:
		add("beard", box(Vector3(0.34, 0.14, 0.12)), hair, Vector3(0, -0.2, 0.19), Vector3.ZERO, head)
	if "high_collar" in more:
		add("collar", tube(0.24, 0.23, 0.2), coat.darkened(0.25), Vector3(0, 0.3, 0.02), Vector3.ZERO, body)
		add("collar_line", tube(0.245, 0.245, 0.05), trim, Vector3(0, 0.33, 0.02), Vector3.ZERO, body, 0.8)
		add("belt", box(Vector3(0.09, 0.46, 0.05)), trim, Vector3(0.02, 0, 0.23), Vector3(0, 0, 40), body, 0.5)
	if "thorns" in more:
		for i in 9:
			var a := i * TAU / 9.0
			add("thorn%d" % i, box(Vector3(0.05, 0.2, 0.05)), Color(0.3, 0.28, 0.36), Vector3(sin(a) * 0.31, 0.27, cos(a) * 0.31 - 0.05), Vector3(cos(a) * 30.0, 0, -sin(a) * 30.0), head)
		add("gem", ball(0.07), trim, Vector3(0, 0.27, 0.29), Vector3.ZERO, head, 1.4)
		add("chest", box(Vector3(0.16, 0.36, 0.05)), skin, Vector3(0, 0.04, 0.22), Vector3.ZERO, body)
		add("mark", box(Vector3(0.05, 0.3, 0.05)), trim, Vector3(0, 0.02, 0.24), Vector3(0, 0, 20), body, 0.8)
	if "fox" in more:
		add("snout", box(Vector3(0.16, 0.12, 0.18)), Color(1.0, 0.95, 0.88), Vector3(0, -0.12, 0.3), Vector3.ZERO, head)
		add("nose", box(Vector3(0.07, 0.05, 0.04)), DARK, Vector3(0, -0.07, 0.4), Vector3.ZERO, head)
		var brush := add("brush", ball(0.17, 3.4), hair, Vector3(0, -0.3, -0.42), Vector3(-58, 0, 0), body)
		add("brush_tip", ball(0.12, 2.4), Color(1.0, 0.95, 0.88), Vector3(0, -0.26, 0), Vector3.ZERO, brush)
	if "scarf" in more:
		add("scarf", tube(0.26, 0.2, 0.18), Color(0.16, 0.38, 0.85), Vector3(0, 0.26, 0.02), Vector3.ZERO, body)
		add("scarf_end", box(Vector3(0.15, 0.46, 0.06)), Color(0.2, 0.45, 0.95), Vector3(-0.1, 0.02, 0.25), Vector3.ZERO, body)
		add("scarf_back", box(Vector3(0.16, 0.5, 0.06)), Color(0.16, 0.38, 0.85), Vector3(0.05, -0.18, -0.06), Vector3(16, 0, 0), tail)
	if "long_hair" in more:
		add("mane", box(Vector3(0.5, 0.62, 0.14)), hair.darkened(0.08), Vector3(0, -0.36, -0.03), Vector3(6, 0, 0), tail)
	if "hood" in more:
		add("hood", ball(0.37, 1.9), coat, Vector3(0, 0.1, -0.12), Vector3.ZERO, head)
		add("hood_edge", box(Vector3(0.5, 0.05, 0.06)), gold, Vector3(0, 0.27, 0.19), Vector3(-20, 0, 0), head, 0.4)
	if "drake_tail" in more:
		add("drake", box(Vector3(0.12, 0.12, 0.7)), Color(0.9, 0.2, 0.36), Vector3(0, -0.38, -0.5), Vector3(22, 0, 0), body)
	if "cowl" in more:
		add("cowl", ball(0.37, 1.95), coat, Vector3(0, 0.1, -0.13), Vector3.ZERO, head)
		add("cowl_top", box(Vector3(0.52, 0.07, 0.16)), coat.lightened(0.12), Vector3(0, 0.3, 0.14), Vector3(-24, 0, 0), head)
		add("cape", box(Vector3(0.5, 0.56, 0.07)), coat.darkened(0.12), Vector3(0, -0.4, -0.02), Vector3(8, 0, 0), tail)
	if "vest" in more:
		add("vest", box(Vector3(0.22, 0.34, 0.05)), Color(0.8, 0.82, 0.9), Vector3(0, 0.04, 0.2), Vector3.ZERO, body)
		add("strap", box(Vector3(0.07, 0.48, 0.05)), Color(0.36, 0.22, 0.14), Vector3(0, 0, 0.23), Vector3(0, 0, 38), body)
	if "quiver" in more:
		add("quiver", tube(0.1, 0.12, 0.5), Color(0.42, 0.26, 0.15), Vector3(0.12, 0.06, -0.3), Vector3(0, 0, -24), body)
		for i in 3:
			add("feather%d" % i, box(Vector3(0.05, 0.14, 0.05)), Color(1.0, 0.95, 0.85), Vector3(0.18 + i * 0.06, 0.34, -0.3), Vector3(0, 0, -24), body)
	if "braid" in more:
		add("braid", box(Vector3(0.13, 0.52, 0.12)), hair.lightened(0.06), Vector3(-0.2, -0.3, 0.2), Vector3(0, 0, 6), head)
	if "apron" in more:
		add("apron", box(Vector3(0.34, 0.62, 0.06)), trim, Vector3(0, -0.16, 0.24), Vector3(-10, 0, 0), body)


## 무기는 held에 매단다. 팔이 어떻게 돌아도 자세마다 방향을 정한다
func _hero_weapon(weapon: String) -> void:
	var bow := weapon in ["bow", "longbow"]
	var held := add("held", box(Vector3.ONE * 0.02), DARK, Vector3(0, -0.42, 0), Vector3.ZERO, parts["arm_l" if bow else "arm_r"])
	var pale := Color(0.94, 0.95, 1.0)
	match weapon:
		"gun":
			add("frame", box(Vector3(0.12, 0.18, 0.62)), Color(0.36, 0.38, 0.44), Vector3(0, 0.02, 0.26), Vector3.ZERO, held)
			add("barrel", box(Vector3(0.07, 0.07, 0.3)), STEEL, Vector3(0, 0.05, 0.66), Vector3.ZERO, held)
			add("clip", box(Vector3(0.08, 0.26, 0.12)), Color(1.0, 0.75, 0.2), Vector3(0, -0.16, 0.24), Vector3.ZERO, held)
			var arm: Node3D = parts["arm_l"]
			add("shield", box(Vector3(0.08, 0.8, 0.56)), Color(0.3, 0.34, 0.42), Vector3(-0.15, -0.26, 0.06), Vector3.ZERO, arm)
			add("glass", box(Vector3(0.04, 0.18, 0.4)), Color(0.5, 0.85, 1.0), Vector3(-0.19, -0.06, 0.06), Vector3.ZERO, arm, 0.8)
			add("press", box(Vector3(0.04, 0.12, 0.36)), Color.WHITE, Vector3(-0.19, -0.32, 0.06), Vector3.ZERO, arm, 0.5)
		"fist":
			for side: String in ["l", "r"]:
				var fist := add("fist_" + side, box(Vector3(0.28, 0.3, 0.32)), Color(0.42, 0.45, 0.55), Vector3(0, -0.44, 0), Vector3.ZERO, parts["arm_" + side])
				add("knuckle_" + side, box(Vector3(0.3, 0.08, 0.34)), Color(1.0, 0.62, 0.15), Vector3(0, -0.12, 0), Vector3.ZERO, fist, 1.0)
		"scythe":
			# 사슬 낫: 짧은 손잡이와 크게 굽은 날, 왼손까지 늘어진 가시덩굴 사슬
			var vine := Color(0.2, 0.17, 0.26)
			add("pole", tube(0.045, 0.055, 0.42), vine.lightened(0.1), Vector3(0, 0, 0.1), Vector3(90, 0, 0), held)
			var head_at := add("sickle", box(Vector3(0.12, 0.14, 0.12)), Color(0.5, 0.1, 0.2), Vector3(0, 0, 0.36), Vector3.ZERO, held, 0.3)
			for i in 8:
				var a := -0.3 + i * 0.36
				var wide := 0.2 - i * 0.02
				add("hook%d" % i, box(Vector3(0.08, 0.24, wide)), Color(0.3, 0.27, 0.38), Vector3(0, 0.3 - cos(a) * 0.36, 0.1 + sin(a) * 0.4), Vector3(rad_to_deg(-a) + 90.0, 0, 0), head_at)
				add("hedge%d" % i, box(Vector3(0.05, 0.2, 0.06)), Color(0.95, 0.24, 0.36), Vector3(0, 0.3 - cos(a) * 0.27, 0.1 + sin(a) * 0.31), Vector3(rad_to_deg(-a) + 90.0, 0, 0), head_at, 0.9)
			for i in 9:
				var t := i / 8.0
				var link := add("link%d" % i, box(Vector3(0.09, 0.13, 0.05) if i % 2 else Vector3(0.05, 0.13, 0.09)), Color(0.17, 0.2, 0.15) if i % 3 else Color(0.32, 0.16, 0.4), Vector3(lerpf(0.36, -0.36, t), -0.16 - sin(t * PI) * 0.3, 0.24), Vector3(0, 0, 90.0 - cos(t * PI) * 60.0), parts["body"])
				if i % 2:
					add("spine%d" % i, box(Vector3(0.03, 0.03, 0.1)), Color(0.9, 0.2, 0.3), Vector3(0, 0, 0.06), Vector3.ZERO, link, 0.6)
			for i in 3:
				add("grape%d" % i, ball(0.06), Color(0.56, 0.26, 0.8), Vector3(0.05 * (i - 1), -0.08 - 0.05 * (i % 2), -0.08), Vector3.ZERO, held, 0.6)
		"sword":
			add("blade", box(Vector3(0.05, 0.12, 1.0)), pale, Vector3(0, 0, 0.66), Vector3.ZERO, held, 0.4)
			add("guard", box(Vector3(0.09, 0.3, 0.08)), Color(1.0, 0.8, 0.35), Vector3(0, 0, 0.14), Vector3.ZERO, held, 0.4)
		"great":
			add("blade", box(Vector3(0.1, 0.34, 1.2)), Color(0.72, 0.76, 0.86), Vector3(0, 0, 0.86), Vector3.ZERO, held, 0.15)
			add("edge", box(Vector3(0.05, 0.4, 1.1)), Color(0.45, 0.85, 1.0), Vector3(0, 0, 0.86), Vector3.ZERO, held, 0.9)
			add("gear", tube(0.21, 0.21, 0.14), Color(0.95, 0.7, 0.3), Vector3(0, 0, 0.24), Vector3(0, 0, 90), held, 0.3)
			add("tip", box(Vector3(0.1, 0.18, 0.2)), Color(0.95, 0.7, 0.3), Vector3(0, 0, 1.52), Vector3.ZERO, held, 0.3)
		"bow", "longbow":
			var tall := 1.0 if weapon == "bow" else 1.42
			for side: float in [-1.0, 1.0]:
				add("limb%d" % int(side), box(Vector3(0.06, tall * 0.42, 0.08)), Color(0.5, 0.28, 0.16) if weapon == "bow" else Color(0.45, 0.62, 0.25), Vector3(0, side * tall * 0.2, 0.05), Vector3(-16 * side, 0, 0), held)
				add("tipp%d" % int(side), box(Vector3(0.05, tall * 0.16, 0.06)), Color(1.0, 0.85, 0.5), Vector3(0, side * tall * 0.45, -0.07), Vector3(-34 * side, 0, 0), held)
			add("string", box(Vector3(0.02, tall * 0.98, 0.02)), Color.WHITE, Vector3(0, 0, -0.12), Vector3.ZERO, held, 0.6)
			add("arrow", box(Vector3(0.04, 0.04, 0.8)), Color(1.0, 0.95, 0.8), Vector3(0, 0, 0.1), Vector3.ZERO, held, 0.8)
			if weapon == "longbow":
				add("lid", tube(0.36, 0.36, 0.08), Color(0.75, 0.78, 0.84), Vector3(0, -0.42, 0.14), Vector3(90, 0, 0), parts["arm_r"], 0.2)
				add("knob", ball(0.08), Color(0.9, 0.4, 0.2), Vector3(0, -0.42, 0.24), Vector3.ZERO, parts["arm_r"])


func pose_hero(action: String, n: int, count: int) -> void:
	pose_lisha(action, n, count)
	var gun := parts.has("frame")
	var bow := parts.has("string")
	var held: Node3D = parts["held"]
	if parts.has("lid"):
		parts["lid"].visible = action == "guard"
		parts["knob"].visible = action == "guard"
	if parts.has("arrow"):
		parts["arrow"].visible = action in ["slash_a", "slash_b", "smash", "throw"] and n == 0
	if parts.has("sickle"):
		# 휘두르는 동안 날과 사슬은 게임에서 따로 날아간다(look/vine_chain.gd)
		parts["sickle"].visible = not (action in ["slash_a", "slash_b", "smash"] and n > 0) and not (action == "throw" and n > 0)
		for i in 9:
			parts["link%d" % i].visible = parts["sickle"].visible
	var right: Node3D = parts["arm_r"]
	var left: Node3D = parts["arm_l"]
	var body: Node3D = parts["body"]
	if gun and action in ["idle", "run", "slash_a", "slash_b", "smash", "throw"]:
		body.rotation_degrees.y *= 0.2
		body.rotation_degrees.x *= 0.4
		right.rotation_degrees = Vector3(-62 + (6.0 if n == 1 else 0.0), -10, 0)
		held.rotation_degrees = Vector3(62, 0, 0)
	elif bow:
		if action in ["slash_a", "slash_b", "smash"]:
			body.rotation_degrees = Vector3(4, 38, 0)
			left.rotation_degrees = Vector3(-88, -38, 0)
			right.rotation_degrees = [Vector3(-84, -20, 40), Vector3(-60, 20, 60), Vector3(-30, 0, 30)][n]
			parts["leg_l"].rotation_degrees.x = -20
			parts["leg_r"].rotation_degrees.x = 18
			held.rotation_degrees = Vector3(88, 0, 0)
		elif action == "guard":
			body.rotation_degrees = Vector3(6, -30, 0)
			right.rotation_degrees = Vector3(-84, 28, 0)
			held.rotation_degrees = Vector3(20, 0, 0)
		else:
			held.rotation_degrees = Vector3(24, 0, 0)
	elif parts.has("fist_r"):
		match action:
			"slash_a":
				right.rotation_degrees = [Vector3(40, 0, 20), Vector3(-90, 0, 0), Vector3(-80, 0, 0)][n]
				left.rotation_degrees = Vector3(-50, 0, -10)
			"slash_b":
				left.rotation_degrees = [Vector3(40, 0, -20), Vector3(-90, 0, 0), Vector3(-80, 0, 0)][n]
				right.rotation_degrees = Vector3(-50, 0, 10)
			"smash":
				right.rotation_degrees = [Vector3(-170, 0, 0), Vector3(-80, 0, 0), Vector3(-46, 0, 0)][n]
				left.rotation_degrees = right.rotation_degrees
			"guard":
				body.rotation_degrees = Vector3(12, 0, 0)
				right.rotation_degrees = Vector3(-112, -34, 0)
				left.rotation_degrees = Vector3(-112, 34, 0)
			"throw":
				right.rotation_degrees = [Vector3(-70, 0, 20), Vector3(-90, -10, 0)][n]
				left.rotation_degrees = [Vector3(-70, 0, -20), Vector3(-90, 10, 0)][n]
	elif action == "guard":
		body.rotation_degrees = Vector3(8, 20, 0)
		right.rotation_degrees = Vector3(-70, -40, 0)
		held.rotation_degrees = Vector3(20, -78, 0)
		left.rotation_degrees = Vector3(-60, 30, 0)
	elif action == "throw":
		# 왼손을 내뻗어 정령, 덩굴, 떠 있는 검을 보낸다
		left.rotation_degrees = [Vector3(30, 0, -40), Vector3(-92, 0, 0)][n]
		right.rotation_degrees = Vector3(20, 0, 14)
	if parts.has("brush"):
		parts["brush"].rotation_degrees.y = 14.0 * sin(float(n) / count * TAU)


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
	if extra == "navigator":
		add("cap", tube(0.3, 0.34, 0.14), coat.darkened(0.2), Vector3(0, 0.27, -0.02), Vector3.ZERO, head)
		add("peak", box(Vector3(0.36, 0.05, 0.2)), DARK, Vector3(0, 0.2, 0.3), Vector3(12, 0, 0), head)
		add("badge", ball(0.06), trim, Vector3(0, 0.29, 0.3), Vector3.ZERO, head, 0.5)
		add("beard", box(Vector3(0.3, 0.18, 0.1)), hair, Vector3(0, -0.17, 0.2), Vector3.ZERO, head)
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


## 대결 장면과 기록에 쓰는 해룡. 싸움터에서는 leviathan.gd가 입체로 그린다
func make_leviathan() -> void:
	for i in 14:
		var a := i * TAU / 14.0
		add("splash%d" % i, box(Vector3(0.6, 0.3 + 0.2 * (i % 2), 0.25)), Color(0.75, 0.95, 1.0), Vector3(sin(a) * 1.5, 0.15, cos(a) * 1.5), Vector3(0, rad_to_deg(a), 0), null, 0.4)
	var body := add("body", tube(1.15, 0.95, 1.6), SCALE.darkened(0.1), Vector3(0, 0.8, -0.5), Vector3(-14, 0, 0))
	var up := add("neck", tube(0.95, 0.75, 1.9), SCALE, Vector3(0, 1.6, 0.05), Vector3(12, 0, 0), body)
	add("belly", box(Vector3(0.95, 1.7, 0.2)), Color(0.86, 0.88, 0.6), Vector3(0, 0, 0.78), Vector3.ZERO, up)
	for i in 4:
		add("fin%d" % i, box(Vector3(0.16, 0.6, 0.8)), Color(0.98, 0.5, 0.32), Vector3(0, -0.7 + i * 0.6, -1.05), Vector3(20, 0, 0), up)
	var head := add("head", box(Vector3(1.5, 0.85, 1.7)), SCALE.lightened(0.1), Vector3(0, 1.35, 0.5), Vector3(8, 0, 0), up)
	add("snout", box(Vector3(1.1, 0.55, 0.9)), SCALE.lightened(0.2), Vector3(0, -0.08, 1.15), Vector3.ZERO, head)
	add("jaw", box(Vector3(1.1, 0.24, 1.8)), Color(0.86, 0.88, 0.6), Vector3(0, -0.6, 0.6), Vector3(18, 0, 0), head)
	for side: float in [-1.0, 1.0]:
		add("eye%d" % int(side), box(Vector3(0.14, 0.26, 0.36)), Color(1.0, 0.85, 0.2), Vector3(0.74 * side, 0.2, 0.42), Vector3.ZERO, head, 2.0)
		add("fang%d" % int(side), box(Vector3(0.13, 0.42, 0.13)), Color(1.0, 1.0, 0.92), Vector3(0.4 * side, -0.4, 1.4), Vector3.ZERO, head)
		add("horn%d" % int(side), box(Vector3(0.2, 0.22, 1.2)), GOLD, Vector3(0.5 * side, 0.6, -0.8), Vector3(26, 0, 0), head)
		add("frill%d" % int(side), box(Vector3(1.2, 1.1, 0.12)), Color(0.98, 0.5, 0.32), Vector3(1.1 * side, 0.1, -0.5), Vector3(0, 24 * side, 14 * side), head)


# --- 아키츠와 외우주의 적 ---

## 두 다리와 두 팔이 있는 사람꼴. 돌려주는 값은 몸
func _fighter(coat: Color, trim: Color, hair: Color, skin: Color = SKIN, bulk: float = 1.0) -> Node3D:
	for side: Array in [["l", -1.0], ["r", 1.0]]:
		limb("leg_" + side[0], Vector3(0.2 * bulk, 0.52, 0.23 * bulk), DARK, Vector3(0.15 * side[1] * bulk, 0.54, 0))
		add("boot_" + side[0], box(Vector3(0.22 * bulk, 0.16, 0.3 * bulk)), coat.darkened(0.4), Vector3(0, -0.44, 0.03), Vector3.ZERO, parts["leg_" + side[0]])
	var body := add("body", tube(0.27 * bulk, 0.25 * bulk, 0.62), coat, Vector3(0, 0.84, 0))
	add("belt", tube(0.29 * bulk, 0.28 * bulk, 0.1), trim, Vector3(0, -0.18, 0), Vector3.ZERO, body, 0.2)
	add("collar", box(Vector3(0.1, 0.4, 0.05)), trim, Vector3(0, 0.08, 0.26 * bulk), Vector3.ZERO, body, 0.2)
	var head := add("head", ball(0.27, 1.95), skin, Vector3(0, 0.56, 0.03), Vector3.ZERO, body)
	add("hair", ball(0.31, 1.95), hair, Vector3(0, 0.07, -0.07), Vector3.ZERO, head)
	add("bangs", box(Vector3(0.42, 0.12, 0.1)), hair.lightened(0.08), Vector3(0, 0.14, 0.23), Vector3(-14, 0, 0), head)
	for side: Array in [["l", -1.0], ["r", 1.0]]:
		add("eye_" + side[0], box(Vector3(0.07, 0.08, 0.03)), trim, Vector3(0.11 * side[1], -0.03, 0.265), Vector3.ZERO, head, 0.8)
		var arm := limb("arm_" + side[0], Vector3(0.16 * bulk, 0.5, 0.18 * bulk), coat.lightened(0.1), Vector3(0.36 * side[1] * bulk, 0.26, 0), body)
		add("hand_" + side[0], ball(0.1 * bulk), skin, Vector3(0, -0.52, 0), Vector3.ZERO, arm)
	return body


func make_katana() -> void:
	var red := Color(0.9, 0.2, 0.3)
	var body := _fighter(Color(0.2, 0.23, 0.52), red, Color(0.1, 0.1, 0.16))
	add("coat", tube(0.4, 0.28, 0.4), Color(0.17, 0.19, 0.46), Vector3(0, -0.42, 0), Vector3.ZERO, body)
	add("shawl", box(Vector3(0.72, 0.13, 0.44)), red, Vector3(0, 0.3, 0), Vector3.ZERO, body)
	add("band", box(Vector3(0.6, 0.09, 0.6)), red, Vector3(0, 0.2, 0), Vector3.ZERO, parts["head"])
	add("knot", box(Vector3(0.08, 0.3, 0.24)), red, Vector3(0.1, 0.08, -0.38), Vector3(-30, 0, 0), parts["head"])
	add("blade", box(Vector3(0.06, 0.1, 1.2)), Color(0.95, 0.97, 1.0), Vector3(0, -0.54, 0.72), Vector3.ZERO, parts["arm_r"], 0.4)
	add("guard", box(Vector3(0.18, 0.2, 0.06)), GOLD, Vector3(0, -0.54, 0.13), Vector3.ZERO, parts["arm_r"], 0.3)


func make_guard() -> void:
	var steel := Color(0.36, 0.44, 0.54)
	var body := _fighter(steel, GOLD, DARK, SKIN, 1.45)
	add("vest", box(Vector3(0.86, 0.5, 0.62)), steel.darkened(0.2), Vector3(0, 0.12, 0), Vector3.ZERO, body)
	add("helmet", ball(0.36, 1.7), steel.lightened(0.15), Vector3(0, 0.1, -0.02), Vector3.ZERO, parts["head"])
	add("visor", box(Vector3(0.44, 0.14, 0.1)), Color(1.0, 0.75, 0.25), Vector3(0, 0.0, 0.28), Vector3.ZERO, parts["head"], 1.0)
	# 큰 방패는 언제나 앞에 든다
	add("shield", box(Vector3(1.3, 1.36, 0.14)), Color(0.95, 0.74, 0.26), Vector3(0, -0.06, 0.74), Vector3.ZERO, body)
	add("shield_in", box(Vector3(1.06, 1.12, 0.06)), Color(0.28, 0.32, 0.4), Vector3(0, -0.06, 0.82), Vector3.ZERO, body)
	add("shield_mark", box(Vector3(0.4, 0.4, 0.05)), Color(0.95, 0.74, 0.26), Vector3(0, 0.02, 0.86), Vector3(0, 0, 45), body, 0.4)
	add("rod", box(Vector3(0.08, 0.08, 0.7)), Color(0.5, 0.9, 1.0), Vector3(0, -0.52, 0.34), Vector3.ZERO, parts["arm_r"], 0.9)


func make_sniper() -> void:
	var olive := Color(0.55, 0.56, 0.3)
	var body := _fighter(olive, Color(1.0, 0.4, 0.2), Color(0.24, 0.24, 0.16))
	add("cloak", tube(0.44, 0.24, 0.56), olive.darkened(0.25), Vector3(0, -0.02, -0.08), Vector3.ZERO, body)
	add("hat", tube(0.52, 0.46, 0.08), olive.darkened(0.35), Vector3(0, 0.22, 0), Vector3.ZERO, parts["head"])
	add("crown", tube(0.28, 0.22, 0.2), olive.darkened(0.2), Vector3(0, 0.34, 0), Vector3.ZERO, parts["head"])
	add("rifle", box(Vector3(0.1, 0.13, 1.7)), Color(0.24, 0.24, 0.3), Vector3(0.24, 0.12, 0.72), Vector3.ZERO, body)
	add("scope", box(Vector3(0.09, 0.1, 0.32)), Color(0.5, 0.55, 0.6), Vector3(0.24, 0.26, 0.5), Vector3.ZERO, body)
	add("lens", ball(0.07), Color(1.0, 0.25, 0.2), Vector3(0.24, 0.26, 0.68), Vector3.ZERO, body, 2.0)


func make_vampire() -> void:
	var blood := Color(0.62, 0.08, 0.16)
	var body := _fighter(blood, Color(1.0, 0.3, 0.3), Color(0.9, 0.88, 0.94), Color(0.94, 0.9, 0.92))
	add("cape", box(Vector3(1.05, 1.2, 0.08)), Color(0.2, 0.08, 0.2), Vector3(0, -0.12, -0.36), Vector3(8, 0, 0), body)
	add("lining", box(Vector3(0.9, 1.08, 0.05)), blood.lightened(0.1), Vector3(0, -0.12, -0.3), Vector3(8, 0, 0), body)
	for side: float in [-1.0, 1.0]:
		add("collar%d" % int(side), box(Vector3(0.3, 0.42, 0.08)), Color(0.26, 0.1, 0.24), Vector3(0.24 * side, 0.46, -0.24), Vector3(0, 30 * side, -16 * side), body)
		add("nail%d" % int(side), box(Vector3(0.18, 0.07, 0.3)), Color(1.0, 0.86, 0.86), Vector3(0, -0.58, 0.12), Vector3.ZERO, parts["arm_l" if side < 0.0 else "arm_r"])


func make_bat() -> void:
	var body := add("body", ball(0.24), Color(0.44, 0.16, 0.5), Vector3(0, 0.9, 0))
	for side: float in [-1.0, 1.0]:
		add("eye%d" % int(side), box(Vector3(0.08, 0.08, 0.05)), Color(1.0, 0.3, 0.3), Vector3(0.09 * side, 0.03, 0.22), Vector3.ZERO, body, 2.0)
		add("ear%d" % int(side), tube(0.08, 0.01, 0.2), Color(0.44, 0.16, 0.5), Vector3(0.13 * side, 0.26, 0), Vector3.ZERO, body)
	for side: Array in [["l", -1.0], ["r", 1.0]]:
		var wing := add("wing_" + side[0], box(Vector3(0.56, 0.05, 0.38)), Color(0.32, 0.1, 0.4), Vector3(0.44 * side[1], 0.06, -0.02), Vector3(0, 0, 14 * side[1]), body)
		add("tip_" + side[0], box(Vector3(0.34, 0.05, 0.24)), Color(0.4, 0.14, 0.48), Vector3(0.4 * side[1], -0.05, -0.05), Vector3(0, 14 * side[1], -34 * side[1]), wing)


## 블러드팩 창잡이: 붉은 방패와 긴 창
func make_spear() -> void:
	var body := _fighter(Color(0.82, 0.64, 0.24), Color(0.85, 0.16, 0.2), Color(0.86, 0.84, 0.9), Color(0.93, 0.88, 0.9), 1.5)
	body.position.y = 0.95
	add("plate", box(Vector3(0.84, 0.44, 0.6)), Color(0.66, 0.5, 0.2), Vector3(0, 0.14, 0), Vector3.ZERO, body)
	add("skirt", tube(0.56, 0.4, 0.44), Color(0.55, 0.12, 0.16), Vector3(0, -0.44, 0), Vector3.ZERO, body)
	add("cape", box(Vector3(1.0, 1.3, 0.09)), Color(0.55, 0.1, 0.14), Vector3(0, -0.1, -0.46), Vector3(9, 0, 0), body)
	parts["head"].scale = Vector3.ONE * 1.25
	parts["head"].position.y = 0.66
	add("helm", box(Vector3(0.66, 0.16, 0.66)), GOLD, Vector3(0, 0.24, 0), Vector3.ZERO, parts["head"], 0.2)
	add("plume", box(Vector3(0.1, 0.34, 0.56)), Color(0.9, 0.16, 0.2), Vector3(0, 0.44, -0.08), Vector3(-14, 0, 0), parts["head"])
	for side: float in [-1.0, 1.0]:
		add("pad%d" % int(side), ball(0.28), GOLD, Vector3(0, 0.02, 0), Vector3.ZERO, parts["arm_l" if side < 0.0 else "arm_r"])
	add("shield", box(Vector3(1.0, 1.4, 0.14)), Color(0.7, 0.12, 0.16), Vector3(-0.34, -0.1, 0.74), Vector3.ZERO, body)
	add("shield_mark", box(Vector3(0.5, 0.5, 0.08)), GOLD, Vector3(-0.34, 0.0, 0.82), Vector3(0, 0, 45), body, 0.3)
	add("spear", box(Vector3(0.1, 0.1, 3.3)), Color(0.5, 0.36, 0.26), Vector3(0.1, -0.52, 0.66), Vector3.ZERO, parts["arm_r"])
	add("point", box(Vector3(0.12, 0.26, 0.6)), Color(0.96, 0.97, 1.0), Vector3(0.1, -0.52, 2.2), Vector3.ZERO, parts["arm_r"], 0.6)


## 블러드팩 도끼잡이: 덩치 큰 근육질
func make_axe() -> void:
	var body := _fighter(Color(0.62, 0.2, 0.5), Color(1.0, 0.55, 0.25), Color(0.3, 0.1, 0.16), Color(0.88, 0.62, 0.52), 1.95)
	body.position.y = 1.0
	add("chest", ball(0.62, 1.5), Color(0.88, 0.62, 0.52), Vector3(0, 0.2, 0.05), Vector3.ZERO, body)
	add("strap", box(Vector3(0.14, 1.0, 0.1)), Color(0.35, 0.16, 0.14), Vector3(0, 0.16, 0.6), Vector3(0, 0, 40), body)
	add("fur", tube(0.72, 0.5, 0.26), Color(0.36, 0.2, 0.26), Vector3(0, 0.56, -0.06), Vector3.ZERO, body)
	parts["head"].scale = Vector3.ONE * 1.35
	parts["head"].position.y = 0.9
	for side: float in [-1.0, 1.0]:
		add("horn%d" % int(side), tube(0.1, 0.02, 0.4), Color(1.0, 0.94, 0.8), Vector3(0.32 * side, 0.3, 0), Vector3(0, 0, -34 * side), parts["head"])
	var arm: Node3D = parts["arm_r"]
	add("haft", box(Vector3(0.14, 0.14, 2.0)), Color(0.46, 0.3, 0.2), Vector3(0.1, -0.54, 0.6), Vector3.ZERO, arm)
	add("axe", box(Vector3(0.12, 1.0, 0.6)), Color(0.86, 0.88, 0.95), Vector3(0.1, -0.54, 1.4), Vector3.ZERO, arm, 0.2)
	add("edge", box(Vector3(0.14, 1.2, 0.12)), Color(1.0, 0.5, 0.35), Vector3(0.1, -0.54, 1.74), Vector3.ZERO, arm, 0.9)


## 교단 사제: 뾰족한 두건과 지팡이
func make_priest() -> void:
	var robe := Color(0.44, 0.24, 0.72)
	var body := add("body", tube(0.44, 0.24, 1.1), robe, Vector3(0, 0.62, 0))
	add("hem", tube(0.46, 0.43, 0.1), GOLD, Vector3(0, -0.5, 0), Vector3.ZERO, body, 0.4)
	add("line", box(Vector3(0.14, 0.86, 0.06)), GOLD, Vector3(0, 0, 0.34), Vector3(-10, 0, 0), body, 0.3)
	add("shoulder", tube(0.4, 0.22, 0.28), robe.lightened(0.14), Vector3(0, 0.48, 0), Vector3.ZERO, body)
	var head := add("head", ball(0.26, 1.9), Color(0.95, 0.93, 0.86), Vector3(0, 0.8, 0.04), Vector3.ZERO, body)
	add("hood", tube(0.34, 0.03, 0.86), robe.lightened(0.08), Vector3(0, 0.42, -0.06), Vector3(-6, 0, 0), head)
	add("hood_edge", tube(0.36, 0.34, 0.09), GOLD, Vector3(0, 0.02, -0.02), Vector3(-6, 0, 0), head, 0.4)
	add("mask", box(Vector3(0.1, 0.2, 0.05)), GOLD, Vector3(0, -0.06, 0.26), Vector3.ZERO, head, 0.6)
	for side: Array in [["l", -1.0], ["r", 1.0]]:
		add("eye_" + side[0], box(Vector3(0.09, 0.05, 0.04)), Color(0.8, 0.5, 1.0), Vector3(0.12 * side[1], 0.0, 0.25), Vector3.ZERO, head, 1.8)
		limb("arm_" + side[0], Vector3(0.2, 0.56, 0.24), robe.lightened(0.12), Vector3(0.36 * side[1], 0.42, 0), body)
	add("staff", box(Vector3(0.07, 1.9, 0.07)), GOLD.darkened(0.2), Vector3(0.06, -0.42, 0.16), Vector3.ZERO, parts["arm_r"])
	add("venom", ball(0.17), Color(0.66, 1.0, 0.3), Vector3(0.06, 0.6, 0.16), Vector3.ZERO, parts["arm_r"], 1.6)


func make_angel() -> void:
	var white := Color(0.94, 0.95, 1.0)
	var body := add("body", tube(0.42, 0.24, 1.2), white, Vector3(0, 1.1, 0), Vector3.ZERO, null, 0.15)
	add("tail", tube(0.05, 0.4, 0.5), white.darkened(0.1), Vector3(0, -0.8, 0), Vector3.ZERO, body, 0.25)
	add("belt", tube(0.36, 0.34, 0.1), GOLD, Vector3(0, 0.1, 0), Vector3.ZERO, body, 0.6)
	var head := add("head", ball(0.28, 1.95), Color(1.0, 0.98, 0.94), Vector3(0, 0.88, 0.02), Vector3.ZERO, body, 0.15)
	add("cowl", ball(0.33, 1.95), Color(1.0, 0.9, 0.6), Vector3(0, 0.06, -0.08), Vector3.ZERO, head, 0.2)
	add("slit", box(Vector3(0.36, 0.06, 0.04)), Color(1.0, 0.72, 0.2), Vector3(0, 0.0, 0.28), Vector3.ZERO, head, 2.2)
	for i in 12:
		var a := i * TAU / 12.0
		add("halo%d" % i, box(Vector3(0.2, 0.06, 0.08)), Color(1.0, 0.84, 0.3), Vector3(sin(a) * 0.38, 0.52, cos(a) * 0.38), Vector3(0, rad_to_deg(a), 0), head, 2.0)
	for side: Array in [["l", -1.0], ["r", 1.0]]:
		limb("arm_" + side[0], Vector3(0.16, 0.56, 0.18), white.darkened(0.06), Vector3(0.36 * side[1], 0.5, 0.04), body)
		for i in 3:
			add("feather%s%d" % [side[0], i], box(Vector3(1.05 - i * 0.22, 0.24, 0.07)), Color(1.0, 0.93, 0.68).darkened(i * 0.07), Vector3((0.72 - i * 0.08) * side[1], 0.62 - i * 0.26, -0.26), Vector3(0, 10 * side[1], (30 - i * 20) * side[1]), body, 0.3)


func make_devourer() -> void:
	var skin := Color(0.2, 0.12, 0.36)
	for i in 9:
		var a := i * TAU / 9.0
		add("rubble%d" % i, box(Vector3(0.3, 0.16 + 0.08 * (i % 3), 0.22)), Color(0.34, 0.3, 0.5), Vector3(sin(a) * 0.66, 0.08, cos(a) * 0.66), Vector3(0, rad_to_deg(a), 0))
	add("root", tube(0.5, 0.44, 0.6), skin.darkened(0.15), Vector3(0, 0.3, -0.1))
	var body := add("body", tube(0.46, 0.38, 0.7), skin, Vector3(0, 0.85, -0.08))
	add("band", tube(0.5, 0.48, 0.16), Color(0.45, 0.3, 0.75), Vector3(0, 0.0, 0), Vector3.ZERO, body)
	var head := add("head", tube(0.4, 0.56, 0.6), skin.lightened(0.08), Vector3(0, 0.58, 0.12), Vector3(38, 0, 0), body)
	add("maw", tube(0.44, 0.44, 0.06), Color(0.45, 0.95, 1.0), Vector3(0, 0.3, 0), Vector3.ZERO, head, 1.8)
	for i in 8:
		var a := i * TAU / 8.0
		add("tooth%d" % i, box(Vector3(0.12, 0.34, 0.1)), Color(0.95, 0.93, 1.0), Vector3(sin(a) * 0.5, 0.42, cos(a) * 0.5), Vector3(0, rad_to_deg(a), 0), head)
	for i in 5:
		add("star%d" % i, ball(0.07), Color(0.85, 0.9, 1.0), Vector3(sin(i * 1.7) * 0.46, -0.25 + i * 0.13, cos(i * 1.7) * 0.44), Vector3.ZERO, body, 2.0)


func make_mote() -> void:
	var gold := Color(1.0, 0.92, 0.4)
	var body := add("body", ball(0.24), Color(1.0, 0.98, 0.8), Vector3(0, 0.76, 0), Vector3.ZERO, null, 1.0)
	for i in 4:
		add("ray%d" % i, box(Vector3(0.84 if i < 2 else 0.54, 0.09, 0.09)), gold, Vector3.ZERO, Vector3(0, 0, [0, 90, 45, 135][i]), body, 1.3)
	for i in 2:
		add("beam%d" % i, box(Vector3(0.09, 0.09, 0.8)), gold, Vector3.ZERO, Vector3(i * 45.0, 0, 0), body, 1.3)


## 빛의 근원: 사람 꼴로 뭉친 빛. 등 뒤의 고리와 빛나는 칼, 두 개의 작은 별
func make_light() -> void:
	var pale := Color(1.0, 0.95, 0.8)
	var body := add("body", tube(0.52, 0.34, 1.5), pale, Vector3(0, 1.5, 0), Vector3.ZERO, null, 0.3)
	add("skirt", tube(0.86, 0.46, 1.0), Color(0.36, 0.3, 0.62), Vector3(0, -0.72, 0), Vector3.ZERO, body)
	add("hem", tube(0.9, 0.85, 0.12), GOLD, Vector3(0, -1.2, 0), Vector3.ZERO, body, 0.8)
	add("veil", box(Vector3(1.3, 2.0, 0.09)), Color(0.28, 0.24, 0.54), Vector3(0, -0.2, -0.56), Vector3(7, 0, 0), body)
	add("sash", box(Vector3(0.2, 1.5, 0.08)), GOLD, Vector3(0, -0.2, 0.56), Vector3(-9, 0, 0), body, 0.8)
	add("shoulder", tube(0.7, 0.36, 0.34), GOLD, Vector3(0, 0.66, 0), Vector3.ZERO, body, 0.4)
	var head := add("head", ball(0.36, 1.95), Color(1.0, 1.0, 0.96), Vector3(0, 1.1, 0.04), Vector3.ZERO, body, 0.7)
	add("crown", tube(0.36, 0.42, 0.2), GOLD, Vector3(0, 0.26, -0.02), Vector3.ZERO, head, 0.9)
	for side: Array in [["l", -1.0], ["r", 1.0]]:
		add("eye_" + side[0], box(Vector3(0.1, 0.12, 0.04)), Color(0.3, 0.24, 0.6), Vector3(0.14 * side[1], -0.02, 0.35), Vector3.ZERO, head)
		var arm := limb("arm_" + side[0], Vector3(0.24, 0.9, 0.28), pale.darkened(0.06), Vector3(0.62 * side[1], 0.62, 0.02), body)
		add("cuff_" + side[0], box(Vector3(0.32, 0.16, 0.36)), GOLD, Vector3(0, -0.74, 0), Vector3.ZERO, arm, 0.6)
	add("sword", box(Vector3(0.14, 0.2, 2.2)), Color(1.0, 1.0, 1.0), Vector3(0, -0.94, 1.1), Vector3.ZERO, parts["arm_r"], 1.6)
	for i in 18:
		var a := i * TAU / 18.0
		add("ring%d" % i, box(Vector3(0.44, 0.13 if i % 3 else 0.34, 0.1)), Color(1.0, 0.84, 0.32), Vector3(sin(a) * 1.35, 0.86 + cos(a) * 1.35, -0.72), Vector3(0, 0, -rad_to_deg(a)), body, 1.6)
	add("star_l", ball(0.24), Color(0.5, 0.92, 1.0), Vector3(-1.5, 0.9, 0.2), Vector3.ZERO, body, 1.8)
	add("star_r", ball(0.24), Color(1.0, 0.55, 0.85), Vector3(1.5, 0.9, 0.2), Vector3.ZERO, body, 1.8)


## 각성한 빛의 근원: 옷이 찢겨 밤하늘빛 속이 드러나고, 갈라진 금에서 빛이 샌다. 깨진 고리와 여섯 장의 칼날 날개, 양손의 칼
func make_light_awake() -> void:
	var night := Color(0.12, 0.08, 0.26)
	var body := add("body", tube(0.4, 0.42, 1.5), night, Vector3(0, 1.85, 0))
	add("core", ball(0.27), Color(1.0, 0.97, 0.82), Vector3(0, 0.34, 0.32), Vector3.ZERO, body, 2.6)
	for i in 4:
		add("crack%d" % i, box(Vector3(0.07, 0.62, 0.06)), Color(1.0, 0.86, 0.4), Vector3([-0.16, 0.14, -0.05, 0.2][i], [-0.12, -0.2, 0.62, 0.55][i], 0.4), Vector3(0, 0, [24, -30, 48, -20][i]), body, 2.2)
	# 치마 대신 떠 있는 조각들
	for i in 9:
		var a := i * TAU / 9.0
		add("shard%d" % i, tube(0.02, 0.24, 1.15 + 0.25 * (i % 3)), Color(0.32, 0.2, 0.62) if i % 2 == 0 else GOLD, Vector3(sin(a) * 0.52, -1.15, cos(a) * 0.52), Vector3(cos(a) * 17.0, 0, -sin(a) * 17.0), body, 0.2 if i % 2 == 0 else 0.8)
	add("shoulder", tube(0.5, 0.74, 0.3), Color(0.24, 0.16, 0.46), Vector3(0, 0.74, 0), Vector3.ZERO, body)
	var head := add("head", ball(0.36, 1.95), Color(1.0, 0.98, 0.9), Vector3(0, 1.18, 0.05), Vector3.ZERO, body, 1.2)
	for i in 5:
		add("horn%d" % i, tube(0.1, 0.0, 0.62 if i == 2 else 0.46), Color(1.0, 0.82, 0.3), Vector3((i - 2) * 0.19, 0.42 - absf(i - 2) * 0.07, -0.02), Vector3(0, 0, -(i - 2) * 20.0), head, 1.8)
	for side: Array in [["l", -1.0], ["r", 1.0]]:
		add("eye_" + side[0], box(Vector3(0.14, 0.07, 0.05)), Color(0.45, 0.1, 0.75), Vector3(0.14 * side[1], 0.0, 0.34), Vector3(0, 0, 16.0 * side[1]), head, 1.0)
		var arm := limb("arm_" + side[0], Vector3(0.24, 0.92, 0.28), night.lightened(0.12), Vector3(0.66 * side[1], 0.66, 0.02), body)
		add("cuff_" + side[0], box(Vector3(0.34, 0.2, 0.38)), GOLD, Vector3(0, -0.7, 0), Vector3.ZERO, arm, 1.0)
		add("sword_" + side[0], box(Vector3(0.12, 0.26, 2.5)), Color(1.0, 0.95, 0.7), Vector3(0, -0.96, 1.25), Vector3.ZERO, arm, 2.2)
		# 칼날 날개 석 장
		for i in 3:
			var blade := add("wing%s%d" % [side[0], i], tube(0.02, 0.24, 2.3 - i * 0.35), Color(1.0, 0.9, 0.55) if i != 1 else Color(0.7, 0.55, 1.0), Vector3(side[1] * (1.15 + i * 0.08), 1.25 - i * 0.62, -0.62), Vector3(0, 0, -side[1] * (38.0 + i * 34.0)), body, 1.5)
			blade.scale.z = 0.35
	# 깨진 고리: 군데군데 비고 밖으로 가시가 돋는다
	for i in 22:
		if i in [4, 5, 13, 18, 19]:
			continue
		var a := i * TAU / 22.0
		add("ring%d" % i, box(Vector3(0.44, 0.16, 0.1)), Color(1.0, 0.78, 0.25), Vector3(sin(a) * 1.5, 0.95 + cos(a) * 1.5, -0.86), Vector3(0, 0, -rad_to_deg(a)), body, 1.9)
		if i % 3 == 0:
			add("thorn%d" % i, tube(0.13, 0.0, 0.7), Color(1.0, 0.7, 0.35), Vector3(sin(a) * 1.9, 0.95 + cos(a) * 1.9, -0.86), Vector3(0, 0, -rad_to_deg(a)), body, 1.9)


# --- 나중에 더한 적 ---

## 전격 중계기: 두 발로 걷는 송전탑. 머리의 두 뿔 사이에 전기가 튄다
func make_linker() -> void:
	var blue := Color(0.36, 0.48, 0.68)
	for side: Array in [["l", -1.0], ["r", 1.0]]:
		limb("leg_" + side[0], Vector3(0.16, 0.5, 0.2), DARK, Vector3(0.18 * side[1], 0.52, 0))
	var body := add("body", tube(0.34, 0.24, 0.6), blue, Vector3(0, 0.8, 0))
	add("belt", tube(0.36, 0.35, 0.1), Color(1.0, 0.85, 0.3), Vector3(0, -0.2, 0), Vector3.ZERO, body, 0.5)
	add("eye", box(Vector3(0.3, 0.1, 0.06)), Color(1.0, 0.95, 0.4), Vector3(0, 0.08, 0.28), Vector3.ZERO, body, 1.8)
	for i in 3:
		add("coil%d" % i, tube(0.26 - 0.04 * i, 0.26 - 0.04 * i, 0.07), Color(0.85, 0.5, 0.25), Vector3(0, 0.38 + i * 0.13, 0), Vector3.ZERO, body, 0.2)
	add("bolt", ball(0.17), Color(1.0, 1.0, 0.6), Vector3(0, 0.86, 0), Vector3.ZERO, body, 2.2)
	for side: float in [-1.0, 1.0]:
		add("horn%d" % int(side), box(Vector3(0.08, 0.5, 0.08)), STEEL, Vector3(0.3 * side, 0.66, 0), Vector3(0, 0, -18 * side), body)
		add("spark%d" % int(side), ball(0.09), Color(0.6, 0.95, 1.0), Vector3(0.38 * side, 0.92, 0), Vector3.ZERO, body, 2.0)


## 지뢰 살포기: 등에 지뢰 통을 진 네모난 기계
func make_miner() -> void:
	var gold := Color(0.86, 0.68, 0.2)
	var body := add("body", box(Vector3(0.72, 0.44, 0.8)), gold, Vector3(0, 0.46, 0))
	for i in 4:
		add("stripe%d" % i, box(Vector3(0.12, 0.46, 0.04)), DARK, Vector3(-0.27 + i * 0.18, 0, 0.4), Vector3(0, 0, 24), body)
	add("eye", box(Vector3(0.36, 0.12, 0.06)), Color(1.0, 0.3, 0.2), Vector3(0, 0.1, 0.43), Vector3.ZERO, body, 1.8)
	add("drum", tube(0.32, 0.32, 0.5), STEEL.darkened(0.3), Vector3(0, 0.46, -0.1), Vector3.ZERO, body)
	add("lid", tube(0.35, 0.24, 0.1), STEEL, Vector3(0, 0.75, -0.1), Vector3.ZERO, body)
	for i in 3:
		var a := i * TAU / 3.0 + 0.5
		add("egg%d" % i, ball(0.12), Color(0.75, 0.3, 1.0), Vector3(sin(a) * 0.34, 0.5, cos(a) * 0.34 - 0.1), Vector3.ZERO, body, 1.4)
	for i in 6:
		var side := -1.0 if i < 3 else 1.0
		add("foot%d" % i, box(Vector3(0.34, 0.1, 0.12)), DARK, Vector3(0.44 * side, 0.18, (i % 3 - 1) * 0.3), Vector3(0, (i % 3 - 1) * -22.0 * side, 30.0 * -side))


## 폭풍 해파리: 떠 있는 갓과 늘어진 촉수
func make_jelly() -> void:
	var violet := Color(0.62, 0.45, 0.98)
	var body := add("body", ball(0.56, 1.3), violet, Vector3(0, 1.3, 0), Vector3.ZERO, null, 0.35)
	add("rim", tube(0.6, 0.56, 0.12), Color(0.6, 0.95, 1.0), Vector3(0, -0.12, 0), Vector3.ZERO, body, 1.2)
	add("top", ball(0.26, 1.2), Color(0.88, 0.8, 1.0), Vector3(0, 0.26, 0.08), Vector3.ZERO, body, 0.6)
	for side: float in [-1.0, 1.0]:
		add("eye%d" % int(side), box(Vector3(0.1, 0.14, 0.05)), Color(0.12, 0.08, 0.3), Vector3(0.17 * side, 0.02, 0.52), Vector3.ZERO, body)
	for i in 7:
		var a := i * TAU / 7.0
		var long := 0.62 if i % 2 == 0 else 0.44
		var arm := add("reach%d" % i, box(Vector3(0.09, long, 0.09)), violet.lightened(0.2), Vector3(sin(a) * 0.36, -0.2 - long * 0.5, cos(a) * 0.36), Vector3(cos(a) * 12.0, 0, -sin(a) * 12.0), body, 0.5)
		add("glow%d" % i, ball(0.08), Color(0.6, 1.0, 1.0), Vector3(0, -long * 0.5, 0), Vector3.ZERO, arm, 1.8)


## 작살 해적: 큰 모자와 긴 작살
func make_harpooner() -> void:
	var coat := Color(0.28, 0.36, 0.58)
	var body := _fighter(coat, Color(1.0, 0.6, 0.3), Color(0.55, 0.3, 0.18), Color(0.86, 0.66, 0.54), 1.1)
	add("coat", tube(0.42, 0.3, 0.42), coat.darkened(0.15), Vector3(0, -0.4, 0), Vector3.ZERO, body)
	add("sash", box(Vector3(0.62, 0.14, 0.6)), Color(0.86, 0.26, 0.26), Vector3(0, -0.16, 0), Vector3.ZERO, body)
	add("hat", box(Vector3(0.92, 0.12, 0.5)), Color(0.16, 0.16, 0.26), Vector3(0, 0.24, 0), Vector3.ZERO, parts["head"])
	add("crown", box(Vector3(0.5, 0.26, 0.4)), Color(0.16, 0.16, 0.26), Vector3(0, 0.38, 0), Vector3.ZERO, parts["head"])
	add("badge", box(Vector3(0.16, 0.16, 0.06)), GOLD, Vector3(0, 0.38, 0.22), Vector3(0, 0, 45), parts["head"], 0.8)
	add("beard", box(Vector3(0.36, 0.2, 0.14)), Color(0.55, 0.3, 0.18), Vector3(0, -0.2, 0.2), Vector3.ZERO, parts["head"])
	add("shaft", box(Vector3(0.08, 0.08, 1.6)), Color(0.55, 0.4, 0.28), Vector3(0.06, -0.52, 0.5), Vector3.ZERO, parts["arm_r"])
	add("point", box(Vector3(0.1, 0.12, 0.36)), Color(0.94, 0.97, 1.0), Vector3(0.06, -0.52, 1.42), Vector3.ZERO, parts["arm_r"], 0.6)
	for side: float in [-1.0, 1.0]:
		add("barb%d" % int(side), box(Vector3(0.07, 0.07, 0.26)), Color(0.94, 0.97, 1.0), Vector3(0.06 + 0.11 * side, -0.52, 1.3), Vector3(0, -34 * side, 0), parts["arm_r"], 0.4)
	add("rope", tube(0.17, 0.17, 0.12), Color(0.86, 0.74, 0.5), Vector3(-0.32, -0.22, 0.1), Vector3(0, 0, 90), body)


## 북잡이: 배 앞에 큰 북을 멘 사람
func make_drummer() -> void:
	var coat := Color(0.92, 0.5, 0.22)
	var body := _fighter(coat, Color(1.0, 0.86, 0.4), Color(0.14, 0.12, 0.18), SKIN, 1.2)
	add("coat", tube(0.44, 0.32, 0.4), coat.darkened(0.2), Vector3(0, -0.4, 0), Vector3.ZERO, body)
	add("band", box(Vector3(0.6, 0.1, 0.6)), Color(0.95, 0.95, 0.95), Vector3(0, 0.2, 0), Vector3.ZERO, parts["head"])
	add("tie", box(Vector3(0.08, 0.34, 0.1)), Color(0.95, 0.95, 0.95), Vector3(0.28, 0.28, -0.12), Vector3(0, 0, -30), parts["head"])
	add("drum", tube(0.46, 0.46, 0.46), Color(0.72, 0.16, 0.18), Vector3(0, -0.06, 0.56), Vector3(90, 0, 0), body)
	add("skin", tube(0.42, 0.42, 0.06), Color(1.0, 0.94, 0.82), Vector3(0, -0.06, 0.82), Vector3(90, 0, 0), body, 0.15)
	add("mark", box(Vector3(0.24, 0.24, 0.04)), Color(0.15, 0.12, 0.2), Vector3(0, -0.06, 0.87), Vector3(0, 0, 45), body)
	for side: Array in [["l", -1.0], ["r", 1.0]]:
		add("stick_" + side[0], box(Vector3(0.08, 0.08, 0.62)), Color(0.96, 0.84, 0.6), Vector3(0, -0.52, 0.24), Vector3.ZERO, parts["arm_" + side[0]])
		add("tuft_" + side[0], ball(0.1), Color(1.0, 0.75, 0.3), Vector3(0, -0.52, 0.56), Vector3.ZERO, parts["arm_" + side[0]], 0.6)


## 고리칼 무희: 두 손에 빛나는 고리
func make_chakram() -> void:
	var pink := Color(0.9, 0.32, 0.58)
	var body := _fighter(pink, GOLD, Color(0.28, 0.14, 0.34))
	add("skirt", tube(0.48, 0.24, 0.36), pink.lightened(0.15), Vector3(0, -0.36, 0), Vector3.ZERO, body)
	add("ribbon", box(Vector3(0.12, 0.9, 0.05)), Color(1.0, 0.8, 0.9), Vector3(0.2, -0.1, -0.34), Vector3(20, 0, 12), body, 0.2)
	add("ribbon2", box(Vector3(0.12, 0.8, 0.05)), Color(1.0, 0.8, 0.9), Vector3(-0.2, -0.1, -0.34), Vector3(24, 0, -14), body, 0.2)
	add("bun", ball(0.17), Color(0.28, 0.14, 0.34), Vector3(0, 0.34, -0.1), Vector3.ZERO, parts["head"])
	add("pin", box(Vector3(0.5, 0.05, 0.05)), GOLD, Vector3(0, 0.36, -0.08), Vector3(0, 0, 16), parts["head"], 0.6)
	add("veil", box(Vector3(0.38, 0.16, 0.05)), Color(1.0, 0.8, 0.9), Vector3(0, -0.14, 0.26), Vector3.ZERO, parts["head"])
	for side: Array in [["l", -1.0], ["r", 1.0]]:
		for i in 10:
			var a := i * TAU / 10.0
			add("disc%s%d" % [side[0], i], box(Vector3(0.09, 0.2, 0.11)), Color(1.0, 0.88, 0.4), Vector3(0.12 * side[1], -0.54 + cos(a) * 0.34, 0.1 + sin(a) * 0.34), Vector3(rad_to_deg(a) + 90.0, 0, 0), parts["arm_" + side[0]], 1.0)


## 거울 신도: 얼굴을 가린 큰 거울
func make_mirror() -> void:
	var robe := Color(0.34, 0.42, 0.66)
	var body := add("body", tube(0.46, 0.24, 1.1), robe, Vector3(0, 0.62, 0))
	add("hem", tube(0.48, 0.45, 0.1), Color(0.85, 0.92, 1.0), Vector3(0, -0.5, 0), Vector3.ZERO, body, 0.4)
	add("shoulder", tube(0.42, 0.22, 0.28), robe.lightened(0.16), Vector3(0, 0.48, 0), Vector3.ZERO, body)
	var head := add("head", ball(0.27, 1.9), robe.darkened(0.3), Vector3(0, 0.78, 0), Vector3.ZERO, body)
	add("hood", ball(0.35, 1.8), robe.lightened(0.05), Vector3(0, 0.06, -0.08), Vector3.ZERO, head)
	add("frame", tube(0.38, 0.38, 0.08), GOLD, Vector3(0, 0.02, 0.3), Vector3(90, 0, 0), head, 0.5)
	add("glass", tube(0.31, 0.31, 0.1), Color(0.82, 0.96, 1.0), Vector3(0, 0.02, 0.31), Vector3(90, 0, 0), head, 1.1)
	add("shine", box(Vector3(0.09, 0.4, 0.03)), Color(1.0, 1.0, 1.0), Vector3(-0.06, 0.04, 0.37), Vector3(0, 0, -34), head, 1.8)
	for side: Array in [["l", -1.0], ["r", 1.0]]:
		var arm := limb("arm_" + side[0], Vector3(0.2, 0.56, 0.24), robe.lightened(0.12), Vector3(0.38 * side[1], 0.42, 0), body)
		add("shard_" + side[0], box(Vector3(0.12, 0.1, 0.8)), Color(0.86, 0.97, 1.0), Vector3(0, -0.58, 0.36), Vector3(0, 0, 45), arm, 1.0)


## 꺼지지 않는 별불: 불꽃 갈기를 두른 별
func make_starfire() -> void:
	var fire := Color(1.0, 0.56, 0.24)
	var body := add("body", ball(0.38), Color(1.0, 0.86, 0.5), Vector3(0, 0.9, 0), Vector3.ZERO, null, 0.8)
	for i in 8:
		var a := i * TAU / 8.0
		add("mane%d" % i, tube(0.17, 0.02, 0.56), fire if i % 2 == 0 else fire.lightened(0.25), Vector3(sin(a) * 0.4, cos(a) * 0.4, -0.1), Vector3(0, 0, -rad_to_deg(a)), body, 0.9)
	add("tail", tube(0.02, 0.2, 0.6), fire.darkened(0.1), Vector3(0, -0.42, -0.36), Vector3(50, 0, 0), body, 0.6)
	for side: float in [-1.0, 1.0]:
		add("eye%d" % int(side), box(Vector3(0.1, 0.16, 0.05)), Color(0.4, 0.1, 0.16), Vector3(0.14 * side, 0.04, 0.35), Vector3.ZERO, body)
		add("paw%d" % int(side), ball(0.13), fire.lightened(0.3), Vector3(0.34 * side, -0.4, 0.14), Vector3.ZERO, body, 0.8)


## 별씨앗: 금이 간 껍데기 속의 불씨
func make_seed() -> void:
	var body := add("body", ball(0.3, 2.3), Color(0.42, 0.28, 0.4), Vector3(0, 0.36, 0))
	for i in 4:
		var a := i * TAU / 4.0 + 0.4
		add("crack%d" % i, box(Vector3(0.08, 0.5, 0.08)), Color(1.0, 0.75, 0.3), Vector3(sin(a) * 0.27, 0.02, cos(a) * 0.27), Vector3(0, 0, 14 * (1 if i % 2 == 0 else -1)), body, 2.2)
	add("tip", tube(0.12, 0.01, 0.3), Color(1.0, 0.7, 0.3), Vector3(0, 0.42, 0), Vector3.ZERO, body, 1.8)
	for i in 6:
		var a := i * TAU / 6.0
		add("ash%d" % i, box(Vector3(0.18, 0.08, 0.12)), Color(0.5, 0.36, 0.4), Vector3(sin(a) * 0.42, 0.04, cos(a) * 0.42), Vector3(0, rad_to_deg(a), 0))


## 광선 위성: 떠 있는 렌즈와 두 날개판
func make_satellite() -> void:
	var blue := Color(0.3, 0.48, 0.95)
	var body := add("body", tube(0.34, 0.34, 0.6), Color(0.84, 0.88, 0.98), Vector3(0, 1.2, 0))
	add("cap", tube(0.36, 0.16, 0.24), blue, Vector3(0, 0.42, 0), Vector3.ZERO, body)
	add("base", tube(0.12, 0.36, 0.26), blue, Vector3(0, -0.42, 0), Vector3.ZERO, body)
	add("lens", ball(0.2), Color(0.5, 0.95, 1.0), Vector3(0, 0, 0.28), Vector3.ZERO, body, 2.2)
	for side: float in [-1.0, 1.0]:
		add("arm%d" % int(side), box(Vector3(0.3, 0.07, 0.07)), STEEL, Vector3(0.46 * side, 0.06, 0), Vector3.ZERO, body)
		for i in 2:
			add("panel%d%d" % [int(side), i], box(Vector3(0.3, 0.52, 0.06)), blue.darkened(0.2 * i), Vector3((0.72 + 0.34 * i) * side, 0.06, 0), Vector3(-16, 0, 0), body, 0.25)
	_hoop(body, 0.5, -0.12, Color(0.5, 0.9, 1.0), 10, 1.4)


# --- 무툴루스의 적 ---

const BARK := Color(0.45, 0.32, 0.21)
const MOSS := Color(0.36, 0.62, 0.26)


## 뿔토끼: 긴 귀 사이로 뿔 하나
func make_hornhare() -> void:
	var fur := Color(0.78, 0.6, 0.44)
	for side: Array in [["l", -1.0], ["r", 1.0]]:
		limb("leg_" + side[0], Vector3(0.12, 0.26, 0.14), fur.darkened(0.25), Vector3(0.14 * side[1], 0.26, 0.16))
		limb("back_" + side[0], Vector3(0.16, 0.3, 0.3), fur.darkened(0.15), Vector3(0.18 * side[1], 0.3, -0.18))
	var body := add("body", ball(0.3, 1.7), fur, Vector3(0, 0.42, -0.04))
	add("chest", ball(0.2), Color(1.0, 0.92, 0.8), Vector3(0, -0.04, 0.18), Vector3.ZERO, body)
	add("tail", ball(0.11), Color(1.0, 0.95, 0.86), Vector3(0, 0.05, -0.32), Vector3.ZERO, body)
	var head := add("head", ball(0.22), fur.lightened(0.08), Vector3(0, 0.22, 0.26), Vector3.ZERO, body)
	add("horn", tube(0.07, 0.01, 0.56), Color(1.0, 0.95, 0.78), Vector3(0, 0.26, 0.2), Vector3(38, 0, 0), head, 0.3)
	for side: float in [-1.0, 1.0]:
		add("ear%d" % int(side), box(Vector3(0.1, 0.46, 0.06)), fur.darkened(0.1), Vector3(0.12 * side, 0.34, -0.08), Vector3(-18, 0, -14 * side), head)
		add("eye%d" % int(side), box(Vector3(0.05, 0.08, 0.06)), Color(0.9, 0.2, 0.25), Vector3(0.15 * side, 0.03, 0.15), Vector3.ZERO, head, 1.0)


## 자귀뿌리: 잎을 이고 걷는 뿌리. 목에 소리낭이 부풀어 있다
func make_mandrake() -> void:
	var skin := Color(0.86, 0.68, 0.44)
	for side: Array in [["l", -1.0], ["r", 1.0]]:
		limb("leg_" + side[0], Vector3(0.15, 0.36, 0.15), skin.darkened(0.25), Vector3(0.15 * side[1], 0.36, 0))
	var body := add("body", ball(0.36, 2.3), skin, Vector3(0, 0.72, 0))
	for i in 3:
		add("wrinkle%d" % i, tube(0.35 - i * 0.02, 0.35 - i * 0.02, 0.04), skin.darkened(0.28), Vector3(0, -0.2 + i * 0.13, 0), Vector3.ZERO, body)
	add("pouch", ball(0.2), Color(1.0, 0.55, 0.66), Vector3(0, -0.02, 0.28), Vector3.ZERO, body, 0.7)
	add("mouth", box(Vector3(0.2, 0.14, 0.05)), Color(0.25, 0.1, 0.12), Vector3(0, 0.16, 0.32), Vector3.ZERO, body)
	for side: Array in [["l", -1.0], ["r", 1.0]]:
		add("eye_" + side[0], box(Vector3(0.09, 0.05, 0.05)), Color(0.2, 0.12, 0.1), Vector3(0.12 * side[1], 0.28, 0.28), Vector3(0, 0, 18 * side[1]), body)
		limb("arm_" + side[0], Vector3(0.11, 0.42, 0.11), skin.darkened(0.12), Vector3(0.36 * side[1], 0.12, 0), body)
	for i in 6:
		var a := i * TAU / 6.0
		add("leaf%d" % i, box(Vector3(0.18, 0.05, 0.6)), MOSS.lightened(0.08 * (i % 2)), Vector3(sin(a) * 0.2, 0.52, cos(a) * 0.2), Vector3(-34, rad_to_deg(a), 0), body)
	add("bud", ball(0.12), Color(0.98, 0.45, 0.62), Vector3(0, 0.62, 0), Vector3.ZERO, body, 0.6)


## 야테베오: 사람을 잡아먹는 나무. 이빨 달린 꽃잎과 늘어진 덩굴
func make_yateveo() -> void:
	for i in 8:
		var a := i * TAU / 8.0
		add("root%d" % i, box(Vector3(0.2, 0.18, 0.8)), BARK.darkened(0.12 * (i % 2)), Vector3(sin(a) * 0.62, 0.1, cos(a) * 0.62), Vector3(12, rad_to_deg(a), 0))
	var body := add("body", tube(0.52, 0.36, 1.2), BARK, Vector3(0, 0.64, 0))
	add("moss", tube(0.5, 0.44, 0.2), MOSS.darkened(0.2), Vector3(0, -0.2, 0), Vector3.ZERO, body)
	var head := add("head", ball(0.5, 1.5), Color(0.62, 0.18, 0.3), Vector3(0, 0.86, 0.1), Vector3(24, 0, 0), body)
	add("maw", ball(0.36, 1.3), Color(0.24, 0.05, 0.12), Vector3(0, 0.14, 0.18), Vector3.ZERO, head)
	for i in 8:
		var a := i * TAU / 8.0
		add("tooth%d" % i, tube(0.07, 0.01, 0.34), Color(1.0, 0.96, 0.82), Vector3(sin(a) * 0.42, 0.34, cos(a) * 0.4 + 0.1), Vector3(cos(a) * 16.0, 0, -sin(a) * 16.0), head)
	for i in 5:
		var a := i * TAU / 5.0 + 0.3
		add("petal%d" % i, box(Vector3(0.42, 0.07, 0.62)), Color(0.86, 0.3, 0.42).lightened(0.06 * i), Vector3(sin(a) * 0.62, -0.02, cos(a) * 0.62), Vector3(-24, rad_to_deg(a), 0), head)
	for side: Array in [["l", -1.0], ["r", 1.0]]:
		var arm := limb("arm_" + side[0], Vector3(0.14, 0.8, 0.14), MOSS.darkened(0.1), Vector3(0.52 * side[1], 0.44, 0.1), body)
		add("hook_" + side[0], tube(0.1, 0.01, 0.34), Color(1.0, 0.9, 0.6), Vector3(0, -0.86, 0.08), Vector3(120, 0, 0), arm)


## 코카트리스: 닭의 머리와 뱀의 꼬리
func make_cockatrice() -> void:
	var plume := Color(0.62, 0.68, 0.32)
	for side: Array in [["l", -1.0], ["r", 1.0]]:
		limb("leg_" + side[0], Vector3(0.1, 0.5, 0.12), Color(0.95, 0.72, 0.25), Vector3(0.18 * side[1], 0.5, 0))
		add("claw_" + side[0], box(Vector3(0.22, 0.07, 0.3)), Color(0.95, 0.72, 0.25), Vector3(0, -0.48, 0.07), Vector3.ZERO, parts["leg_" + side[0]])
	var body := add("body", ball(0.42, 1.8), plume, Vector3(0, 0.82, -0.04))
	add("breast", ball(0.3), Color(0.96, 0.82, 0.5), Vector3(0, -0.04, 0.22), Vector3.ZERO, body)
	var neck := add("neck", tube(0.2, 0.15, 0.5), plume.lightened(0.1), Vector3(0, 0.44, 0.24), Vector3(16, 0, 0), body)
	var head := add("head", ball(0.22), plume.lightened(0.16), Vector3(0, 0.36, 0.03), Vector3.ZERO, neck)
	add("beak", tube(0.1, 0.01, 0.32), Color(1.0, 0.76, 0.2), Vector3(0, -0.02, 0.3), Vector3(90, 0, 0), head)
	add("wattle", box(Vector3(0.08, 0.2, 0.1)), Color(0.95, 0.2, 0.22), Vector3(0, -0.2, 0.2), Vector3.ZERO, head)
	for i in 3:
		add("comb%d" % i, box(Vector3(0.07, 0.2 - 0.03 * absi(i - 1), 0.12)), Color(0.95, 0.2, 0.22), Vector3(0, 0.25, 0.12 - i * 0.13), Vector3.ZERO, head)
	for side: Array in [["l", -1.0], ["r", 1.0]]:
		add("eye_" + side[0], box(Vector3(0.05, 0.1, 0.1)), Color(1.0, 0.95, 0.3), Vector3(0.19 * side[1], 0.04, 0.1), Vector3.ZERO, head, 2.4)
		var wing := add("wing_" + side[0], box(Vector3(0.6, 0.08, 0.5)), plume.darkened(0.18), Vector3(0.52 * side[1], 0.12, -0.04), Vector3(0, 0, 14 * side[1]), body)
		add("tip_" + side[0], box(Vector3(0.36, 0.07, 0.36)), Color(0.36, 0.5, 0.42), Vector3(0.42 * side[1], -0.03, -0.08), Vector3(0, 14 * side[1], 0), wing)
	for i in 4:
		add("snake%d" % i, ball(0.16 - 0.02 * i), Color(0.3, 0.58, 0.4), Vector3(sin(i * 1.4) * 0.14, -0.1 + i * 0.1, -0.44 - i * 0.2), Vector3.ZERO, body)
	add("snake_head", box(Vector3(0.18, 0.12, 0.2)), Color(0.36, 0.7, 0.46), Vector3(0.06, 0.34, -1.12), Vector3.ZERO, body)


## 제국 심문관: 흰 옷과 붉은 띠, 높은 두건과 횃불
func make_inquisitor() -> void:
	var white := Color(0.92, 0.88, 0.8)
	var red := Color(0.76, 0.16, 0.2)
	var body := _fighter(white, red, white.darkened(0.12))
	add("robe", tube(0.42, 0.27, 0.56), white.darkened(0.06), Vector3(0, -0.42, 0), Vector3.ZERO, body)
	add("sash", box(Vector3(0.16, 0.9, 0.07)), red, Vector3(0, -0.2, 0.36), Vector3(-8, 0, 0), body)
	add("cape", box(Vector3(0.8, 0.9, 0.07)), red.darkened(0.15), Vector3(0, -0.06, -0.32), Vector3(7, 0, 0), body)
	add("mitre", tube(0.3, 0.12, 0.52), white, Vector3(0, 0.38, -0.02), Vector3.ZERO, parts["head"])
	add("mitre_mark", box(Vector3(0.1, 0.3, 0.05)), GOLD, Vector3(0, 0.36, 0.23), Vector3(-18, 0, 0), parts["head"], 0.7)
	add("torch", box(Vector3(0.08, 0.08, 0.8)), BARK, Vector3(0, -0.52, 0.3), Vector3.ZERO, parts["arm_r"])
	add("fire", ball(0.17, 2.4), Color(1.0, 0.6, 0.2), Vector3(0, -0.46, 0.76), Vector3(60, 0, 0), parts["arm_r"], 2.4)
	add("core", ball(0.09, 2.2), Color(1.0, 0.92, 0.5), Vector3(0, -0.42, 0.78), Vector3(60, 0, 0), parts["arm_r"], 3.0)


## 그리폰: 독수리의 머리와 날개, 사자의 몸
func make_griffin() -> void:
	var gold := Color(0.82, 0.62, 0.36)
	var white := Color(0.97, 0.94, 0.86)
	for side: Array in [["l", -1.0], ["r", 1.0]]:
		limb("leg_" + side[0], Vector3(0.18, 0.62, 0.2), Color(0.95, 0.76, 0.3), Vector3(0.28 * side[1], 0.64, 0.44))
		limb("back_" + side[0], Vector3(0.22, 0.62, 0.3), gold.darkened(0.12), Vector3(0.28 * side[1], 0.64, -0.46))
	var body := add("body", ball(0.46, 1.8), gold, Vector3(0, 0.9, -0.16))
	add("chest", ball(0.42, 1.9), white.darkened(0.08), Vector3(0, 0.1, 0.4), Vector3.ZERO, body)
	add("rump", ball(0.38, 1.8), gold.darkened(0.06), Vector3(0, 0.0, -0.4), Vector3.ZERO, body)
	var head := add("head", ball(0.3), white, Vector3(0, 0.56, 0.68), Vector3.ZERO, body)
	add("beak", tube(0.14, 0.02, 0.36), Color(1.0, 0.74, 0.2), Vector3(0, -0.04, 0.36), Vector3(100, 0, 0), head)
	for side: Array in [["l", -1.0], ["r", 1.0]]:
		add("eye_" + side[0], box(Vector3(0.06, 0.09, 0.1)), Color(1.0, 0.5, 0.15), Vector3(0.25 * side[1], 0.06, 0.14), Vector3.ZERO, head, 1.6)
		add("tuft_" + side[0], box(Vector3(0.08, 0.3, 0.1)), white.darkened(0.12), Vector3(0.18 * side[1], 0.3, -0.12), Vector3(-26, 0, -14 * side[1]), head)
		var wing := add("wing_" + side[0], box(Vector3(1.0, 0.1, 0.72)), white.darkened(0.06), Vector3(0.84 * side[1], 0.42, 0.0), Vector3(0, 0, 14 * side[1]), body)
		add("tip_" + side[0], box(Vector3(0.7, 0.08, 0.5)), gold.darkened(0.25), Vector3(0.76 * side[1], -0.04, -0.12), Vector3(0, 16 * side[1], 0), wing)
		add("wrist_" + side[0], box(Vector3(0.95, 0.13, 0.16)), gold, Vector3(0, 0.02, 0.34), Vector3.ZERO, wing)
	add("tail", box(Vector3(0.09, 0.09, 0.8)), gold, Vector3(0, 0.14, -0.96), Vector3(26, 0, 0), body)
	add("tail_end", ball(0.15), BARK, Vector3(0, 0.34, -1.34), Vector3.ZERO, body)


## 파수목의 묘목: 잎 사이로 눈을 뜬 어린나무
func make_sapling() -> void:
	for i in 5:
		var a := i * TAU / 5.0
		add("root%d" % i, box(Vector3(0.12, 0.1, 0.42)), BARK, Vector3(sin(a) * 0.28, 0.06, cos(a) * 0.28), Vector3(10, rad_to_deg(a), 0))
	var body := add("body", tube(0.2, 0.14, 0.66), BARK.lightened(0.08), Vector3(0, 0.38, 0))
	for i in 6:
		var a := i * TAU / 6.0
		add("leaf%d" % i, box(Vector3(0.36, 0.1, 0.5)), Color(0.5, 0.9, 0.4).darkened(0.12 * (i % 2)), Vector3(sin(a) * 0.3, 0.44 + 0.1 * (i % 2), cos(a) * 0.3), Vector3(-26, rad_to_deg(a), 0), body)
	add("top", ball(0.26), Color(0.62, 1.0, 0.46), Vector3(0, 0.62, 0), Vector3.ZERO, body, 0.5)
	for side: float in [-1.0, 1.0]:
		add("eye%d" % int(side), box(Vector3(0.05, 0.09, 0.04)), Color(1.0, 1.0, 0.7), Vector3(0.07 * side, 0.08, 0.17), Vector3.ZERO, body, 2.0)


## 파수목: 이끼 수염을 늘어뜨린 거대한 나무
func make_treant() -> void:
	for side: Array in [["l", -1.0], ["r", 1.0]]:
		limb("leg_" + side[0], Vector3(0.62, 1.0, 0.7), BARK.darkened(0.15), Vector3(0.52 * side[1], 1.0, 0))
		for i in 3:
			add("toe_%s%d" % [side[0], i], box(Vector3(0.2, 0.2, 0.5)), BARK.darkened(0.25), Vector3((i - 1) * 0.24, -0.9, 0.38), Vector3(8, (i - 1) * 20.0, 0), parts["leg_" + side[0]])
	var body := add("body", tube(0.92, 0.72, 1.9), BARK, Vector3(0, 1.8, 0))
	for i in 7:
		var a := i * TAU / 7.0
		add("ridge%d" % i, box(Vector3(0.2, 1.8, 0.16)), BARK.darkened(0.22 if i % 2 == 0 else 0.08), Vector3(sin(a) * 0.84, 0, cos(a) * 0.84), Vector3(0, rad_to_deg(a), 0), body)
	add("hollow", box(Vector3(0.7, 0.26, 0.14)), Color(0.12, 0.07, 0.06), Vector3(0, 0.2, 0.8), Vector3.ZERO, body)
	for side: float in [-1.0, 1.0]:
		add("eye%d" % int(side), box(Vector3(0.24, 0.15, 0.1)), Color(1.0, 0.82, 0.3), Vector3(0.32 * side, 0.6, 0.8), Vector3(0, 0, -14 * side), body, 2.4)
		add("brow%d" % int(side), box(Vector3(0.42, 0.14, 0.24)), BARK.darkened(0.3), Vector3(0.32 * side, 0.76, 0.8), Vector3(0, 0, -16 * side), body)
	for i in 5:
		add("beard%d" % i, box(Vector3(0.16, 0.9 - 0.14 * absi(i - 2), 0.12)), MOSS.darkened(0.08 * (i % 2)), Vector3((i - 2) * 0.19, -0.3, 0.86), Vector3(-6, 0, 0), body)
	for i in 9:
		var a := i * TAU / 9.0
		add("crown%d" % i, ball(0.62), [MOSS, MOSS.darkened(0.2), MOSS.lightened(0.12)][i % 3], Vector3(sin(a) * 0.9, 1.35 + 0.24 * (i % 2), cos(a) * 0.8 - 0.1), Vector3.ZERO, body)
	add("crown_top", ball(0.95, 1.5), MOSS.lightened(0.06), Vector3(0, 1.85, -0.1), Vector3.ZERO, body)
	for i in 5:
		add("berry%d" % i, ball(0.12), Color(1.0, 0.5, 0.35), Vector3(sin(i * 1.9) * 1.15, 1.5 + 0.2 * (i % 2), cos(i * 1.9) * 1.0), Vector3.ZERO, body, 1.0)
	for side: Array in [["l", -1.0], ["r", 1.0]]:
		add("branch_" + side[0], tube(0.16, 0.05, 1.1), BARK.darkened(0.1), Vector3(0.9 * side[1], 1.7, -0.3), Vector3(0, 0, -42 * side[1]), body)
		var arm := limb("arm_" + side[0], Vector3(0.42, 1.5, 0.46), BARK.lightened(0.05), Vector3(1.08 * side[1], 0.66, 0.05), body)
		add("sleeve_" + side[0], box(Vector3(0.54, 0.34, 0.58)), MOSS.darkened(0.12), Vector3(0, -0.2, 0), Vector3.ZERO, arm)
		add("fist_" + side[0], ball(0.42), BARK.darkened(0.12), Vector3(0, -1.6, 0.05), Vector3.ZERO, arm)
		for i in 3:
			add("finger_%s%d" % [side[0], i], tube(0.1, 0.02, 0.5), BARK.darkened(0.3), Vector3((i - 1) * 0.22, -1.96, 0.16), Vector3(160, 0, 0), arm)


## 대심문관: 금빛 고리를 등에 진 흰 옷의 사제. 낙인 지팡이를 든다
func make_grand_inquisitor() -> void:
	var white := Color(0.98, 0.94, 0.84)
	var red := Color(0.72, 0.12, 0.18)
	var body := add("body", tube(0.66, 0.36, 1.5), white, Vector3(0, 0.95, 0))
	add("hem", tube(0.7, 0.66, 0.14), GOLD, Vector3(0, -0.7, 0), Vector3.ZERO, body, 0.5)
	add("front", box(Vector3(0.34, 1.4, 0.08)), red, Vector3(0, -0.04, 0.52), Vector3(-11, 0, 0), body)
	add("front_mark", box(Vector3(0.12, 0.5, 0.05)), GOLD, Vector3(0, 0.06, 0.56), Vector3(-11, 0, 0), body, 0.9)
	add("cape", box(Vector3(1.4, 1.6, 0.1)), red.darkened(0.12), Vector3(0, -0.02, -0.56), Vector3(9, 0, 0), body)
	add("shoulder", tube(0.66, 0.32, 0.36), GOLD, Vector3(0, 0.7, 0), Vector3.ZERO, body, 0.4)
	var head := add("head", ball(0.32, 1.95), SKIN.darkened(0.06), Vector3(0, 1.1, 0.04), Vector3.ZERO, body)
	add("mask", box(Vector3(0.46, 0.34, 0.12)), GOLD, Vector3(0, -0.02, 0.26), Vector3.ZERO, head, 0.5)
	add("mitre", tube(0.4, 0.14, 0.86), white, Vector3(0, 0.56, -0.02), Vector3.ZERO, head)
	add("mitre_band", tube(0.42, 0.39, 0.13), red, Vector3(0, 0.2, -0.02), Vector3.ZERO, head)
	add("mitre_mark", box(Vector3(0.12, 0.5, 0.06)), GOLD, Vector3(0, 0.56, 0.28), Vector3(-17, 0, 0), head, 1.0)
	for side: Array in [["l", -1.0], ["r", 1.0]]:
		add("eye_" + side[0], box(Vector3(0.1, 0.05, 0.05)), Color(1.0, 0.35, 0.2), Vector3(0.12 * side[1], 0.02, 0.33), Vector3.ZERO, head, 2.6)
		var arm := limb("arm_" + side[0], Vector3(0.28, 0.86, 0.34), white.darkened(0.08), Vector3(0.58 * side[1], 0.66, 0.02), body)
		add("cuff_" + side[0], box(Vector3(0.38, 0.16, 0.42)), red, Vector3(0, -0.74, 0), Vector3.ZERO, arm)
	add("staff", box(Vector3(0.1, 2.6, 0.1)), GOLD.darkened(0.15), Vector3(0.08, -0.5, 0.26), Vector3.ZERO, parts["arm_r"])
	add("brand", box(Vector3(0.5, 0.12, 0.12)), Color(1.0, 0.55, 0.2), Vector3(0.08, 0.7, 0.26), Vector3.ZERO, parts["arm_r"], 2.2)
	add("brand_up", box(Vector3(0.12, 0.62, 0.12)), Color(1.0, 0.55, 0.2), Vector3(0.08, 0.82, 0.26), Vector3.ZERO, parts["arm_r"], 2.2)
	for i in 16:
		var a := i * TAU / 16.0
		add("ring%d" % i, box(Vector3(0.36, 0.1 if i % 2 else 0.36, 0.08)), Color(1.0, 0.8, 0.32), Vector3(sin(a) * 0.95, 1.1 + cos(a) * 0.95, -0.5), Vector3(0, 0, -rad_to_deg(a)), body, 1.5)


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
	for side: Array in [["l", -1.0], ["r", 1.0]]:
		if parts.has("tip_" + side[0]):
			parts["wing_" + side[0]].rotation_degrees.z = (14.0 + swing * 34.0) * side[1]
	if parts.has("saw"):
		parts["saw"].rotation_degrees = Vector3(n * 22.0 + (20.0 if action == "strike" else 0.0), 0, 90)
	for side: Array in [["l", -legs], ["r", legs]]:
		if parts.has("back_" + side[0]):
			parts["back_" + side[0]].rotation_degrees.x = side[1]
	for i in 6:
		if parts.has("foot%d" % i):
			var side := -1.0 if i < 3 else 1.0
			parts["foot%d" % i].rotation_degrees.y = (i % 3 - 1) * -22.0 * side + (swing * 20.0 * (1.0 if i % 2 == 0 else -1.0) if action == "run" else 0.0)
