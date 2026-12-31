class_name Giant
extends Node3D
## 챌린지 보스의 임시 몸. 상자를 이어 붙인 인형이며, 걷고, 팔을 들어 겨누고, 내리친다. 규칙과는 이어지지 않는다.
## FIGURES: 관절 → {at(관절의 자리), swing(어떻게 움직이는가), parts([크기, 자리, 색, 기울기(도), 빛나는 세기])}
## swing: body(숨쉬기), arm(겨눌 때 들고 때릴 때 내린다. side로 좌우), leg(걸음. beat로 엇갈림), head(두리번거림), orbit(주위를 돈다), shell(합체를 풀면 사라진다)

const STEEL := Color(0.24, 0.26, 0.36)
const PALE := Color(0.78, 0.8, 0.9)
const RED := Color(0.84, 0.2, 0.18)
const BLUE := Color(0.22, 0.46, 0.92)
const GREEN := Color(0.2, 0.62, 0.34)
const GOLD := Color(1.0, 0.78, 0.3)
const SHELL := Color(0.8, 0.2, 0.14)
const BELLY := Color(0.98, 0.72, 0.5)
const FUR := Color(0.3, 0.5, 0.42)
const HORN := Color(0.86, 0.96, 0.78)
const SKIN := Color(0.78, 0.26, 0.2)
const IRON := Color(0.2, 0.19, 0.24)
const VOID := Color(0.13, 0.09, 0.24)
const VIOLET := Color(0.62, 0.38, 1.0)

