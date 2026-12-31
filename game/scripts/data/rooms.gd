class_name Rooms
extends RefCounted
## 지역마다 손으로 설계한 전투 방의 모양. 좌우로 뒤집어서도 나온다.
## outer: 바깥 테두리, holes: 뚫린 곳, shallows: 걸어서 건너는 얕은 물(젖어서 느려진다), rifts: 대쉬로 건너는 갈라진 틈(폭 2.6 이하. 걸어서 돌아가는 길이 있어야 한다), drifts: 싸우는 동안 떨어져 나갔다가 다시 붙는 조각(piece는 테두리 밖까지 넉넉히, go는 옮겨 가는 거리. 벌어진 폭은 대쉬로 건넌다), doors: 문 자리(왼쪽부터, 테두리 위), center: 보상, start: 시작. 점은 Vector2(x, z), z가 작을수록 화면 위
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
	"mutulus": [
		{"name": "쓰러진 거목", "outer": [Vector2(-8, -14), Vector2(12, -14), Vector2(18, -9), Vector2(18, 8), Vector2(13, 14), Vector2(-12, 14), Vector2(-18, 9), Vector2(-18, -7), Vector2(-13, -11)],
			"holes": [[Vector2(-8, -1), Vector2(-5, -4), Vector2(6, 1.5), Vector2(8, 4), Vector2(5.5, 6), Vector2(-6, 1.5)]],
			"doors": [Vector2(-18, -2), Vector2(2, -14), Vector2(18, 1)], "center": Vector2(5, -9), "start": Vector2(-6, 9.5)},
		{"name": "숲을 가르는 개울", "outer": [Vector2(-17, -11), Vector2(-9, -11), Vector2(-6, -9), Vector2(6, -9), Vector2(9, -13), Vector2(15, -13), Vector2(20, -8), Vector2(20, 7), Vector2(15, 13), Vector2(4, 13), Vector2(1, 10), Vector2(-7, 10), Vector2(-10, 13), Vector2(-17, 13), Vector2(-20, 9), Vector2(-20, -7)],
			"shallows": [[Vector2(-2, -9), Vector2(3, -9), Vector2(4, -3), Vector2(2, 2), Vector2(4, 8), Vector2(4, 13), Vector2(1, 10), Vector2(-2, 10), Vector2(-3, 3), Vector2(-1, -3)]],
			"doors": [Vector2(-13, -11), Vector2(12, -13), Vector2(20, 0)], "center": Vector2(-12, -4), "start": Vector2(-13, 8)},
		{"name": "뿌리로 이은 두 빈터", "outer": [Vector2(-20, -9), Vector2(-15, -13), Vector2(-7, -13), Vector2(-3, -8), Vector2(4, -6), Vector2(8, -13), Vector2(17, -13), Vector2(20, -9), Vector2(20, 8), Vector2(15, 13), Vector2(8, 13), Vector2(3, 7), Vector2(-4, 6), Vector2(-8, 13), Vector2(-16, 13), Vector2(-20, 9)],
			"doors": [Vector2(-20, -5), Vector2(13, -13), Vector2(20, -3)], "center": Vector2(0, 0), "start": Vector2(-13, 9)},
		{"name": "엘프 왕국의 안뜰", "outer": [Vector2(-13, -13), Vector2(13, -13), Vector2(13, -10), Vector2(18, -10), Vector2(18, 10), Vector2(13, 10), Vector2(13, 13), Vector2(-13, 13), Vector2(-13, 10), Vector2(-18, 10), Vector2(-18, -10), Vector2(-13, -10)],
			"holes": [[Vector2(-10.5, -3.5), Vector2(-5.5, -3.5), Vector2(-5.5, 3.5), Vector2(-10.5, 3.5)], [Vector2(5.5, -3.5), Vector2(10.5, -3.5), Vector2(10.5, 3.5), Vector2(5.5, 3.5)]],
			"doors": [Vector2(-18, 0), Vector2(0, -13), Vector2(18, 0)], "center": Vector2(0, -5), "start": Vector2(0, 9.5)},
		{"name": "베어 낸 자리", "outer": [Vector2(-14, -14), Vector2(14, -14), Vector2(19, -10), Vector2(19, -1), Vector2(14, 3), Vector2(5, 3), Vector2(2, 6), Vector2(2, 14), Vector2(-16, 14), Vector2(-19, 10), Vector2(-19, -9)],
			"doors": [Vector2(-10, -14), Vector2(6, -14), Vector2(19, -7)], "center": Vector2(-8, -7), "start": Vector2(-12, 9)},
		{"name": "세 갈래 오솔길", "outer": [Vector2(-7, -15), Vector2(7, -15), Vector2(7, -7), Vector2(12, -1), Vector2(19, 1), Vector2(19, 11), Vector2(13, 15), Vector2(6, 13), Vector2(-6, 13), Vector2(-13, 15), Vector2(-19, 11), Vector2(-19, 1), Vector2(-12, -1), Vector2(-7, -7)],
			"doors": [Vector2(-19, 6), Vector2(0, -15), Vector2(19, 6)], "center": Vector2(0, 0), "start": Vector2(0, 9)},
	],
	"akitsu": [
		{"name": "용광로 고리", "outer": [Vector2(-12, -14), Vector2(12, -14), Vector2(18, -8), Vector2(18, 8), Vector2(12, 14), Vector2(-12, 14), Vector2(-18, 8), Vector2(-18, -8)],
			"holes": [[Vector2(-3.5, -5.5), Vector2(3.5, -5.5), Vector2(7, -2.5), Vector2(7, 2.5), Vector2(3.5, 5.5), Vector2(-3.5, 5.5), Vector2(-7, 2.5), Vector2(-7, -2.5)]],
			"doors": [Vector2(-18, 0), Vector2(0, -14), Vector2(18, 0)], "center": Vector2(0, -9.5), "start": Vector2(0, 9.5)},
		{"name": "ㄷ자 공장", "outer": [Vector2(-19, -14), Vector2(19, -14), Vector2(19, -5), Vector2(-8, -5), Vector2(-8, 5), Vector2(19, 5), Vector2(19, 14), Vector2(-19, 14)],
			"doors": [Vector2(-10, -14), Vector2(4, -14), Vector2(19, -9.5)], "center": Vector2(-13.5, 0), "start": Vector2(12, 9.5)},
		{"name": "사당 마당", "outer": [Vector2(-8, -15), Vector2(8, -15), Vector2(8, -10), Vector2(17, -10), Vector2(17, 11), Vector2(5, 11), Vector2(5, 15), Vector2(-5, 15), Vector2(-5, 11), Vector2(-17, 11), Vector2(-17, -10), Vector2(-8, -10)],
			"holes": [[Vector2(-11, -3), Vector2(-6.5, -3), Vector2(-6.5, 4), Vector2(-11, 4)], [Vector2(6.5, -3), Vector2(11, -3), Vector2(11, 4), Vector2(6.5, 4)]],
			"doors": [Vector2(-12.5, -10), Vector2(0, -15), Vector2(12.5, -10)], "center": Vector2(0, -6), "start": Vector2(0, 10.5)},
		{"name": "쌍둥이 용광로", "outer": [Vector2(-17, -12), Vector2(17, -12), Vector2(21, -8), Vector2(21, 8), Vector2(17, 12), Vector2(-17, 12), Vector2(-21, 8), Vector2(-21, -8)],
			"holes": [[Vector2(-12, -5), Vector2(-8, -5), Vector2(-5, -2), Vector2(-5, 2), Vector2(-8, 5), Vector2(-12, 5), Vector2(-15, 2), Vector2(-15, -2)], [Vector2(8, -5), Vector2(12, -5), Vector2(15, -2), Vector2(15, 2), Vector2(12, 5), Vector2(8, 5), Vector2(5, 2), Vector2(5, -2)]],
			"doors": [Vector2(-10, -12), Vector2(0, -12), Vector2(10, -12)], "center": Vector2(0, -5), "start": Vector2(0, 8)},
		{"name": "컨베이어 통로", "outer": [Vector2(-19, -14), Vector2(-8, -14), Vector2(-8, -4.5), Vector2(8, -4.5), Vector2(8, -14), Vector2(19, -14), Vector2(19, 14), Vector2(8, 14), Vector2(8, 5), Vector2(-8, 5), Vector2(-8, 14), Vector2(-19, 14)],
			"doors": [Vector2(-13.5, -14), Vector2(13.5, -14), Vector2(19, 0)], "center": Vector2(0, 0), "start": Vector2(-13.5, 9)},
		{"name": "계단식 작업장", "outer": [Vector2(1, -15), Vector2(20, -15), Vector2(20, -2), Vector2(11, -2), Vector2(11, 6), Vector2(0, 6), Vector2(0, 15), Vector2(-20, 15), Vector2(-20, 3), Vector2(-10, 3), Vector2(-10, -6), Vector2(1, -6)],
			"doors": [Vector2(5, -15), Vector2(14, -15), Vector2(20, -7)], "center": Vector2(0.5, 0), "start": Vector2(-14, 10)},
	],
	"outer": [
		{"name": "금 간 바위", "outer": [Vector2(-12, -14), Vector2(12, -14), Vector2(19, -8), Vector2(19, 8), Vector2(12, 14), Vector2(-12, 14), Vector2(-19, 8), Vector2(-19, -8)],
			"rifts": [[Vector2(-6, -14.5), Vector2(-3.4, -14.5), Vector2(-2.8, -9), Vector2(-3.6, -4), Vector2(-2.8, 1.5), Vector2(-5, 2), Vector2(-5.9, -4), Vector2(-5.1, -9)], [Vector2(6, 14.5), Vector2(3.4, 14.5), Vector2(2.8, 9), Vector2(3.6, 4), Vector2(2.8, -1.5), Vector2(5, -2), Vector2(5.9, 4), Vector2(5.1, 9)]],
			"drifts": [{"piece": [Vector2(8.5, -17), Vector2(22, -17), Vector2(22, -5), Vector2(8.5, -5)], "go": Vector2(1.8, -1.8)}, {"piece": [Vector2(-22, -17), Vector2(-9.5, -17), Vector2(-9.5, -5), Vector2(-22, -5)], "go": Vector2(-1.8, -1.8)}, {"piece": [Vector2(8.5, 5.5), Vector2(22, 5.5), Vector2(22, 17), Vector2(8.5, 17)], "go": Vector2(1.8, 1.8)}],
			"doors": [Vector2(-19, 0), Vector2(2, -14), Vector2(19, 0)], "center": Vector2(1, -6), "start": Vector2(-11, 7)},
		{"name": "세 조각", "outer": [Vector2(-16, -13), Vector2(16, -13), Vector2(20, -9), Vector2(20, 9), Vector2(16, 13), Vector2(-16, 13), Vector2(-20, 9), Vector2(-20, -9)],
			"rifts": [[Vector2(-8.4, -13.5), Vector2(-6, -13.5), Vector2(-6.6, -8), Vector2(-6, -3.6), Vector2(-8.2, -3.4), Vector2(-9, -8)], [Vector2(-8.2, 3.4), Vector2(-6, 3.6), Vector2(-6.8, 8), Vector2(-6.2, 13.5), Vector2(-8.6, 13.5), Vector2(-9, 8)], [Vector2(6.2, -13.5), Vector2(8.6, -13.5), Vector2(9, -6), Vector2(8, 3.4), Vector2(5.8, 3.2), Vector2(6.7, -6)]],
			"drifts": [{"piece": [Vector2(11, -16), Vector2(23, -16), Vector2(23, -3), Vector2(11, -3)], "go": Vector2(1.8, -1.8)}, {"piece": [Vector2(-23, -16), Vector2(-11.5, -16), Vector2(-11.5, -4), Vector2(-23, -4)], "go": Vector2(-1.8, -1.8)}, {"piece": [Vector2(10, 5.5), Vector2(23, 5.5), Vector2(23, 16), Vector2(10, 16)], "go": Vector2(1.8, 1.8)}],
			"doors": [Vector2(-12.5, -13), Vector2(0, -13), Vector2(13, -13)], "center": Vector2(0, -5), "start": Vector2(-14, 6)},
		{"name": "부서진 고리", "outer": [Vector2(-11, -15), Vector2(11, -15), Vector2(18, -9), Vector2(18, 9), Vector2(11, 15), Vector2(-11, 15), Vector2(-18, 9), Vector2(-18, -9)],
			"holes": [[Vector2(-3.5, -5.5), Vector2(3.5, -5.5), Vector2(6.5, -2.5), Vector2(6.5, 2.5), Vector2(3.5, 5.5), Vector2(-3.5, 5.5), Vector2(-6.5, 2.5), Vector2(-6.5, -2.5)]],
			"rifts": [[Vector2(5.5, -1.4), Vector2(12, -0.7), Vector2(18.5, -1.6), Vector2(18.5, 0.9), Vector2(12, 1.6), Vector2(5.5, 0.9)], [Vector2(-18.5, -8.4), Vector2(-14, -6.4), Vector2(-12, -7.2), Vector2(-10.8, -5.4), Vector2(-13.6, -4), Vector2(-18.5, -5.6)]],
			"drifts": [{"piece": [Vector2(8, 5.5), Vector2(21, 5.5), Vector2(21, 18), Vector2(8, 18)], "go": Vector2(1.8, 1.8)}, {"piece": [Vector2(-21, 5.5), Vector2(-8, 5.5), Vector2(-8, 18), Vector2(-21, 18)], "go": Vector2(-1.8, 1.8)}, {"piece": [Vector2(8, -18), Vector2(21, -18), Vector2(21, -5), Vector2(8, -5)], "go": Vector2(1.8, -1.8)}],
			"doors": [Vector2(-7, -15), Vector2(1.5, -15), Vector2(9, -15)], "center": Vector2(0, -10), "start": Vector2(0, 10)},
		{"name": "허공의 다리", "outer": [Vector2(-19, -13), Vector2(-7, -13), Vector2(-5, -5), Vector2(5, -5), Vector2(7, -13), Vector2(19, -13), Vector2(21, -9), Vector2(21, 9), Vector2(19, 13), Vector2(7, 13), Vector2(5, 5), Vector2(-5, 5), Vector2(-7, 13), Vector2(-19, 13), Vector2(-21, 9), Vector2(-21, -9)],
			"rifts": [[Vector2(-21.5, -1), Vector2(-17, -0.3), Vector2(-13.5, -1.4), Vector2(-13, 0.9), Vector2(-17, 2), Vector2(-21.5, 1.2)], [Vector2(13, -1.2), Vector2(17, -0.4), Vector2(21.5, -1.4), Vector2(21.5, 1), Vector2(17, 1.9), Vector2(13.4, 1.1)]],
			"drifts": [{"piece": [Vector2(12, -16), Vector2(24, -16), Vector2(24, -4.5), Vector2(12, -4.5)], "go": Vector2(1.8, -1.8)}, {"piece": [Vector2(-24, -16), Vector2(-12, -16), Vector2(-12, -4.5), Vector2(-24, -4.5)], "go": Vector2(-1.8, -1.8)}, {"piece": [Vector2(12, 5), Vector2(24, 5), Vector2(24, 16), Vector2(12, 16)], "go": Vector2(1.8, 1.8)}],
			"doors": [Vector2(-13, -13), Vector2(13, -13), Vector2(21, -6)], "center": Vector2(0, 0), "start": Vector2(-12.5, 8.5)},
		{"name": "둥근 제단", "outer": [Vector2(-11, -15), Vector2(11, -15), Vector2(18, -9), Vector2(18, 9), Vector2(11, 15), Vector2(-11, 15), Vector2(-18, 9), Vector2(-18, -9)],
			"rifts": [[Vector2(8.2, 4.2), Vector2(6.5, 6.5), Vector2(4.2, 8.2), Vector2(3.2, 6.2), Vector2(4.9, 4.9), Vector2(6.2, 3.2)], [Vector2(-4.2, 8.2), Vector2(-6.5, 6.5), Vector2(-8.2, 4.2), Vector2(-6.2, 3.2), Vector2(-4.9, 4.9), Vector2(-3.2, 6.2)], [Vector2(-8.2, -4.2), Vector2(-6.5, -6.5), Vector2(-4.2, -8.2), Vector2(-3.2, -6.2), Vector2(-4.9, -4.9), Vector2(-6.2, -3.2)], [Vector2(4.2, -8.2), Vector2(6.5, -6.5), Vector2(8.2, -4.2), Vector2(6.2, -3.2), Vector2(4.9, -4.9), Vector2(3.2, -6.2)]],
			"drifts": [{"piece": [Vector2(11.5, -6), Vector2(21, -6), Vector2(21, 6), Vector2(11.5, 6)], "go": Vector2(2.3, 0)}, {"piece": [Vector2(-21, -6), Vector2(-11.5, -6), Vector2(-11.5, 6), Vector2(-21, 6)], "go": Vector2(-2.3, 0)}],
			"doors": [Vector2(-8.5, -15), Vector2(0, -15), Vector2(8.5, -15)], "center": Vector2(0, 0), "start": Vector2(0, 11.5)},
		{"name": "흩어진 계단", "outer": [Vector2(-20, -15), Vector2(-1, -15), Vector2(-1, -6), Vector2(10, -6), Vector2(10, 3), Vector2(20, 3), Vector2(20, 15), Vector2(0, 15), Vector2(0, 6), Vector2(-11, 6), Vector2(-11, -2), Vector2(-20, -2)],
			"rifts": [[Vector2(-1.5, -7), Vector2(-0.6, -4.6), Vector2(-3.9, -1.3), Vector2(-5.9, -2.3)], [Vector2(1, 7), Vector2(0.4, 4.6), Vector2(3.7, 1.3), Vector2(5.7, 2.4)]],
			"drifts": [{"piece": [Vector2(-7, -18), Vector2(2, -18), Vector2(2, -9), Vector2(-7, -9)], "go": Vector2(1.8, -1.8)}, {"piece": [Vector2(-3, 9.5), Vector2(7.5, 9.5), Vector2(7.5, 18), Vector2(-3, 18)], "go": Vector2(-1.8, 1.8)}, {"piece": [Vector2(-14, 0.5), Vector2(-5.5, 0.5), Vector2(-5.5, 9), Vector2(-14, 9)], "go": Vector2(-1.8, 1.8)}],
			"doors": [Vector2(-20, -8.5), Vector2(-10, -15), Vector2(6, -6)], "center": Vector2(-12, -8.5), "start": Vector2(13, 10)},
	],
}

