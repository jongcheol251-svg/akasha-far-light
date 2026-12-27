class_name FineLisha
extends FineDoll
## 리샤. 옷과 색의 기준: studio/art/inbox/B1/lisha_sheet.png, 얼굴과 방패의 기준: studio/art/portraits/lisha/neutral.png
## 남길 특징 다섯: 긴 붉은 머리와 더듬이 머리, 가슴의 흰 십자, 붉은 줄과 흰 꽃잎의 방패, 흰 옷단의 남색 코트, 붉은 눈과 뺨의 반창고

## 동작마다의 자세. 각도는 [앞뒤(x), 돌리기(y), 벌리기(z)]. 앞으로 드는 것이 음수다
const REST := {
	"lift": 0.0, "body": Vector3(2, -8, 0), "head": Vector3(-17, 8, 0),
	"arm_r": Vector3(-6, 0, -20), "fore_r": -22.0, "wrist": Vector3(-34, 0, 0),
	"arm_l": Vector3(-10, 0, 16), "fore_l": -34.0, "shield": Vector3(0, 48, 0),
	"leg_l": Vector3(-7, 0, 5), "shin_l": 4.0, "leg_r": Vector3(6, 0, -5), "shin_r": 6.0,
	"wind": Vector3.ZERO, "wave": 0.0, "flare": 0.0, "tilt": Vector3.ZERO, "shine": false, "shut": false, "shift": Vector3.ZERO,
}

var pose: Dictionary = {}


static func make(shield: bool, action: String, n: int, count: int) -> FineDoll:
	var doll := FineLisha.new()
	doll._palette()
	doll.pose = REST.merged(doll.frame(action, n, count), true)
	doll._build(shield)
	return doll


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


