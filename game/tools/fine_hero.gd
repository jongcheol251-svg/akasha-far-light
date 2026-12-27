class_name FineHero
extends FineDoll
## 모험가의 뼈대와 동작 43장. 인물은 색 표(_palette)와 몸(_dress)만 채우고, 무기에 맞지 않는 동작은 frame()을 이어받아 바꾼다.
## 자세를 먼저 정한 뒤 몸을 붙이므로 관절(joints)은 _dress가 불릴 때 이미 그 장면의 자세다
## 관절: hip, body, head, arm/fore/hand_l·r, leg/shin_l·r, shield, skirt_fl·fr·bl·br, hair, tail

## 관절 각도가 모두 0일 때 뿌리에서 본 관절의 자리(m). 3D 파일의 부위도 이 자세로 만든다
const STAND := {
	"hip": Vector3(0, 0.55, 0), "body": Vector3(0, 0.57, 0), "head": Vector3(0, 1.02, 0.01),
	"arm_r": Vector3(-0.215, 0.92, 0), "fore_r": Vector3(-0.215, 0.75, 0), "hand_r": Vector3(-0.215, 0.55, 0),
	"arm_l": Vector3(0.215, 0.92, 0), "fore_l": Vector3(0.215, 0.75, 0), "hand_l": Vector3(0.215, 0.55, 0), "shield": Vector3(0.285, 0.65, 0.05),
	"leg_r": Vector3(-0.1, 0.55, 0), "shin_r": Vector3(-0.1, 0.28, 0), "leg_l": Vector3(0.1, 0.55, 0), "shin_l": Vector3(0.1, 0.28, 0),
	"skirt_fr": Vector3(0, 0.6, 0), "skirt_fl": Vector3(0, 0.6, 0), "skirt_br": Vector3(0, 0.6, 0), "skirt_bl": Vector3(0, 0.6, 0),
	"hair": Vector3(0, 1.27, -0.14), "tail": Vector3(0, 0.6, -0.14),
}
## 4등신 뼈대(2026-12-28부터 만드는 모든 인물). tall이 참이면 이것을 쓴다
const TALL := {
	"hip": Vector3(0, 0.80, 0), "body": Vector3(0, 0.83, 0), "head": Vector3(0, 1.36, 0.01),
	"arm_r": Vector3(-0.2, 1.26, 0), "fore_r": Vector3(-0.2, 1.02, 0), "hand_r": Vector3(-0.2, 0.78, 0),
	"arm_l": Vector3(0.2, 1.26, 0), "fore_l": Vector3(0.2, 1.02, 0), "hand_l": Vector3(0.2, 0.78, 0), "shield": Vector3(0.28, 0.9, 0.06),
	"leg_r": Vector3(-0.095, 0.80, 0), "shin_r": Vector3(-0.095, 0.41, 0), "leg_l": Vector3(0.095, 0.80, 0), "shin_l": Vector3(0.095, 0.41, 0),
	"skirt_fr": Vector3(0, 0.85, 0), "skirt_fl": Vector3(0, 0.85, 0), "skirt_br": Vector3(0, 0.85, 0), "skirt_bl": Vector3(0, 0.85, 0),
	"hair": Vector3(0, 1.56, -0.12), "tail": Vector3(0, 0.84, -0.12),
}
## 동작마다의 자세. 각도는 [앞뒤(x), 돌리기(y), 벌리기(z)]. 앞으로 드는 것이 음수다
const REST := {
	"lift": 0.0, "body": Vector3(2, -8, 0), "head": Vector3(-17, 8, 0),
	"arm_r": Vector3(-6, 0, -20), "fore_r": -22.0, "wrist": Vector3(-34, 0, 0), "wrist_l": Vector3.ZERO,
	"arm_l": Vector3(-10, 0, 16), "fore_l": -34.0, "shield": Vector3(0, 48, 0),
	"leg_l": Vector3(-7, 0, 5), "shin_l": 4.0, "leg_r": Vector3(6, 0, -5), "shin_r": 6.0,
	"wind": Vector3.ZERO, "wave": 0.0, "flare": 0.0, "tilt": Vector3.ZERO, "shine": false, "shut": false, "shift": Vector3.ZERO,
}

