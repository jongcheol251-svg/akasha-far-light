extends FineHero
## 시작점: 옷을 입지 않은 인형. out/<이름>/doll.gd로 복사해 고친다. 검사는 통과하지만 아무도 아니다


func _palette() -> void:
	colors.resize(32)
	var list := {1: "1a1636", 2: "e8e4f0", 3: "b4aecb", 4: "7d769c", 5: "3a2a4a", 6: "8d93b8", 7: "646a92", 8: "444a6e", 9: "ffe3d4", 10: "eeae9b", 11: "5fc8ff"}
	for id: int in list:
		colors[id] = Color.html(list[id])
	# 재질: [밝음, 보통, 어두움]
	tones = {"hair": [2, 3, 4], "cloth": [6, 7, 8], "trim": [2, 2, 3], "skin": [9, 9, 10]}
	# 겹친 곳에 그을 더 어두운 색
	deeper = {2: 4, 3: 4, 4: 5, 6: 8, 7: 8, 8: 1, 9: 10, 10: 5}
	# 작아도 살아남아야 하는 색
	weights = {2: 1.3, 11: 2.0}


## 가만히 서 있는 자세: 두 주먹을 가볍게 든다
func rest() -> Dictionary:
	return {"arm_r": Vector3(-30, 0, -14), "fore_r": -70.0, "arm_l": Vector3(-34, 0, 14), "fore_l": -76.0, "wrist": Vector3.ZERO}


## 바꿀 동작만 적고 나머지는 기본 동작에 맡긴다
func frame(action: String, n: int, count: int) -> Dictionary:
	if action == "idle":
		var breath := sin(float(n) / count * TAU)
		return {"lift": -0.014 + 0.014 * breath}
	return super(action, n, count)


func _dress(_variant: Variant) -> void:
	for side: String in ["r", "l"]:
		part()
		put(loft([[Vector3(0, 0.02, 0), Vector2(0.09, 0.1)], [Vector3(0, -0.28, 0), Vector2(0.072, 0.08)]]), "cloth", joints["leg_" + side])
		put(loft([[Vector3(0, 0.02, 0), Vector2(0.075, 0.08)], [Vector3(0, -0.2, 0), Vector2(0.066, 0.075)]]), "cloth", joints["shin_" + side])
		put(ball(Vector3(0.08, 0.05, 0.13)), "trim", joints["shin_" + side], Vector3(0, -0.23, 0.035))
	part()
	put(loft([[Vector3(0, -0.02, 0), Vector2(0.16, 0.145)], [Vector3(0, 0.28, 0), Vector2(0.2, 0.16)], [Vector3(0, 0.36, 0), Vector2(0.19, 0.14)], [Vector3(0, 0.44, 0), Vector2(0.09, 0.09)]]), "cloth", joints["body"])
	for side: String in ["r", "l"]:
		part()
		put(loft([[Vector3(0, 0.05, 0), Vector2(0.05, 0.05)], [Vector3(0, -0.02, 0), Vector2(0.08, 0.08)], [Vector3(0, -0.18, 0), Vector2(0.066, 0.07)]]), "cloth", joints["arm_" + side])
		put(loft([[Vector3(0, 0.03, 0), Vector2(0.066, 0.07)], [Vector3(0, -0.16, 0), Vector2(0.058, 0.06)]]), "cloth", joints["fore_" + side])
		put(ball(Vector3(0.08, 0.085, 0.085)), "skin", joints["hand_" + side], Vector3(0, -0.02, 0), Vector3.ZERO, 0.4)
	part()
	put(ball(Vector3(0.23, 0.24, 0.225)), "skin", joints["head"], Vector3(0, 0.24, 0), Vector3.ZERO, 0.7)
	eyes(1, 5, 11)
	part()
	var cap: Array = []
	for i in 9:
		var b := deg_to_rad(100.0 * i / 8.0)
		cap.append([Vector3(0, cos(b) * 0.268, 0), Vector2(sin(b) * 0.272, sin(b) * 0.268)])
	put(loft(cap), "hair", joints["head"], Vector3(0, 0.25, -0.02), Vector3(-36, 0, 0))