## 한 장면의 자세. 적지 않은 관절은 REST를 따른다
func frame(action: String, n: int, count: int) -> Dictionary:
	var a := float(n) / count * TAU
	match action:
		"idle":
			var breath := sin(a)
			return {"lift": -0.014 + 0.014 * breath, "wave": a, "arm_r": Vector3(-6, 0, -20 - breath * 2.0), "arm_l": Vector3(-10, 0, 16 + breath * 2.0)}
		"run":
			var step := cos(a)
			return {"lift": 0.05 * absf(sin(a)) - 0.03, "body": Vector3(17, 10.0 * step, 0), "head": Vector3(-28, -8.0 * step, 0),
				"leg_l": Vector3(-44.0 * step, 0, 2), "leg_r": Vector3(44.0 * step, 0, -2), "shin_l": 14.0 + 78.0 * maxf(-sin(a), 0.0), "shin_r": 14.0 + 78.0 * maxf(sin(a), 0.0),
				"arm_r": Vector3(34.0 - 16.0 * step, 0, -30), "fore_r": -18.0, "wrist": Vector3(24, 0, 0),
				"arm_l": Vector3(-30.0 + 14.0 * step, 0, 16), "fore_l": -58.0, "shield": Vector3(6, 34, 0), "wind": Vector3(0, 0.12, -1.25), "wave": a, "flare": 13.0}
		"slash_a":
			return [
				{"body": Vector3(4, -52, 0), "head": Vector3(-18, 40, 0), "arm_r": Vector3(-72, -62, 0), "fore_r": -26.0, "wrist": Vector3(18, 0, 0), "wind": Vector3(0.25, 0, -0.2), "lift": -0.03, "leg_l": Vector3(-14, 0, 5), "leg_r": Vector3(16, 0, -5)},
				_lunge({"body": Vector3(12, 6, 0), "head": Vector3(-24, -4, 0), "arm_r": Vector3(-82, -8, 0), "fore_r": -4.0, "wrist": Vector3(0, 0, 0), "wind": Vector3(-0.9, 0, -0.7)}, 1.0),
				_lunge({"body": Vector3(12, 48, 0), "head": Vector3(-22, -38, 0), "arm_r": Vector3(-76, 40, 0), "fore_r": -8.0, "wrist": Vector3(0, 0, 0), "wind": Vector3(-1.1, 0.1, -0.3)}, 1.0),
				_lunge({"body": Vector3(8, 26, 0), "head": Vector3(-20, -20, 0), "arm_r": Vector3(-46, 34, 0), "fore_r": -20.0, "wrist": Vector3(-12, 0, 0), "wind": Vector3(-0.4, 0, -0.2)}, 0.6),
			][n]
		"slash_b":
			return [
				{"body": Vector3(6, 50, 0), "head": Vector3(-18, -40, 0), "arm_r": Vector3(-66, 58, 0), "fore_r": -40.0, "wrist": Vector3(10, 0, 0), "wind": Vector3(-0.25, 0, -0.2), "lift": -0.04, "leg_l": Vector3(14, 0, 5), "leg_r": Vector3(-16, 0, -5)},
				_lunge({"body": Vector3(12, 4, 0), "head": Vector3(-24, -4, 0), "arm_r": Vector3(-84, 2, 0), "fore_r": -4.0, "wrist": Vector3(0, 0, 0), "wind": Vector3(0.9, 0, -0.7)}, -1.0),
				_lunge({"body": Vector3(10, -44, 0), "head": Vector3(-22, 36, 0), "arm_r": Vector3(-80, -48, 0), "fore_r": -4.0, "wrist": Vector3(0, 0, 0), "wind": Vector3(1.1, 0.1, -0.3)}, -1.0),
				_lunge({"body": Vector3(8, -28, 0), "head": Vector3(-20, 24, 0), "arm_r": Vector3(-50, -30, -10), "fore_r": -16.0, "wrist": Vector3(-14, 0, 0), "wind": Vector3(0.4, 0, -0.2)}, -0.6),
			][n]
		"smash":
			return [
				{"body": Vector3(-6, -24, 0), "head": Vector3(-14, 18, 0), "arm_r": Vector3(-126, -14, -8), "fore_r": -40.0, "wrist": Vector3(-20, 0, 0), "wind": Vector3(0, 0, 0.1), "lift": 0.0, "leg_l": Vector3(-20, 0, 5), "leg_r": Vector3(18, 0, -5)},
				{"body": Vector3(-15, -12, 0), "head": Vector3(-8, 10, 0), "arm_r": Vector3(-172, 0, -6), "fore_r": -46.0, "wrist": Vector3(-34, 0, 0), "arm_l": Vector3(-50, 0, 30), "wind": Vector3(0, 0.5, 0.2), "lift": 0.08, "leg_l": Vector3(-34, 0, 5), "shin_l": 40.0, "leg_r": Vector3(12, 0, -5), "shin_r": 34.0},
				_lunge({"body": Vector3(28, 14, 0), "head": Vector3(-36, -12, 0), "arm_r": Vector3(-96, 6, 0), "fore_r": -6.0, "wrist": Vector3(8, 0, 0), "arm_l": Vector3(24, 0, 34), "wind": Vector3(0, 0.75, -1.1), "flare": 20.0}, 1.4),
				_lunge({"body": Vector3(34, 18, 0), "head": Vector3(-40, -14, 0), "arm_r": Vector3(-66, 8, 0), "fore_r": -4.0, "wrist": Vector3(-4, 0, 0), "arm_l": Vector3(30, 0, 36), "wind": Vector3(0, 0.5, -0.8), "flare": 14.0}, 1.5),
				_lunge({"body": Vector3(18, 8, 0), "head": Vector3(-28, -6, 0), "arm_r": Vector3(-34, 4, -8), "fore_r": -14.0, "wrist": Vector3(-16, 0, 0), "wind": Vector3(0, 0, -0.3), "flare": 5.0}, 0.9),
			][n]
		"guard":
			return [
				{"body": Vector3(4, -18, 0), "arm_l": Vector3(-40, -10, 10), "fore_l": -56.0, "shield": Vector3(-2, 22, 0), "lift": -0.03, "arm_r": Vector3(14, 0, -26)},
				_lunge({"body": Vector3(9, -26, 0), "head": Vector3(-20, 22, 0), "arm_l": Vector3(-62, -14, 4), "fore_l": -46.0, "shield": Vector3(-6, 4, 0), "arm_r": Vector3(30, 0, -34), "fore_r": -40.0, "wrist": Vector3(-36, 0, 0)}, 0.8),
				_lunge({"body": Vector3(14, 22, 0), "head": Vector3(-26, -18, 0), "arm_l": Vector3(-86, -26, 0), "fore_l": -6.0, "shield": Vector3(-20, -12, 14), "shine": true, "arm_r": Vector3(44, 0, -40), "fore_r": -20.0, "wrist": Vector3(-20, 0, 0), "wind": Vector3(0, 0.5, -1.4), "flare": 18.0}, 1.3),
			][n]
		"throw":
			return [
				{"body": Vector3(0, 52, 0), "head": Vector3(-18, -42, 0), "arm_l": Vector3(-64, 64, 0), "fore_l": -40.0, "shield": Vector3(0, 90, 0), "wind": Vector3(-0.3, 0, -0.1), "lift": -0.03, "leg_l": Vector3(16, 0, 5), "leg_r": Vector3(-14, 0, -5)},
				_lunge({"body": Vector3(12, -20, 0), "head": Vector3(-24, 16, 0), "arm_l": Vector3(-88, 0, 0), "fore_l": -2.0, "shield": Vector3(80, 0, 0), "arm_r": Vector3(24, 0, -34), "wind": Vector3(0.8, 0.1, -0.7), "flare": 8.0}, -1.0),
				_lunge({"body": Vector3(12, -44, 0), "head": Vector3(-22, 38, 0), "arm_l": Vector3(-70, -44, 0), "fore_l": -10.0, "shield": Vector3(60, 0, 0), "arm_r": Vector3(20, 0, -34), "wind": Vector3(0.5, 0, -0.3)}, -0.8),
			][n]
		"dash":
			return {"lift": [-0.05, -0.09][n], "body": Vector3([34, 42][n], 14, 0), "head": Vector3(-46, -12, 0), "arm_r": Vector3(62, 0, -20), "fore_r": -8.0, "wrist": Vector3(20, 0, 0),
				"arm_l": Vector3(-36, 0, 12), "fore_l": -70.0, "shield": Vector3(0, 24, 0), "leg_l": Vector3([-58, -36][n], 0, 2), "shin_l": [46.0, 20.0][n], "leg_r": Vector3([40, 56][n], 0, -2), "shin_r": [40.0, 22.0][n],
				"wind": Vector3(0, 0.35 + 0.2 * n, -2.6), "wave": 1.6 * n, "flare": 26.0}
		"leap":
			return [
				{"lift": 0.24, "body": Vector3(10, -10, 0), "head": Vector3(-26, 8, 0), "arm_r": Vector3(-160, 0, -10), "fore_r": -40.0, "wrist": Vector3(-24, 0, 0), "arm_l": Vector3(-30, 0, 44), "leg_l": Vector3(-62, 0, 4), "shin_l": 84.0, "leg_r": Vector3(-10, 0, -4), "shin_r": 62.0, "wind": Vector3(0, -0.2, -1.8), "flare": 16.0},
				{"lift": 0.3, "body": Vector3(30, 6, 0), "head": Vector3(-42, -4, 0), "arm_r": Vector3(-136, 0, 0), "fore_r": -20.0, "wrist": Vector3(-6, 0, 0), "arm_l": Vector3(26, 0, 48), "leg_l": Vector3(-34, 0, 4), "shin_l": 60.0, "leg_r": Vector3(34, 0, -4), "shin_r": 44.0, "wind": Vector3(0, 0.95, -1.7), "wave": 1.8, "flare": 28.0},
			][n]
		"burst":
			return [
				{"lift": -0.1, "body": Vector3(24, -10, 0), "head": Vector3(-16, 6, 0), "arm_r": Vector3(-40, 36, 0), "fore_r": -70.0, "wrist": Vector3(-20, 0, 0), "arm_l": Vector3(-44, -34, 0), "fore_l": -60.0, "shield": Vector3(0, 16, 0), "leg_l": Vector3(-34, 0, 8), "shin_l": 46.0, "leg_r": Vector3(8, 0, -8), "shin_r": 44.0},
				{"lift": -0.02, "body": Vector3(4, -6, 0), "head": Vector3(-20, 4, 0), "arm_r": Vector3(-110, 10, -10), "fore_r": -30.0, "wrist": Vector3(-20, 0, 0), "arm_l": Vector3(-50, 0, 30), "fore_l": -50.0, "shield": Vector3(0, 30, 0), "wind": Vector3(0, 0.9, -0.5), "wave": 0.8, "flare": 14.0},
				{"lift": 0.05, "body": Vector3(-8, 0, 0), "head": Vector3(-26, 0, 0), "arm_r": Vector3(-176, 0, -8), "fore_r": -4.0, "wrist": Vector3(-2, 0, 0), "arm_l": Vector3(-20, 0, 76), "fore_l": -20.0, "shield": Vector3(-10, 40, 0), "shine": true, "wind": Vector3(0, 1.35, -0.7), "wave": 1.8, "flare": 30.0},
				{"lift": 0.03, "body": Vector3(-6, 0, 0), "head": Vector3(-24, 0, 0), "arm_r": Vector3(-172, 0, -12), "fore_r": -4.0, "wrist": Vector3(-4, 0, 0), "arm_l": Vector3(-16, 0, 70), "fore_l": -24.0, "shield": Vector3(-8, 40, 0), "shine": true, "wind": Vector3(0, 1.1, -0.8), "wave": 3.2, "flare": 26.0},
			][n]
		"hurt":
			return {"lift": -0.04, "body": Vector3(-24, 18, -6), "head": Vector3(8, -10, 8), "arm_r": Vector3(-40, 0, -52), "wrist": Vector3(-50, 0, 0), "arm_l": Vector3(-46, 0, 46), "fore_l": -30.0, "leg_l": Vector3(-32, 0, 6), "shin_l": 20.0, "leg_r": Vector3(10, 0, -6), "shin_r": 34.0, "wind": Vector3(0, 0.3, 0.9), "flare": 8.0, "shut": true}
		"down":
			return [
				{"lift": -0.24, "body": Vector3(20, 10, 0), "head": Vector3(16, -6, 0), "arm_r": Vector3(-24, 0, -10), "fore_r": -20.0, "wrist": Vector3(-6, 0, 0), "arm_l": Vector3(-4, 0, 20), "leg_l": Vector3(-86, 0, 6), "shin_l": 92.0, "leg_r": Vector3(8, 0, -6), "shin_r": 88.0, "wind": Vector3(0, 0, 0.3)},
				{"lift": -0.3, "shift": Vector3(0.22, 0, -0.22), "tilt": Vector3(34, 0, 26), "body": Vector3(22, 0, 0), "head": Vector3(14, 0, 8), "arm_r": Vector3(-60, 0, -30), "wrist": Vector3(-30, 0, 0), "arm_l": Vector3(-20, 0, 30), "leg_l": Vector3(-20, 0, 6), "shin_l": 80.0, "leg_r": Vector3(-6, 0, -6), "shin_r": 70.0, "wind": Vector3(0, 0, 0.5), "shut": true},
				{"lift": -0.42, "shift": Vector3(0.42, 0, 0), "tilt": Vector3(-20, 0, 82), "body": Vector3(12, 0, 0), "head": Vector3(-6, 30, -6), "arm_r": Vector3(-70, 0, -10), "fore_r": -20.0, "wrist": Vector3(-20, 0, 0), "arm_l": Vector3(-40, 0, 20), "fore_l": -40.0, "shield": Vector3(-74, 0, 0), "leg_l": Vector3(-26, 0, 4), "shin_l": 40.0, "leg_r": Vector3(-6, 0, -4), "shin_r": 24.0, "wind": Vector3(-0.5, 0, 0.2), "shut": true},
			][n]
	return {}