var pose: Dictionary = {}
## 4등신인가. TallHero와 "ratio": 4를 적은 doll.json이 켠다
var tall: bool = false


## 관절의 각도를 모두 0으로 세운다(export_fine.gd가 쓴다)
var still: bool = false


## variant는 한 인물의 여러 벌을 가른다(리샤는 방패를 들었는가)
func start(variant: Variant, action: String, n: int, count: int) -> FineDoll:
	_palette()
	pose = REST.merged(rest(), true).merged(frame(action, n, count), true)
	if still:
		for key: String in pose:
			pose[key] = Vector3.ZERO if pose[key] is Vector3 else (false if pose[key] is bool else 0.0)
	elif tall:
		# 기본 동작은 38도 위에서 볼 때 얼굴이 보이게 고개를 든 자세다. 20도에서는 그만큼 덜 든다
		pose["head"] += Vector3(11, 0, 0)
		pose["lift"] = float(pose["lift"]) * 1.4
	_skeleton()
	_dress(variant)
	return self


## 모든 각도가 0일 때 관절의 자리
func stand() -> Dictionary:
	return TALL if tall else STAND


## 부모 관절에서 잰 자리
func _off(child: String, parent: String) -> Vector3:
	return stand()[child] - stand()[parent]


## 이 인물이 가만히 서 있는 자세. 바꿀 관절만 적는다. 아래 frame()이 적지 않은 관절은 모두 이것을 따른다
func rest() -> Dictionary:
	return {}


## 색 표: colors, tones, deeper, weights를 채운다
func _palette() -> void:
	pass


## 관절에 몸을 붙인다
func _dress(_variant: Variant) -> void:
	pass


func _skeleton() -> void:
	var flare: float = pose["flare"]
	var wind: Vector3 = pose["wind"]
	var hip := joint("hip", stand()["hip"] + Vector3(0, float(pose["lift"]), 0) + pose["shift"])
	hip.rotation_degrees = pose["tilt"] + Vector3(0, pose["body"].y * 0.4, 0)
	var body := joint("body", _off("body", "hip"), hip)
	body.rotation_degrees = Vector3(pose["body"].x, pose["body"].y * 0.6, pose["body"].z)
	for side: Array in [["r", -1.0], ["l", 1.0]]:
		var way: float = side[1]
		var end: String = side[0]
		var step: float = pose["leg_" + side[0]].x
		joint("leg_" + side[0], _off("leg_" + end, "hip"), hip).rotation_degrees = pose["leg_" + side[0]]
		joint("shin_" + side[0], _off("shin_" + end, "leg_" + end), joints["leg_" + side[0]]).rotation_degrees.x = pose["shin_" + side[0]]
		# 옷자락은 다리를 따라 들리고 flare만큼 퍼진다
		for back in [false, true]:
			var panel := joint("skirt_%s%s" % ["b" if back else "f", side[0]], _off("skirt_fr", "hip"), hip)
			panel.rotation_degrees.x = (maxf(step, 0.0) * 0.55 + flare) if back else minf(step, 0.0) * 0.6 + flare * 0.35
			panel.rotation_degrees.z = flare * 0.25 * way
		joint("arm_" + side[0], _off("arm_" + end, "body"), body).rotation_degrees = pose["arm_" + side[0]]
		joint("fore_" + side[0], _off("fore_" + end, "arm_" + end), joints["arm_" + side[0]]).rotation_degrees.x = pose["fore_" + side[0]]
		joint("hand_" + side[0], _off("hand_" + end, "fore_" + end), joints["fore_" + side[0]]).rotation_degrees = pose["wrist" if side[0] == "r" else "wrist_l"]
	# 팔을 어떻게 굽혀도 방패는 서 있다: 바라보는 쪽만 정한다
	var hold := joint("shield", _off("shield", "fore_l"), joints["fore_l"])
	var up := _world(joints["fore_l"]).basis.orthonormalized().inverse()
	hold.basis = up * Basis.from_euler(Vector3(deg_to_rad(pose["shield"].x), deg_to_rad(pose["shield"].y), deg_to_rad(pose["shield"].z)))
	var head := joint("head", _off("head", "body"), body)
	head.rotation_degrees = pose["head"]
	# 통째로 흔들리는 뒷머리와 꼬리: 몸이 기울어도 아래를 보고, 뒤에서 부는 만큼 들린다
	for item: Array in [["hair", _off("hair", "head"), head, 1.0], ["tail", _off("tail", "hip"), hip, 0.7]]:
		var swing := joint(item[0], item[1], item[2])
		var lean := clampf(rad_to_deg(atan2(-wind.z, maxf(1.0 - wind.y, 0.25))), -30.0, 100.0) * float(item[3])
		# 고개를 숙여도 등 속으로 들어가지 않는다
		swing.rotation_degrees = Vector3(maxf(lean - (float(pose["head"].x + pose["body"].x) if item[0] == "hair" else 0.0), 0.0), 0, rad_to_deg(atan2(wind.x, 1.0)) * 0.6 + sin(float(pose["wave"])) * 3.0)