static var FIGURES: Dictionary = {
	"trinity": {
		"body": {"at": Vector3(0, 1.7, 0), "swing": "body", "parts": [[Vector3(1.2, 1.0, 0.8), Vector3(0, 0.1, 0), STEEL], [Vector3(0.5, 0.4, 0.2), Vector3(0, 0.75, 0.62), GOLD, Vector3.ZERO, 1.6]]},
		"chest": {"at": Vector3(0, 2.4, 0), "swing": "shell", "parts": [[Vector3(1.9, 1.1, 1.1), Vector3.ZERO, RED], [Vector3(2.0, 0.22, 1.16), Vector3(0, -0.42, 0), PALE], [Vector3(0.9, 0.5, 0.3), Vector3(0, 0.12, 0.6), Color(0.55, 0.9, 1.0), Vector3(-14, 0, 0), 1.4],
			[Vector3(2.6, 0.14, 0.9), Vector3(-1.7, 0.7, -0.7), RED, Vector3(0, 18, 26)], [Vector3(2.6, 0.14, 0.9), Vector3(1.7, 0.7, -0.7), RED, Vector3(0, -18, -26)]]},
		"head": {"at": Vector3(0, 3.2, 0.1), "swing": "head", "parts": [[Vector3(0.62, 0.56, 0.62), Vector3(0, 0.2, 0), PALE], [Vector3(0.5, 0.12, 0.1), Vector3(0, 0.24, 0.32), Color(0.4, 1.0, 0.9), Vector3.ZERO, 3.0], [Vector3(0.1, 0.62, 0.1), Vector3(-0.28, 0.6, 0.1), GOLD, Vector3(0, 0, 24)], [Vector3(0.1, 0.62, 0.1), Vector3(0.28, 0.6, 0.1), GOLD, Vector3(0, 0, -24)]]},
		"arm_r": {"at": Vector3(1.35, 2.7, 0), "swing": "arm", "side": 1.0, "parts": [[Vector3(0.8, 0.7, 0.9), Vector3(0.1, 0.1, 0), RED], [Vector3(0.45, 1.3, 0.5), Vector3(0.15, -0.8, 0), STEEL], [Vector3(0.16, 0.34, 3.2), Vector3(0.15, -1.4, 1.7), Color(1.0, 0.5, 0.25), Vector3.ZERO, 1.8]]},
		"arm_l": {"at": Vector3(-1.35, 2.7, 0), "swing": "arm", "side": -0.6, "parts": [[Vector3(0.8, 0.7, 0.9), Vector3(-0.1, 0.1, 0), BLUE], [Vector3(0.7, 1.1, 0.7), Vector3(-0.15, -0.7, 0), BLUE], [Vector3(0.3, 0.3, 1.8), Vector3(-0.32, -1.1, 0.9), PALE], [Vector3(0.3, 0.3, 1.8), Vector3(0.06, -1.1, 0.9), PALE], [Vector3(0.6, 0.2, 0.1), Vector3(-0.13, -1.1, 1.82), Color(0.4, 0.8, 1.0), Vector3.ZERO, 3.0]]},
		"pods": {"at": Vector3(0, 3.0, -0.7), "swing": "shell", "parts": [[Vector3(0.7, 0.8, 0.9), Vector3(-0.75, 0.2, 0), GREEN], [Vector3(0.7, 0.8, 0.9), Vector3(0.75, 0.2, 0), GREEN], [Vector3(0.4, 0.12, 0.4), Vector3(-0.75, 0.66, 0), Color(0.75, 1.0, 0.4), Vector3.ZERO, 2.0], [Vector3(0.4, 0.12, 0.4), Vector3(0.75, 0.66, 0), Color(0.75, 1.0, 0.4), Vector3.ZERO, 2.0]]},
		"leg_l": {"at": Vector3(-0.55, 1.4, 0), "swing": "leg", "beat": 0.0, "parts": [[Vector3(0.6, 0.8, 0.7), Vector3(0, -0.3, 0), STEEL], [Vector3(0.8, 0.8, 1.1), Vector3(0, -1.0, 0.1), GREEN]]},
		"leg_r": {"at": Vector3(0.55, 1.4, 0), "swing": "leg", "beat": PI, "parts": [[Vector3(0.6, 0.8, 0.7), Vector3(0, -0.3, 0), STEEL], [Vector3(0.8, 0.8, 1.1), Vector3(0, -1.0, 0.1), GREEN]]}},
	"emperor_crab": {
		"body": {"at": Vector3(0, 1.2, 0), "swing": "body", "parts": [[Vector3(3.0, 0.9, 2.1), Vector3(0, 0.1, 0), SHELL], [Vector3(2.4, 0.5, 1.6), Vector3(0, 0.7, -0.1), SHELL.lightened(0.1)], [Vector3(2.7, 0.3, 1.8), Vector3(0, -0.4, 0.05), BELLY],
			[Vector3(0.3, 0.5, 0.3), Vector3(-1.1, 1.0, -0.4), HORN], [Vector3(0.3, 0.7, 0.3), Vector3(-0.5, 1.15, -0.6), HORN], [Vector3(0.3, 0.7, 0.3), Vector3(0.5, 1.15, -0.6), HORN], [Vector3(0.3, 0.5, 0.3), Vector3(1.1, 1.0, -0.4), HORN],
			[Vector3(1.3, 0.24, 1.0), Vector3(0, 1.1, 0.2), GOLD], [Vector3(0.2, 0.5, 0.2), Vector3(-0.5, 1.4, 0.55), GOLD], [Vector3(0.24, 0.7, 0.24), Vector3(0, 1.5, 0.6), GOLD], [Vector3(0.2, 0.5, 0.2), Vector3(0.5, 1.4, 0.55), GOLD], [Vector3(0.2, 0.2, 0.1), Vector3(0, 1.3, 0.75), Color(0.35, 0.8, 1.0), Vector3.ZERO, 2.4]]},
		"head": {"at": Vector3(0, 1.5, 1.0), "swing": "head", "parts": [[Vector3(0.12, 0.5, 0.12), Vector3(-0.45, 0.2, 0), SHELL], [Vector3(0.12, 0.5, 0.12), Vector3(0.45, 0.2, 0), SHELL], [Vector3(0.32, 0.32, 0.32), Vector3(-0.45, 0.56, 0), Color(0.06, 0.05, 0.08)], [Vector3(0.32, 0.32, 0.32), Vector3(0.45, 0.56, 0), Color(0.06, 0.05, 0.08)],
			[Vector3(0.12, 0.12, 0.05), Vector3(-0.4, 0.62, 0.17), Color.WHITE, Vector3.ZERO, 2.0], [Vector3(0.12, 0.12, 0.05), Vector3(0.5, 0.62, 0.17), Color.WHITE, Vector3.ZERO, 2.0]]},
		"arm_r": {"at": Vector3(1.6, 1.3, 0.7), "swing": "arm", "side": 1.0, "parts": [[Vector3(0.5, 0.5, 1.2), Vector3(0.4, 0, 0.5), SHELL], [Vector3(1.2, 0.9, 1.3), Vector3(0.6, 0.15, 1.6), SHELL.lightened(0.06)], [Vector3(0.44, 0.6, 1.3), Vector3(0.95, 0.15, 2.7), BELLY, Vector3(0, -12, 0)], [Vector3(0.36, 0.5, 1.1), Vector3(0.25, 0.15, 2.6), BELLY, Vector3(0, 14, 0)]]},
		"arm_l": {"at": Vector3(-1.6, 1.3, 0.7), "swing": "arm", "side": -1.0, "parts": [[Vector3(0.5, 0.5, 1.2), Vector3(-0.4, 0, 0.5), SHELL], [Vector3(1.2, 0.9, 1.3), Vector3(-0.6, 0.15, 1.6), SHELL.lightened(0.06)], [Vector3(0.44, 0.6, 1.3), Vector3(-0.95, 0.15, 2.7), BELLY, Vector3(0, 12, 0)], [Vector3(0.36, 0.5, 1.1), Vector3(-0.25, 0.15, 2.6), BELLY, Vector3(0, -14, 0)]]},
		"leg_1": {"at": Vector3(-1.4, 1.1, 0.3), "swing": "side_leg", "beat": 0.0, "parts": [[Vector3(1.3, 0.26, 0.3), Vector3(-0.6, 0.2, 0), SHELL, Vector3(0, 0, -20)], [Vector3(0.24, 1.4, 0.26), Vector3(-1.25, -0.3, 0), BELLY, Vector3(0, 0, -14)]]},
		"leg_2": {"at": Vector3(-1.4, 1.1, -0.3), "swing": "side_leg", "beat": 2.0, "parts": [[Vector3(1.4, 0.26, 0.3), Vector3(-0.65, 0.25, 0), SHELL, Vector3(0, 0, -20)], [Vector3(0.24, 1.5, 0.26), Vector3(-1.4, -0.3, 0), BELLY, Vector3(0, 0, -14)]]},
		"leg_3": {"at": Vector3(-1.3, 1.1, -0.8), "swing": "side_leg", "beat": 4.0, "parts": [[Vector3(1.2, 0.26, 0.3), Vector3(-0.55, 0.2, -0.1), SHELL, Vector3(0, 0, -20)], [Vector3(0.24, 1.4, 0.26), Vector3(-1.15, -0.3, -0.1), BELLY, Vector3(0, 0, -14)]]},
		"leg_4": {"at": Vector3(1.4, 1.1, 0.3), "swing": "side_leg", "beat": 1.0, "parts": [[Vector3(1.3, 0.26, 0.3), Vector3(0.6, 0.2, 0), SHELL, Vector3(0, 0, 20)], [Vector3(0.24, 1.4, 0.26), Vector3(1.25, -0.3, 0), BELLY, Vector3(0, 0, 14)]]},
		"leg_5": {"at": Vector3(1.4, 1.1, -0.3), "swing": "side_leg", "beat": 3.0, "parts": [[Vector3(1.4, 0.26, 0.3), Vector3(0.65, 0.25, 0), SHELL, Vector3(0, 0, 20)], [Vector3(0.24, 1.5, 0.26), Vector3(1.4, -0.3, 0), BELLY, Vector3(0, 0, 14)]]},
		"leg_6": {"at": Vector3(1.3, 1.1, -0.8), "swing": "side_leg", "beat": 5.0, "parts": [[Vector3(1.2, 0.26, 0.3), Vector3(0.55, 0.2, -0.1), SHELL, Vector3(0, 0, 20)], [Vector3(0.24, 1.4, 0.26), Vector3(1.15, -0.3, -0.1), BELLY, Vector3(0, 0, 14)]]}},
	"forest_stag": {
		"body": {"at": Vector3(0, 2.0, 0), "swing": "body", "parts": [[Vector3(1.1, 1.1, 2.4), Vector3.ZERO, FUR], [Vector3(1.2, 0.4, 2.0), Vector3(0, 0.55, -0.1), Color(0.24, 0.42, 0.2)], [Vector3(0.9, 0.3, 0.9), Vector3(0.2, 0.8, -0.5), Color(0.4, 0.62, 0.28)], [Vector3(0.7, 0.9, 0.5), Vector3(0, -0.1, 1.2), Color(0.7, 0.8, 0.68)],
			[Vector3(0.2, 0.2, 0.2), Vector3(-0.4, 0.86, 0.4), Color(1.0, 0.75, 0.85), Vector3.ZERO, 1.0], [Vector3(0.2, 0.2, 0.2), Vector3(0.45, 0.84, 0.1), Color(1.0, 0.95, 0.6), Vector3.ZERO, 1.0], [Vector3(0.3, 0.3, 0.5), Vector3(0, 0.4, -1.3), Color(0.8, 0.9, 0.78)]]},
		"head": {"at": Vector3(0, 2.5, 1.1), "swing": "arm", "side": 0.55, "parts": [[Vector3(0.55, 1.2, 0.6), Vector3(0, 0.45, 0.15), FUR, Vector3(24, 0, 0)], [Vector3(0.6, 0.55, 1.0), Vector3(0, 1.1, 0.7), FUR.lightened(0.08)], [Vector3(0.3, 0.3, 0.3), Vector3(0, 1.0, 1.25), Color(0.12, 0.14, 0.14)],
			[Vector3(0.1, 0.16, 0.2), Vector3(-0.32, 1.2, 0.8), Color(0.6, 1.0, 0.95), Vector3.ZERO, 3.0], [Vector3(0.1, 0.16, 0.2), Vector3(0.32, 1.2, 0.8), Color(0.6, 1.0, 0.95), Vector3.ZERO, 3.0],
			[Vector3(0.16, 1.4, 0.16), Vector3(-0.6, 2.0, 0.4), HORN, Vector3(0, 0, 32), 0.6], [Vector3(0.16, 1.4, 0.16), Vector3(0.6, 2.0, 0.4), HORN, Vector3(0, 0, -32), 0.6], [Vector3(0.14, 1.1, 0.14), Vector3(-1.2, 2.7, 0.4), HORN, Vector3(0, 0, -8), 0.6], [Vector3(0.14, 1.1, 0.14), Vector3(1.2, 2.7, 0.4), HORN, Vector3(0, 0, 8), 0.6],
			[Vector3(0.9, 0.13, 0.13), Vector3(-1.4, 2.25, 0.4), HORN, Vector3(0, 0, -24), 0.6], [Vector3(0.9, 0.13, 0.13), Vector3(1.4, 2.25, 0.4), HORN, Vector3(0, 0, 24), 0.6], [Vector3(0.12, 0.8, 0.12), Vector3(-0.5, 2.7, 0.5), HORN, Vector3(0, 0, -14), 0.6], [Vector3(0.12, 0.8, 0.12), Vector3(0.5, 2.7, 0.5), HORN, Vector3(0, 0, 14), 0.6]]},
		"leg_1": {"at": Vector3(-0.38, 1.6, 0.85), "swing": "leg", "beat": 0.0, "parts": [[Vector3(0.36, 0.9, 0.42), Vector3(0, -0.3, 0), FUR], [Vector3(0.22, 0.9, 0.24), Vector3(0, -1.1, 0.04), Color(0.2, 0.28, 0.24)]]},
		"leg_2": {"at": Vector3(0.38, 1.6, 0.85), "swing": "leg", "beat": PI, "parts": [[Vector3(0.36, 0.9, 0.42), Vector3(0, -0.3, 0), FUR], [Vector3(0.22, 0.9, 0.24), Vector3(0, -1.1, 0.04), Color(0.2, 0.28, 0.24)]]},
		"leg_3": {"at": Vector3(-0.38, 1.6, -0.85), "swing": "leg", "beat": PI, "parts": [[Vector3(0.42, 0.9, 0.55), Vector3(0, -0.3, 0), FUR], [Vector3(0.22, 0.9, 0.24), Vector3(0, -1.1, -0.06), Color(0.2, 0.28, 0.24)]]},
		"leg_4": {"at": Vector3(0.38, 1.6, -0.85), "swing": "leg", "beat": 0.0, "parts": [[Vector3(0.42, 0.9, 0.55), Vector3(0, -0.3, 0), FUR], [Vector3(0.22, 0.9, 0.24), Vector3(0, -1.1, -0.06), Color(0.2, 0.28, 0.24)]]}},
	"oni_boss": {
		"body": {"at": Vector3(0, 1.9, 0), "swing": "body", "parts": [[Vector3(1.7, 1.2, 1.1), Vector3(0, 0.4, 0), SKIN], [Vector3(1.4, 0.8, 1.0), Vector3(0, -0.4, 0.1), SKIN.lightened(0.12)], [Vector3(1.6, 0.6, 1.1), Vector3(0, -0.9, 0), Color(0.86, 0.66, 0.24)], [Vector3(0.3, 0.6, 1.14), Vector3(-0.4, -0.9, 0), Color(0.18, 0.13, 0.1)], [Vector3(0.3, 0.6, 1.14), Vector3(0.35, -0.9, 0), Color(0.18, 0.13, 0.1)],
			[Vector3(1.9, 0.3, 0.2), Vector3(0, 0.3, 0.6), Color(0.92, 0.88, 0.76), Vector3(0, 0, 32)], [Vector3(0.3, 0.3, 0.3), Vector3(0.0, 0.3, 0.68), Color(0.92, 0.88, 0.76)]]},
		"head": {"at": Vector3(0, 3.0, 0.15), "swing": "head", "parts": [[Vector3(0.9, 0.85, 0.85), Vector3(0, 0.3, 0), SKIN], [Vector3(1.25, 0.9, 0.7), Vector3(0, 0.45, -0.3), Color(0.94, 0.9, 0.86)], [Vector3(0.16, 0.7, 0.16), Vector3(-0.32, 1.0, 0.2), HORN, Vector3(0, 0, 14)], [Vector3(0.16, 0.7, 0.16), Vector3(0.32, 1.0, 0.2), HORN, Vector3(0, 0, -14)],
			[Vector3(0.22, 0.1, 0.06), Vector3(-0.22, 0.42, 0.44), GOLD, Vector3(0, 0, -16), 2.6], [Vector3(0.22, 0.1, 0.06), Vector3(0.22, 0.42, 0.44), GOLD, Vector3(0, 0, 16), 2.6], [Vector3(0.6, 0.14, 0.08), Vector3(0, 0.08, 0.44), Color(0.2, 0.06, 0.06)], [Vector3(0.1, 0.26, 0.1), Vector3(-0.24, 0.12, 0.48), Color.WHITE], [Vector3(0.1, 0.26, 0.1), Vector3(0.24, 0.12, 0.48), Color.WHITE]]},
		"arm_r": {"at": Vector3(1.15, 2.6, 0), "swing": "arm", "side": 1.0, "parts": [[Vector3(0.65, 0.7, 0.7), Vector3(0.1, 0, 0), SKIN], [Vector3(0.5, 1.2, 0.55), Vector3(0.2, -0.8, 0), SKIN], [Vector3(0.26, 0.26, 1.2), Vector3(0.2, -1.4, 0.5), Color(0.4, 0.26, 0.16)], [Vector3(0.62, 0.62, 2.2), Vector3(0.2, -1.4, 2.1), IRON], [Vector3(0.8, 0.14, 0.14), Vector3(0.2, -1.4, 1.5), PALE], [Vector3(0.8, 0.14, 0.14), Vector3(0.2, -1.4, 2.1), PALE], [Vector3(0.8, 0.14, 0.14), Vector3(0.2, -1.4, 2.7), PALE], [Vector3(0.14, 0.8, 0.14), Vector3(0.2, -1.4, 1.8), PALE], [Vector3(0.14, 0.8, 0.14), Vector3(0.2, -1.4, 2.4), PALE]]},
		"arm_l": {"at": Vector3(-1.15, 2.6, 0), "swing": "arm", "side": -0.5, "parts": [[Vector3(0.65, 0.7, 0.7), Vector3(-0.1, 0, 0), SKIN], [Vector3(0.5, 1.2, 0.55), Vector3(-0.2, -0.8, 0), SKIN], [Vector3(0.6, 0.6, 0.6), Vector3(-0.2, -1.5, 0.3), Color(0.55, 0.32, 0.16)], [Vector3(0.36, 0.36, 0.36), Vector3(-0.2, -1.1, 0.4), Color(0.66, 0.42, 0.22)]]},
		"leg_l": {"at": Vector3(-0.45, 1.0, 0), "swing": "leg", "beat": 0.0, "parts": [[Vector3(0.6, 0.8, 0.65), Vector3(0, -0.35, 0), SKIN], [Vector3(0.7, 0.24, 1.0), Vector3(0, -0.85, 0.15), Color(0.3, 0.18, 0.12)]]},
		"leg_r": {"at": Vector3(0.45, 1.0, 0), "swing": "leg", "beat": PI, "parts": [[Vector3(0.6, 0.8, 0.65), Vector3(0, -0.35, 0), SKIN], [Vector3(0.7, 0.24, 1.0), Vector3(0, -0.85, 0.15), Color(0.3, 0.18, 0.12)]]}},
	"void_god": {
		"body": {"at": Vector3(0, 2.4, 0), "swing": "body", "parts": [[Vector3(1.5, 1.7, 1.2), Vector3.ZERO, VOID], [Vector3(1.9, 0.7, 1.5), Vector3(0, -0.9, 0), VOID.lightened(0.06)], [Vector3(1.3, 0.8, 1.1), Vector3(0, -1.5, 0), VOID.lightened(0.1)], [Vector3(0.7, 0.6, 0.6), Vector3(0, -2.0, 0), VIOLET, Vector3.ZERO, 0.7],
			[Vector3(1.0, 0.7, 0.16), Vector3(0, 0.2, 0.6), Color(0.96, 0.94, 1.0), Vector3.ZERO, 1.2], [Vector3(0.36, 0.6, 0.12), Vector3(0, 0.2, 0.7), VIOLET, Vector3.ZERO, 3.0], [Vector3(0.14, 0.44, 0.1), Vector3(0, 0.2, 0.78), Color(0.02, 0.01, 0.05)]]},
		"crown": {"at": Vector3(0, 3.6, 0), "swing": "orbit", "beat": 0.5, "parts": [[Vector3(0.16, 0.9, 0.16), Vector3(0, 0.1, 0.9), PALE, Vector3(16, 0, 0), 0.9], [Vector3(0.16, 0.9, 0.16), Vector3(0.78, 0.1, -0.45), PALE, Vector3(-8, 0, -14), 0.9], [Vector3(0.16, 0.9, 0.16), Vector3(-0.78, 0.1, -0.45), PALE, Vector3(-8, 0, 14), 0.9]]},
		"stones": {"at": Vector3(0, 2.0, 0), "swing": "orbit", "beat": -0.8, "parts": [[Vector3(0.5, 0.7, 0.5), Vector3(2.1, 0.2, 0), VOID.lightened(0.16)], [Vector3(0.4, 0.5, 0.4), Vector3(-1.1, 0.8, 1.8), VOID.lightened(0.2)], [Vector3(0.6, 0.5, 0.5), Vector3(-1.0, -0.4, -1.8), VOID.lightened(0.12)], [Vector3(0.14, 0.14, 0.14), Vector3(2.1, 0.2, 0.28), VIOLET, Vector3.ZERO, 3.0]]},
		"arm_r": {"at": Vector3(1.0, 2.9, 0), "swing": "arm", "side": 1.0, "parts": [[Vector3(0.36, 1.6, 0.4), Vector3(0.6, -0.4, 0.1), VOID.lightened(0.08), Vector3(0, 0, 30)], [Vector3(0.7, 0.6, 0.5), Vector3(1.1, -1.2, 0.3), VIOLET.darkened(0.4)], [Vector3(0.14, 0.6, 0.14), Vector3(0.9, -1.7, 0.4), PALE], [Vector3(0.14, 0.7, 0.14), Vector3(1.1, -1.75, 0.45), PALE], [Vector3(0.14, 0.6, 0.14), Vector3(1.32, -1.7, 0.4), PALE]]},
		"arm_l": {"at": Vector3(-1.0, 2.9, 0), "swing": "arm", "side": -1.0, "parts": [[Vector3(0.36, 1.6, 0.4), Vector3(-0.6, -0.4, 0.1), VOID.lightened(0.08), Vector3(0, 0, -30)], [Vector3(0.7, 0.6, 0.5), Vector3(-1.1, -1.2, 0.3), VIOLET.darkened(0.4)], [Vector3(0.14, 0.6, 0.14), Vector3(-0.9, -1.7, 0.4), PALE], [Vector3(0.14, 0.7, 0.14), Vector3(-1.1, -1.75, 0.45), PALE], [Vector3(0.14, 0.6, 0.14), Vector3(-1.32, -1.7, 0.4), PALE]]}},
}
## 두 번째 막대에서 입는 빛
const AURAS := {"trinity": Color(1.0, 0.75, 0.3), "emperor_crab": Color(0.5, 0.9, 1.0), "forest_stag": Color(0.7, 0.95, 1.0), "oni_boss": Color(1.0, 0.45, 0.2), "void_god": Color(0.7, 0.45, 1.0)}