## 앞으로 내디딘 다리. deep이 음수면 오른발이 앞이다
func _lunge(more: Dictionary, deep: float) -> Dictionary:
	var d := absf(deep)
	var front := "l" if deep > 0.0 else "r"
	var rear := "r" if deep > 0.0 else "l"
	var out := {"lift": -0.05 * d}
	out["leg_" + front] = Vector3(-34.0 * d, 0, 4.0 if front == "l" else -4.0)
	out["shin_" + front] = 24.0 * d
	out["leg_" + rear] = Vector3(30.0 * d, 0, 4.0 if rear == "l" else -4.0)
	out["shin_" + rear] = 12.0 * d
	return out.merged(more, true)


func _build(shield: bool) -> void:
	var lift: float = pose["lift"]
	var hip := joint("hip", Vector3(0, 0.55 + lift, 0) + pose["shift"])
	hip.rotation_degrees = pose["tilt"] + Vector3(0, pose["body"].y * 0.4, 0)
	for side: Array in [["r", -1.0], ["l", 1.0]]:
		_leg(side[0], side[1], hip)
	var body := joint("body", Vector3(0, 0.02, 0), hip)
	body.rotation_degrees = Vector3(pose["body"].x, pose["body"].y * 0.6, pose["body"].z)
	_skirt(hip)
	_torso(body)
	for side: Array in [["r", -1.0], ["l", 1.0]]:
		_arm(side[0], side[1], body, shield)
	_head(body)