## 눈 두 개: 눈꺼풀, 어두운 눈동자, 눈동자의 색 번호. 자리는 head에서 잰다
func eyes(lid: int, dark: int, iris: int, at: Vector3 = Vector3.INF) -> void:
	if at == Vector3.INF:
		at = Vector3(0.078, 0.15, 0.168) if tall else Vector3(0.098, 0.165, 0.205)
	for side: float in [-1.0, 1.0]:
		var eye := joint("eye%d" % int(side), Vector3(at.x * side, at.y, at.z), joints["head"])
		eye.rotation_degrees = Vector3(0, 24 * side, 0)
		var s := int(side)
		stamps.append({"node": eye, "least": 0.3, "deep": 0.13, "dots": [[0, 0, dark], [s, 0, dark]] if pose["shut"] else [[0, -1, lid], [s, -1, lid], [0, 0, dark], [s, 0, iris], [0, 1, iris], [s, 1, iris]]})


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


## 바람에 휘는 머리카락 다발의 값. export_fine.gd가 적어 둔다
var strands: Array = []


static func _shrink(shape: PackedVector2Array, by: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in shape:
		out.append(p.move_toward(Vector2.ZERO, by))
	return out


## 뿌리 좌표에서 본 자리(아직 화면에 넣기 전이라 global_transform을 쓸 수 없다)
func _world(node: Node3D) -> Transform3D:
	var out := node.transform
	var up := node.get_parent() as Node3D
	while up != null and up != self:
		out = up.transform * out
		up = up.get_parent() as Node3D
	return out


static func _skull(yaw: float, down: float, r: float = 0.262, mid: float = 0.25) -> Vector3:
	var a := deg_to_rad(yaw)
	var b := deg_to_rad(down)
	return Vector3(sin(a) * sin(b) * r, mid + cos(b) * r, cos(a) * sin(b) * r - 0.02)


## 머리에서 나와 늘어지는 한 다발. 아래와 바람 쪽으로 휘고, 몸을 뚫지 않게 밖으로 민다
func _strand(head: Node3D, from: Vector3, start: Vector3, length: float, radius: float, tone: String, wave: float, phase: float, out: float = 0.0) -> void:
	part()
	strands.append({"from": [from.x, from.y, from.z], "way": [start.x, start.y, start.z], "length": length, "radius": radius, "tone": tone, "wave": wave, "phase": phase, "out": out})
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
	put(rope(path, radii, 0.6), tone, self).set_meta("strand", true)


## 몸통과 코트의 바깥으로 민다
func _clear(p: Vector3, axis: Transform3D, room: float) -> Vector3:
	p.y = maxf(p.y, 0.04)
	var local := axis.affine_inverse() * p
	if local.y > 0.42 or local.y < (-0.8 if tall else -0.6):
		return p
	var r := lerpf(0.33, 0.17, clampf((local.y + 0.35) / 0.4, 0.0, 1.0)) if local.y < 0.05 else lerpf(0.17, 0.2, clampf(local.y / 0.3, 0.0, 1.0))
	var flat := Vector2(local.x, local.z)
	if flat.length() < r + room:
		flat = (flat if flat.length() > 0.01 else Vector2(0, -1)).normalized() * (r + room)
	var out := axis * Vector3(flat.x, local.y, flat.y)
	out.y = maxf(out.y, 0.04)
	return out
