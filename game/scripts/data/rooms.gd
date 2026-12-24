class_name Rooms
extends RefCounted
## 지역마다 손으로 설계한 전투 방의 모양. 좌우로 뒤집어서도 나온다.
## outer: 바깥 테두리, holes: 뚫린 곳, shallows: 걸어서 건너는 얕은 물(젖어서 느려진다), doors: 문 자리(왼쪽부터, 테두리 위), center: 보상, start: 시작. 점은 Vector2(x, z), z가 작을수록 화면 위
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
	"ohsone": [
		{"name": "초승달 해변", "outer": [Vector2(-9, -13), Vector2(9, -13), Vector2(15, -9), Vector2(18, -3), Vector2(18, 6), Vector2(15, 12), Vector2(9, 13), Vector2(-9, 13), Vector2(-15, 12), Vector2(-18, 6), Vector2(-18, -3), Vector2(-15, -9)],
			"holes": [[Vector2(-4, -2), Vector2(4, -2), Vector2(7.5, 1), Vector2(7.5, 4), Vector2(5, 6), Vector2(-5, 6), Vector2(-7.5, 4), Vector2(-7.5, 1)]],
			"shallows": [[Vector2(-7.5, 4), Vector2(-5, 6), Vector2(5, 6), Vector2(7.5, 4), Vector2(9.5, 7), Vector2(9, 13), Vector2(-9, 13), Vector2(-9.5, 7)]],
			"doors": [Vector2(-18, 1), Vector2(0, -13), Vector2(18, 1)], "center": Vector2(0, -7.5), "start": Vector2(-12.5, 5)},
		{"name": "두 섬과 여울", "outer": [Vector2(-17, -12), Vector2(-7, -12), Vector2(-4, -9.5), Vector2(4, -9.5), Vector2(7, -12), Vector2(17, -12), Vector2(20, -9), Vector2(20, 6), Vector2(16, 12), Vector2(8, 12), Vector2(4, 9), Vector2(-4, 9), Vector2(-8, 12), Vector2(-16, 12), Vector2(-20, 6), Vector2(-20, -9)],
			"shallows": [[Vector2(-3.5, -3), Vector2(3.5, -3), Vector2(5.5, 2), Vector2(5, 9.75), Vector2(4, 9), Vector2(-4, 9), Vector2(-5, 9.75), Vector2(-5.5, 2)]],
			"doors": [Vector2(-12, -12), Vector2(12, -12), Vector2(20, -2)], "center": Vector2(0, -6), "start": Vector2(-12, 7)},
		{"name": "세 섬", "outer": [Vector2(-7, -14), Vector2(7, -14), Vector2(9, -11), Vector2(9, -6), Vector2(12, -2), Vector2(18, -2), Vector2(20, 1), Vector2(20, 10), Vector2(17, 14), Vector2(8, 14), Vector2(5, 11), Vector2(-5, 11), Vector2(-8, 14), Vector2(-17, 14), Vector2(-20, 10), Vector2(-20, 1), Vector2(-18, -2), Vector2(-12, -2), Vector2(-9, -6), Vector2(-9, -11)],
			"shallows": [[Vector2(-9, -6), Vector2(-2.5, -6), Vector2(-2.5, 4), Vector2(2.5, 4), Vector2(2.5, -6), Vector2(9, -6), Vector2(12, -2), Vector2(7, 2), Vector2(5, 11), Vector2(-5, 11), Vector2(-7, 2), Vector2(-12, -2)]],
			"doors": [Vector2(-20, 5.5), Vector2(0, -14), Vector2(20, 5.5)], "center": Vector2(0, 1), "start": Vector2(-13, 8)},
		{"name": "산호 웅덩이", "outer": [Vector2(-6, -14), Vector2(6, -14), Vector2(12, -11), Vector2(16, -5), Vector2(16, 5), Vector2(12, 11), Vector2(6, 14), Vector2(-6, 14), Vector2(-12, 11), Vector2(-16, 5), Vector2(-16, -5), Vector2(-12, -11)],
			"shallows": [[Vector2(-3, -6), Vector2(3, -6), Vector2(6, -3.5), Vector2(7, 0), Vector2(6, 3.5), Vector2(3, 6), Vector2(-3, 6), Vector2(-6, 3.5), Vector2(-7, 0), Vector2(-6, -3.5)]],
			"doors": [Vector2(-16, 0), Vector2(0, -14), Vector2(16, 0)], "center": Vector2(0, -9.5), "start": Vector2(0, 10)},
		{"name": "무너진 제방", "outer": [Vector2(-21, -6), Vector2(-13, -6), Vector2(-11, -10), Vector2(-2, -10), Vector2(0, -7), Vector2(8, -7), Vector2(10, -9), Vector2(21, -9), Vector2(21, 6), Vector2(12, 6), Vector2(10, 10), Vector2(-1, 10), Vector2(-3, 7), Vector2(-12, 7), Vector2(-14, 9), Vector2(-21, 9)],
			"shallows": [[Vector2(-9, -10), Vector2(-4, -10), Vector2(-6, 0), Vector2(-5, 7), Vector2(-10, 7), Vector2(-11, 0)], [Vector2(4.5, -7), Vector2(8, -7), Vector2(9, 1), Vector2(7, 10), Vector2(2, 10), Vector2(4, 2)]],
			"doors": [Vector2(-17, -6), Vector2(2, -7), Vector2(16, -9)], "center": Vector2(0, 0), "start": Vector2(-16, 4)},
		{"name": "신전의 물길", "outer": [Vector2(-17, -10), Vector2(-14, -13), Vector2(14, -13), Vector2(17, -10), Vector2(17, 10), Vector2(14, 13), Vector2(-14, 13), Vector2(-17, 10)],
			"shallows": [[Vector2(-8.5, -13), Vector2(-4.5, -13), Vector2(-4.5, -3), Vector2(-8.5, -3)], [Vector2(-8.5, 3), Vector2(-4.5, 3), Vector2(-4.5, 13), Vector2(-8.5, 13)], [Vector2(4.5, -13), Vector2(8.5, -13), Vector2(8.5, -3), Vector2(4.5, -3)], [Vector2(4.5, 3), Vector2(8.5, 3), Vector2(8.5, 13), Vector2(4.5, 13)]],
			"doors": [Vector2(-12, -13), Vector2(0, -13), Vector2(12, -13)], "center": Vector2(0, -5), "start": Vector2(0, 9)},
	],
}
