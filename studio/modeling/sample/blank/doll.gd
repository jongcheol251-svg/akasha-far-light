extends TallHero
## 시작점이자 비율의 기준: 4등신 마네킹. out/<이름>/doll.gd로 복사해 고친다. 검사는 통과하지만 아무도 아니다


func _palette() -> void:
	colors.resize(32)
	var list := {1: "0d0b18", 2: "f2eefa", 3: "b9b2d2", 4: "7a7299", 5: "3a2a4a", 6: "8f97c4", 7: "626a9c", 8: "40466f", 9: "ffe3d4", 10: "e9a593", 11: "5fc8ff", 12: "d8b25a", 13: "8d6636"}
	for id: int in list:
		colors[id] = Color.html(list[id])
	# 재질: [밝음, 보통, 어두움]
	tones = {"hair": [2, 3, 4], "cloth": [6, 7, 8], "trim": [2, 2, 3], "skin": [9, 9, 10], "belt": [12, 12, 13], "boot": [7, 8, 5]}
	# 겹친 곳에 그을 더 어두운 색
	deeper = {2: 4, 3: 4, 4: 5, 6: 8, 7: 8, 8: 1, 9: 10, 10: 5, 12: 13, 13: 5}
	# 작아도 살아남아야 하는 색
	weights = {11: 2.0, 12: 1.4}


## 가만히 서 있는 자세: 두 주먹을 가볍게 든다
func rest() -> Dictionary:
	return {"arm_r": Vector3(-18, 0, -16), "fore_r": -48.0, "arm_l": Vector3(-22, 0, 16), "fore_l": -54.0, "wrist": Vector3.ZERO}


## 바꿀 동작만 적고 나머지는 기본 동작에 맡긴다
func frame(action: String, n: int, count: int) -> Dictionary:
	if action == "idle":
		return {"lift": -0.014 + 0.014 * sin(float(n) / count * TAU)}
	return super(action, n, count)


func _dress(_variant: Variant) -> void:
	for side: String in ["r", "l"]:
		part()
		put(loft([[Vector3(0, 0.03, 0), Vector2(0.088, 0.1)], [Vector3(0, -0.4, 0), Vector2(0.06, 0.07)]]), "cloth", joints["leg_" + side])
		put(loft([[Vector3(0, 0.03, 0), Vector2(0.062, 0.07)], [Vector3(0, -0.12, -0.005), Vector2(0.066, 0.076)], [Vector3(0, -0.33, 0), Vector2(0.052, 0.058)]]), "boot", joints["shin_" + side])
		put(ball(Vector3(0.066, 0.05, 0.12)), "boot", joints["shin_" + side], Vector3(0, -0.36, 0.035))
	part()
	put(loft([[Vector3(0, -0.06, 0), Vector2(0.148, 0.12)], [Vector3(0, 0.12, 0), Vector2(0.124, 0.1)], [Vector3(0, 0.34, 0), Vector2(0.168, 0.12)], [Vector3(0, 0.45, 0), Vector2(0.15, 0.1)], [Vector3(0, 0.52, 0), Vector2(0.055, 0.055)]]), "cloth", joints["body"])
	# 옷자락은 네 조각이 다리를 따라 들린다
	for one: Array in [["fr", 180.0, 270.0], ["fl", 270.0, 360.0], ["br", 90.0, 180.0], ["bl", 0.0, 90.0]]:
		part()
		put(loft([[Vector3(0, 0.0, 0), Vector2(0.15, 0.125)], [Vector3(0, -0.24, 0), Vector2(0.2, 0.18)]], one[1], one[2]), "cloth", joints["skirt_" + one[0]])
		put(loft([[Vector3(0, -0.24, 0), Vector2(0.203, 0.183)], [Vector3(0, -0.285, 0), Vector2(0.21, 0.19)]], one[1], one[2]), "trim", joints["skirt_" + one[0]])
	put(loft([[Vector3(0, 0.03, 0), Vector2(0.15, 0.126)], [Vector3(0, -0.02, 0), Vector2(0.156, 0.132)]]), "belt", joints["body"])
	for side: String in ["r", "l"]:
		part()
		put(loft([[Vector3(0, 0.06, 0), Vector2(0.04, 0.04)], [Vector3(0, 0.0, 0), Vector2(0.074, 0.074)], [Vector3(0, -0.25, 0), Vector2(0.05, 0.054)]]), "cloth", joints["arm_" + side])
		put(loft([[Vector3(0, 0.03, 0), Vector2(0.052, 0.056)], [Vector3(0, -0.15, 0), Vector2(0.056, 0.058)]]), "cloth", joints["fore_" + side])
		put(loft([[Vector3(0, -0.14, 0), Vector2(0.06, 0.062)], [Vector3(0, -0.2, 0), Vector2(0.062, 0.064)]]), "trim", joints["fore_" + side])
		put(ball(Vector3(0.06, 0.068, 0.066)), "skin", joints["hand_" + side], Vector3(0, -0.03, 0), Vector3.ZERO, 0.4)
	part()
	put(ball(Vector3(0.18, 0.198, 0.182)), "skin", joints["head"], Vector3(0, 0.19, 0), Vector3.ZERO, 0.7)
	eyes(1, 5, 11)
	# 머리카락은 실이 아니라 덩어리다: 두피를 덮는 한 겹, 굵은 앞머리 다섯, 뒤로 뻗은 굵은 다발 다섯
	part()
	var cap: Array = []
	for i in 9:
		var b := deg_to_rad(104.0 * i / 8.0)
		cap.append([Vector3(0, cos(b) * 0.222, 0), Vector2(sin(b) * 0.216, sin(b) * 0.216)])
	put(loft(cap), "hair", joints["head"], Vector3(0, 0.205, -0.018), Vector3(-34, 0, 0))
	for lock: Array in [[-52.0, 0.2, -0.05], [-26.0, 0.15, -0.03], [2.0, 0.13, 0.03], [28.0, 0.15, 0.03], [54.0, 0.2, 0.05]]:
		_tuft(lock[0], 38.0, Vector3(lock[2], -0.9, 0.35), lock[1], 0.062)
	part()
	for lock: Array in [[110.0, 0.2], [146.0, 0.24], [180.0, 0.26], [214.0, 0.24], [250.0, 0.2]]:
		_tuft(lock[0], 74.0, Vector3(sin(deg_to_rad(lock[0])) * 0.45, -0.9, cos(deg_to_rad(lock[0])) * 0.45), lock[1], 0.09)


## 굵고 끝이 뾰족한 머리 다발 하나
func _tuft(yaw: float, down: float, way: Vector3, length: float, radius: float) -> void:
	var from := skull(yaw, down, 0.205)
	var path := PackedVector3Array()
	var radii := PackedFloat32Array()
	for i in 6:
		var u := i / 5.0
		path.append(from + way.normalized() * length * u)
		radii.append(radius * (1.0 - u * u) + 0.004)
	put(rope(path, radii, 0.55), "hair", joints["head"])
