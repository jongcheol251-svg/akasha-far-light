class_name FineLisha
extends FineHero
## 리샤. 옷과 색의 기준: studio/art/inbox/B1/lisha_sheet.png, 얼굴과 방패의 기준: studio/art/portraits/lisha/neutral.png
## 남길 특징 다섯: 긴 붉은 머리와 더듬이 머리, 가슴의 흰 십자, 붉은 줄과 흰 꽃잎의 방패, 흰 옷단의 남색 코트, 붉은 눈과 뺨의 반창고

func _palette() -> void:
	colors.resize(32)
	var list := {1: "1a1636", 2: "f47f78", 3: "d8485b", 4: "a02c4c", 5: "6b1c3b", 6: "64598e", 7: "483e6b", 8: "302a4e", 9: "f7f2fb", 10: "b9b0cd",
		11: "ff2e55", 12: "ffe3d4", 13: "eeae9b", 14: "a7a1bf", 15: "6d6685", 16: "b27052", 17: "70403e"}
	for id: int in list:
		colors[id] = Color.html(list[id])
	tones = {"hair": [2, 3, 4], "hair_in": [3, 4, 5], "lock": [2, 3, 3], "coat": [6, 7, 8], "dark": [7, 8, 8], "lining": [4, 5, 5], "white": [9, 9, 10], "red": [11, 11, 11], "pure": [9, 9, 9],
		"skin": [12, 12, 13], "steel": [9, 14, 15], "edge": [14, 14, 15], "leather": [16, 16, 17], "blade": [9, 9, 14], "back": [9, 14, 14]}
	deeper = {2: 4, 3: 4, 4: 5, 6: 8, 7: 8, 8: 1, 9: 14, 10: 15, 12: 13, 13: 17, 14: 15, 15: 8, 16: 17, 17: 5}
	weights = {9: 1.7, 11: 2.1, 14: 1.25, 16: 1.2}


func _dress(shield: Variant) -> void:
	for side: Array in [["r", -1.0], ["l", 1.0]]:
		_leg(side[0], side[1])
	_skirt(joints["hip"])
	_torso(joints["body"])
	for side: Array in [["r", -1.0], ["l", 1.0]]:
		_arm(side[0], side[1], bool(shield))
	_head(joints["head"])


func _leg(side: String, _way: float) -> void:
	part()
	var leg: Node3D = joints["leg_" + side]
	put(loft([[Vector3(0, 0.02, 0), Vector2(0.095, 0.105)], [Vector3(0, -0.14, 0), Vector2(0.09, 0.095)], [Vector3(0, -0.28, 0), Vector2(0.072, 0.08)]]), "dark", leg)
	var shin: Node3D = joints["shin_" + side]
	put(loft([[Vector3(0, 0.02, 0), Vector2(0.075, 0.08)], [Vector3(0, -0.1, 0), Vector2(0.08, 0.085)], [Vector3(0, -0.2, 0), Vector2(0.066, 0.075)]]), "coat", shin)
	put(plate(PackedVector2Array([Vector2(0, 0.075), Vector2(0.06, 0.02), Vector2(0, -0.07), Vector2(-0.06, 0.02)]), 0.03, 0.03, 0.03), "steel", shin, Vector3(0, 0, 0.085))
	put(loft([[Vector3(0, 0.022, 0), Vector2(0.082, 0.09)], [Vector3(0, -0.022, 0), Vector2(0.082, 0.09)]]), "edge", shin, Vector3(0, -0.16, 0))
	# 부츠: 발등이 앞으로 나온다
	put(loft([[Vector3(0, 0, 0.0), Vector2(0.07, 0.08)], [Vector3(0, -0.06, 0.035), Vector2(0.078, 0.12)], [Vector3(0, -0.1, 0.045), Vector2(0.085, 0.14)], [Vector3(0, -0.105, 0.045), Vector2(0.01, 0.01)]]), "coat", shin, Vector3(0, -0.18, 0))
	put(ball(Vector3(0.018, 0.03, 0.06)), "red", shin, Vector3(0, -0.225, 0.13))


