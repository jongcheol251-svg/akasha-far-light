extends FineFoe
## 적의 시작점: 칼을 든 4등신 사람 꼴. 사람 꼴의 적은 이것을, 짐승과 기계는 _build만 새로 쓴다


func room() -> Vector2:
	return Vector2(1.6, 2.4)


func _palette() -> void:
	colors.resize(32)
	var list := {1: "0d0b18", 2: "f0ecf6", 3: "a9a4bf", 4: "6b6684", 5: "2c2638", 6: "d24a4a", 7: "8a2a3a", 8: "ffe08a", 9: "f0d0bd", 10: "b98474"}
	for id: int in list:
		colors[id] = Color.html(list[id])
	tones = {"coat": [2, 3, 4], "leg": [4, 5, 5], "mask": [6, 6, 7], "blade": [2, 2, 3], "skin": [9, 9, 10], "hair": [4, 5, 5]}
	deeper = {2: 4, 3: 4, 4: 5, 5: 1, 6: 7, 9: 10}
	weights = {6: 1.4, 8: 2.0, 2: 1.2}


func _build(action: String, n: int) -> void:
	# 자세: [몸 앞기울기, 몸 돌리기, 오른팔(앞뒤, 돌리기, 벌리기), 팔꿈치, 앞발, 뒷발, 높이]
	var lean := 4.0; var spin := -10.0; var arm := Vector3(-12, 0, -18); var bend := -24.0
	var step := 0.0; var lift := 0.0; var knee := 8.0
	match action:
		"idle":
			lift = sin(turn) * 0.015
		"run":
			step = cos(turn) * 36.0
			lift = absf(sin(turn)) * 0.05 - 0.03
			lean = 16.0
			arm = Vector3(30, 0, -24)
		"windup":
			lean = [0.0, -6.0, -12.0][n]
			spin = [-20.0, -38.0, -50.0][n]
			arm = [Vector3(-60, 0, -24), Vector3(-130, 0, -24), Vector3(-160, 0, -28)][n]
			bend = -40.0
			step = [-6.0, -12.0, -16.0][n]
		"strike":
			lean = [26.0, 30.0, 18.0][n]
			spin = [16.0, 34.0, 24.0][n]
			arm = [Vector3(-80, 0, 4), Vector3(-46, 20, 6), Vector3(-30, 16, 0)][n]
			bend = -6.0
			step = -34.0
			lift = -0.09
	var hip := joint("hip", Vector3(0, 0.82 + lift, 0))
	hip.rotation_degrees = Vector3(0, spin * 0.4, 0)
	var body := joint("body", Vector3(0, 0.03, 0), hip)
	body.rotation_degrees = Vector3(lean, spin * 0.6, 0)
	for side: float in [-1.0, 1.0]:
		var end := "r" if side < 0.0 else "l"
		var leg := joint("leg_" + end, Vector3(0.1 * side, 0, 0), hip)
		leg.rotation_degrees = Vector3(step * side, 0, 5.0 * side)
		var shin := joint("shin_" + end, Vector3(0, -0.4, 0), leg)
		shin.rotation_degrees.x = knee + maxf(step * side, 0.0) * 0.9
		part()
		put(loft([[Vector3(0, 0.03, 0), Vector2(0.09, 0.1)], [Vector3(0, -0.41, 0), Vector2(0.062, 0.07)]]), "leg", leg)
		put(loft([[Vector3(0, 0.03, 0), Vector2(0.064, 0.07)], [Vector3(0, -0.35, 0), Vector2(0.05, 0.056)]]), "leg", shin)
		put(ball(Vector3(0.066, 0.05, 0.125)), "mask", shin, Vector3(0, -0.37, 0.035))
		var upper := joint("arm_" + end, Vector3(0.21 * side, 0.43, 0), body)
		upper.rotation_degrees = arm if end == "r" else Vector3(-30, 0, 20)
		var fore := joint("fore_" + end, Vector3(0, -0.24, 0), upper)
		fore.rotation_degrees.x = bend if end == "r" else -50.0
		part()
		put(loft([[Vector3(0, 0.06, 0), Vector2(0.045, 0.045)], [Vector3(0, 0, 0), Vector2(0.08, 0.08)], [Vector3(0, -0.25, 0), Vector2(0.056, 0.06)]]), "coat", upper)
		put(loft([[Vector3(0, 0.03, 0), Vector2(0.058, 0.062)], [Vector3(0, -0.2, 0), Vector2(0.066, 0.07)]]), "coat", fore)
		put(ball(Vector3(0.058, 0.064, 0.064)), "skin", fore, Vector3(0, -0.25, 0))
		if end == "r":
			part()
			put(plate(PackedVector2Array([Vector2(-0.03, 0), Vector2(0.035, 0), Vector2(0.03, -0.72), Vector2(-0.02, -0.86)]), 0.03), "blade", fore, Vector3(0, -0.25, 0), Vector3(-70, 90, 0))
	part()
	put(loft([[Vector3(0, -0.24, 0), Vector2(0.19, 0.16)], [Vector3(0, 0.1, 0), Vector2(0.13, 0.105)], [Vector3(0, 0.34, 0), Vector2(0.18, 0.125)], [Vector3(0, 0.45, 0), Vector2(0.15, 0.1)], [Vector3(0, 0.52, 0), Vector2(0.06, 0.06)]]), "coat", body)
	var head := joint("head", Vector3(0, 0.54, 0.01), body)
	head.rotation_degrees = Vector3(-lean * 0.8, -spin * 0.5, 0)
	part()
	put(ball(Vector3(0.176, 0.195, 0.178)), "skin", head, Vector3(0, 0.18, 0))
	part()
	put(ball(Vector3(0.18, 0.13, 0.184)), "mask", head, Vector3(0, 0.15, 0.012))
	part()
	put(ball(Vector3(0.205, 0.17, 0.205)), "hair", head, Vector3(0, 0.27, -0.03))
	# 두 눈: 얼굴에 직접 찍는 점
	for side: float in [-1.0, 1.0]:
		var eye := joint("eye%d" % int(side), Vector3(0.075 * side, 0.17, 0.17), head)
		eye.rotation_degrees.y = 24.0 * side
		stamps.append({"node": eye, "least": 0.3, "deep": 0.13, "dots": [[0, 0, 8], [int(side), 0, 8]]})
