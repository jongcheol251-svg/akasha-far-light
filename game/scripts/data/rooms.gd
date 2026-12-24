class_name Rooms
extends RefCounted
## 지역마다 손으로 설계한 전투 방의 모양. 좌우로 뒤집어서도 나온다.
## outer: 바깥 테두리, holes: 뚫린 곳, doors: 문 자리(왼쪽부터, 테두리 위), center: 보상, start: 시작. 점은 Vector2(x, z), z가 작을수록 화면 위
## 규칙: 길의 폭은 6 이상, 가운데가 (0, 0). run_room_tests.gd가 모든 모양을 검사한다

const ALL := {
	"starfall": [
		{"name": "골목 모퉁이", "outer": [Vector2(-15, -14), Vector2(18, -14), Vector2(18, 0), Vector2(-3, 0), Vector2(-5, 2), Vector2(-5, 14), Vector2(-18, 14), Vector2(-18, -11)],
			"doors": [Vector2(-9, -14), Vector2(5, -14), Vector2(18, -7)], "center": Vector2(-7, -6), "start": Vector2(-11.5, 9.5)},
		{"name": "승강장이 딸린 도로", "outer": [Vector2(-21, -1), Vector2(-12, -1), Vector2(-12, -11), Vector2(9, -11), Vector2(9, -1), Vector2(21, -1), Vector2(21, 11), Vector2(-21, 11)],
			"doors": [Vector2(-7, -11), Vector2(4, -11), Vector2(21, 5)], "center": Vector2(-1, 0), "start": Vector2(-14, 6)},
		{"name": "옥상 두 개와 다리", "outer": [Vector2(-20, -6), Vector2(-4, -6), Vector2(-4, -4), Vector2(4, -4), Vector2(4, -13.5), Vector2(20, -13.5), Vector2(20, 6), Vector2(4, 6), Vector2(4, 4),
				Vector2(-4, 4), Vector2(-4, 13.5), Vector2(-20, 13.5)],
			"doors": [Vector2(8, -13.5), Vector2(16, -13.5), Vector2(20, -3)], "center": Vector2(0, 0), "start": Vector2(-12, 9)},
		{"name": "십자 교차로", "outer": [Vector2(-7, -15), Vector2(7, -15), Vector2(7, -9), Vector2(9.5, -6.5), Vector2(18, -6.5), Vector2(18, 6.5), Vector2(9.5, 6.5), Vector2(7, 9), Vector2(7, 15),
				Vector2(-7, 15), Vector2(-7, 9), Vector2(-9.5, 6.5), Vector2(-18, 6.5), Vector2(-18, -6.5), Vector2(-9.5, -6.5), Vector2(-7, -9)],
			"doors": [Vector2(-18, 0), Vector2(0, -15), Vector2(18, 0)], "center": Vector2(0, 0), "start": Vector2(0, 11)},
		{"name": "안뜰을 두른 옥상", "outer": [Vector2(-13, -13), Vector2(13, -13), Vector2(17, -9), Vector2(17, 9), Vector2(13, 13), Vector2(-13, 13), Vector2(-17, 9), Vector2(-17, -9)],
			"holes": [[Vector2(-4, -4), Vector2(4, -4), Vector2(7, -1.5), Vector2(7, 1.5), Vector2(4, 4), Vector2(-4, 4), Vector2(-7, 1.5), Vector2(-7, -1.5)]],
			"doors": [Vector2(-9, -13), Vector2(0, -13), Vector2(9, -13)], "center": Vector2(0, -7.5), "start": Vector2(0, 8.5)},
		{"name": "끊긴 고가도로", "outer": [Vector2(-17, -13), Vector2(-5, -13), Vector2(-5, 0), Vector2(5, 0), Vector2(5, -13), Vector2(17, -13), Vector2(17, 13), Vector2(-17, 13)],
			"doors": [Vector2(-11, -13), Vector2(11, -13), Vector2(17, -5)], "center": Vector2(0, 4), "start": Vector2(0, 9.5)},
	],
}