func _skirt(hip: Node3D) -> void:
	var top := Vector2(0.165, 0.15)
	var low := Vector2(0.33, 0.3)
	var high := 0.4
	for side: Array in [["r", -1.0], ["l", 1.0]]:
		var way: float = side[1]
		for back in [false, true]:
			part()
			var panel: Node3D = joints["skirt_%s%s" % ["b" if back else "f", side[0]]]
			var from := Vector2(88, 88) if back else Vector2(12, 22)
			var to := Vector2(178, 174) if back else Vector2(92, 92)
			put(gore(Vector2(from.x, to.x) * way, Vector2(from.y, to.y) * way, top, low, high), "coat", panel)
			put(gore(Vector2(from.x, to.x) * way, Vector2(from.y, to.y) * way, top, low, high, Vector2(0, 1), -0.014), "lining", panel)
			put(gore(Vector2(from.x, to.x) * way, Vector2(from.y, to.y) * way, top, low, high, Vector2(0.915, 1.0), 0.01), "white", panel)
			if not back:
				put(gore(Vector2(12, 22) * way, Vector2(22, 30) * way, top, low, high, Vector2(0, 1), 0.01), "white", panel)
				put(rope(PackedVector3Array([cone(58 * way, 0.42, top, low, high, 0.012), cone(60 * way, 0.68, top, low, high, 0.012), cone(82 * way, 0.86, top, low, high, 0.012)]), PackedFloat32Array([0.017, 0.017, 0.017])), "red", panel)
			else:
				put(rope(PackedVector3Array([cone(140 * way, 0.45, top, low, high, 0.012), cone(140 * way, 0.68, top, low, high, 0.012), cone(116 * way, 0.86, top, low, high, 0.012)]), PackedFloat32Array([0.017, 0.017, 0.017])), "red", panel)
	part()
	put(loft([[Vector3(0, 0.035, 0), Vector2(0.172, 0.155)], [Vector3(0, -0.03, 0), Vector2(0.18, 0.163)]]), "leather", hip, Vector3(0, 0.06, 0))
	put(FineDoll.plate(PackedVector2Array([Vector2(-0.04, -0.035), Vector2(0.04, -0.035), Vector2(0.04, 0.035), Vector2(-0.04, 0.035)]), 0.03), "steel", hip, Vector3(0, 0.06, 0.17))


func _torso(body: Node3D) -> void:
	part()
	put(loft([[Vector3(0, 0.04, 0), Vector2(0.16, 0.145)], [Vector3(0, 0.16, 0), Vector2(0.175, 0.155)], [Vector3(0, 0.28, 0), Vector2(0.2, 0.16)], [Vector3(0, 0.36, 0), Vector2(0.19, 0.14)], [Vector3(0, 0.42, 0), Vector2(0.1, 0.1)]]), "coat", body)
	# 비스듬한 가죽 띠와 붉은 보석: 오른쪽 어깨에서 왼쪽 허리로
	put(rope(PackedVector3Array([Vector3(-0.15, 0.37, 0.09), Vector3(-0.12, 0.27, 0.155), Vector3(0.0, 0.12, 0.172), Vector3(0.14, 0.05, 0.12)]), PackedFloat32Array([0.034, 0.036, 0.036, 0.034]), 0.5), "leather", body)
	put(plate(PackedVector2Array([Vector2(0, 0.05), Vector2(0.045, 0), Vector2(0, -0.05), Vector2(-0.045, 0)]), 0.03, 0.02, 0.02), "red", body, Vector3(-0.12, 0.24, 0.175), Vector3(-10, -20, 0))
	# 가슴의 흰 십자: 어두운 마름모 위에
	put(plate(PackedVector2Array([Vector2(0, 0.15), Vector2(0.15, 0), Vector2(0, -0.15), Vector2(-0.15, 0)]), 0.02), "dark", body, Vector3(0.02, 0.29, 0.155), Vector3(-14, 0, 0), -0.6)
	put(line(PackedVector2Array([Vector2(0, 0.09), Vector2(0, -0.11)]), 0.05), "pure", body, Vector3(0.02, 0.29, 0.176), Vector3(-14, 0, 0))
	put(line(PackedVector2Array([Vector2(-0.075, 0.02), Vector2(0.075, 0.02)]), 0.05), "pure", body, Vector3(0.02, 0.29, 0.176), Vector3(-14, 0, 0))
	part()
	put(loft([[Vector3(0, 0.36, 0), Vector2(0.12, 0.115)], [Vector3(0, 0.46, 0.0), Vector2(0.135, 0.13)]], 24, 336), "coat", body)
	put(loft([[Vector3(0, 0.445, 0), Vector2(0.138, 0.133)], [Vector3(0, 0.475, 0), Vector2(0.142, 0.137)]], 24, 336), "white", body)
	put(loft([[Vector3(0, 0.36, 0), Vector2(0.09, 0.09)], [Vector3(0, 0.5, 0), Vector2(0.085, 0.085)]]), "white", body)