## 보스방의 모양. 순서는 Regions의 bosses와 같다. 적의 공격 범위가 넓으므로 가운데 폭 16은 비워 둔다
const BOSSES := {
	"starfall": [
		{"name": "강습 활주로", "outer": [Vector2(-22, -7), Vector2(-9, -7), Vector2(-6, -11), Vector2(6, -11), Vector2(9, -7), Vector2(22, -7), Vector2(22, 7), Vector2(9, 7), Vector2(6, 11), Vector2(-6, 11), Vector2(-9, 7), Vector2(-22, 7)],
			"doors": [Vector2(-15.5, -7), Vector2(0, -11), Vector2(15.5, -7)], "center": Vector2(0, -4), "start": Vector2(0, 7)},
		{"name": "전파탑 옥상", "outer": [Vector2(-9, -14), Vector2(9, -14), Vector2(9, -10), Vector2(18, -10), Vector2(18, 10), Vector2(9, 10), Vector2(9, 14), Vector2(-9, 14), Vector2(-9, 10), Vector2(-18, 10), Vector2(-18, -10), Vector2(-9, -10)],
			"holes": [[Vector2(-12, -2.5), Vector2(-9.5, -2.5), Vector2(-9.5, 2.5), Vector2(-12, 2.5)], [Vector2(9.5, -2.5), Vector2(12, -2.5), Vector2(12, 2.5), Vector2(9.5, 2.5)]],
			"doors": [Vector2(-13.5, -10), Vector2(0, -14), Vector2(13.5, -10)], "center": Vector2(0, -5), "start": Vector2(0, 10)},
		{"name": "정화조 광장", "outer": [Vector2(-17, -12.5), Vector2(-4, -12.5), Vector2(-4, -8.5), Vector2(4, -8.5), Vector2(4, -12.5), Vector2(17, -12.5), Vector2(17, 4.5), Vector2(10, 12.5), Vector2(-10, 12.5), Vector2(-17, 4.5)],
			"doors": [Vector2(-10.5, -12.5), Vector2(0, -8.5), Vector2(10.5, -12.5)], "center": Vector2(0, -3), "start": Vector2(0, 8.5)},
	],
	"ohsone": [
		{"name": "폭풍 방파제", "outer": [Vector2(-14, -11), Vector2(14, -11), Vector2(19, -7), Vector2(19, 6), Vector2(13, 11), Vector2(-13, 11), Vector2(-19, 6), Vector2(-19, -7)],
			"doors": [Vector2(-19, -1), Vector2(0, -11), Vector2(19, -1)], "center": Vector2(0, -4), "start": Vector2(0, 7)},
		{"name": "세계뱀의 신전", "outer": [Vector2(-8, -15), Vector2(8, -15), Vector2(15, -10), Vector2(19, -4), Vector2(19, 5), Vector2(15, 11), Vector2(8, 15), Vector2(-8, 15), Vector2(-15, 11), Vector2(-19, 5), Vector2(-19, -4), Vector2(-15, -10)],
			"shallows": [[Vector2(-14.5, -6), Vector2(-11, -9), Vector2(-8.5, -8), Vector2(-8, -3), Vector2(-7, 1), Vector2(-8, 5), Vector2(-10, 8.5), Vector2(-13, 7), Vector2(-14.5, 1)], [Vector2(14.5, 1), Vector2(13, 7), Vector2(10, 8.5), Vector2(8, 5), Vector2(7, 1), Vector2(8, -3), Vector2(8.5, -8), Vector2(11, -9), Vector2(14.5, -6)]],
			"doors": [Vector2(-19, 0), Vector2(0, -15), Vector2(19, 0)], "center": Vector2(0, -5), "start": Vector2(0, 10.5)},
	],
	"mutulus": [
		{"name": "파수목의 뿌리터", "outer": [Vector2(-9, -14), Vector2(9, -14), Vector2(16, -10), Vector2(19, -5), Vector2(19, 4), Vector2(16, 10), Vector2(8, 14), Vector2(-8, 14), Vector2(-16, 10), Vector2(-19, 4), Vector2(-19, -5), Vector2(-16, -10)],
			"doors": [Vector2(-19, -1), Vector2(0, -14), Vector2(19, -1)], "center": Vector2(0, -5), "start": Vector2(0, 9.5)},
		{"name": "숲을 태운 제단", "outer": [Vector2(-12, -14), Vector2(12, -14), Vector2(12, -10), Vector2(18, -10), Vector2(18, 10), Vector2(12, 10), Vector2(12, 14), Vector2(-12, 14), Vector2(-12, 10), Vector2(-18, 10), Vector2(-18, -10), Vector2(-12, -10)],
			"doors": [Vector2(-18, 0), Vector2(0, -14), Vector2(18, 0)], "center": Vector2(0, -5), "start": Vector2(0, 9.5)},
	],
	"akitsu": [
		{"name": "대용광로 투기장", "outer": [Vector2(-17, -12.5), Vector2(17, -12.5), Vector2(20, -9.5), Vector2(20, 9.5), Vector2(17, 12.5), Vector2(-17, 12.5), Vector2(-20, 9.5), Vector2(-20, -9.5)],
			"holes": [[Vector2(-13, -4), Vector2(-10.5, -4), Vector2(-9.5, -3), Vector2(-9.5, 3), Vector2(-10.5, 4), Vector2(-13, 4), Vector2(-14, 3), Vector2(-14, -3)], [Vector2(10.5, -4), Vector2(13, -4), Vector2(14, -3), Vector2(14, 3), Vector2(13, 4), Vector2(10.5, 4), Vector2(9.5, 3), Vector2(9.5, -3)]],
			"doors": [Vector2(-10, -12.5), Vector2(0, -12.5), Vector2(10, -12.5)], "center": Vector2(0, -5), "start": Vector2(0, 8.5)},
		{"name": "쇳물 위의 신사", "outer": [Vector2(-6, -15), Vector2(6, -15), Vector2(6, -12), Vector2(14, -12), Vector2(19, -7), Vector2(19, 7), Vector2(14, 12), Vector2(6, 12), Vector2(6, 15), Vector2(-6, 15), Vector2(-6, 12), Vector2(-14, 12), Vector2(-19, 7), Vector2(-19, -7), Vector2(-14, -12), Vector2(-6, -12)],
			"doors": [Vector2(-19, 0), Vector2(0, -15), Vector2(19, 0)], "center": Vector2(0, -4), "start": Vector2(0, 11)},
	],
	"outer": [
		{"name": "빛의 제단", "outer": [Vector2(-9, -15), Vector2(9, -15), Vector2(18, -8), Vector2(18, 8), Vector2(9, 15), Vector2(-9, 15), Vector2(-18, 8), Vector2(-18, -8)],
			"rifts": [[Vector2(7.3, -6.9), Vector2(9.1, -9.3), Vector2(11.6, -11.1), Vector2(14.1, -13.6), Vector2(15.6, -11.8), Vector2(13, -9.4), Vector2(10.5, -7.7), Vector2(7.9, -6.1)], [Vector2(7.9, 6.1), Vector2(10.7, 7.5), Vector2(12.8, 9.7), Vector2(15.6, 11.7), Vector2(14.1, 13.5), Vector2(11.3, 11.4), Vector2(9.3, 9.1), Vector2(7.3, 6.9)], [Vector2(-7.3, 6.9), Vector2(-9.1, 9.3), Vector2(-11.6, 11.1), Vector2(-14.1, 13.6), Vector2(-15.6, 11.8), Vector2(-13, 9.4), Vector2(-10.5, 7.7), Vector2(-7.9, 6.1)], [Vector2(-7.9, -6.1), Vector2(-10.7, -7.5), Vector2(-12.8, -9.7), Vector2(-15.6, -11.7), Vector2(-14.1, -13.5), Vector2(-11.3, -11.4), Vector2(-9.3, -9.1), Vector2(-7.3, -6.9)]],
			# 싸우다가 차례로 무너지는 모서리(scripts/gimmicks/crumble.gd). 틈 하나씩을 품고, 바깥쪽은 테두리 밖까지 넉넉히 잡는다
			"crumbles": [[Vector2(8.4, -17), Vector2(8.1, -13), Vector2(8.6, -11.2), Vector2(7.7, -9), Vector2(7, -6.8), Vector2(7.8, -5.9), Vector2(10.2, -6.4), Vector2(12.6, -5.9), Vector2(15.4, -6.7), Vector2(20, -6.4), Vector2(20, -17)],
				[Vector2(20, 6.4), Vector2(15.4, 6.7), Vector2(12.6, 5.9), Vector2(10.2, 6.4), Vector2(7.8, 5.9), Vector2(7, 6.8), Vector2(7.7, 9), Vector2(8.6, 11.2), Vector2(8.1, 13), Vector2(8.4, 17), Vector2(20, 17)],
				[Vector2(-8.4, 17), Vector2(-8.1, 13), Vector2(-8.6, 11.2), Vector2(-7.7, 9), Vector2(-7, 6.8), Vector2(-7.8, 5.9), Vector2(-10.2, 6.4), Vector2(-12.6, 5.9), Vector2(-15.4, 6.7), Vector2(-20, 6.4), Vector2(-20, 17)],
				[Vector2(-20, -6.4), Vector2(-15.4, -6.7), Vector2(-12.6, -5.9), Vector2(-10.2, -6.4), Vector2(-7.8, -5.9), Vector2(-7, -6.8), Vector2(-7.7, -9), Vector2(-8.6, -11.2), Vector2(-8.1, -13), Vector2(-8.4, -17), Vector2(-20, -17)]],
			# 마지막 발악이 시작되면 이 둥근 바닥만 남는다(Terrain.collapse)
			"island": 9.5,
			"doors": [Vector2(-18, 0), Vector2(0, -15), Vector2(18, 0)], "center": Vector2(0, -5), "start": Vector2(0, 10.5)},
	],
}


## 외우주의 중앙: 둥근 신전. 문 다섯이 별의 꼭짓점에 있다(위, 오른쪽, 오른쪽 아래, 왼쪽 아래, 왼쪽). doors의 순서가 통로의 번호다
const TEMPLE_WIDE := 14.0

static func temple() -> Dictionary:
	var ring: Array[Vector2] = []
	var gates: Array[Vector2] = []
	# 스무 모. 문은 언제나 변의 가운데에 온다
	for i in 20:
		var turn := TAU * (i + 0.5) / 20.0
		ring.append(Vector2(sin(turn), -cos(turn)) * TEMPLE_WIDE / cos(PI / 20.0))
	for i in 5:
		gates.append(Vector2(sin(TAU * i / 5.0), -cos(TAU * i / 5.0)) * TEMPLE_WIDE)
	return {"name": "다섯 갈래 신전", "temple": true, "outer": ring, "doors": gates, "center": Vector2.ZERO, "start": Vector2(0, 5.5)}
