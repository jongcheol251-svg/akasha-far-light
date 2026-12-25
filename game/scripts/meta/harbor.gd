class_name Harbor
extends Home
## 모험가 동맹 본부의 항구. 가르간투아의 수도 판타그루엘, 에메랄드해 바닷가. 새로 시작하면 여기에서 눈을 뜬다.
## 북쪽에 본부 건물, 동쪽에 탐사선이 있는 선착장, 남쪽에 해변, 서쪽에 붉은 숲이 있다

const STATIONS := [
	{"id": "board", "name": "탐사선 오르기", "at": Vector3(27, 0, -1.6), "color": Color(0.3, 0.85, 0.8), "spot": "선착장", "reach": 2.6},
	{"id": "party", "name": "파티 모집소", "at": Vector3(4.2, 0, -6.4), "color": Color(0.5, 0.7, 1.0), "spot": "임무 부서"},
	{"id": "training", "name": "훈련장", "at": Vector3(-22.4, 0, 3.6), "color": Color(0.85, 0.6, 0.35), "spot": "훈련생의 뜰"},
	{"id": "talk", "who": "trader", "name": "흑령회 상인", "at": Vector3(19.0, 0, 2.6), "color": Color(0.35, 0.25, 0.5), "shape": "person", "spot": "선착장 좌판"},
]
## 배에서 내렸을 때, 훈련장에서 돌아왔을 때
const FROM_SHIP := Vector3(26.5, 0, 1.6)
const FROM_TRAINING := Vector3(-20, 0, 1.0)
## 본부 앞의 부서 네 곳, 공방, 온실, 식당, 선착장의 짐, 훈련장의 표적
const BLOCKS := [[-10.6, -7.8, 3.4, 0.9], [-4.4, -7.8, 3.4, 0.9], [4.2, -7.8, 3.8, 0.9], [10.6, -7.8, 3.4, 0.9], [12.6, 7.1, 2.4, 1.0], [-10.4, 14.7, 4.0, 1.6], [3.4, 14.7, 5.4, 1.4],
	[20.9, 3.3, 5.0, 1.0], [-24.6, 5.6, 1.0, 1.0], [-22.4, 5.6, 1.0, 1.0], [-20.2, 5.6, 1.0, 1.0]]


func title() -> String:
	return "모험가 동맹 본부"


func place() -> String:
	return "가르간투아 · 판타그루엘"


func side() -> String:
	return "harbor"


func goal() -> String:
	return "board"


func stations() -> Array:
	return STATIONS


func color() -> Color:
	return Color(0.42, 0.38, 0.33)


func shape() -> Dictionary:
	return {"outer": [Vector2(-13, -8.5), Vector2(13, -8.5), Vector2(16, -5.5), Vector2(16, -3), Vector2(32, -3), Vector2(32, 4), Vector2(16, 4), Vector2(16, 6),
			Vector2(13, 9), Vector2(8, 9), Vector2(8, 16), Vector2(-13, 16), Vector2(-13, 9), Vector2(-16, 6.5), Vector2(-28, 7), Vector2(-30, 5), Vector2(-30, -3), Vector2(-28, -5.5), Vector2(-16, -5.5)],
		"holes": [fountain()] + holes_of(BLOCKS), "doors": [Vector2(-6, -8.5), Vector2(0, -8.5), Vector2(6, -8.5)], "center": Vector2(0, 4), "start": Vector2(0, 5)}


## 광장 가운데의 분수(여덟모)
static func fountain() -> Array:
	var out: Array = []
	for i in 8:
		out.append(Vector2.from_angle((i + 0.5) * TAU / 8.0) * 2.3)
	return out