func _arm(side: String, _way: float, shield: bool) -> void:
	part()
	var arm: Node3D = joints["arm_" + side]
	put(loft([[Vector3(0, 0.04, 0), Vector2(0.06, 0.06)], [Vector3(0, -0.04, 0), Vector2(0.075, 0.075)], [Vector3(0, -0.18, 0), Vector2(0.062, 0.066)]]), "coat", arm)
	var fore: Node3D = joints["fore_" + side]
	put(loft([[Vector3(0, 0.02, 0), Vector2(0.066, 0.07)], [Vector3(0, -0.16, 0), Vector2(0.054, 0.056)]]), "coat", fore)
	put(loft([[Vector3(0, 0.02, 0), Vector2(0.074, 0.078)], [Vector3(0, -0.015, 0), Vector2(0.074, 0.078)]]), "edge", fore)
	put(ball(Vector3(0.056, 0.06, 0.06)), "dark", fore, Vector3(0, -0.2, 0))
	part()
	if side == "l":
		# 왼쪽 큰 견갑: 은빛 테두리에 붉은 줄
		var pad := joint("pad_l", Vector3(0.075, 0.03, 0.0), arm)
		pad.rotation_degrees = Vector3(-24, 66, 0)
		var shape := PackedVector2Array([Vector2(0, 0.13), Vector2(0.12, 0.06), Vector2(0.11, -0.09), Vector2(0, -0.16), Vector2(-0.11, -0.09), Vector2(-0.12, 0.06)])
		put(plate(shape, 0.05, 0.035, 0.02), "edge", pad)
		put(plate(_shrink(shape, 0.04), 0.02), "coat", pad, Vector3(0, 0, 0.045))
		put(line(PackedVector2Array([Vector2(0, 0.08), Vector2(0, -0.1)]), 0.036), "red", pad, Vector3(0, 0, 0.062))
	else:
		# 오른쪽 견갑: 겹친 두 장
		for i in 2:
			var pad := joint("pad_r%d" % i, Vector3(-0.05 - 0.01 * i, 0.055 - 0.085 * i, 0), arm)
			pad.rotation_degrees = Vector3(0, 0, 28 - i * 6)
			put(loft([[Vector3(0, 0.05, 0), Vector2(0.06, 0.07)], [Vector3(0, 0.0, 0), Vector2(0.11, 0.115)], [Vector3(0, -0.05, 0), Vector2(0.12, 0.125)]], 180, 360), "coat", pad)
			put(loft([[Vector3(0, -0.035, 0), Vector2(0.122, 0.127)], [Vector3(0, -0.065, 0), Vector2(0.126, 0.131)]], 180, 360), "red" if i == 0 else "edge", pad)
	if side == "r":
		_sword(joints["hand_r"])
	elif shield:
		_shield(joints["shield"])