var kind: String = ""
var foe: Foe = null
var _joints: Dictionary = {}
var _clock: float = 0.0
var _last: Vector3 = Vector3.INF
var _gait: float = 0.0
var _stride: float = 0.0
var _shed: bool = false


## owner_foe가 없으면 가만히 선 그림이다(대결 장면)
static func make(title: String, owner_foe: Foe = null) -> Giant:
	var out := Giant.new()
	out.kind = title
	out.foe = owner_foe
	for id: String in FIGURES[title]:
		var about: Dictionary = FIGURES[title][id]
		var joint := Node3D.new()
		joint.position = about["at"]
		out.add_child(joint)
		out._joints[id] = joint
		for part: Array in about["parts"]:
			var mesh := BoxMesh.new()
			mesh.size = part[0]
			var glow: float = part[4] if part.size() > 4 else 0.0
			# 번쩍임이 색을 바꾸므로 재질을 나누어 쓰지 않는다
			var skin: StandardMaterial3D = (StageSet.light(part[2], glow) if glow > 0.0 else StageSet.flat(part[2])).duplicate()
			var node := Shapes.instance(mesh, skin, part[1])
			node.rotation_degrees = part[3] if part.size() > 3 else Vector3.ZERO
			joint.add_child(node)
			if owner_foe != null:
				owner_foe.paint(node)
	return out


