class_name Challengers
extends RefCounted
## 챌린지 보스의 표. 형식은 Bosses와 같고 Bosses.find가 여기도 찾는다. 보스 러시에서만 나온다(run/rush.gd)
## 체력 막대가 둘이다. 첫 막대를 비우면 짧게 각성하고, 두 번째 막대에서 광폭화해 공격이 세지고 새 공격이 열린다
## 이름과 수치는 모두 임시다. 그림은 이름과 같은 도트이고, 각성하면 막대 자료의 sheet로 바뀐다. bare: 세 기체를 내보낸 동안의 뼈대(challenger.gd)

## 지역 번호 → 챌린지 보스
const OF: Array[String] = ["trinity", "emperor_crab", "forest_stag", "oni_boss", "void_god"]

const ALL := {
	# 스타폴: 붉은 기체의 칼, 푸른 기체의 광선, 초록 기체의 포격을 한 몸에 지녔다. 합체를 풀고 셋이 따로 출격하기도 한다
	"trinity": {"title": "세 기체가 하나로 합쳐진 최후의 병기", "name": "지즈 합체 기체 · 트리니티", "script": "res://scripts/foes/challenger.gd", "strike": "shell", "hp": 1700.0, "speed": 3.0, "radius": 1.5, "keep": 3.0, "rest": 0.7, "height": 4.4, "bare": "trinity_core",
		"color": Color(0.72, 0.74, 0.86), "shape": "capsule", "tags": ["machine"],
		"attacks": [{"type": "fan", "start": 4.6, "windup": 0.7, "active": 0.15, "recovery": 0.25, "interval": 2.0, "range": 4.8, "angle": 130.0, "damage": 14.0, "then": 1, "way": "붉은 대검"},
			{"type": "slam", "chained": true, "windup": 0.7, "active": 0.2, "recovery": 1.3, "interval": 0.5, "length": 8.5, "width": 1.4, "damage": 17.0, "way": "붉은 대검 내려찍기"},
			{"type": "beam", "start": 20.0, "windup": 1.0, "active": 2.6, "recovery": 1.2, "interval": 9.0, "length": 40.0, "width": 0.55, "arms": 2, "sweep": 46.0, "again": 0.9, "damage": 14.0, "unblockable": true, "way": "푸른 쌍포", "rage": {"arms": 3}},
			{"type": "bomb", "start": 18.0, "windup": 0.8, "active": 0.2, "recovery": 0.9, "interval": 6.0, "count": 6, "scatter": 5.5, "radius": 1.6, "fuse": 1.0, "damage": 12.0, "way": "초록 포격", "rage": {"count": 8}},
			# 4: 바둑판 폭격. 한 번 빈 칸은 다음 번에 떨어진다
			{"type": "beats", "start": 40.0, "windup": 1.1, "active": 0.2, "recovery": 1.2, "interval": 13.0, "beat": 1.15, "damage": 13.0, "unblockable": true, "way": "바둑판 폭격",
				"sets": [[["checker", 4.0, 0], ["checker", 4.0, 1], ["checker", 4.0, 0]], [["checker", 4.0, 1], ["checker", 4.0, 0], ["checker", 4.0, 1]]],
				"rage": {"beat": 1.0, "sets": [[["checker", 4.0, 0], ["checker", 4.0, 1], ["disc", 0.0, 5.0], ["checker", 4.0, 1], ["checker", 4.0, 0]]]}},
			# 5: 합체를 풀고 세 기체가 차례로 훑고 지나간다
			{"type": "sortie", "start": 40.0, "count": 3, "beat": 0.6, "lead": 1.5, "width": 1.25, "active": 0.2, "recovery": 1.4, "interval": 13.0, "damage": 14.0, "unblockable": true, "way": "삼기 출격", "rage": {"count": 6, "beat": 0.55}},
			{"type": "leap", "start": 18.0, "min": 4.0, "windup": 1.0, "active": 0.45, "recovery": 1.1, "interval": 8.0, "radius": 3.6, "damage": 17.0, "unblockable": true, "way": "합체 강하", "rage": {"then": 7, "recovery": 0.3}},
			{"type": "ring", "chained": true, "windup": 0.7, "active": 0.3, "recovery": 1.3, "interval": 0.5, "damage": 12.0, "limit": 20.0, "unblockable": true, "way": "강하의 충격"},
			{"type": "bomb", "chained": true, "count": 2, "scatter": 4.5, "radius": 1.5, "fuse": 1.1, "damage": 10.0, "way": "떨어지는 포탄"}],
		"storm": [8.5, 8], "bars": [{"open": [0, 2, 3, 6], "phases": [{"at": 0.6, "attacks": [0, 2, 3, 4, 6]}]},
			{"hp": 1900.0, "name": "트리니티 · 한계 돌파", "awaken": 2.8, "quiet": true, "rage": true, "sheet": "trinity_2", "open": [0, 2, 4, 5, 6], "phases": [{"at": 0.4, "attacks": [0, 2, 3, 4, 5, 6]}]}]},

	# 오숀: 옆으로 걷는다. 집게 사이로 파고들면 안전하고, 껍데기를 벗으면 작고 빨라진다
	"emperor_crab": {"title": "심해의 주인", "name": "엠페러 킹크랩", "script": "res://scripts/foes/challenger.gd", "strike": "water", "hp": 2300.0, "speed": 3.4, "radius": 1.7, "keep": 3.5, "rest": 0.7, "height": 3.0, "sidle": true,
		"color": Color(0.8, 0.2, 0.16), "shape": "sphere", "tags": [],
		"attacks": [
			# 0: 집게 조이기. 두 집게가 양옆을 쓸어 가운데 앞길만 빈다. 이어서 앞을 찌른다
			{"type": "beats", "start": 7.0, "face": true, "windup": 0.9, "active": 0.2, "recovery": 1.1, "interval": 4.0, "beat": 0.95, "damage": 15.0, "way": "집게 조이기",
				"sets": [[["fans", 2, 130.0, 90.0, 6.5], ["fans", 1, 60.0, 0.0, 9.0]]], "rage": {"sets": [[["fans", 2, 130.0, 90.0, 7.5], ["fans", 1, 60.0, 0.0, 10.0], ["disc", 0.0, 4.6]]]}},
			{"type": "zigzag", "start": 18.0, "min": 3.0, "windup": 0.9, "recovery": 1.0, "interval": 6.0, "legs": 4, "aside": 3.6, "step": 3.0, "speed": 17.0, "width": 1.4, "damage": 14.0, "way": "옆걸음 돌진", "rage": {"legs": 6, "speed": 20.0}},
			# 2: 느린 거품이 길을 막는다
			{"type": "shot", "start": 18.0, "windup": 0.8, "active": 1.2, "recovery": 0.8, "interval": 7.0, "count": 9, "spread": 360.0, "volley": 2, "twist": 20.0, "speed": 2.6, "size": 0.5, "range": 13.0, "damage": 9.0, "way": "거품 뿜기", "rage": {"volley": 3}},
			{"type": "tide", "start": 40.0, "windup": 1.2, "active": 0.2, "recovery": 1.3, "interval": 15.0, "speed": 7.0, "damage": 14.0, "unblockable": true, "way": "심해의 해일", "rage": {"count": 2}},
			# 4: 새끼 게 떼가 방을 가로지른다. 빈 줄로 비켜선다
			{"type": "logs", "look": "crab", "start": 40.0, "windup": 1.0, "recovery": 1.0, "interval": 13.0, "count": 3, "beat": 1.7, "gap": 3.4, "speed": 7.5, "damage": 11.0, "unblockable": true, "way": "새끼 게 행진", "rage": {"count": 5, "beat": 1.5}},
			{"type": "raise", "start": 40.0, "windup": 0.7, "active": 0.1, "recovery": 0.6, "interval": 12.0, "count": 3, "scatter": 7.0, "radius": 1.5, "fuse": 1.0, "size": 0.9, "damage": 11.0, "way": "바위 뱉기"},
			{"type": "leap", "start": 18.0, "min": 3.0, "windup": 1.0, "active": 0.5, "recovery": 1.2, "interval": 8.0, "radius": 3.8, "damage": 17.0, "unblockable": true, "way": "황제의 낙하"},
			# 7: 소용돌이 네 갈래가 번갈아 솟는다
			{"type": "beats", "start": 40.0, "home": true, "windup": 1.2, "active": 0.2, "recovery": 1.3, "interval": 15.0, "beat": 1.0, "damage": 13.0, "unblockable": true, "way": "황제의 소용돌이",
				"sets": [[["fans", 4, 44.0, 0.0, 30.0], ["fans", 4, 44.0, 45.0, 30.0], ["fans", 4, 44.0, 0.0, 30.0], ["disc", 0.0, 5.0]]]},
			{"type": "bomb", "chained": true, "count": 3, "scatter": 5.0, "radius": 1.5, "fuse": 1.1, "damage": 10.0, "way": "튀는 물덩이"}],
		"storm": [9.0, 8], "bars": [{"open": [0, 1, 2, 5], "phases": [{"at": 0.6, "attacks": [0, 1, 2, 3, 4, 5]}]},
			{"hp": 2600.0, "name": "엠페러 킹크랩 · 탈피", "awaken": 2.8, "quiet": true, "rage": true, "sheet": "emperor_crab_2", "speed_mul": 1.3, "open": [0, 1, 2, 4, 6, 7], "phases": [{"at": 0.4, "attacks": [0, 1, 3, 4, 5, 6, 7]}]}]},

	# 무툴루손: 숲이 어두워지면 움직이는 달빛을 따라 걷는다
	"forest_stag": {"title": "숲이 스스로를 지키려 깨운 신수", "name": "숲의 신수 케르누스", "script": "res://scripts/foes/challenger.gd", "strike": "earth", "hp": 3500.0, "speed": 4.2, "radius": 1.3, "keep": 4.0, "rest": 0.7, "height": 4.0,
		"color": Color(0.36, 0.55, 0.46), "shape": "capsule", "tags": [],
		"attacks": [{"type": "fan", "start": 4.4, "windup": 0.65, "active": 0.15, "recovery": 0.3, "interval": 2.4, "range": 4.8, "angle": 150.0, "damage": 15.0, "then": 1, "way": "뿔 휘두르기"},
			{"type": "fan", "chained": true, "windup": 0.7, "active": 0.15, "recovery": 1.2, "interval": 0.5, "range": 4.2, "angle": 360.0, "damage": 17.0, "unblockable": true, "way": "뒷발질"},
			{"type": "charge", "start": 18.0, "min": 4.0, "windup": 0.85, "active": 0.6, "recovery": 0.2, "interval": 6.0, "speed": 22.0, "width": 1.4, "damage": 16.0, "then": 3, "way": "뿔 돌진"},
			{"type": "charge", "chained": true, "windup": 0.6, "active": 0.55, "recovery": 1.3, "interval": 0.5, "speed": 22.0, "width": 1.4, "damage": 16.0, "wall_stun": 1.4, "way": "뿔 돌진"},
			{"type": "march", "start": 15.0, "windup": 0.9, "active": 0.1, "recovery": 1.0, "interval": 6.0, "count": 8, "gap": 1.7, "step": 0.13, "radius": 1.0, "arms": 3, "spread": 44.0, "damage": 14.0, "plume": Color(0.45, 0.8, 0.4, 0.9), "way": "솟는 가시", "rage": {"arms": 6, "spread": 300.0}},
			# 5: 달빛 숲길. 도는 동안 꽃가루가 흩날린다
			{"type": "moonlit", "start": 40.0, "windup": 1.5, "hold": 7.0, "beat": 1.1, "radius": 2.5, "drift": 1.7, "away": 3.6, "recovery": 1.4, "interval": 20.0, "damage": 8.0, "unblockable": true, "way": "달빛 밖의 어둠", "rage": {"radius": 2.3, "drift": 2.1, "with": [[2.4, 9], [4.8, 9]]}},
			# 6: 사슴 떼가 달려온다
			{"type": "logs", "look": "stag", "start": 40.0, "windup": 1.1, "recovery": 1.0, "interval": 13.0, "count": 3, "beat": 1.6, "gap": 3.2, "speed": 9.5, "damage": 13.0, "unblockable": true, "way": "사슴 떼의 질주", "rage": {"count": 5, "mix": true, "beat": 2.1}},
			{"type": "leap", "start": 18.0, "min": 4.0, "windup": 1.0, "active": 0.5, "recovery": 1.1, "interval": 8.0, "radius": 3.4, "damage": 17.0, "unblockable": true, "way": "신수의 도약", "rage": {"with": [[0.5, 10]]}},
			# 8: 나이테처럼 안에서 밖으로, 밖에서 안으로 뿌리가 솟는다
			{"type": "beats", "start": 40.0, "windup": 1.1, "active": 0.2, "recovery": 1.2, "interval": 14.0, "beat": 1.0, "damage": 14.0, "unblockable": true, "way": "나이테 뿌리",
				"sets": [[["disc", 0.0, 3.4], ["disc", 3.4, 6.8], ["disc", 6.8, 30.0]], [["disc", 6.8, 30.0], ["disc", 3.4, 6.8], ["disc", 0.0, 3.4]]], "rage": {"beat": 0.9, "sets": [[["disc", 0.0, 3.4], ["disc", 3.4, 6.8], ["disc", 6.8, 30.0], ["disc", 3.4, 6.8], ["disc", 0.0, 3.4]]]}},
			{"type": "shot", "chained": true, "count": 8, "spread": 360.0, "speed": 3.6, "size": 0.28, "range": 13.0, "damage": 8.0, "way": "흩날리는 꽃가루"},
			{"type": "shot", "chained": true, "count": 12, "spread": 360.0, "speed": 5.5, "range": 14.0, "damage": 8.5, "way": "튀는 나뭇잎"},
			{"type": "bomb", "chained": true, "count": 3, "scatter": 5.0, "radius": 1.5, "fuse": 1.1, "damage": 11.0, "way": "떨어지는 열매"}],
		"storm": [9.0, 11], "bars": [{"open": [0, 2, 4, 7], "phases": [{"at": 0.6, "attacks": [0, 2, 4, 5, 7, 8]}]},
			{"hp": 3900.0, "name": "케르누스 · 만월의 뿔", "awaken": 2.8, "quiet": true, "rage": true, "sheet": "forest_stag_2", "open": [0, 2, 5, 6, 7, 8], "phases": [{"at": 0.4, "attacks": [0, 2, 4, 5, 6, 7, 8]}]}]},

	# 아키츠: 북소리에 맞춰 안과 밖을 친다. 술을 마시기 시작하면 때려서 막는다
	"oni_boss": {"title": "술과 싸움으로 산을 차지한 오니의 대두목", "name": "오니 대두목 슈텐", "script": "res://scripts/foes/challenger.gd", "strike": "earth", "hp": 4300.0, "speed": 3.3, "radius": 1.4, "keep": 2.8, "rest": 0.7, "height": 4.0,
		"color": Color(0.78, 0.26, 0.2), "shape": "capsule", "tags": [],
		"attacks": [{"type": "slam", "start": 7.0, "windup": 0.8, "active": 0.2, "recovery": 0.3, "interval": 3.0, "length": 7.5, "width": 1.6, "damage": 17.0, "then": 1, "way": "쇠몽둥이"},
			{"type": "fan", "chained": true, "windup": 0.65, "active": 0.15, "recovery": 1.2, "interval": 0.5, "range": 5.0, "angle": 200.0, "damage": 16.0, "way": "쇠몽둥이 휘두르기", "rage": {"then": 2, "recovery": 0.3}},
			{"type": "ring", "chained": true, "windup": 0.8, "active": 0.3, "recovery": 1.4, "interval": 0.5, "damage": 13.0, "limit": 20.0, "unblockable": true, "way": "땅울림"},
			# 3: 큰북. 둥은 안쪽, 딱은 바깥쪽
			{"type": "beats", "start": 40.0, "home": true, "windup": 1.2, "active": 0.2, "recovery": 1.3, "interval": 14.0, "beat": 0.95, "damage": 14.0, "unblockable": true, "way": "큰북 장단",
				"sets": [[["disc", 0.0, 4.6], ["disc", 4.6, 30.0], ["disc", 0.0, 4.6], ["disc", 4.6, 30.0]], [["disc", 4.6, 30.0], ["disc", 0.0, 4.6], ["disc", 0.0, 4.6], ["disc", 4.6, 30.0]]],
				"rage": {"beat": 0.85, "sets": [[["disc", 0.0, 4.6], ["disc", 4.6, 30.0], ["half", 0.0], ["half", 180.0], ["disc", 0.0, 4.6]], [["half", 90.0], ["half", 270.0], ["disc", 4.6, 30.0], ["disc", 0.0, 4.6], ["disc", 4.6, 30.0]]]}},
			# 4: 술판. 마시는 동안 때리면 비틀거린다
			{"type": "carouse", "start": 40.0, "windup": 0.9, "hold": 3.6, "heal": 0.07, "limit": 0.03, "stagger": 2.6, "recovery": 0.6, "interval": 22.0, "damage": 0.0, "way": "술판"},
			# 5: 불 뿜기. 부채꼴 불길을 훑는다
			{"type": "beam", "start": 14.0, "windup": 1.0, "active": 1.8, "recovery": 1.2, "interval": 8.0, "length": 9.0, "width": 1.1, "sweep": 60.0, "again": 0.8, "damage": 13.0, "unblockable": true, "way": "술기운의 불길", "rage": {"length": 13.0}},
			{"type": "leap", "start": 18.0, "min": 4.0, "windup": 1.0, "active": 0.5, "recovery": 1.1, "interval": 8.0, "radius": 3.6, "damage": 18.0, "unblockable": true, "way": "천지 짓밟기", "rage": {"then": 2, "recovery": 0.3}},
			{"type": "charge", "start": 18.0, "min": 4.0, "windup": 0.85, "active": 0.6, "recovery": 1.1, "interval": 7.0, "speed": 18.0, "width": 1.4, "damage": 16.0, "wall_stun": 1.8, "way": "들소 돌진", "rage": {"trail": {"radius": 0.9, "time": 2.4, "interval": 0.5, "damage": 3.0}}},
			{"type": "raise", "start": 40.0, "windup": 0.8, "active": 0.1, "recovery": 0.8, "interval": 14.0, "count": 2, "scatter": 6.0, "radius": 1.7, "fuse": 1.1, "size": 1.0, "damage": 13.0, "way": "바위 던지기"},
			{"type": "bomb", "chained": true, "count": 3, "scatter": 4.5, "radius": 1.5, "fuse": 1.1, "damage": 11.0, "way": "튀는 불씨"}],
		"storm": [9.0, 9], "bars": [{"open": [0, 5, 6, 7, 8], "phases": [{"at": 0.6, "attacks": [0, 3, 4, 5, 6, 7]}]},
			{"hp": 4700.0, "name": "슈텐 · 만취의 귀신", "awaken": 2.8, "quiet": true, "rage": true, "sheet": "oni_boss_2", "open": [0, 3, 5, 6, 7], "phases": [{"at": 0.45, "attacks": [0, 3, 4, 5, 6, 7, 8]}]}]},

	# 외우주: 위키의 공허 신 보이악크. 공간을 반으로, 부챗살로 가른다. 제거된 기록이 없는 존재라 쓰러지는 것이 아니라 물러간다(마지막 막대는 저절로 준다)
	"void_god": {"title": "블랙홀을 찢고 내우주로 들어온 존재", "name": "공허 신 보이악크", "script": "res://scripts/foes/challenger.gd", "strike": "light", "hp": 4600.0, "speed": 2.4, "radius": 1.4, "keep": 5.0, "rest": 0.7, "height": 4.4,
		"color": Color(0.3, 0.2, 0.5), "shape": "capsule", "tags": [],
		"attacks": [{"type": "shot", "start": 20.0, "windup": 0.8, "active": 1.8, "recovery": 0.8, "interval": 5.0, "count": 3, "spread": 360.0, "volley": 8, "twist": 16.0, "speed": 5.4, "range": 18.0, "damage": 9.0, "way": "해독되지 않는 말", "rage": {"count": 4}},
			# 1: 시선. 눈이 바라보는 부챗살이 돌아간다
			{"type": "beats", "start": 40.0, "windup": 1.1, "active": 0.2, "recovery": 1.1, "interval": 11.0, "beat": 0.9, "damage": 15.0, "unblockable": true, "way": "공허의 시선",
				"sets": [[["fans", 3, 60.0, 0.0, 30.0], ["fans", 3, 60.0, 60.0, 30.0], ["fans", 3, 60.0, 0.0, 30.0]]], "rage": {"sets": [[["fans", 3, 60.0, 0.0, 30.0], ["fans", 3, 60.0, 60.0, 30.0], ["fans", 5, 36.0, 0.0, 30.0], ["fans", 5, 36.0, 36.0, 30.0]]]}},
			# 2: 반전. 공간의 반이 차례로 지워진다
			{"type": "beats", "start": 40.0, "home": true, "windup": 1.2, "active": 0.2, "recovery": 1.2, "interval": 13.0, "beat": 1.3, "damage": 15.0, "unblockable": true, "way": "휘어지는 반전세계",
				"sets": [[["half", 0.0], ["half", 180.0], ["half", 90.0], ["half", 270.0]]], "rage": {"beat": 1.2, "sets": [[["half", 0.0], ["half", 180.0], ["disc", 0.0, 5.0], ["half", 90.0], ["half", 270.0]]]}},
			# 3: 찢어지는 공간. 방을 가로질러 줄지어 갈라진다
			{"type": "lanes", "start": 40.0, "windup": 1.1, "active": 0.2, "recovery": 1.1, "interval": 11.0, "width": 0.9, "step": 4.0, "count": 3, "beat": 1.15, "turn": 60.0, "damage": 14.0, "unblockable": true, "way": "찢어지는 공간", "rage": {"count": 5, "turn": 45.0}},
			{"type": "pull", "start": 40.0, "windup": 0.8, "active": 0.1, "recovery": 0.8, "interval": 12.0, "damage": 13.0, "tone": Color(0.6, 0.35, 1.0), "unblockable": true, "way": "블랙홀"},
			{"type": "meteors", "start": 40.0, "windup": 0.9, "recovery": 1.2, "interval": 17.0, "count": 3, "beat": 1.9, "speed": 6.4, "damage": 14.0, "unblockable": true, "way": "별의 장례", "rage": {"count": 4}},
			{"type": "fan", "start": 4.0, "windup": 0.7, "active": 0.15, "recovery": 1.1, "interval": 2.5, "range": 4.6, "angle": 360.0, "damage": 15.0, "way": "손아귀"},
			# 7: 정신 파동. 빛의 원 안에서만 버틴다
			{"type": "safe", "start": 40.0, "windup": 1.7, "active": 0.2, "recovery": 1.4, "interval": 17.0, "count": 2, "radius": 1.9, "damage": 18.0, "unblockable": true, "way": "정신 파동"},
			{"type": "bomb", "chained": true, "count": 3, "scatter": 5.0, "radius": 1.6, "fuse": 1.2, "damage": 12.0, "way": "떨어지는 어둠"},
			# 9: 마지막 발악에서만 쓴다. 바둑판과 부챗살이 쉬지 않고 이어진다
			{"type": "beats", "start": 40.0, "home": true, "windup": 1.0, "active": 0.2, "recovery": 0.8, "interval": 0.4, "beat": 0.85, "damage": 13.0, "unblockable": true, "way": "마지막 사념",
				"sets": [[["checker", 4.0, 0], ["checker", 4.0, 1], ["fans", 4, 45.0, 0.0, 30.0], ["fans", 4, 45.0, 45.0, 30.0], ["disc", 0.0, 5.0]]]}],
		"storm": [9.0, 8], "bars": [{"open": [0, 1, 3, 6], "phases": [{"at": 0.6, "attacks": [0, 1, 3, 4, 6, 7]}]},
			{"hp": 4600.0, "name": "보이악크 · 블랙홀을 찢는 손", "awaken": 2.8, "quiet": true, "rage": true, "sheet": "void_god_2", "open": [0, 1, 2, 5, 6], "phases": [{"at": 0.45, "attacks": [0, 1, 2, 3, 4, 5, 6, 7]}]},
			{"hp": 2000.0, "name": "보이악크 · 멀어지는 사념", "awaken": 2.8, "quiet": true, "sheet": "void_god_2", "drain": 15.0, "shield": 0.3, "open": [9], "phases": []}]},
}