## 은빛 장검: 가운데 붉은 줄
func _sword(hand: Node3D) -> void:
	part()
	put(rope(PackedVector3Array([Vector3(0, 0.12, 0), Vector3(0, -0.07, 0)]), PackedFloat32Array([0.026, 0.026])), "leather", hand)
	put(ball(Vector3(0.036, 0.036, 0.036)), "steel", hand, Vector3(0, 0.13, 0))
	put(rope(PackedVector3Array([Vector3(0, -0.06, -0.13), Vector3(0, -0.085, 0), Vector3(0, -0.06, 0.13)]), PackedFloat32Array([0.026, 0.036, 0.026]), 1.0), "steel", hand)
	var blade := PackedVector2Array([Vector2(-0.045, -0.09), Vector2(0.045, -0.09), Vector2(0.042, -0.74), Vector2(0, -0.86), Vector2(-0.042, -0.74)])
	put(plate(blade, 0.03, 0.02, 0.012), "blade", hand, Vector3.ZERO, Vector3(0, 90, 0))
	for face in [90, -90]:
		put(line(PackedVector2Array([Vector2(0, -0.1), Vector2(0, -0.42)]), 0.03, 0.034), "red", hand, Vector3.ZERO, Vector3(0, face, 0))


## 육각 방패: 은빛 테두리, 붉은 줄, 흰 꽃잎
func _shield(hold: Node3D) -> void:
	part()
	var shape := PackedVector2Array([Vector2(0, 0.36), Vector2(0.24, 0.22), Vector2(0.21, -0.2), Vector2(0, -0.42), Vector2(-0.21, -0.2), Vector2(-0.24, 0.22)])
	put(plate(shape, 0.05, 0.06, 0.02), "pure" if pose["shine"] else "edge", hold)
	put(plate(_shrink(shape, 0.062), 0.03), "coat", hold, Vector3(0, 0, 0.034))
	for x in [-0.11, 0.0, 0.11]:
		put(line(PackedVector2Array([Vector2(x, 0.24 - absf(x) * 0.6), Vector2(x, 0.11 if x == 0.0 else 0.03)]), 0.034), "red", hold, Vector3(0, 0, 0.056))
	# 꽃잎 셋
	for petal: Array in [[0.0, 0.02, 0.115, 0.0], [-0.1, -0.02, 0.075, 24.0], [0.1, -0.02, 0.075, -24.0]]:
		var tall: float = petal[2]
		put(plate(PackedVector2Array([Vector2(0, tall), Vector2(tall * 0.42, 0), Vector2(0, -tall * 0.8), Vector2(-tall * 0.42, 0)]), 0.01), "pure", hold, Vector3(petal[0], -0.09 + petal[1], 0.058), Vector3(0, 0, petal[3]))


func _head(head: Node3D) -> void:
	part()
	put(loft([[Vector3(0, 0.48, 0), Vector2(0.02, 0.02)], [Vector3(0, 0.42, 0), Vector2(0.17, 0.17)], [Vector3(0, 0.3, 0), Vector2(0.232, 0.225)], [Vector3(0, 0.19, 0), Vector2(0.228, 0.222)], [Vector3(0, 0.09, 0.01), Vector2(0.17, 0.185)], [Vector3(0, 0.02, 0.03), Vector2(0.07, 0.1)]]), "skin", head, Vector3.ZERO, Vector3.ZERO, 0.7)
	eyes(1, 5, 11)
	var mouth := joint("mouth", Vector3(0, 0.07, 0.21), head)
	stamps.append({"node": mouth, "least": 0.45, "deep": 0.05, "dots": [[0, 0, 13]]})
	var patch := joint("patch", Vector3(-0.125, 0.115, 0.17), head)
	patch.rotation_degrees.y = -34
	stamps.append({"node": patch, "least": 0.4, "deep": 0.05, "dots": [[0, 0, 9], [-1, 0, 9]]})
	_hair(head)