func _leg(side: String, way: float, hip: Node3D) -> void:
	part()
	var leg := joint("leg_" + side, Vector3(0.1 * way, 0, 0), hip)
	leg.rotation_degrees = pose["leg_" + side]
	put(loft([[Vector3(0, 0.02, 0), Vector2(0.095, 0.105)], [Vector3(0, -0.14, 0), Vector2(0.09, 0.095)], [Vector3(0, -0.28, 0), Vector2(0.072, 0.08)]]), "dark", leg)
	var shin := joint("shin_" + side, Vector3(0, -0.27, 0), leg)
	shin.rotation_degrees.x = pose["shin_" + side]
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
		var step: float = pose["leg_" + side[0]].x
		for back in [false, true]:
			part()
			var panel := joint("skirt_%s%d" % [side[0], int(back)], Vector3(0, 0.05, 0), hip)
			panel.rotation_degrees.x = (maxf(step, 0.0) * 0.55 + float(pose["flare"])) if back else minf(step, 0.0) * 0.6 + float(pose["flare"]) * 0.35
			panel.rotation_degrees.z = float(pose["flare"]) * 0.25 * way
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


func _arm(side: String, way: float, body: Node3D, shield: bool) -> void:
	part()
	var arm := joint("arm_" + side, Vector3(0.215 * way, 0.35, 0), body)
	arm.rotation_degrees = pose["arm_" + side]
	put(loft([[Vector3(0, 0.04, 0), Vector2(0.06, 0.06)], [Vector3(0, -0.04, 0), Vector2(0.075, 0.075)], [Vector3(0, -0.18, 0), Vector2(0.062, 0.066)]]), "coat", arm)
	var fore := joint("fore_" + side, Vector3(0, -0.17, 0), arm)
	fore.rotation_degrees.x = pose["fore_" + side]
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
		_sword(fore)
	elif shield:
		_shield(fore)