func shed(on: bool) -> void:
	_shed = on


func awaken(_bar: int) -> void:
	Plume.cubes(self, 34, 0.9, 1.6, AURAS[kind], 1.0, 3.4, 0.16).gravity = Vector3(0, 1.6, 0)


func _process(delta: float) -> void:
	_clock += delta
	var raise := 0.0
	if foe != null:
		if _last != Vector3.INF:
			var moved := Shapes.flat_distance(_last, foe.position)
			_gait += minf(moved, 0.6) * 2.4
			_stride = lerpf(_stride, clampf(moved / maxf(delta, 0.001) / 3.0, 0.0, 1.0), minf(delta * 8.0, 1.0))
		_last = foe.position
		if foe.attack == Enemy.Attack.WINDUP and foe.current != null:
			raise = clampf(foe.attack_time / maxf(foe.current.windup() * 0.6, 0.1), 0.0, 1.0)
		elif foe.attack == Enemy.Attack.ACTIVE:
			raise = -0.75
	# 도트가 떨리지 않게 조금씩 끊어 움직인다
	var now := snappedf(_clock, 1.0 / 12.0)
	for id: String in _joints:
		var about: Dictionary = FIGURES[kind][id]
		var joint: Node3D = _joints[id]
		var at: Vector3 = about["at"]
		match about["swing"]:
			"body":
				joint.position.y = at.y + 0.07 * sin(now * 2.6)
			"head":
				joint.position.y = at.y + 0.07 * sin(now * 2.6 + 0.5)
				joint.rotation = Vector3(0.12 * raise, 0.16 * sin(now * 0.9), 0)
			"arm":
				var side: float = about["side"]
				joint.position.y = at.y + 0.07 * sin(now * 2.6 + 0.3)
				var goal := Vector3(-1.25 * raise * absf(side) + 0.06 * sin(now * 2.0), 0.35 * raise * side, 0.12 * side * maxf(raise, 0.0))
				joint.rotation = joint.rotation.lerp(goal, minf(delta * (22.0 if raise < 0.0 else 9.0), 1.0))
			"leg":
				joint.rotation.x = sin(_gait + float(about["beat"])) * 0.55 * _stride
			"side_leg":
				joint.rotation.z = sin(_gait * 1.6 + float(about["beat"])) * 0.26 * _stride
				joint.position.y = at.y + maxf(sin(_gait * 1.6 + float(about["beat"])), 0.0) * 0.14 * _stride
			"orbit":
				joint.rotation.y = now * float(about["beat"])
				joint.position.y = at.y + 0.12 * sin(now * 1.7 + float(about["beat"]))
			"shell":
				joint.scale = joint.scale.lerp(Vector3.ONE * (0.02 if _shed else 1.0), minf(delta * 10.0, 1.0))


## 대결 장면과 그림에 쓰는 한 장. 따로 그려 둔 화면의 그림을 돌려준다
static func portrait(title: String, parent: Node) -> Texture2D:
	var view := SubViewport.new()
	view.size = Vector2i(320, 320)
	view.own_world_3d = true
	view.transparent_bg = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	parent.add_child(view)
	var figure := make(title)
	figure.rotation.y = -0.5
	view.add_child(figure)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 35, 0)
	sun.light_energy = 1.5
	view.add_child(sun)
	var room := WorldEnvironment.new()
	room.environment = Environment.new()
	room.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	room.environment.ambient_light_color = Color(0.6, 0.65, 0.85)
	room.environment.ambient_light_energy = 0.8
	view.add_child(room)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 6.4
	camera.position = Vector3(0, 4.2, 9)
	view.add_child(camera)
	camera.look_at_from_position(camera.position, Vector3(0, 2.3, 0))
	return view.get_texture()