func _hair(head: Node3D) -> void:
	part()
	# 정수리와 뒤통수
	var cap: Array = []
	for i in 9:
		var b := deg_to_rad(100.0 * i / 8.0)
		cap.append([Vector3(0, cos(b) * 0.268, 0), Vector2(sin(b) * 0.272, sin(b) * 0.268)])
	put(loft(cap), "hair", head, Vector3(0, 0.25, -0.02), Vector3(-36, 0, 0), -0.12)
	for i in 9:
		part()
		var groove := PackedVector3Array()
		var fine := PackedFloat32Array()
		var yaw := 64.0 + 29.0 * i
		for k in 6:
			groove.append(_skull(yaw + sin(k * 1.1 + i) * 4.0, lerpf(24.0 + 10.0 * (i % 2), 84.0, k / 5.0), 0.274))
			fine.append(lerpf(0.012, 0.024, k / 5.0))
		put(rope(groove, fine), "hair_in", head, Vector3.ZERO, Vector3.ZERO, -0.3)
	# 앞머리: 가운데가 가장 길다
	for lock: Array in [[-58, 100, 0.058, -12], [-31, 78, 0.056, -8], [-5, 88, 0.05, 14], [25, 74, 0.056, 10], [54, 98, 0.058, 14]]:
		part()
		var path := PackedVector3Array()
		var radii := PackedFloat32Array()
		for i in 7:
			var u := i / 6.0
			path.append(_skull(lerpf(lock[0] * 0.5, lock[0] + lock[3] * u, u), lerpf(26.0, lock[1], u), 0.278))
			radii.append(lock[2] * minf(1.0, 0.7 + u) * clampf((1.0 - u) * 2.6, 0.12, 1.0))
		put(rope(path, radii, 0.45, Vector3.RIGHT.rotated(Vector3.UP, deg_to_rad(lock[0]))), "lock" if int(lock[0]) % 2 != 0 else "hair", head)
	# 더듬이 머리: 정수리에서 왼쪽으로 크게 휜다
	part()
	var loop := PackedVector3Array()
	var thin := PackedFloat32Array()
	for i in 12:
		var a := deg_to_rad(lerpf(196.0, -18.0, i / 11.0)) + sin(float(pose["wave"])) * 0.04
		loop.append(Vector3(0.15 + cos(a) * 0.15, 0.54 + sin(a) * 0.135, 0.0))
		thin.append(lerpf(0.026, 0.017, i / 11.0))
	put(rope(loop, thin), "lock", head)
	# 옆머리와 등의 긴 머리
	for side: float in [-1.0, 1.0]:
		_strand(head, _skull(66 * side, 66), Vector3(0.5 * side, -0.4, 0.5), 0.5, 0.05, "hair", 0.02, 1.0 + side)
		_strand(head, _skull(84 * side, 70), Vector3(1.0 * side, 0.0, 0.2), 0.86, 0.055, "hair", 0.05, 2.0 + side, 0.22)
		_strand(head, _skull(100 * side, 62), Vector3(1.0 * side, 0.1, -0.2), 0.72, 0.03, "lock", 0.07, 4.0 * side, 0.17)
		_strand(head, _skull(118 * side, 66), Vector3(1.0 * side, -0.2, -0.5), 0.96, 0.034, "hair", 0.08, 2.5 * side, 0.15)
	for i in 9:
		var yaw := 112.0 + 17.0 * i
		var inner := i % 2 == 0
		_strand(head, _skull(yaw, 74.0 if inner else 58.0), Vector3(sin(deg_to_rad(yaw)) * 0.8, -0.1, cos(deg_to_rad(yaw))), (1.06 if inner else 0.94) - absf(i - 4.0) * 0.045, 0.078 if inner else 0.066, "hair_in" if inner else "hair", 0.05, i * 1.7, 0.02 if inner else 0.06)