static func _shrink(shape: PackedVector2Array, by: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in shape:
		out.append(p.move_toward(Vector2.ZERO, by))
	return out


## 은빛 장검: 가운데 붉은 줄
func _sword(fore: Node3D) -> void:
	part()
	var hand := joint("sword", Vector3(0, -0.2, 0), fore)
	hand.rotation_degrees = pose["wrist"]
	put(rope(PackedVector3Array([Vector3(0, 0.12, 0), Vector3(0, -0.07, 0)]), PackedFloat32Array([0.026, 0.026])), "leather", hand)
	put(ball(Vector3(0.036, 0.036, 0.036)), "steel", hand, Vector3(0, 0.13, 0))
	put(rope(PackedVector3Array([Vector3(0, -0.06, -0.13), Vector3(0, -0.085, 0), Vector3(0, -0.06, 0.13)]), PackedFloat32Array([0.026, 0.036, 0.026]), 1.0), "steel", hand)
	var blade := PackedVector2Array([Vector2(-0.045, -0.09), Vector2(0.045, -0.09), Vector2(0.042, -0.74), Vector2(0, -0.86), Vector2(-0.042, -0.74)])
	put(plate(blade, 0.03, 0.02, 0.012), "blade", hand, Vector3.ZERO, Vector3(0, 90, 0))
	for face in [90, -90]:
		put(line(PackedVector2Array([Vector2(0, -0.1), Vector2(0, -0.42)]), 0.03, 0.034), "red", hand, Vector3.ZERO, Vector3(0, face, 0))


## 육각 방패: 은빛 테두리, 붉은 줄, 흰 꽃잎
func _shield(fore: Node3D) -> void:
	part()
	var hold := joint("shield", Vector3(0.07, -0.1, 0.05), fore)
	# 팔을 어떻게 굽혀도 방패는 서 있다: 바라보는 쪽만 정한다
	hold.top_level = false
	var up := _world(fore).basis.orthonormalized().inverse()
	hold.basis = up * Basis.from_euler(Vector3(deg_to_rad(pose["shield"].x), deg_to_rad(pose["shield"].y), deg_to_rad(pose["shield"].z)))
	var shape := PackedVector2Array([Vector2(0, 0.36), Vector2(0.24, 0.22), Vector2(0.21, -0.2), Vector2(0, -0.42), Vector2(-0.21, -0.2), Vector2(-0.24, 0.22)])
	put(plate(shape, 0.05, 0.06, 0.02), "pure" if pose["shine"] else "edge", hold)
	put(plate(_shrink(shape, 0.062), 0.03), "coat", hold, Vector3(0, 0, 0.034))
	for x in [-0.11, 0.0, 0.11]:
		put(line(PackedVector2Array([Vector2(x, 0.24 - absf(x) * 0.6), Vector2(x, 0.11 if x == 0.0 else 0.03)]), 0.034), "red", hold, Vector3(0, 0, 0.056))
	# 꽃잎 셋
	for petal: Array in [[0.0, 0.02, 0.115, 0.0], [-0.1, -0.02, 0.075, 24.0], [0.1, -0.02, 0.075, -24.0]]:
		var tall: float = petal[2]
		put(plate(PackedVector2Array([Vector2(0, tall), Vector2(tall * 0.42, 0), Vector2(0, -tall * 0.8), Vector2(-tall * 0.42, 0)]), 0.01), "pure", hold, Vector3(petal[0], -0.09 + petal[1], 0.058), Vector3(0, 0, petal[3]))


## 뿌리 좌표에서 본 자리(아직 화면에 넣기 전이라 global_transform을 쓸 수 없다)
func _world(node: Node3D) -> Transform3D:
	var out := node.transform
	var up := node.get_parent() as Node3D
	while up != null and up != self:
		out = up.transform * out
		up = up.get_parent() as Node3D
	return out


static func _skull(yaw: float, down: float, r: float = 0.262) -> Vector3:
	var a := deg_to_rad(yaw)
	var b := deg_to_rad(down)
	return Vector3(sin(a) * sin(b) * r, 0.25 + cos(b) * r, cos(a) * sin(b) * r - 0.02)


func _head(body: Node3D) -> void:
	part()
	var head := joint("head", Vector3(0, 0.45, 0.01), body)
	head.rotation_degrees = pose["head"]
	put(loft([[Vector3(0, 0.48, 0), Vector2(0.02, 0.02)], [Vector3(0, 0.42, 0), Vector2(0.17, 0.17)], [Vector3(0, 0.3, 0), Vector2(0.232, 0.225)], [Vector3(0, 0.19, 0), Vector2(0.228, 0.222)], [Vector3(0, 0.09, 0.01), Vector2(0.17, 0.185)], [Vector3(0, 0.02, 0.03), Vector2(0.07, 0.1)]]), "skin", head, Vector3.ZERO, Vector3.ZERO, 0.7)
	for side: float in [-1.0, 1.0]:
		var eye := joint("eye%d" % int(side), Vector3(0.098 * side, 0.165, 0.205), head)
		eye.rotation_degrees = Vector3(0, 24 * side, 0)
		var s := int(side)
		# 바깥쪽 눈꼬리가 조금 길다
		stamps.append({"node": eye, "least": 0.3, "deep": 0.13, "dots": [[0, 0, 5], [s, 0, 5]] if pose["shut"] else [[0, -1, 1], [s, -1, 1], [0, 0, 5], [s, 0, 11], [0, 1, 11], [s, 1, 11]]})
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


## 머리에서 나와 늘어지는 한 다발. 아래와 바람 쪽으로 휘고, 몸을 뚫지 않게 밖으로 민다
func _strand(head: Node3D, from: Vector3, start: Vector3, length: float, radius: float, tone: String, wave: float, phase: float, out: float = 0.0) -> void:
	part()
	var at := _world(head)
	var p := at * from
	var way := (at.basis * start).normalized()
	var wind: Vector3 = pose["wind"]
	var goal := (Vector3.DOWN + wind).normalized()
	var axis := _world(joints["body"])
	var path := PackedVector3Array()
	var radii := PackedFloat32Array()
	var steps := 14
	for i in steps:
		var u := float(i) / (steps - 1)
		var side := way.cross(Vector3.FORWARD if absf(way.z) < 0.8 else Vector3.UP).normalized()
		path.append(_clear(p + side * sin(phase + u * 7.0 + float(pose["wave"])) * wave * u, axis, radius * 0.6 + out))
		radii.append(radius * minf(1.0, 0.55 + u * 1.2) * clampf((1.0 - u) * 2.2, 0.1, 1.0))
		way = way.lerp(goal, 0.4).normalized()
		# 바닥에 닿은 머리카락은 바닥을 따라 퍼진다
		if p.y < 0.07 and way.y < 0.0:
			var spread := at.basis.y * 0.8 + at.basis * start * 0.5
			way = Vector3(spread.x, 0, spread.z).normalized()
		p += way * length / (steps - 1)
	put(rope(path, radii, 0.6), tone, self)


## 몸통과 코트의 바깥으로 민다
func _clear(p: Vector3, axis: Transform3D, room: float) -> Vector3:
	p.y = maxf(p.y, 0.04)
	var local := axis.affine_inverse() * p
	if local.y > 0.42 or local.y < -0.6:
		return p
	var r := lerpf(0.33, 0.17, clampf((local.y + 0.35) / 0.4, 0.0, 1.0)) if local.y < 0.05 else lerpf(0.17, 0.2, clampf(local.y / 0.3, 0.0, 1.0))
	var flat := Vector2(local.x, local.z)
	if flat.length() < r + room:
		flat = (flat if flat.length() > 0.01 else Vector2(0, -1)).normalized() * (r + room)
	var out := axis * Vector3(flat.x, local.y, flat.y)
	out.y = maxf(out.y, 0.04)
	return out
